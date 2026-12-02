# Replication checks and corrections

| Check | Result in the rechecked study |
|---|---|
| Price-index definition | Pricing the same physical quantities on every date gives +15.60% (SE 3.51 percentage points). Averaging log price changes with fixed tonnage weights gives +17.31% (SE 3.98). The current do-file estimates both. |
| Sourcing period | The original December 1–January 14 weights give −8.58% (SE 2.20). December alone gives −11.59% (3.41), and January 1–14 alone gives −4.06% (2.25). The latter 95% interval includes zero. Excluding Única gives +11.45% (2.88). |
| Overlapping roads | Each of the two PE-1S restrictions appears on the historical route of all 258 Las Lomas-dependent district capitals. Actual permitted traffic volumes during the episode are unknown. |
| Missing shipments | In a test copy, deleting a 60-tonne Arequipa–Única entry reduced the February 13 total from 96 to 36 in the original pipeline. The revised pipeline checks the number of days per reported origin series and verifies every variety-day total against the separate EMMSA table. |
| Disconnected district pairs | Holding the cost replacement fixed at 3.476235 for the same 7,322 missing ordered district pairs gives a +1.175256% Lima potato index change in Julia. Replacing missing costs with the scenario-specific maximum of 3.516939 gives +1.177742%. The conventions yield different costs for 770 ordered province pairs, including 630 where the moving replacement creates the entire increase. |

The original 570-row Stata panel, 176 original estimate rows and 16 Julia crop-index changes were reproduced in a separate run. The revised Stata table includes 209 estimates across outcomes, specifications and periods. The daily reconciliation covers 795 variety-days, and all 485 positive totals agree with the operator. The source manifests identify 91 bulletin PDFs, 114 daily price queries and 49 monthly origin queries by checksum. [All estimates](event_estimates.csv) · [Publication table](treatment_effects.md) · [Stata transcript](analysis.log) · [Volume reconciliation](volume_reconciliation.csv) · [Road overlaps](road_overlap.csv) · [Freight checks](freight_check.csv)
