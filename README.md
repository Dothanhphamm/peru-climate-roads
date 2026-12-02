# Peru's short-run return to paving national roads

This independent spatial exchange model estimates how paving changes the purchasing power of Peruvian households over a period short enough to treat the crop harvest as fixed. Growers sell to different places as transport costs and farm-gate prices change. The historical and paved networks use the same quantities, demand parameters, outside incomes and border conditions. The calculation measures gross household benefits before construction or maintenance costs.

## Parameter sources and consequences

The road costs come from Sotelo’s Peruvian network calibration, also reported in Zhang’s Equation 9. The unpaved-distance weight **11.548** determines shortest paths. The freight intercept **−0.104** and distance exponent **0.473** convert those distances into shipping costs. This study follows Zhang’s three port gateways and his comparison of the paving gain across historical and future climates. It reconstructs the yield shocks and estimates its own within-crop sourcing exponent **1.65738** from household purchase prices. The implied substitution elasticity is **2.65738**. The historical nationwide gain of **0.3378%** and the six-section portfolio are outputs of this study’s fixed-harvest model.

In the wholesale-price study, inherited routing assumptions enter the **−8.58%** exposure contrast through estimated route dependence. The **+15.60%** fixed-basket change is calculated directly from observed prices and pre-event tonnes. Zhang’s **0.773** land-regression coefficient serves as a replication benchmark only. [Parameter-by-parameter methods and sensitivity](closures/MODEL.md#parameter-provenance) · [Sotelo (2020)](https://doi.org/10.1086/706859) · [Zhang, *Climate Change and the Local Value of Roads*](https://dl.tufts.edu/concern/pdfs/b8516346t)

## Results

Upgrading approximately 9,708 km of unpaved national roads raises population-weighted household real income by **0.338%** in the model. Real income rises in **149 of Peru’s 194 model provinces**. Lower household prices account for most of the national gain. The population-weighted change in log nominal income is +0.061 percentage points, and the change in the log household price index is −0.276 percentage points. [Provincial estimates](results/province_welfare.csv)

The estimated elasticity of substitution across suppliers of the same crop is **2.66**. Across 1,170 household-price observations held out in 37 provinces, log-price prediction error falls from 0.280 to 0.259 root mean squared log points, a **7.7% reduction** relative to a crop-and-year mean. Historical farm-gate prices fit by construction. Across both road networks the largest relative crop-market clearing error is below 2 × 10⁻¹¹. [Estimation and fit](results/summary.csv)

Recalibrating the model at substitution elasticities of 2 and 5 gives national gains of **0.326%** and **0.347%**, respectively. These values describe sensitivity to the sourcing assumption. [Sensitivity calculations](results/sensitivity.csv)

## Thirteen sections and the PE-1SC sensitivity

The main analysis includes every verified continuous, unbranched national-road section at least 100 km long. Each section uses at least 10% of the 1,000 km allowance. The 13 sections span 12 routes and total **2,032.533 km**. The sensitivity adds the **91.459 km PE-1SC** pilot as an optional fourteenth section, bringing the total to **2,123.992 km**. The separate 95.970 km PE-28B section fails the common cutoff in both designs. The 156.561 km section on PE-28B qualifies. [Candidate sections](results/section_portfolios/candidates.csv) · [Inventory matches](results/section_portfolios/features.csv) · [Screening decisions](results/section_portfolios/screen.csv)

Julia maximizes the census-population-weighted change in household real income relative to existing roads under the same climate. The 1,000 km cap covers **49.2%** of the main candidate mileage, compared with **81.5%** in the earlier seven-section experiment. There are **3,920** feasible main portfolios and **6,839** in the sensitivity, including the option to pave nothing. Each distinct portfolio is routed jointly and evaluated once per case. [All feasible combinations](results/section_portfolios/plans.csv) · [All 47,873 welfare evaluations](results/section_portfolios/scores.csv)

**The same sections win in both designs, historically and in all six climate and yield cases.** The winning portfolio uses **936.881 km**, leaving **63.119 km**. The source inventory identifies its sections as **PE-02B_36, PE-06A_103, PE-08B_22, PE-26_2155, PE-5NC_4972, PE-5N_4839**. The suffix identifies the smallest original road feature ID in each section.

| Climate | National gain, paired yields | National gain, supplemented yields |
|---|---:|---:|
| Historical, common baseline | 0.080798% | 0.080798% |
| RCP2.6, 2011–2040 | 0.080766% | 0.080584% |
| RCP6.0, 2011–2040 | 0.080842% | 0.080458% |
| RCP8.5, 2070–2099 | 0.079714% | 0.078796% |

Each estimate applies to both candidate sets. PE-1SC measures 91.459 km, so the winning portfolio's remaining 63.119 km cannot accommodate it. The best historical portfolio that includes PE-1SC replaces the 134.724 km PE-08B section (feature 22) and yields **0.079588%**, a reduction of **0.001211 percentage points**. [Winners, runners-up and best portfolios containing PE-1SC](results/section_portfolios/winners.csv)

Expanding the original seven-section menu raises the best historical gain from **0.019536% to 0.080798%** under the same cap. The separate national experiment, paving all **9,708 km**, gives **0.337784%** historically. All estimates measure gross household benefits before construction and maintenance costs. [Design comparison and full-network benchmarks by climate](results/section_portfolios/comparison.csv)

### Near-optimal portfolios

Five sections appear in every portfolio that retains at least **99% of the best national paving gain** in its own climate and yield case. They are PE-02B (feature 36), PE-06A (103), PE-26 (2155), PE-5NC (4972), and PE-5N (4839). Adding PE-08B (22) maximizes welfare. Substituting PE-38 (3253) still qualifies in all seven cases. Substituting PE-34E (2947) qualifies only under late RCP8.5, for both yield series. Adding the PE-1SC pilot leaves this set unchanged. The historical PE-38 swap costs **0.000742 percentage points** nationally and raises the number of provinces gaining over existing roads from **134 to 138**. [Working paper](paper/main.pdf) · [Read the tables on GitHub](paper/tables.md) · [Editable manuscript](paper/main.tex)

The Julia analysis checks each candidate menu at 99.5%, 99%, 98% and 95% retention. Run `julia near_optimal.jl` from this directory to classify the archived welfare scores. Run `julia near_optimal.jl peru-climate-roads/data section-cache` to also recompute province outcomes for each main-design 99% alternative under all seven cases. Build the paper with `tectonic paper/main.tex`. [Julia code](near_optimal.jl) · [All qualifying plans down to 95%](results/section_portfolios/near_optimal/portfolios.csv) · [Counts by case and threshold](results/section_portfolios/near_optimal/thresholds.csv) · [Road inclusion](results/section_portfolios/near_optimal/road_inclusion.csv) · [Cross-climate intersections and unions](results/section_portfolios/near_optimal/across_climates.csv) · [Province comparisons](results/section_portfolios/near_optimal/province_comparison.csv) · [Distribution summary](results/section_portfolios/near_optimal/distribution_summary.csv)

#### Provincial maps of the two road swaps

With historical yields, PE-38 gives a larger gain than the PE-08B winner in **68 provinces** and a smaller gain in **126**. For PE-34E the counts are **59 and 135**. Rodríguez de Mendoza gives up about **3.2 percentage points** under either swap in every case. El Collao benefits most from PE-38 and Caylloma benefits most from PE-34E. The two figures use the same color scale. Circles mark provinces that change sign relative to their historical swap comparison. [PE-38 map](paper/swap_PE-38.png) · [PE-34E map](paper/swap_PE-34E.png) · [Look up a province across all seven cases](results/section_portfolios/near_optimal/swap_provinces_pp.csv)

To regenerate both figures and the province lookup, run `Rscript --vanilla swap_maps.R peru-climate-roads` from the repository root with the extracted v1.0.0 release, R, the `sf` package and Cairo graphics. The lookup reports each substitute's gain minus the winning portfolio's gain in percentage points. Each panel matches all 194 boundaries by province code and reconciles gain, loss and tie counts with Julia. [R mapping code](swap_maps.R)

#### Spatial block bootstrap of the sourcing elasticity

Julia refit the sourcing elasticity in **999 resamples of 24 departments**, keeping each department’s crops and years together. The model estimate is **2.657** and the middle 95% of resampled estimates runs from **2.046 to 5.441**. PE-08B beats PE-38 in **999 of 999** draws in every case. It beats PE-34E in **998 of 999** under late RCP8.5 with paired yields and in **999 of 999** elsewhere. The full-menu ranking matches those head-to-head outcomes under both the 13- and 14-section designs. In the one reversal, PE-34E leads by **0.000009 percentage points** of national real income. These frequencies describe sensitivity to the historical sourcing-price sample with road costs and each climate scenario held fixed. [Paper, Appendix A](paper/main.pdf) · [Wins and welfare-gap percentiles](results/block_bootstrap/summary.csv) · [Draws, methods, checks and reproduction commands](results/block_bootstrap/README.md)

### Reproduce the expanded search

Use the existing v1.0.0 release, the project’s Python dependencies with Numba, and Julia. The routing step writes packed symmetric province matrices to a local cache. The Julia solver clears all crop markets jointly across climate cases and rechecks each winner and runner-up with the original Newton solver. Across the 840 overlapping seven-section scores, the largest difference is 3.3e-10 percentage points. The direct full-graph Dijkstra checks reproduce all 37,636 entries of each benchmarked matrix. [Solver verification](results/section_portfolios/solver_checks.csv) · [Routing verification](results/section_portfolios/routing_checks.csv)

```sh
python3 section_roads.py peru-climate-roads section-cache
julia -t 3 --startup-file=no section_search.jl peru-climate-roads/data section-cache
python3 section_roads.py peru-climate-roads section-cache --check-winners
```

Use the optional `--source "/path/to/Replication/input/final_arcs3.dta"` on the first command to rebuild the crosswalk from the raw inventory and its companion `pr_ccpp.dta`.

## Empirical tests for the paving results

**February 2025 road disruptions and Lima potato prices.** A fixed five-variety wholesale basket rose **15.60%** (95% interval **8.72% to 22.92%**) relative to the preceding fortnight after accounting for the weekday-matched change in 2024. The price contrast across route exposure was −8.58% and changed to +11.45% when Única was omitted. All 258 Las Lomas-exposed district routes also depended on two concurrently restricted PE-1S segments. The study measures associations during the regional disruption. [Regression table and standard errors](closures/treatment_effects.md) · [Econometric model and assumptions](closures/MODEL.md) · [Data, code and replication](closures/README.md)

**What the data already test.** In the 2008–2011 ENAHO price holdout, the model lowers root mean squared log-price error from 0.2801 to 0.2585 across 1,170 province–crop–year observations. Grouping those same observations first, the model lowers error in **20 of 37 provinces** and **11 of 14 crops** represented in the holdout. This checks geographic price prediction. The effects of completed paving projects still need an external test. [Observed and predicted unit values](results/unit_value_fit.csv)

| Research question | Proposed test | What to report |
|---|---|---|
| How sensitive are the winning sections to the fitted sourcing response? | The completed department-block bootstrap refits the sourcing response and reranks portfolios in each climate. | PE-08B loses one direct comparison to PE-34E in late paired RCP8.5 across 999 draws. Uncertainty in crop projections and road costs remains a separate question. [Bootstrap evidence](results/block_bootstrap/README.md) |
| Did real paving bring food markets closer together? | Find completed upgrades with documented dates when traffic could use the paved road. Identify exposed market pairs from routes on the pre-upgrade network. For the same crop, grade and month, compare the absolute gap in log prices before and after opening with gaps for comparable, not-yet-exposed pairs. Screen controls for network spillovers. | Plot trends before opening, run placebo dates, allow for shared road exposure in the uncertainty estimates, and compare the observed change with the model prediction for the same roads, markets and price measure. First establish which corridors have overlapping price histories and verifiable dates. [INFOBRAS works registry](https://www.gob.pe/institucion/contraloria/pages/10795-conocer-el-estado-de-las-obras-publicas-en-todo-el-peru-infobras) · [MIDAGRI market prices](https://www.gob.pe/institucion/midagri/informes-publicaciones/1211-boletin-de-precios-diarios-de-alimentos) · [Staggered difference-in-differences](https://doi.org/10.1016/j.jeconom.2020.12.001) |
| Does paving change who bears a bad harvest? | Extend the opening study with crop-specific growing-season weather shocks in supplying provinces. Define exposure from pre-opening sourcing patterns. Compare consumer basket prices and producer receipts separately in exposed and comparison places. | Estimate the change in sensitivity to historical shocks after paving. Compare the direction with the Julia predictions for those shocks. Report the crops and places observed on each side of the market. Long-run climate scenarios remain projections. |

## Paving portfolios under a 1,000 km limit

In the earlier seven-section experiment, **the same five corridor sections win under historical climate and all three future scenarios.** Together they use **978.268 km**, leaving **21.732 km**. Julia ranked every one of the **120 feasible combinations** of seven matched sections, including the existing network. The objective is the census-population-weighted change in household real income within each climate. The distance cap applies to indivisible sections. The result is an exact optimum for this candidate set. [Winners and runners-up](results/portfolio_winners.csv) · [All 840 portfolio and climate evaluations](results/portfolio_scores.csv)

| National route | District capitals nearest the two source endpoints | Paving km | Selected |
|---|---|---:|:---:|
| PE-08B | Chachapoyas and Celendín | 210.732 | Yes |
| PE-12B | Sihuas and Tayabamba | 159.410 | Yes |
| PE-26 | Alto Larán and Huancavelica | 212.054 | Yes |
| PE-34E | San Antonio de Chuca and Espinar | 197.415 | Yes |
| PE-5NC | Imaza and Manseriche | 198.657 | Yes |
| PE-1SC | Huaytará and San José de los Molinos | 91.459 | No |
| PE-28B | Santa Ana and Ayna | 156.561 | No |

| Climate | National real-income gain | Provinces gaining | Provinces losing | Population in gaining provinces |
|---|---:|---:|---:|---:|
| Historical | 0.019536% | 80 | 114 | 69.12% |
| RCP2.6, 2011–2040 | 0.019598% | 82 | 112 | 69.68% |
| RCP6.0, 2011–2040 | 0.019582% | 82 | 112 | 69.68% |
| RCP8.5, 2070–2099 | 0.019517% | 78 | 116 | 69.86% |

The three future rows use the paired low-input yield estimates. Under both early scenarios, Canchis and Mariscal Cáceres switch from a loss to a gain. Under late RCP8.5, two provinces switch to gains and four switch to losses. Condorcanqui has the largest historical gain (**+2.8294%**) and Candarave the largest loss (**−0.1224%**). The supplemented yield estimates select the same five sections, with gains in 81, 80 and 75 provinces across the three futures. Construction and maintenance costs are excluded. [All 194 provinces in all seven cases](results/portfolio_provinces.csv)

![Provincial real-income gains and losses for the best feasible portfolio under historical and future climates](figures/portfolio_welfare.png)

The runner-up changes under late RCP8.5. Historically, substituting PE-1SC for PE-34E reduces the national gain by **0.000256 percentage points**. In the late paired-yield case, substituting PE-1SC for PE-12B reduces it by **0.000353 points**. A planner who chooses the historical winner also attains the highest modeled national gain under each future tested. [Portfolio rankings and market-clearing residuals](results/portfolio_scores.csv)

### How the seven corridors were matched

Python screened all **1,554** eligible unpaved national-road inventory features. Within each route it grouped features that share an original endpoint, yielding **240 connected components**. The candidate rule kept every unbranched chain at least 150 km long with an unambiguous match to the baseline and paved graphs, plus the previously verified PE-1SC pilot. These seven sections cover **1,226.288 km**. Other routes and partial upgrades are outside the optimization. The suffix in each corridor identifier is its smallest original feature ID. [All 240 screening decisions](results/portfolio_screen.csv) · [Matched features and graph nodes](results/portfolio_features.csv)

Of the 98 selected inventory features, 80 connect distinct model nodes. The other 18 have both endpoints in the same rounded node. Their **5.345 km** count towards the cap, and the freight model assigns them no separate travel cost. Each portfolio changes the joint shortest paths and each province's cheapest border gateway. Julia clears all 20 crop markets using the original calibration. The historical full-paving benchmark remains **0.3378%**. Independent full-graph routing checks cover the winning matrix, both distinct runner-up matrices, existing roads and PE-1SC alone. [Winning 194 × 194 trade-cost matrix](results/portfolio_costs_107.csv.gz) · [Direct routing checks](results/portfolio_routing_checks.csv)

## One corridor under historical climate

Paving the **91.459 km of unpaved national route PE-1SC** in the 2011 inventory raises national household real income by **0.000947%**. Of the 194 provinces, **59 gain and 135 lose**. The gaining provinces contain **50.16% of the 2007 census population**. Huaytará gains the most (**+0.2284%**), Ica gains **0.0050%**, and Pachitea has the largest loss (**−0.0078%**). These are gross changes under the historical fixed harvest, before paving and maintenance costs. [All 194 provinces](results/corridor_provinces.csv) · [National results and solver checks](results/corridor_summary.csv)

![Provincial real-income gains and losses from paving PE-1SC, with Ica and Huaytará outlined](figures/corridor_welfare.png)

The pilot was selected for its verifiable inventory match before running the welfare model. Five source features form one continuous chain between the Ica and Huaytará areas. Each matches a distinct existing graph edge by both endpoints, surface and length. Paving those five edges lowers bilateral shipping costs for **1,051 unordered province pairs**. The largest drop is **5.33%** between Ica and Huaytará. Julia uses the new domestic costs and recalculates each province's cheapest access to the three border gateways. [Source features and graph nodes](results/corridor_features.csv) · [Corridor trade-cost matrix](results/corridor_costs.csv.gz)

As a benchmark, Python rerouted both the historical network and the full 9,708 km national paving intervention. All **37,636 entries** in each matrix matched the corresponding v1.0.0 release. Using the original calibration, Julia reproduced the full-network national gain of **0.337783553%**, or **0.3378%**, and matched every previously reported provincial effect within 0.00000001 percentage points. [Routing checks](results/corridor_routing_checks.csv)

## Paving under three climate scenarios

Each row compares paved and baseline roads under the same climate. National estimates weight provincial log real-income changes by 2007 census population. The difference column subtracts the unrounded historical paving estimate of 0.337784%.

| Climate and period | Paving gain | Difference from historical (percentage points) | Provinces gaining | Provinces losing |
|---|---:|---:|---:|---:|
| Historical (1981–2010 yield normal) | 0.3378% | — | 149 | 45 |
| RCP2.6 early (2011–2040) | 0.3390% | +0.0012 | 149 | 45 |
| RCP6.0 early (2011–2040) | 0.3390% | +0.0012 | 149 | 45 |
| RCP8.5 late (2070–2099) | 0.3391% | +0.0013 | 151 | 43 |

Under the paired low-input specification, every province keeps its historical gain or loss in both early scenarios. Under late RCP8.5, Aymaraes (Apurímac) and Tarma (Junín) switch from small losses to gains. Condorcanqui (Amazonas) gains the most in each scenario at about 6.16%. Chanchamayo (Junín) loses the most at about 0.82%–0.84%. Provincial estimates describe the effect of paving within each climate. The province table also reports the effect of climate alone under each road network. [National estimates](results/climate_summary.csv) · [All 194 provinces](results/climate_province_welfare.csv)

### How the climate scenarios enter the model

For each province and crop, the simulation multiplies observed harvest by the scenario's rain-fed yield factor. Each resulting harvest is fixed across the two road networks. The Julia solver clears all crop markets and updates household income using the historical calibration, including the same sourcing elasticity, household budget shares, non-agricultural income, and border assumptions.

The **paired low-input** estimates use the release's fitted low-input ratios on the 1,285 producing pairs with both high- and low-input ratios available. They cover 71.5% of baseline harvested area. The other 752 producing pairs receive a factor of 1. The release estimates future low-input yields from the historical relationship between high- and low-input yields. Nationwide data on future low-input yields are unavailable. In the release's historical holdout, its estimated yield changes had a mean absolute error of 8.99 percentage points compared with 7.74 for a no-change forecast.

The **supplemented low-input** sensitivity uses local estimates, transfers across provinces and survey-based weather proxies. It assigns barley a factor of 1. The national paving gains are 0.3385%, 0.3381% and 0.3357% in scenario order. Late RCP8.5 gives gains in 153 provinces and losses in 41. Concepción (Junín) and Dos de Mayo (Huánuco) also switch to small positive gains in that run. The late-scenario change in the national return to paving is small and its sign depends on the yield assumptions. [Input definitions and provenance](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0) · [Both sets of estimates](results/climate_summary.csv)

## Distribution of gains and losses

The share of the model population living in provinces that gain from paving is **86.60%** under historical climate and both early scenarios. It rises to **87.13%** under late RCP8.5 in the paired low-input run and **87.53%** in the supplemented run. The population-weighted median provincial gain stays near **0.14%**. Population weights come from the 2007 census, and each result describes the representative household in a province. [Distribution summary](results/distribution_summary.csv)

![Province maps of the gains and losses from paving under historical climate and three future scenarios. Orange indicates a loss and blue indicates a gain.](figures/paving_gains_and_losses.png)

In the paired low-input late RCP8.5 run, the local return to paving rises most in **Chumbivilcas, Cusco** (+0.798 percentage points) and falls most in **Carabaya, Puno** (−0.258 points). The maps below use a shared percentage-point scale. White circles mark provinces where paving switches from a loss to a gain. All switches occur in late RCP8.5. [Province-level estimates](results/climate_province_welfare.csv) · [Sign changes](results/distribution_sign_changes.csv)

![Maps of changes in the paving return relative to historical climate, for both approaches to filling yield gaps. White circles mark sign changes.](figures/paving_change_from_historical.png)

## Reproduce the run

Download the 2008–2011 historical inputs and road networks from the [v1.0.0 data release](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0). Select the asset named `peru-climate-roads-v1.0.0.zip`. Place it in the repository root. The release includes data, source documentation and the Python data-build scripts. The model uses the release’s freight-cost estimates and fits its own sourcing elasticity from household purchase prices.

From the repository root, run the following commands with Julia 1.10.10, `unzip` and `gzip` available. Julia uses only standard libraries.

```sh
unzip -q peru-climate-roads-v1.0.0.zip
julia --startup-file=no run.jl
```

The entry point loads `peru-climate-roads/data/` and writes the estimates to `results/`. For a data release extracted elsewhere, use `julia --startup-file=no run.jl "/path/to/peru-climate-roads/data"`. The archive’s SHA-256 digest is `115b19fdb15a257f13dece06da63cce7af4811edf7206f9a625575687b4c1de9`.

The inputs cover 194 provinces and 20 crops. There are 2,037 observed producing province–crop pairs. The paving matrix represents the upgrade of approximately 9,708 km of unpaved national roads.

Reproduce the distribution tables and maps from the committed Julia results and the release's province boundaries. Run this from the repository root with a Cairo-enabled R installation and the `sf` package. The published maps were generated with R 4.5.3 and `sf` 1.1-3.

```sh
Rscript --vanilla distribution.R peru-climate-roads
```

Use the path to the extracted release directory if it is elsewhere. The R script joins all 194 boundaries by province code and verifies the national aggregates against Julia. It writes CSV tables to `results/` and PNG maps to `figures/`. The maps use a Lambert azimuthal equal-area projection centered on Peru. [R analysis](distribution.R)

### Reproduce the PE-1SC corridor

From the repository root, point the commands below at the extracted v1.0.0 data archive. Python uses the archive's pinned NumPy, pandas and SciPy dependencies and imports its district routing and freight aggregation functions. Julia uses the fitted sourcing exponent in `results/summary.csv`. R needs `sf` and Cairo graphics.

```sh
python3 corridor_roads.py peru-climate-roads
julia --startup-file=no corridor.jl peru-climate-roads/data
Rscript --vanilla corridor_map.R peru-climate-roads
```

The default Python run checks the committed five-feature crosswalk against the release inventory and both road graphs. To regenerate that crosswalk from the original endpoint records, add `--source "/path/to/Replication/input/final_arcs3.dta"` to the first command. Keep `pr_ccpp.dta` alongside it. The script verifies both source hashes, recreates Sotelo's rounded road-node keys, and matches the route, surface and length. The nearest archived district capital identifies the area at each end. [Sotelo source archive](https://www.journals.uchicago.edu/doi/suppl/10.1086/706859/suppl_file/2016519data.zip)

### Reproduce the portfolio search

From the repository root, use the same extracted v1.0.0 release and Python, Julia and R environments as above. The second argument to the routing script is a local directory for the 120 regenerated matrices. The portfolio scores use integer metres for the cap and compare each intervention to existing roads under the same harvest.

```sh
python3 portfolio_roads.py peru-climate-roads portfolio-cache
julia --startup-file=no portfolio.jl peru-climate-roads/data portfolio-cache
python3 portfolio_roads.py peru-climate-roads portfolio-cache --check-winners
Rscript --vanilla portfolio_map.R peru-climate-roads
```

To repeat the raw inventory screen, add `--source "/path/to/Replication/input/final_arcs3.dta"` to the first command and keep the companion `pr_ccpp.dta` in the same directory. For enumeration, Python starts with district and candidate-endpoint shortest paths, then updates affected distances after each individual edge upgrade. A path made shorter by an upgraded edge must pass through that edge. The verification command independently recomputes district paths with Dijkstra on the complete road graph. R checks all 194 province codes, the gain and loss counts, and the national welfare aggregates before drawing the maps.

## Historical accounts

- Domestic grower receipts equal observed farm-gate price times harvested output. Farm-gate prices are measured in soles per kilogram and quantities in millions of kilograms. Gross crop receipts go to the household in the producing province. Other nominal household income equals non-agricultural employment times the packaged value added per worker. This is an endowment-income model. Production inputs, labor reallocation and non-agricultural price changes would require additional equations.
- National apparent domestic spending on a crop equals domestic grower receipts plus customs import value less farm-gate-equivalent export value. For exports, customs tonnage is valued at the national production-weighted domestic farm price. Customs and farm products can have different processing stages and margins. Imports enter as an outside supplier priced at the observed import unit value. Foreign expenditure on domestic exports stays fixed in soles. Shipments to or from the border use the lowest domestic cost to the Lima, Paita and Islay gateways. Two maize categories have no customs record and are modeled as domestic-only.
- Household purchases appear for 16 crops. Their national domestic spending is allocated across provinces in proportion to observed household crop-expenditure shares times baseline household income, using the release's departmental share estimates. Within the modeled household basket, national crop expenditure proportions are common across provinces. This treats domestic absorption of these crops as household final use, including processed uses in farm-gate-equivalent terms. For alfalfa, cotton, starchy maize and hard yellow maize, domestic buyers' budgets are fixed in soles and allocated in proportion to provincial non-agricultural income. Producers of all 20 crops receive their model revenues. The outside good has price one.
- Historical spending flows are inferred. Bilateral flows and provincial processing purchases are unobserved. For each crop, matrix balancing fits destination spending and supplier revenues. Within a destination, the baseline expenditure share of origin j is proportional to an origin-specific fitted weight times the bilateral delivered-cost multiplier raised to minus the sourcing exponent. The foreign buyer cannot purchase from the foreign supplier. This construction reproduces observed producer receipts and prices at the baseline by design.

## Estimation and held-out prediction

The sourcing exponent is the model's estimated behavioral parameter. For each province, crop and year, predicted spending per kilogram equals the reciprocal of the expenditure-share-weighted mean of inverse delivered origin prices. Estimation minimizes squared log errors against ENAHO purchase unit values. Crop-by-year intercepts absorb common retail markups and unit differences. Each included province–crop–year has at least ten purchase records and receives equal weight. Every fifth province in the ordered census roster is held out before fitting the exponent or intercepts. Output, roads and accounting margins are known for all provinces, so the holdout evaluates household price prediction conditional on those inputs.

The fit uses spatial price variation. Local quality mix, retail margins, errors in the road matrix and the assumed destination margins can also affect that variation. The exponent is a model-based estimate. The crop-year-only comparison uses a mean log price estimated on the same training provinces. The sensitivity file recalibrates bilateral flows at each alternative exponent and solves both networks again.

## Equilibrium and welfare

For a crop with estimated sourcing exponent κ, historical expenditure share πᵢⱼ, proportional farm price p̂ⱼ and proportional iceberg cost d̂ᵢⱼ, new sourcing shares are proportional to πᵢⱼ (p̂ⱼ d̂ᵢⱼ)^(−κ). The within-crop substitution elasticity is 1 + κ. The consumer crop price index changes by the factor [Σⱼ πᵢⱼ (p̂ⱼ d̂ᵢⱼ)^(−κ)]^(−1/κ). The code uses the geometric-mean limit when κ equals zero.

Inside the Julia solver, a Newton step clears each crop market at a given vector of incomes. Nominal sales by every domestic origin must equal the new farm price times its fixed endowment. An outer iteration reconciles each province's spending power with its outside income and new crop receipts. Household budget shares across crop composites and the outside good are fixed, while households can substitute across suppliers of each crop. The foreign supplier faces a fixed border price with elastic supply. Exogenous industrial and foreign buyers keep their nominal crop budgets.

Provincial welfare is the change in nominal income divided by the change in the household cost-of-living index. National welfare is the exponential of the census-population-weighted average provincial log change, expressed as a percentage. The calculation gives the same weight to each resident within a province and uses a representative household there. It does not identify within-province gains by income group.

## Read the outputs

| File | Contents |
|---|---|
| [summary.csv](results/summary.csv) | Estimated elasticity, held-out fit, market-clearing diagnostics, national welfare and number of provinces gaining |
| [province_welfare.csv](results/province_welfare.csv) | Population weights, nominal income, household prices and real income changes |
| [climate_summary.csv](results/climate_summary.csv) | National paving gains and differences from the historical gain, gain and loss counts, yield coverage and solver diagnostics |
| [climate_province_welfare.csv](results/climate_province_welfare.csv) | Paving and climate effects, historical comparison and gain or loss status for each province under both yield assumptions |
| [distribution_summary.csv](results/distribution_summary.csv) | Population shares gaining or losing, weighted percentiles, and counts of provinces with higher or lower paving returns |
| [distribution_sign_changes.csv](results/distribution_sign_changes.csv) | Provinces that change sign, with their historical and future paving returns |
| [farmgate_fit.csv](results/farmgate_fit.csv) | Observed, baseline and paved-road prices for every producing province–crop pair |
| [crop_accounts.csv](results/crop_accounts.csv) | Receipts, imports, export valuation, absorption and household-basket coverage by crop |
| [unit_value_fit.csv](results/unit_value_fit.csv) | Observed and predicted log purchase unit values and training/holdout designation |
| [fit_profile.csv](results/fit_profile.csv) and [sensitivity.csv](results/sensitivity.csv) | Estimation objective across the search grid and welfare sensitivity to the sourcing response |
