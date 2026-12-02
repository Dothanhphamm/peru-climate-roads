"""Match national-road chains and route every feasible portfolio for the 1,000 km experiment."""
import argparse
import hashlib
import json
import shutil
import sys
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

from corridor_roads import LINK, PROJECT

OUT = PROJECT / "results"
LIMIT_M = 1_000_000
MIN_CHAIN_M = 150_000


def road_graphs(inputs):
    def load(name):
        return pd.read_csv(inputs / "networks" / f"{name}_edges.csv.gz",
                           float_precision="round_trip").set_index(LINK, verify_integrity=True)
    return load("baseline"), load("pave")


def screen(source, inputs, base, full, minimum_m=MIN_CHAIN_M, audit_path=None):
    hashes = json.loads((inputs / "networks/source_hashes.json").read_text())
    assert hashlib.sha256(source.read_bytes()).hexdigest() == hashes["input/final_arcs3.dta"]
    raw = pd.read_stata(source, convert_categoricals=False)
    raw.columns = raw.columns.str.lower()
    xy = raw[["point_x", "point_y"]]
    raw["endpoint"] = pd.factorize(pd.MultiIndex.from_frame(xy))[0]
    snapped = (np.floor(xy / 1000 + 0.5) * 1000).astype(int).astype(str)
    # The archived builder sorts the snapped road coordinates lexicographically.
    keys = snapped.drop_duplicates().sort_values(list(xy)).reset_index(drop=True)
    keys["node"] = keys.index + 1
    raw["node"] = snapped.merge(keys, on=list(xy), validate="m:1").node
    records = raw.groupby("orig_fid")
    assert records.size().eq(2).all()
    metadata = ["ruta_ds036", "ruta_036", "ruta", "length_met", "road_qual"]
    assert records[metadata].nunique(dropna=False).eq(1).all().all()
    features = records.agg(route=("ruta_ds036", "first"), road_qual=("road_qual", "first"),
                           length_met=("length_met", "first"), node1=("node", "min"), node2=("node", "max"),
                           e1=("endpoint", "first"), e2=("endpoint", "last"))
    inventory = pd.read_csv(inputs / "road_inventory.csv.gz").set_index("orig_fid")
    assert features.index.equals(inventory.index)
    fields = records[["ruta_ds036","ruta_036","ruta"]].first()
    tier = np.select([fields.ruta.ne(""), fields.ruta_036.ne(""), fields.ruta_ds036.ne("")],
                     [3,2,1], default=4)
    np.testing.assert_array_equal(tier, inventory.tier)
    assert np.array_equal(features.length_met, inventory.length_met)
    assert np.array_equal(features.road_qual, inventory.road_qual)
    shared = features[~features.road_qual.isin(["proj", "river"])].value_counts(LINK)
    eligible = features[inventory.tier.eq(1) & inventory.road_qual.isin(["mid", "low"])]
    pilot_ids = set(pd.read_csv(OUT / "corridor_features.csv").orig_fid)
    capitals_file = source.with_name("pr_ccpp.dta")
    assert hashlib.sha256(capitals_file.read_bytes()).hexdigest() == hashes["input/pr_ccpp.dta"]
    capitals = pd.read_stata(capitals_file).rename(columns=str.lower)
    coords = raw.drop_duplicates("endpoint").set_index("endpoint")[["point_x","point_y"]]

    def nearest(endpoint):
        x, y = coords.loc[endpoint]
        return capitals.loc[np.hypot(capitals.point_x-x, capitals.point_y-y).idxmin(), "ubigeo"]

    audit, selected = [], []
    for route, segment in eligible.groupby("route"):
        vertices, edge_ids = np.unique(segment[["e1", "e2"]].to_numpy().T, return_inverse=True)
        a, b = edge_ids.reshape(2, -1)
        graph = coo_matrix((np.ones(len(a)), (a, b)), shape=(len(vertices),)*2)
        _, labels = connected_components(graph, directed=False)
        for _, part in segment.groupby(labels[a]):
            length = int(part.length_met.sum())
            key = f"{route}_{part.index.min()}"
            roads = part[part.node1.ne(part.node2)]
            degrees = pd.concat([part.e1, part.e2]).value_counts()
            simple = (degrees.max() == 2 and (degrees == 1).sum() == 2) or (len(part) == 1 and len(degrees) == 2)
            verified = True
            for item in roads.itertuples():
                uv = (item.node1, item.node2)
                if shared[uv] != 1 or uv not in base.index or uv not in full.index:
                    verified = False
                    break
                old, new = base.loc[uv], full.loc[uv]
                if not (old.quality == item.road_qual and new.quality == "high" and
                        old.length_m == new.length_m == max(1, item.length_met)):
                    verified = False
                    break
            pilot = set(part.index) == pilot_ids
            include = bool(simple and verified and len(roads) and (length >= minimum_m or pilot))
            tips = sorted(degrees[degrees.eq(1)].index) if include else []
            audit.append(dict(corridor=key, route=route, length_m=length, features=len(part),
                              end_a_nearest_district=nearest(tips[0]) if tips else "",
                              end_b_nearest_district=nearest(tips[1]) if tips else "",
                              distinct_endpoint_features=len(roads), simple_chain=simple,
                              edges_verified=verified, selected=include))
            if include:
                selected.append(part.drop(columns=["e1", "e2"]).assign(corridor=key))
    audit = pd.DataFrame(audit).sort_values("corridor")
    assert audit.features.sum() == len(eligible) and audit.length_m.sum() == eligible.length_met.sum()
    audit.to_csv(audit_path if audit_path is not None else OUT / "portfolio_screen.csv", index=False)
    return pd.concat(selected).sort_values(["corridor", "orig_fid"]).reset_index()


