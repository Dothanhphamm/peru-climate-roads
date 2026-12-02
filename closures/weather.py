"""Construct an origin-rainfall control from ERA5 daily precipitation (mm)."""
import argparse
import csv
import gzip
import json
from pathlib import Path
import subprocess
from urllib.parse import urlencode

import pandas as pd

ROOT = Path(__file__).resolve().parent


def run(release, cache):
    cache.mkdir(exist_ok=True,parents=True)
    farm = pd.read_csv(release/"data/province_crop_baseline.csv",dtype={"ubigeo4":str})
    origins = set(pd.read_csv(ROOT/"shipments.csv").department)
    f = farm[farm.crop.eq("potato") & farm.department.isin(origins) & farm.production_t.gt(0)].copy()
    assert set(f.department)==origins
    top = f.sort_values("production_t",ascending=False).groupby("department").head(3).copy()
    top["department_output_fraction"] = top.production_t / top.department.map(f.groupby("department").production_t.sum())
    top["weight"] = top.production_t / top.groupby("department").production_t.transform("sum")
    centers = {}
    needed=set(top.ubigeo4.str[:4]+"01")
    with gzip.open(release/"inputs/geography/districts.geojson.gz") as file:
        for feat in json.load(file)["features"]:
            code = feat["properties"]["IDDIST"]
            if code not in needed:
                continue
            geo=feat["geometry"]
            polygons=geo["coordinates"] if geo["type"]=="MultiPolygon" else [geo["coordinates"]]
            points=[xy for polygon in polygons for xy in polygon[0]]
            x,y=zip(*points)
            centers[code]=((min(y)+max(y))/2,(min(x)+max(x))/2)
    for dim,k in (("lat",0),("lon",1)):
        top[dim]=[round(centers[c[:4]+"01"][k],4) for c in top.ubigeo4]
    top.to_csv(ROOT/"rainfall_sites.csv",columns=["department","province","ubigeo4","weight","department_output_fraction","lat","lon"],index=False)
    daily=[]
    for yr in [2024,2025]:
        for start in range(0,len(top),5):
            sites=top.iloc[start:start+5]
            params=dict(latitude=",".join(map(str,sites.lat)),longitude=",".join(map(str,sites.lon)),
                        start_date=f"{yr}-01-01",end_date=f"{yr}-03-20",models="era5",
                        daily="precipitation_sum",timezone="America/Lima")
            url="https://archive-api.open-meteo.com/v1/archive?"+urlencode(params)
            local=cache/f"era5-{yr}-{start}.json"
            if not local.exists():
                data=subprocess.check_output(["curl","-fLsS","--retry","2","--max-time","45",url])
                local.write_bytes(data)
            block=json.loads(local.read_bytes())
            if isinstance(block,dict): block=[block]
            assert len(block)==len(sites)
            for site,result in zip(sites.itertuples(),block):
                dates=result["daily"]["time"]; values=result["daily"]["precipitation_sum"]
                assert result["daily_units"]["precipitation_sum"]=="mm" and all(x is not None for x in values)
                assert abs(result["latitude"]-site.lat)<0.3 and abs(result["longitude"]-site.lon)<0.3
                daily.extend((d,site.department,site.weight*v) for d,v in zip(dates,values))
    rain=pd.DataFrame(daily,columns=["date","department","rain_mm"]).groupby(["department","date"]).sum().reset_index()
    rain["year"]=rain.date.str[:4]
    rain["rain7_mm"]=rain.groupby(["department","year"]).rain_mm.transform(lambda x:x.rolling(7).sum())
    rain.drop(columns="year").to_csv(ROOT/"origin_rain.csv",index=False)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("release",type=Path);p.add_argument("cache",type=Path)
    a=p.parse_args();run(a.release,a.cache)
