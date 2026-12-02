"""Locate the reported PE-30A kilometre and reroute the archived model network."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

import numpy as np
import pandas as pd
from scipy.sparse.csgraph import dijkstra

OUT = Path(__file__).resolve().parent


def run(release, source):
    roads = release/"source_build/roads"
    sys.path.insert(0, str(roads))
    from build_trade_costs import adjacency, aggregate, district_distances, district_surcharges, PUBLISHED
    net = roads/"inputs/networks"
    hashes = json.loads((net/"source_hashes.json").read_text())
    assert hashlib.sha256(source.read_bytes()).hexdigest() == hashes["input/final_arcs3.dta"]
    raw = pd.read_stata(source,convert_categoricals=False)
    raw.columns = raw.columns.str.lower()
    xy = ["point_x", "point_y"]
    snapped = (np.floor(raw[xy]/1000+0.5)*1000).astype(int).astype(str)
    nodes = snapped.drop_duplicates().sort_values(xy).reset_index(drop=True)
    nodes["node"] = nodes.index+1
    raw["node"] = snapped.merge(nodes,on=xy,validate="many_to_one").node.to_numpy()
    roster = pd.read_csv(roads/"inputs/province_roster.csv",dtype=str).ubigeo4
    nodes = pd.read_csv(net/"nodes.csv.gz",dtype={"district":str})
    district = nodes.dropna(subset=["district"]).copy()
    district["district"] = district.district.str.zfill(6)
    district["province"] = district.district.str[:4]+"00"
    district = district[district.province.isin(roster)].sort_values("district")
    counts = district.groupby("province").size().loc[roster].to_numpy()
    destination, = district.loc[district.district=="150137","node"]  # Santa Anita, Lima
    edges = pd.read_csv(net/"baseline_edges.csv.gz",float_precision="round_trip")
    def segment(route_name, km):
        route = raw[raw[["ruta_ds036","ruta_036","ruta"]].eq(route_name).any(axis=1)]
        bounds = route.groupby("orig_fid").point_m.agg(["min","max"])
        feature, = bounds.index[(bounds["min"]<=km) & (bounds["max"]>=km+0.001)]
        arc = route[route.orig_fid==feature]
        n1,n2 = sorted(arc.node)
        match = edges.node1.eq(n1) & edges.node2.eq(n2)
        assert match.sum()==1 and edges.loc[match,"length_m"].item()==arc.length_met.iloc[0]
        return feature, match

    historical = adjacency(edges,len(nodes),PUBLISHED.unpaved_weight)
    def to_market(graph):
        return dijkstra(graph,directed=False,indices=destination-1)[district.node.to_numpy()-1]

    before = to_market(historical)
    freight = district_surcharges(district_distances(historical,district),PUBLISHED)
    baseline, missing, cap = aggregate(freight,counts)
    check = pd.read_csv(release/"data/roads/matrices/baseline.csv").iloc[:,1:].to_numpy()
    np.testing.assert_array_equal(baseline,check)
    unreachable = ~np.isfinite(freight)
    overlaps = []
    for road,km in [("PE-30A",3),("PE-1S",416),("PE-1S",429)]:
        feature, selected = segment(road,km)
        graph = adjacency(edges[~selected],len(nodes),PUBLISHED.unpaved_weight)
        detour = np.isfinite(before) & (to_market(graph)>before+1e-9)
        if road=="PE-30A":
            target = detour
            district["uses_arc"] = np.where(np.isfinite(before),target,np.nan)
            freight = district_surcharges(district_distances(graph,district),PUBLISHED)
            np.testing.assert_array_equal(~np.isfinite(freight),unreachable)
            moving, closed_missing, closed_cap = aggregate(freight,counts)
            np.testing.assert_array_equal(missing,closed_missing)
            fixed = aggregate(np.where(unreachable,cap,freight),counts)[0]
            for label,matrix in [("closure_costs",fixed),("closure_costs_moving_cap",moving)]:
                assert np.all(matrix>=baseline-1e-8) and (matrix>baseline).any()
                pd.DataFrame(matrix,index=roster,columns=roster).to_csv(OUT/(label+".csv.gz"),
                    index_label="receiving_ubigeo4",float_format="%.8f",compression={"method":"gzip","mtime":0})
            pd.DataFrame([dict(unreachable_district_pairs=int(unreachable.sum()),
                historical_cap=cap,closed_cap=closed_cap,
                province_pairs_different=int(np.count_nonzero(moving!=fixed)),
                province_pairs_changed_only_under_moving_cap=int(np.count_nonzero((moving>baseline)&(fixed==baseline))))]).to_csv(OUT/"freight_check.csv",index=False)
        overlaps.append(dict(road=road,km=km,feature=feature,exposed_capitals=int(detour.sum()),
                             also_exposed_to_las_lomas=int((target & detour).sum())))
    pd.DataFrame(overlaps).to_csv(OUT/"road_overlap.csv",index=False)
    # Origin within department is unobserved. Allocate historical production by province,
    # then evenly across its district capitals with a finite baseline route.
    frac = district.groupby("province").uses_arc.mean()
    farm = pd.read_csv(release/"data/province_crop_baseline.csv",dtype={"ubigeo4":str})
    farm = farm[farm.crop.eq("potato")].copy()
    farm["uses_arc"] = farm.ubigeo4.map(frac)
    assert farm.uses_arc.notna().all() and len(farm)==len(roster)
    farm["on_route_t"] = farm.production_t*farm.uses_arc
    dep = farm.groupby("department")[["on_route_t","production_t"]].sum()
    dep["route_share"] = dep.on_route_t / dep.production_t
    dep.to_csv(OUT/"origin_exposure.csv")
    print(dep.loc[dep.route_share>0].round(4))


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("release",type=Path); p.add_argument("source",type=Path)
    a=p.parse_args(); run(a.release,a.source)
