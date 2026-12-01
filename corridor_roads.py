"""Route Peru's historical PE-1SC upgrade and reproduce both reference matrices."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

import numpy as np
import pandas as pd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

PROJECT = Path(__file__).resolve().parent
ROUTE = "PE-1SC"
LINK = ["node1", "node2"]


def match_source(source, inputs):
    """Recover the archived road node numbers from Sotelo's rounded endpoint keys."""
    hashes = json.loads((inputs / "networks/source_hashes.json").read_text())
    if hashlib.sha256(source.read_bytes()).hexdigest() != hashes["input/final_arcs3.dta"]:
        raise ValueError("Expected final_arcs3.dta from the archived replication.")
    raw = pd.read_stata(source, convert_categoricals=False)
    raw.columns = raw.columns.str.lower()
    xy = ["point_x", "point_y"]
    # Road nodes are numbered before district nodes, sorting the snapped coordinates as text.
    snapped = (np.floor(raw[xy] / 1000 + 0.5) * 1000).astype(int).astype(str)
    nodes = snapped.drop_duplicates().sort_values(xy).reset_index(drop=True)
    nodes["node"] = nodes.index + 1
    raw["node"] = snapped.merge(nodes, on=xy, validate="many_to_one").node
    existing = raw[~raw.road_qual.isin(["proj", "river"])]
    arcs = existing.groupby("orig_fid").agg(node1=("node", "min"), node2=("node", "max"))
    selected = existing[(existing.ruta_ds036 == ROUTE) & (existing.ruta_036 == "") &
                        (existing.ruta == "") & existing.road_qual.isin(["low", "mid"])]
    if not selected.groupby("orig_fid").size().eq(2).all():
        raise ValueError("Each selected feature must have two endpoints.")
    features = selected.drop_duplicates("orig_fid").set_index("orig_fid")
    matched = features[["ruta_ds036", "road_qual", "length_met"]].join(arcs)
    if matched.join(arcs.value_counts().rename("multiplicity"), on=LINK).multiplicity.ne(1).any():
        raise ValueError("Parallel source roads require the archive's collapse rules.")
    # Identify the area around each endpoint using the nearest archived district capital.
    capitals_path = source.with_name("pr_ccpp.dta")
    if hashlib.sha256(capitals_path.read_bytes()).hexdigest() != hashes["input/pr_ccpp.dta"]:
        raise ValueError("Expected the companion pr_ccpp.dta from the same archive.")
    capitals = pd.read_stata(capitals_path)
    capitals.columns = capitals.columns.str.lower()
    for side in LINK:
        endpoint = selected.merge(matched[[side]], left_on="orig_fid", right_index=True)
        endpoint = endpoint[endpoint.node == endpoint[side]].set_index("orig_fid")
        nearest = [np.hypot(capitals.point_x - row.point_x, capitals.point_y - row.point_y).idxmin()
                   for row in endpoint.loc[matched.index].itertuples()]
        matched[f"{side}_nearest_district"] = capitals.loc[nearest, "ubigeo"].tolist()
    return matched.sort_index().reset_index()


