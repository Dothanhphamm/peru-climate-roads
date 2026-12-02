# Sampling uncertainty in Peru's road rankings

The experiment resamples the 24 departments represented in the historical training prices. One draw samples 24 department IDs with replacement. Every eligible price for a selected department receives its number of selections as its weight, including all crops and years. Draw zero has all weights equal to one and reproduces the fitted model. Draws 1–999 use Julia's Mersenne Twister with seed 20261201. The price sample contains 5,354 province–crop–year records from 154 training provinces. The original holdout stays excluded throughout.

Each draw refits the crop–year intercepts and minimizes the same training loss, with the original search bracket and 0.002 exponent search tolerance. Each trial exponent rebalances sourcing shares to the same historical economic margins. The substitution elasticity is one plus the fitted sourcing exponent. Its median over the draws is 2.661 and its 2.5th and 97.5th percentiles are 2.046 and 5.441. Historical and future outcomes share the same draw.

PE-08B beats PE-38 in every draw and case. It beats PE-34E in 998 of 999 late paired RCP8.5 draws and all 999 draws in every other case. The same pattern holds for unique first place in both full menus. The smallest fitted elasticity yields the sole reversal.

## Reading the results

| File | Contents |
|---|---|
| [Summary](summary.csv) | Counts of pairwise wins, ties and unique first-place finishes. The gap columns give bootstrap percentiles in percentage points of national real income. Divide counts by 999 for the empirical frequency. |
| [Department blocks](blocks.csv) | Ordered department codes, unique training provinces and eligible price counts. |
| [Fitted draws](draws.csv) | Exponent, implied substitution elasticity, effective training row count, number of distinct departments and their multiplicities in block-file order. |
| [Direct comparisons](direct_comparisons.csv) | National gains and two head-to-head differences at each distinct fitted exponent in each case. Join to the draws by exponent to recover the resampling frequencies. |
| [Draw rankings](draw_rankings.csv) | First and second portfolios, winner margin, welfare forgone by choosing the PE-08B reference, direct pairwise gaps, numerical screening window and error checks. Includes draw zero. |
| [Exact grid](equilibrium_grid.csv.gz) | All seven national gains for all 6,839 feasible portfolios at nine directly solved exponent values, including the archived point fit. Values are percent gains over the within-case existing-road equilibrium. |
| [Grid checks](grid_checks.csv) | Leave-one-interior-node-out checks and two additional exhaustive off-grid searches near the 10th and 90th bootstrap percentiles. Errors refer to differences relative to PE-08B. |
| [Newton checks](newton_checks.csv) | Agreement with the original equilibrium solver for the three named portfolios at the lowest, point and highest exponent across all seven cases. |

PE-08B, PE-38 and PE-34E refer to portfolios 6215, 7235 and 6467 with the same five other sections. The pilot design also admits PE-1SC. The existing [plan roster](../section_portfolios/plans.csv) gives lengths and section names for every mask. A positive pairwise gap favors PE-08B. A decline or increase must exceed 0.00000001 percentage points in absolute value to count as a strict comparison. The estimates condition on the two yield constructions, route costs, candidate menu, historical economic margins and allowance of 1,000 km. The department bootstrap preserves within-block dependence and treats blocks as independent.

## Computation

For the named portfolios, Julia solves the same-climate existing-road and upgraded-road equilibria at each fitted exponent. For the full-menu search, Julia interpolates gaps relative to PE-08B using four adjacent grid points. Julia keeps both provisional leaders and all plans within a screening window below the runner-up in either menu. The window is four times the largest omitted-node error for the climate case, with a floor of 0.00001 percentage points. The shortlist always includes the three focal portfolios. Every shortlisted portfolio is scored directly at the fitted exponent, and both final leaders must have direct solutions. Interpolation screens the remaining portfolios. This gives a numerically checked full-menu ranking between grid nodes. The pairwise frequencies use direct solutions throughout.

Use Julia 1.10 with the v1.0.0 release and the packed cost matrices described in the [project README](../../README.md#reproduce-the-expanded-search). Run the following commands from the repository root. The scratch directory may be reused to resume sweeps with identical inputs, fits and code. Use a new one when these change.

```sh
julia --startup-file=no bootstrap_fit.jl peru-climate-roads/data
julia -t 4 --startup-file=no bootstrap_rank.jl peru-climate-roads/data section-cache bootstrap-cache
julia -t 4 --startup-file=no bootstrap_pairwise.jl peru-climate-roads/data section-cache
julia -t 4 --startup-file=no bootstrap_report.jl peru-climate-roads/data section-cache bootstrap-cache
tectonic paper/main.tex
```

The report also regenerates the [LaTeX table](../../paper/bootstrap_table.tex). Numerical checks cover omitted grid points, two off-grid full-menu searches, independent solutions using the Newton solver, and literal replication of price records for three sets of draw weights.