def shorten(distance, u, v, weight):
    """Exact undirected shortest-path update when the weight of one edge decreases."""
    du, dv = distance[:, u].copy(), distance[:, v].copy()
    left = np.flatnonzero(du + weight < dv)
    right = np.flatnonzero(dv + weight < du)
    if len(left) and len(right):
        block = np.ix_(left, right)
        shorter = np.minimum(distance[block], (du[left] + weight)[:, None] + dv[right])
        distance[block] = shorter
        distance[np.ix_(right, left)] = shorter.T


def run(release, cache, source, check_winners):
    inputs = release / "source_build/roads/inputs"
    sys.path.insert(0, str(inputs.parent))
    from build_trade_costs import PUBLISHED, adjacency, aggregate, district_distances, district_surcharges
    base, full = road_graphs(inputs)
    path = OUT / "portfolio_features.csv"
    if source:
        screen(source, inputs, base, full).to_csv(path, index=False)
    chosen = pd.read_csv(path)
    assert chosen.orig_fid.is_unique
    lengths = chosen.groupby("corridor", sort=True).length_met.sum()
    inventory = pd.read_csv(inputs / "road_inventory.csv.gz").set_index("orig_fid").loc[chosen.orig_fid]
    assert inventory.tier.eq(1).all() and np.array_equal(inventory.length_met, chosen.length_met)
    assert np.array_equal(inventory.road_qual, chosen.road_qual)
    active = chosen[chosen.node1.ne(chosen.node2)]
    pairs = pd.MultiIndex.from_frame(active[LINK])
    assert chosen.groupby("corridor").route.nunique().eq(1).all()
    assert len(np.unique(np.sort(active[LINK], axis=1), axis=0)) == len(active)
    assert pairs.is_unique and np.array_equal(base.loc[pairs].length_m, active.length_met.clip(lower=1))
    assert np.array_equal(base.loc[pairs].quality, active.road_qual) and full.loc[pairs].quality.eq("high").all()
    pilot = chosen[chosen.route.eq("PE-1SC")]
    assert set(pilot.orig_fid) == set(pd.read_csv(OUT / "corridor_features.csv").orig_fid)
    roster = pd.read_csv(inputs / "province_roster.csv", dtype=str).ubigeo4
    nodes = pd.read_csv(inputs / "networks/nodes.csv.gz", dtype={"district": "string"})
    districts = nodes.dropna().copy()
    districts["district"] = districts.district.str.zfill(6)
    districts["province"] = districts.district.str[:4] + "00"
    districts = districts[districts.province.isin(roster)].sort_values("district")
    counts = districts.groupby("province").size().loc[roster].to_numpy()
    n = len(districts)
    assert len(roster) == 194 and n == 1832 and districts.district.is_unique
    ends = np.setdiff1d(active[LINK].to_numpy(), districts.node)
    terminals = np.r_[districts.node, ends]
    index = {node: i for i, node in enumerate(terminals)}
    baseline = adjacency(base.reset_index(), len(nodes), PUBLISHED.unpaved_weight)
    projects = base.copy()
    projects.loc[pairs, "quality"] = "high"
    paved = adjacency(projects.reset_index(), len(nodes), PUBLISHED.unpaved_weight)
    edges = []
    for name in lengths.index:
        rows = active[active.corridor.eq(name)]
        edges.append([(index[u], index[v], paved[u-1, v-1]) for u, v in rows[LINK].itertuples(index=False)])
    cache.mkdir(parents=True, exist_ok=True)
    def matrix(distance):
        costs, missing, _ = aggregate(district_surcharges(distance, PUBLISHED), counts)
        assert np.isfinite(costs).all() and (costs >= 1).all() and np.all(costs.diagonal() == 1)
        assert np.array_equal(costs, costs.T) and missing.sum() == 7322
        return pd.DataFrame(costs, columns=roster, index=roster)
    def loadmatrix(file):
        table = pd.read_csv(file, dtype={"receiving_ubigeo4": str}).set_index("receiving_ubigeo4")
        assert table.index.tolist() == table.columns.tolist() == roster.tolist()
        return table.to_numpy()

    plans = []
    for mask in range(1 << len(lengths)):
        picked = [i for i in range(len(lengths)) if mask & (1 << i)]
        meters = int(lengths.iloc[picked].sum())
        if meters <= LIMIT_M:
            plans.append(dict(mask=mask, length_m=meters, corridors="|".join(lengths.index[picked]) or "none"))
    menu = pd.DataFrame(plans).set_index("mask")
    pilot_mask = 1 << lengths.index.get_loc(pilot.corridor.iloc[0])
    if check_winners:
        winners = pd.read_csv(OUT / "portfolio_winners.csv")
        winning_masks = set(winners["mask"])
        check_masks = winning_masks | set(winners.runner_up_mask) | {0, pilot_mask}
        checks = []
        for mask in sorted(check_masks):
            selected = menu.loc[mask, "corridors"].split("|")
            work = base.copy()
            work.loc[pd.MultiIndex.from_frame(active[active.corridor.isin(selected)][LINK]), "quality"] = "high"
            graph = adjacency(work.reset_index(), len(nodes), PUBLISHED.unpaved_weight)
            exact = matrix(district_distances(graph, districts))
            np.testing.assert_array_equal(exact.to_numpy(), loadmatrix(cache / f"{mask}.csv.gz"))
            if mask in winning_masks:
                shutil.copyfile(cache / f"{mask}.csv.gz", OUT / f"portfolio_costs_{mask}.csv.gz")
            checks.append(dict(mask=mask, corridors=menu.loc[mask, "corridors"],
                               matrix_entries=exact.size, max_abs_error=0.0))
            print(f"Direct full-graph Dijkstra verified all {exact.size} entries for mask {mask}", flush=True)
        pd.DataFrame(checks).to_csv(OUT / "portfolio_routing_checks.csv", index=False)
        return

    # Store the baseline metric only for districts and changeable road endpoints.
    distance = np.empty((len(terminals), len(terminals)))
    for start in range(0, len(terminals), 96):
        block = slice(start, start+96)
        distance[block] = dijkstra(baseline, indices=terminals[block]-1, directed=False)[:, terminals-1]
    distance = np.minimum(distance, distance.T)
    baseline_ref = loadmatrix(release / "data/roads/matrices/baseline.csv")
    def visit(mask, start, dist):
        costs = matrix(dist[:n, :n])
        assert np.all(costs.to_numpy() <= baseline_ref)
        if mask == 0:
            np.testing.assert_array_equal(costs.to_numpy(), baseline_ref)
        if mask == pilot_mask:
            np.testing.assert_array_equal(costs.to_numpy(), loadmatrix(OUT / "corridor_costs.csv.gz"))
        target = cache / f"{mask}.csv.gz"
        tmp = target.with_suffix(".partial")
        costs.to_csv(tmp, index_label="receiving_ubigeo4", float_format="%.8f",
                     compression={"method":"gzip","compresslevel":1,"mtime":0})
        tmp.replace(target)
        for i in range(start, len(edges)):
            child = mask | (1 << i)
            if child in menu.index:
                changed = dist.copy()
                for u,v,w in edges[i]:
                    shorten(changed, u, v, w)
                visit(child, i+1, changed)
    visit(0, 0, distance)
    menu.to_csv(cache / "plans.csv")
    print(f"Routed {len(menu)} feasible portfolios from {len(edges)} candidates", flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path)
    parser.add_argument("cache", type=Path, help="Directory for regenerated portfolio cost matrices")
    parser.add_argument("--source", type=Path, help="Regenerate the inventory screen from final_arcs3.dta")
    parser.add_argument("--check-winners", action="store_true", help="Verify the winners, runners-up and controls with full-graph Dijkstra")
    args = parser.parse_args()
    run(args.release.resolve(), args.cache, args.source, args.check_winners)