def run(release, source):
    roads = release / "source_build/roads"
    sys.path.insert(0, str(roads))
    from build_trade_costs import PUBLISHED, adjacency, aggregate, district_distances, district_surcharges
    out = PROJECT / "results"
    out.mkdir(exist_ok=True)
    inputs = roads / "inputs"
    crosswalk = out / "corridor_features.csv"
    features = match_source(source, inputs) if source else pd.read_csv(
        crosswalk, dtype={"node1_nearest_district": str, "node2_nearest_district": str})
    inventory = pd.read_csv(inputs / "road_inventory.csv.gz").set_index("orig_fid")
    records = inventory.loc[features.orig_fid]
    if not (features.ruta_ds036.eq(ROUTE).all() and features.orig_fid.is_unique and
            records.tier.eq(1).all() and np.array_equal(records.length_met, features.length_met) and
            np.array_equal(records.road_qual, features.road_qual) and
            features.length_met.sum() == 91459 and len(features) == 5):
        raise ValueError("Route crosswalk and release inventory disagree.")

    graph_dir = inputs / "networks"
    def edges(case):
        return pd.read_csv(graph_dir / f"{case}_edges.csv.gz",
                           float_precision="round_trip").set_index(LINK, verify_integrity=True)
    base, full = edges("baseline"), edges("pave")
    links = pd.MultiIndex.from_frame(features[LINK])
    b, f = base.loc[links], full.loc[links]
    if not (links.is_unique and np.array_equal(b.quality, features.road_qual) and
            np.array_equal(b.length_m, features.length_met) and f.quality.eq("high").all() and
            np.array_equal(f.length_m, b.length_m)):
        raise ValueError("A selected edge differs from its inventory or full-paving match.")
    nodes_on_route, endpoints = np.unique(features[LINK].to_numpy().T, return_inverse=True)
    pairs = endpoints.reshape(2, -1)
    chain = coo_matrix((np.ones(len(features)), pairs), shape=(len(nodes_on_route),)*2)
    degrees = np.bincount(pairs.ravel())
    if connected_components(chain, directed=False)[0] != 1 or sorted(degrees) != [1, 1, 2, 2, 2, 2]:
        raise ValueError("Selected features must form a single five-edge chain.")
    pilot = base.copy()
    pilot.loc[links, "quality"] = "high"

    nodes = pd.read_csv(graph_dir / "nodes.csv.gz", dtype={"district": "string"})
    roster = pd.read_csv(inputs / "province_roster.csv", dtype=str).ubigeo4
    districts = nodes.dropna(subset=["district"]).copy()
    districts["district"] = districts.district.str.zfill(6)
    districts["province"] = districts.district.str[:4] + "00"
    districts = districts[districts.province.isin(roster)].sort_values("district")
    counts = districts.groupby("province").size().loc[roster].to_numpy()
    assert len(roster) == 194 and len(districts) == 1832 and districts.district.is_unique
    reference_dir = release / "data/roads/matrices"
    audit = []
    for case, frame in (("baseline", base), ("pave", full), ("corridor", pilot)):
        graph = adjacency(frame.reset_index(), len(nodes), PUBLISHED.unpaved_weight)
        freight = district_surcharges(district_distances(graph, districts), PUBLISHED)
        costs, disconnected, _ = aggregate(freight, counts)
        assert np.isfinite(costs).all() and np.all(costs >= 1) and np.all(costs.diagonal() == 1)
        np.testing.assert_array_equal(costs, costs.T)
        ref_error = None
        if case != "corridor":
            ref = pd.read_csv(reference_dir / f"{case}.csv", dtype={"receiving_ubigeo4": str})
            assert ref.receiving_ubigeo4.tolist() == roster.tolist() == ref.columns[1:].tolist()
            ref_error = np.max(np.abs(costs - ref.iloc[:, 1:].to_numpy()))
            assert ref_error == 0, (case, ref_error)
        if case == "baseline":
            base_cost = costs
        if case == "corridor":
            assert np.all(costs <= base_cost) and np.any(costs < base_cost)
            matrix = pd.DataFrame(costs, columns=roster, index=roster)
            matrix.to_csv(out / "corridor_costs.csv.gz", index_label="receiving_ubigeo4",
                          float_format="%.8f", compression={"method": "gzip", "mtime": 0})
        audit.append(dict(network=case, matrix_entries=costs.size,
                          lower_ordered_pairs=int((costs < base_cost).sum()),
                          disconnected_district_pairs=int(disconnected.sum()),
                          max_abs_error_vs_release=ref_error))
    features.to_csv(crosswalk, index=False)
    pd.DataFrame(audit).to_csv(out / "corridor_routing_checks.csv", index=False)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("release", type=Path, help="Extracted Peru v1.0.0 release")
    parser.add_argument("--source", type=Path, help="Regenerate the crosswalk from final_arcs3.dta")
    args = parser.parse_args()
    run(args.release.resolve(), args.source)
