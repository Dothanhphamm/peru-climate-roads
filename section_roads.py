"""Route all feasible 100-km sections with PE-1SC as the optional fourteenth project."""
import argparse
import hashlib
import sys
from pathlib import Path

import numpy as np
import pandas as pd
from numba import njit

from portfolio_roads import LINK, LIMIT_M, OUT, road_graphs, screen

RESULTS = OUT / "section_portfolios"
PILOT = "PE-1SC_1703"


@njit
def shorten_links(dist, edges):
    for edge in edges:
        u, v, w = int(edge[0]), int(edge[1]), edge[2]
        du, dv = dist[u].copy(), dist[v].copy()
        left = np.where(du + w < dv)[0]
        right = np.where(dv + w < du)[0]
        for i in left:
            to_v = du[i] + w
            for j in right:
                via = to_v + dv[j]
                if via < dist[i,j]:
                    dist[i,j] = dist[j,i] = via


@njit
def freight(x, intercept, slope):
    return np.float32(np.rint(1e6 * np.exp(intercept + slope*np.log(x))) / 1e6)


@njit
def changed_sums(parent, child, previous, groups, intercept, slope):
    # Only changed district pairs can change their province's freight sum.
    totals = previous.copy()
    largest = 0.
    for i in range(len(groups)):
        a = groups[i]
        for j in range(i):
            new = child[i,j]
            if np.isfinite(new):
                largest = max(largest,new)
                old = parent[i,j]
                if new < old:
                    delta = float(np.float64(freight(new,intercept,slope)) - np.float64(freight(old,intercept,slope)))
                    b = groups[j]
                    totals[a,b] += delta
                    totals[b,a] += delta
    return totals, freight(largest,intercept,slope)


def packed(costs):
    return np.rint(1e8 * costs[np.triu_indices(len(costs),1)]).astype("<u4")


