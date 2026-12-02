"""Collect an independent EMMSA daily total for each matched potato variety."""
import argparse
import csv
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from hashlib import sha256
from html import unescape
from pathlib import Path
import re

from market_prices import LABELS
from shipments import ROOT, get


def read_day(day, cache):
    path = cache / f"daily-volume-{day}.html"
    if not path.exists():
        params = dict(vid_tipo=2, vprod="38", vvari="3804,3809,3811,3813,3817",
                      vfecha=day.strftime("%d/%m/%Y"))
        path.write_bytes(get("reportes/ajax/rpt07_gettable.php", params))
    raw = path.read_bytes()
    page = raw.decode("utf-8-sig")
    if "Volumen (TM)" not in page:
        raise ValueError(f"Unavailable volume table for {day}")
    body = page.split("<tbody", 1)[1].split("</tbody>", 1)[0]
    totals = {}
    for row in re.findall(r"<tr[^>]*>(.*?)</tr>", body, re.I | re.S):
        cells = [unescape(re.sub("<[^>]*>", "", x)).strip()
                 for x in re.findall(r"<td[^>]*>(.*?)</td>", row, re.I | re.S)]
        if len(cells) == 3 and cells[0] == "PAPA":
            variety = LABELS[cells[1]]
            tonnes = float(cells[2].replace(",", ""))
            if variety in totals or tonnes < 0:
                raise ValueError((day, variety, tonnes))
            totals[variety] = tonnes
    return [(day, v, totals.get(v), int(v in totals), sha256(raw).hexdigest())
            for v in sorted(LABELS.values())]


def run(cache):
    cache.mkdir(exist_ok=True, parents=True)
    days = {date(2024, 12, 1) + timedelta(days=i) for i in range(45)}
    for anchor in (date(2024, 2, 14), date(2025, 2, 12)):
        days.update(anchor + timedelta(days=i) for i in range(-28, 29))
    with ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(lambda d: read_day(d, cache), sorted(days)))
    with (ROOT / "daily_market_volumes.csv").open("w", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(["date", "variety", "daily_table_t", "listed", "source_sha256"])
        for rows in results:
            writer.writerows(rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    run(parser.parse_args().cache)
