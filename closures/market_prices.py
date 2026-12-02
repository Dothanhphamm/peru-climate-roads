"""Read EMMSA's daily average price (soles/kg), including weekend trading days."""
import argparse
import csv
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
import hashlib
from html import unescape
from pathlib import Path
import re

from shipments import get, ROOT

LABELS = {"PAPA HUAYRO (ROJO-MORO-NEGRO)RUNT/MARH/U":"huayro", "PAPA PERUANITA (INJERTO)":"peruanita",
          "PAPA CANCHAN":"canchan","PAPA UNICA":"unica","PAPA YUNGAY":"yungay"}


def run(cache):
    cache.mkdir(exist_ok=True,parents=True)
    def one(day):
        path=cache/f"price-{day}.html"
        if not path.exists():
            data=get("reportes/ajax/rpt07_gettable.php",dict(vid_tipo=1,vprod="38",
                     vvari="3804,3809,3811,3813,3817",vfecha=day.strftime("%d/%m/%Y")))
            if b"Precio Prom." not in data:
                raise ValueError((day,data[:150]))
            path.write_bytes(data)
        data=path.read_bytes()
        body=data.decode("utf-8-sig").split("<tbody>")[1].split("</tbody>")[0]
        rows=[]
        for tr in re.findall(r"<tr[^>]*>(.*?)</tr>",body,re.S|re.I):
            cells=[unescape(re.sub("<[^>]+>","",x)).strip() for x in re.findall(r"<td[^>]*>(.*?)</td>",tr,re.S|re.I)]
            if len(cells)!=5 or cells[0]!="PAPA": continue
            variety=LABELS[cells[1]]
            if any(v in ("", "-", "0.00") for v in cells[2:]): continue
            low,high,avg=map(float,cells[2:])
            if not (0<low<=avg<=high):
                raise ValueError((day,variety,low,high,avg))
            rows.append((day,variety,avg,low,high))
        assert len(set(r[1] for r in rows))==len(rows)
        return rows,(day,len(rows),hashlib.sha256(data).hexdigest())
    days=[anchor+timedelta(days=i) for anchor in [date(2024,2,14),date(2025,2,12)] for i in range(-28,29)]
    with ThreadPoolExecutor(max_workers=4) as pool:
        out=list(pool.map(one,days))
    for name,fields,rows in [
        ("market_prices",["date","variety","market_kg","min_kg","max_kg"],[r for dayrows,_ in out for r in dayrows]),
        ("market_price_sources",["date","valid_varieties","sha256"],[item for _,item in out])]:
        with (ROOT/(name+".csv")).open("w",newline="") as f:
            wr=csv.writer(f); wr.writerow(fields); wr.writerows(rows)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("cache",type=Path);run(p.parse_args().cache)