def route(release, cache, source=None, checks=None):
    inputs = release / "source_build/roads/inputs"
    sys.path.insert(0, str(inputs.parent))
    from build_trade_costs import (PUBLISHED, adjacency, aggregate, block_sum, district_surcharges,
                                   district_distances, dijkstra)
    RESULTS.mkdir(exist_ok=True)
    base, full = road_graphs(inputs)
    if source:
        chosen = screen(source, inputs, base, full, minimum_m=100_000, audit_path=RESULTS/"screen.csv")
        chosen.to_csv(RESULTS/"features.csv", index=False)
    chosen = pd.read_csv(RESULTS/"features.csv")
    lengths = chosen.groupby("corridor").length_met.sum()
    names = sorted(set(lengths.index)-{PILOT}) + [PILOT]
    lengths = lengths.loc[names]
    prior = pd.read_csv(OUT/"portfolio_screen.csv")
    expected = prior.loc[prior.simple_chain & prior.edges_verified & (prior.distinct_endpoint_features>0)
                         & (prior.length_m>=100_000)].set_index("corridor").length_m.sort_index()
    pd.testing.assert_series_equal(lengths.iloc[:-1].sort_index(), expected, check_names=False)
    assert len(names)==14 and lengths.iloc[-1]==91459 and chosen.orig_fid.is_unique
    assert chosen[chosen.corridor!=PILOT].route.nunique()==12 and "PE-28B_2415" not in names
    candidates = lengths.rename("length_m").reset_index()
    candidates["bit"] = np.arange(len(names))
    candidates["main_13"] = candidates.corridor.ne(PILOT)
    candidates.to_csv(RESULTS/"candidates.csv",index=False)
    lengths = lengths.to_numpy()
    plans = []
    for mask in range(1<<len(names)):
        selected = [i for i in range(len(names)) if mask & (1<<i)]
        meters = sum(int(lengths[i]) for i in selected)
        if meters <= LIMIT_M:
            plans.append((mask,meters,mask < (1<<13),"|".join(names[i] for i in selected) or "none"))
    menu = pd.DataFrame(plans, columns=["mask","length_m","main_13","corridors"]).set_index("mask")
    assert menu.main_13.sum()==3920 and len(menu)==6839
    menu.to_csv(RESULTS/"plans.csv")
    nodes = pd.read_csv(inputs/"networks/nodes.csv.gz", dtype={"district":"string"})
    districts = nodes.dropna().copy()
    districts["district"] = districts.district.str.zfill(6)
    districts["province"] = districts.district.str[:4]+"00"
    roster = pd.read_csv(inputs/"province_roster.csv",dtype=str).ubigeo4
    districts = districts[districts.province.isin(roster)].sort_values("district")
    counts = districts.groupby("province").size().loc[roster].to_numpy()
    n = len(districts)
    assert n==1832 and len(roster)==194
    active = chosen[chosen.node1.ne(chosen.node2)]
    pairs = pd.MultiIndex.from_frame(active[LINK])
    assert pairs.is_unique and len(np.unique(np.sort(active[LINK],axis=1),axis=0))==len(active)
    assert np.array_equal(base.loc[pairs].quality,active.road_qual) and full.loc[pairs].quality.eq("high").all()
    assert np.array_equal(base.loc[pairs].length_m,active.length_met.clip(lower=1))
    terminals = np.r_[districts.node, np.setdiff1d(active[LINK],districts.node)]
    index = {node:i for i,node in enumerate(terminals)}
    base_graph = adjacency(base.reset_index(),len(nodes),PUBLISHED.unpaved_weight)
    upgraded = base.copy()
    upgraded.loc[pairs,"quality"]="high"
    all_graph = adjacency(upgraded.reset_index(),len(nodes),PUBLISHED.unpaved_weight)
    edges = []
    for name in names:
        group = active[active.corridor.eq(name)]
        edges.append(np.array([(index[u],index[v],all_graph[u-1,v-1])
                               for u,v in group[LINK].itertuples(index=False)]))
    cache.mkdir(parents=True,exist_ok=True)
    # Include routing inputs in the solver checkpoint identity.
    files = [RESULTS/"features.csv", inputs/"province_roster.csv", inputs/"networks/nodes.csv.gz",
             inputs/"networks/baseline_edges.csv.gz", inputs/"networks/pave_edges.csv.gz",
             inputs.parent/"build_trade_costs.py"]
    fingerprint = hashlib.sha256(b"".join(hashlib.sha256(f.read_bytes()).digest() for f in files)).hexdigest()
    if checks is None:
        (cache/"routing_inputs.sha256").write_text(fingerprint+"\n")
    elif (cache/"routing_inputs.sha256").is_file():
        assert (cache/"routing_inputs.sha256").read_text().strip()==fingerprint
    if checks is not None:
        records=[]
        for mask in sorted(set(checks)):
            selected=menu.loc[mask,"corridors"].split("|")
            roads=base.copy()
            roads.loc[pd.MultiIndex.from_frame(active[active.corridor.isin(selected)][LINK]),"quality"]="high"
            graph=adjacency(roads.reset_index(),len(nodes),PUBLISHED.unpaved_weight)
            exact=aggregate(district_surcharges(district_distances(graph,districts),PUBLISHED),counts)[0]
            np.testing.assert_array_equal(packed(exact),np.fromfile(cache/f"{mask}.bin",dtype="<u4"))
            records.append((mask,exact.size,0.))
        pd.DataFrame(records,columns=["mask","matrix_entries","max_error"]).to_csv(RESULTS/"routing_checks.csv",index=False)
        return
    D=np.empty((len(terminals),len(terminals)))
    for start in range(0,len(terminals),96):
        block=slice(start,start+96)
        D[block]=dijkstra(base_graph,indices=terminals[block]-1,directed=False)[:,terminals-1]
    D=np.minimum(D,D.T)
    F=district_surcharges(D[:n,:n],PUBLISHED)
    starts=np.cumsum(np.r_[0,counts[:-1]])
    missing=block_sum(~np.isfinite(F),starts)
    finite=np.where(np.isfinite(F),F,0)
    sums=block_sum(finite,starts)
    assert missing.sum()==7322
    denom=np.outer(counts,counts)
    groups=np.repeat(np.arange(len(counts)),counts)
    def write(mask,totals,maximum):
        mean=((totals+missing*maximum)/denom).astype(np.float32).astype(float)
        # Reproduce the seven significant digits of the Stata export.
        order=np.floor(np.log10(np.where(mean>0,mean,1))).astype(int)
        scale=10.**(6-order)
        iceberg=1+np.rint(mean*scale)/scale
        np.fill_diagonal(iceberg,1)
        raw=packed(iceberg)
        if mask in (0,1<<13):
            f=release/"data/roads/matrices/baseline.csv" if mask==0 else OUT/"corridor_costs.csv.gz"
            ref=pd.read_csv(f,dtype={"receiving_ubigeo4":str}).set_index("receiving_ubigeo4")
            assert ref.index.tolist()==ref.columns.tolist()==roster.tolist()
            np.testing.assert_array_equal(raw,packed(ref.to_numpy()))
        tmp=cache/f"{mask}.partial"
        raw.tofile(tmp)
        tmp.replace(cache/f"{mask}.bin")
    order=sorted(range(len(edges)),key=lambda i: -len(edges[i]))
    def visit(mask,start,parent,totals):
        for k in range(start,len(order)):
            i=order[k]
            child=mask | (1<<i)
            if child not in menu.index:
                continue
            dist=parent.copy()
            shorten_links(dist,edges[i])
            sums,highest=changed_sums(parent,dist,totals,groups,PUBLISHED.intercept,PUBLISHED.log_distance)
            write(child,sums,highest)
            visit(child,k+1,dist,sums)
    write(0,sums,finite.max())
    visit(0,0,D,sums)
    print(f"Finished routing {len(menu)} feasible portfolios",flush=True)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("release",type=Path)
    p.add_argument("cache",type=Path)
    p.add_argument("--source",type=Path)
    group=p.add_mutually_exclusive_group()
    group.add_argument("--check",nargs="+",type=int)
    group.add_argument("--check-winners",action="store_true",help="Verify all winners and runners-up by direct Dijkstra")
    a=p.parse_args()
    if a.check_winners:
        w=pd.read_csv(RESULTS/"winners.csv")
        a.check=sorted(set(w["mask"]) | set(w.runner_up_mask) | {0,1<<13})
    route(a.release.resolve(),a.cache,a.source,a.check)
