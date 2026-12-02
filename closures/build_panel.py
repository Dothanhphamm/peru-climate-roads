"""Build the Las Lomas pilot from the published MIDAGRI daily potato bulletins."""
import argparse
import csv
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor
from datetime import date, timedelta
import hashlib
from html import unescape
from pathlib import Path
import re
import subprocess
import unicodedata

import pdfplumber


ROOT = Path(__file__).resolve().parent
BASE = "https://www.gob.pe/institucion/midagri/informes-publicaciones/"
MONTHS = {
    (2024, 1): (4987845, "enero"), (2024, 2): (5140686, "febrero"), (2024, 3): (5282156, "marzo"),
    (2025, 1): (6342018, "enero"), (2025, 2): (6429365, "febrero"), (2025, 3): (6527353, "marzo"),
}
EVENT = date(2025, 2, 12)
WEEKS_52 = timedelta(days=364)
VARIETIES = {"perricholi", "yungay", "canchan", "unica", "huamantanga", "tumbay", "peruanita", "huayro"}


def clean(text):
    return "".join(c for c in unicodedata.normalize("NFKD", text.lower()) if not unicodedata.combining(c))


def fetch(url):
    return subprocess.check_output(["curl", "-fLsS", "--retry", "3", "--max-time", "60", url])


def write(name, fields, rows):
    with (ROOT / name).open("w", newline="", encoding="utf-8") as out:
        writer = csv.writer(out)
        writer.writerow(fields)
        writer.writerows(rows)


def reports(cache):
    items = []
    for (year, month), (code, name) in MONTHS.items():
        url = BASE + f"{code}-boletines-de-abastecimiento-y-precio-de-papa-{name}-{year}"
        html = fetch(url).decode()
        links = sorted({unescape(x) for x in re.findall(r'href="(https://cdn\.www\.gob\.pe/[^"]+\.pdf[^"]*)"', html)})
        if not links:
            raise ValueError(f"No PDF links at {url}")
        for link in links:
            match = re.search(r'(\d{2})[-_.]?(\d{2})[-_.](20\d{2})\.pdf', link, re.I)
            if not match:
                raise ValueError(f"Unknown date format {link}")
            day, mon, yr = map(int, match.groups())
            published = date(yr, mon, day)
            anchor = EVENT if year == 2025 else EVENT - WEEKS_52
            if -28 <= (published - anchor).days <= 34:
                items.append((published, link, cache / (published.isoformat()+".pdf")))
    if len({d for d, _, _ in items}) != len(items):
        raise ValueError("Duplicate issue dates")
    return sorted(items)


def download(item):
    published, url, path = item
    if not path.exists():
        data = fetch(url)
        if not data.startswith(b"%PDF"):
            raise ValueError(f"Invalid PDF at {url}")
        path.write_bytes(data)
    return published, url, hashlib.sha256(path.read_bytes()).hexdigest()


def extract(item):
    issue, _, path = item
    with pdfplumber.open(path) as doc:
        p = doc.pages[0]
        scale = p.width/595.32
        text = clean(p.crop((25*scale,65*scale,p.width*0.63,410*scale)).extract_text(x_tolerance=2*scale,y_tolerance=2*scale))
    month = MONTHS[(issue.year, issue.month)][1]
    stamp = rf"\b0?{issue.day} de {month} (?:de|del) {issue.year}\b"
    if not re.search(stamp, text):
        # Some large-format issues overprint two date labels. Read their
        # individual text streams to verify the date without position overlap.
        from pypdf import PdfReader
        plain = clean(" ".join(PdfReader(path).pages[0].extract_text().split()))
        if not re.search(stamp, plain):
            raise ValueError((path, plain[:350]))
    rows = []
    for line in text.splitlines():
        variety = line.split()[0]
        if variety not in VARIETIES:
            continue
        prices = re.search(r"(\d+\.\d{2})\s+(\d+\.\d{2})\s+[-+\d.,]+%",line)
        if prices:
            rows.append((issue,variety,float(prices[2])))
    if len({v for _,v,_ in rows}) != 8 or len(rows)!=8:
        raise ValueError((path, text))
    return rows


def build(issues):
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows = [r for group in pool.map(extract,issues) for r in group]
    write("prices.csv", ["date","variety","soles_kg"], rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path, help="Directory for official source PDFs")
    parser.add_argument("--download-only", action="store_true")
    args = parser.parse_args()
    args.cache.mkdir(exist_ok=True, parents=True)
    issues = reports(args.cache)
    with ThreadPoolExecutor(max_workers=5) as pool:
        manifest = list(pool.map(download, issues))
    write("sources.csv", ["issue_date","url","sha256"], manifest)
    if not args.download_only:
        build(issues)
