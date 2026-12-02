"""Render the disruption-period estimates and pointwise HAC standard errors from Stata."""
import csv
from math import exp
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PANELS = {
    "Market prices and arrivals": [
        ("Fixed-quantity basket", "fixed", "all", "primary"),
        ("Geometric price index", "basket", "all", "primary"),
        ("Route exposure", "price", "all", "primary"),
        ("Total arrivals", "tonnage", "all", "primary"),
        ("Within-variety origin arrivals", "origin_t", "all", "primary"),
    ],
    "Price response by sourcing window and variety inclusion": [
        ("December sourcing", "price", "december", "primary"),
        ("January 1–14 sourcing", "price", "january", "primary"),
        ("Omit Única", "price", "omit_unica", "primary"),
        ("Omit Peruanita", "price", "omit_peruanita", "primary"),
    ],
    "Other price specifications": [
        ("Origin rainfall control", "price", "all", "rain_control"),
        ("MIDAGRI quotations", "bulletin", "all", "primary"),
        ("Include Sundays", "calendar", "all", "primary"),
        ("28-day reference period", "price", "all", "full_pre"),
    ],
}


def run():
    with (ROOT / "event_estimates.csv").open() as file:
        estimates = {(r["outcome"], r["sample"], r["model"]): r
                     for r in csv.DictReader(file) if r["period"] == "event"}
    lines = ["# Treatment-period estimates and standard errors", "",
             "The event indicator covers February 13–18, 2025. The reference is the previous fortnight, except in the 28-day specification. Each date is matched to the same weekday 364 days earlier. For route exposure, the event coefficient is the change in the fitted highest-minus-lowest exposure contrast. Basket and total-arrival coefficients measure the common market change.", "",
             "Parentheses directly below each estimate give its standard error. Stata used Newey–West inference with five lags in observed-date order. For a log outcome the percentage effect is 100 × [exp(b) − 1], its delta-method standard error is 100 × exp(b) × SE(b), and its pointwise 95% interval transforms the endpoints of the coefficient interval. Quantity coefficients and their standard errors are in tonnes per day. The origin estimate is per variety–department pair across the observed origin exposure range.", ""]
    records = []
    for heading, specs in PANELS.items():
        cols = []
        for label, outcome, sample, model in specs:
            r = estimates[outcome, sample, model]
            b, se = float(r["b"]), float(r["se"])
            level = outcome in ("tonnage", "origin_t")
            effect, low, high = [float(r[k if level else "pct_"+k]) for k in ("b", "lo", "hi")]
            effect_se = se if level else 100 * exp(b) * se
            unit = "t/day" if level else "%"
            record = dict(specification=label, outcome=outcome, sample=sample, model=model,
                          coefficient=b, coefficient_se=se, coefficient_unit="t/day" if level else "log points",
                          effect=effect, effect_se=effect_se, effect_unit=unit,
                          lo95=low, hi95=high, matched_dates=r["n_days"], event_dates=r["n_window"])
            records.append(record)
            cols.append((label, f"{b:.4f}", f"({se:.4f})", f"{effect:+.2f} {unit}",
                         f"({effect_se:.2f})", f"[{low:+.2f}, {high:+.2f}]",
                         r["n_days"], r["n_window"]))
        lines.extend(["## " + heading, "", "| Specification | " + " | ".join(c[0] for c in cols) + " |",
                      "|---|" + "---:|" * len(cols)])
        for index, label in enumerate(["Coefficient", "(HAC SE)", "Effect", "(SE of effect)",
                                       "95% interval of effect", "Matched dates", "Disruption dates"], start=1):
            lines.append("| " + label + " | " + " | ".join(c[index] for c in cols) + " |")
        lines.append("")
    lines.extend(["Inference conditions on this single episode and the chosen exposure measure. Two simultaneously restricted PE-1S segments shared all 258 PE-30A-exposed district routes. The figures describe associations during the regional disruption. [Estimation code](las_lomas.do) · [Full specifications and periods](event_estimates.csv) · [Machine-readable table](treatment_effects.csv)", ""])
    (ROOT / "treatment_effects.md").write_text("\n".join(lines), encoding="utf-8")
    with (ROOT / "treatment_effects.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fieldnames=list(records[0]))
        writer.writeheader()
        writer.writerows(records)


if __name__ == "__main__":
    run()
