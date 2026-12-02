"""Download EMMSA daily potato arrivals by variety and origin department."""
import argparse
import calendar
import csv
from concurrent.futures import ThreadPoolExecutor
from datetime import date
import hashlib
import json
from pathlib import Path
import re
import subprocess
from urllib.parse import urlencode

ROOT = Path(__file__).resolve().parent
API = "https://old.emmsa.com.pe/emmsa_spv/app/"
# Tumbay is a subset of EMMSA's broad yellow-potato group, so omit this match.
MATCH = {"04": "huayro", "06": "huamantanga", "09": "peruanita", "10": "perricholi",
         "11": "yungay", "13": "unica", "17": "canchan"}


def get(path, params):
    return subprocess.check_output(["curl", "-fLsS", "--retry", "3", "--max-time", "40",
                                   "--data", urlencode(params), API + path])


def run(cache):
    cache.mkdir(exist_ok=True, parents=True)
    product = "38|PAPA"
    options = get("variedad/ajax/combovariedad.php", {"id_producto": product}).decode("utf-8-sig")
    values = dict((v[:2], v) for v in re.findall(r'<option value="(\d+\|[^"]+)"', options))
    months = [(2024, m) for m in (1,2,3,12)] + [(2025,m) for m in (1,2,3)]
    def series(key):
        year, month, code = key
        params = dict(prod=product, var=values[code], ser="d", ano=year, mes=f"{month:02d}")
        path = cache / f"emmsa-{year}-{month:02d}-{code}.html"
        if not path.exists():
            data = get("reportes/ajax/rpt06_getgraph.php", params)
            if b"series:" not in data:
                raise ValueError((params, data[:250]))
            path.write_bytes(data)
        data = path.read_bytes()
        html = data.decode("utf-8-sig")
        days = json.loads(re.search(r"categories:\s*(\[[^\]]+\])", html)[1])
        assert days == list(range(1, calendar.monthrange(year,month)[1]+1))
        origins = json.JSONDecoder().raw_decode(html.split("series:",1)[1].lstrip())[0]
        rows = []
        # A null chart means the query returned no series for this variety-month.
        origins = origins or []
        for o in origins:
            assert len(o["data"]) == len(days)
            for day, tons in zip(days, o["data"]):
                assert tons is None or (isinstance(tons,(int,float)) and tons >= 0)
                rows.append((date(year,month,day), MATCH[code],o["name"].strip(), tons))
        return rows,(year,month,code,values[code],len(origins),hashlib.sha256(data).hexdigest())
    keys = [(y,m,c) for y,m in months for c in MATCH]
    with ThreadPoolExecutor(max_workers=4) as pool:
        results = list(pool.map(series,keys))
    with (ROOT/"shipments.csv").open("w",newline="") as out:
        w=csv.writer(out); w.writerow(["date","variety","department","tonnes"])
        for rows,_ in results: w.writerows(rows)
    with (ROOT/"shipment_sources.csv").open("w",newline="") as out:
        w=csv.writer(out); w.writerow(["year","month","code","source_label","origin_series","sha256"])
        w.writerows(x for _,x in results)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache",type=Path)
    run(parser.parse_args().cache)
