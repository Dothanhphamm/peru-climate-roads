# Near-optimal paving portfolios

The main menu has 13 sections and a 1,000 km cap. The sensitivity adds PE-1SC. Welfare is the national, population-weighted gain in household real income over existing roads in the same climate. [Working paper](main.pdf) · [Full results](../results/section_portfolios/near_optimal)

## Table 1. National returns to changing the sixth section

| Climate | Yield series | Best gain (%) | PE-38 retained (%) | PE-34E retained (%) | Plans at 99% |
| --- | ---: | ---: | ---: | ---: | ---: |
| Historical | Common | 0.080798 | 99.082 | 98.831 | 2 |
| Early RCP2.6 | Paired | 0.080766 | 99.058 | 98.883 | 2 |
| Early RCP6.0 | Paired | 0.080842 | 99.058 | 98.873 | 2 |
| Late RCP8.5 | Paired | 0.079714 | 99.044 | 99.080 | 3 |
| Early RCP2.6 | Supplemented | 0.080584 | 99.056 | 98.862 | 2 |
| Early RCP6.0 | Supplemented | 0.080458 | 99.056 | 98.851 | 2 |
| Late RCP8.5 | Supplemented | 0.078796 | 99.258 | 99.014 | 3 |

PE-08B retains 100% in every case. Early covers 2011–2040 and late covers 2070–2099. The 14-section sensitivity gives the same entries. Counts use unrounded welfare.

## Table 2. Portfolios meeting the welfare floor

| Minimum retained | 13 sections, every case | 13 sections, any case | 14 sections, every case | 14 sections, any case |
| --- | ---: | ---: | ---: | ---: |
| 99.5% | 1 | 1 | 1 | 1 |
| 99% | 2 | 3 | 2 | 3 |
| 98% | 10 | 11 | 11 | 12 |
| 95% | 41 | 41 | 60 | 61 |

Every case counts the intersection across seven cases. Any case counts the union.

## Table 3. Provincial consequences of replacing PE-08B

| Climate | Yield series | Sixth section | National loss (pp) | Provinces gaining vs. existing | Provinces better than winner | Population better off (%) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Historical | Common | PE-38 | 0.000742 | 138 | 68 | 25.91 |
| Historical | Common | PE-34E | 0.000944 | 125 | 59 | 54.19 |
| Late RCP8.5 | Paired | PE-38 | 0.000762 | 136 | 69 | 26.10 |
| Late RCP8.5 | Paired | PE-34E | 0.000733 | 124 | 59 | 54.19 |
| Late RCP8.5 | Supplemented | PE-38 | 0.000585 | 136 | 68 | 25.91 |
| Late RCP8.5 | Supplemented | PE-34E | 0.000777 | 124 | 59 | 54.19 |

National loss is the decline from the winning portfolio in percentage points. Population is the share residing in provinces with a larger gain under the substitute. The historical PE-34E row shows the comparison even though that portfolio falls below the 99% floor.

## Table A1. Spatial block bootstrap of the PE-08B ranking

Each cell counts wins in 999 department-block resamples. Each draw uses the same fitted sourcing elasticity across climate cases. The first two columns of counts compare the three otherwise identical six-section portfolios.

| Climate | Yield series | Beats PE-38 | Beats PE-34E | First of 3,920 | First of 6,839 |
|---|---|---:|---:|---:|---:|
| Historical | Common | 999 | 999 | 999 | 999 |
| Early RCP2.6 | Paired | 999 | 999 | 999 | 999 |
| Early RCP6.0 | Paired | 999 | 999 | 999 | 999 |
| Late RCP8.5 | Paired | 999 | 998 | 998 | 998 |
| Early RCP2.6 | Supplemented | 999 | 999 | 999 | 999 |
| Early RCP6.0 | Supplemented | 999 | 999 | 999 | 999 |
| Late RCP8.5 | Supplemented | 999 | 999 | 999 | 999 |

The head-to-head comparisons use direct equilibrium solutions. For the full menus, Julia screens portfolios by interpolated welfare gaps and directly solves the close contenders at each fitted exponent. [Numerical checks](../results/block_bootstrap/grid_checks.csv) · [Welfare-gap percentiles](../results/block_bootstrap/summary.csv) · [Replication](../results/block_bootstrap/README.md)
