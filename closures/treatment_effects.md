# Treatment-period estimates and standard errors

The event indicator covers February 13–18, 2025. The reference is the previous fortnight, except in the 28-day specification. Each date is matched to the same weekday 364 days earlier. For route exposure, the event coefficient is the change in the fitted highest-minus-lowest exposure contrast. Basket and total-arrival coefficients measure the common market change.

Parentheses directly below each estimate give its standard error. Stata used Newey–West inference with five lags in observed-date order. For a log outcome the percentage effect is 100 × [exp(b) − 1], its delta-method standard error is 100 × exp(b) × SE(b), and its pointwise 95% interval transforms the endpoints of the coefficient interval. Quantity coefficients and their standard errors are in tonnes per day. The origin estimate is per variety–department pair across the observed origin exposure range.

## Market prices and arrivals

| Specification | Fixed-quantity basket | Geometric price index | Route exposure | Total arrivals | Within-variety origin arrivals |
|---|---:|---:|---:|---:|---:|
| Coefficient | 0.1450 | 0.1596 | -0.0898 | 24.3571 | 28.7439 |
| (HAC SE) | (0.0304) | (0.0339) | (0.0241) | (103.1714) | (13.0926) |
| Effect | +15.60 % | +17.31 % | -8.58 % | +24.36 t/day | +28.74 t/day |
| (SE of effect) | (3.51) | (3.98) | (2.20) | (103.17) | (13.09) |
| 95% interval of effect | [+8.72, +22.92] | [+9.54, +25.62] | [-12.92, -4.03] | [-182.77, +231.48] | [+2.46, +55.03] |
| Matched dates | 48 | 48 | 48 | 57 | 57 |
| Disruption dates | 5 | 5 | 5 | 6 | 6 |

## Price response by sourcing window and variety inclusion

| Specification | December sourcing | January 1–14 sourcing | Omit Única | Omit Peruanita |
|---|---:|---:|---:|---:|
| Coefficient | -0.1232 | -0.0414 | 0.1084 | -0.1977 |
| (HAC SE) | (0.0386) | (0.0234) | (0.0258) | (0.0412) |
| Effect | -11.59 % | -4.06 % | +11.45 % | -17.94 % |
| (SE of effect) | (3.41) | (2.25) | (2.88) | (3.38) |
| 95% interval of effect | [-18.21, -4.43] | [-8.49, +0.59] | [+5.78, +17.41] | [-24.49, -10.82] |
| Matched dates | 48 | 48 | 48 | 48 |
| Disruption dates | 5 | 5 | 5 | 5 |

## Other price specifications

| Specification | Origin rainfall control | MIDAGRI quotations | Include Sundays | 28-day reference period |
|---|---:|---:|---:|---:|
| Coefficient | -0.0907 | -0.1590 | -0.0889 | -0.1114 |
| (HAC SE) | (0.0380) | (0.0371) | (0.0282) | (0.0203) |
| Effect | -8.67 % | -14.70 % | -8.51 % | -10.54 % |
| (SE of effect) | (3.47) | (3.17) | (2.58) | (1.82) |
| 95% interval of effect | [-15.41, -1.39] | [-20.90, -8.02] | [-13.54, -3.18] | [-14.13, -6.80] |
| Matched dates | 48 | 41 | 56 | 48 |
| Disruption dates | 5 | 4 | 6 | 5 |

Inference conditions on this single episode and the chosen exposure measure. Two simultaneously restricted PE-1S segments shared all 258 PE-30A-exposed district routes. The figures describe associations during the regional disruption. [Estimation code](las_lomas.do) · [Full specifications and periods](event_estimates.csv) · [Machine-readable table](treatment_effects.csv)
