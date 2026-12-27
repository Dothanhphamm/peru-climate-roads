# Which roads should Peru pave under a 1,000 km limit?

If Peru can pave at most 1,000 km of national roads, which sections deliver the largest gain in household purchasing power? If one section becomes unavailable, how much of the gain can Peru preserve, and which provinces would benefit from the substitution?

**Five sections appear in every plan that delivers at least 99% of the best national gain.** Adding PE-08B as the sixth section maximizes the gain under historical yields and all six future cases. Replacing it with PE-38 preserves at least 99% in every case, but changes who benefits.

[Read the working paper](paper/main.pdf) · [View the tables](paper/tables.md) · [Explore provincial results](results/section_portfolios/near_optimal/swap_provinces_pp.csv) · [How this study extends Sotelo and Zhang](#how-this-study-extends-sotelo-and-zhang) · [Reproduce the analysis](#reproduce-the-run)

## What changes when Peru substitutes a road?

The best plan covers **936.881 km**. It combines PE-02B, PE-06A, PE-26, PE-5NC and PE-5N with PE-08B. The table compares three choices for the sixth section. Each gain compares the plan with existing roads under historical yields.

| Sixth section | National real-income gain | Share of best gain retained | Provinces gaining vs. existing roads |
|---|---:|---:|---:|
| PE-08B | 0.080798% | 100% | 134 |
| PE-38 | 0.080057% | 99.082% | 138 |
| PE-34E | 0.079854% | 98.831% | 125 |

With PE-38, the national gain falls by **0.000742 percentage points**. Relative to the PE-08B plan, 68 provinces do better and 126 do worse. El Collao gains an additional 0.45 percentage points and moves from a small loss to a gain. The gain in Rodríguez de Mendoza falls by 3.23 percentage points. These comparisons use unrounded estimates.

PE-34E clears the 99% threshold only under late-century RCP8.5, with either yield series. The 99% threshold is a policy choice. The results also cover 95%, 98% and 99.5%.

[PE-38 map](paper/swap_PE-38.png) · [PE-34E map](paper/swap_PE-34E.png) · [National and provincial comparisons](results/section_portfolios/near_optimal/distribution_summary.csv) · [Plans by climate and threshold](results/section_portfolios/near_optimal/portfolios.csv) · [Roads selected at each threshold](results/section_portfolios/near_optimal/road_inclusion.csv)

## How the comparison works

- **Roads.** The main search covers 13 verified, continuous, unbranched sections of at least 100 km each. The model evaluates all 3,920 combinations within the cap, including no paving. It recalculates routes for each combination so that a road's value can depend on which other roads are paved.
- **Households.** The model covers 194 provinces and 20 crops, with 2,037 producing province–crop pairs. Within each climate, harvests stay fixed while growers' selling prices and households' sources of food adjust. Real income is nominal income divided by the household cost of living. National gains use 2007 census population weights on provincial log changes, converted to percentages.
- **Climate.** The seven cases combine a historical baseline with three future scenarios under two ways of estimating missing yield changes. Each plan is compared with the best plan in the same case.
- **Scope.** The 1,000 km limit applies to whole sections. The estimates measure short-run gross household benefits before construction and maintenance costs. Each province has a representative household.

[Candidate sections and lengths](results/section_portfolios/candidates.csv) · [Screening decisions](results/section_portfolios/screen.csv) · [All plans](results/section_portfolios/plans.csv) · [All 47,873 evaluations across both candidate sets](results/section_portfolios/scores.csv)

## How this study extends Sotelo and Zhang

**Sotelo (2020) provides the road network and freight costs.** I use his estimates to calculate the cheapest route between districts and the cost of shipping along it. I extend that calculation to individual road sections and combinations of sections. For each paving plan, I recompute routes across the network so that two improvements along the same journey can affect each other's value. [Sotelo, *Domestic Trade Frictions and Agriculture*](https://doi.org/10.1086/706859) · [Road routing code](section_roads.py)

**Zhang (2026) provides the climate comparison and the three port gateways.** I follow his approach of comparing paved and existing roads under the same climate, then subtracting the historical paving gain. I reconstruct province–crop yield changes from GAEZ v4 and test two ways of handling missing yield estimates. I extend the comparison to a planning decision. If a road becomes unavailable, which substitute preserves most of the national gain across climates, and how does that choice affect each province? [Zhang, *Climate Change and the Local Value of Roads*](https://dl.tufts.edu/concern/pdfs/b8516346t) · [Climate calculations](climate.jl)

**The short-run model and price estimates are specific to this project.** Zhang's production model allows farmers to reallocate land across crops. Here, each climate determines the harvest before the road comparison begins. Paving changes where households buy each crop and the prices growers receive. I estimate how readily households switch suppliers of the same crop using ENAHO purchase prices. The estimated elasticity is **2.66**. I test price predictions in 37 held-out provinces and use department-level resampling to check whether the road ranking survives uncertainty in that estimate.

[Parameter sources and assumptions](closures/MODEL.md#parameter-provenance) · [Model code](model.jl) · [Portfolio search](section_search.jl) · [Working paper source](paper/main.tex)

## How robust is the road choice?

**Candidate set.** Adding the 91.459 km PE-1SC section expands the search to 6,839 feasible plans. The winners and the plans meeting the 99% threshold stay the same. The best historical plan that includes PE-1SC replaces PE-08B and yields 0.079588%. [Winners and alternatives](results/section_portfolios/winners.csv)

**Sampling uncertainty.** The analysis refits the sourcing elasticity in 999 resamples of 24 departments. PE-08B beats PE-38 in every draw in all seven cases. PE-34E beats PE-08B once, under late RCP8.5 with paired yields, by 0.000009 percentage points. The middle 95% of elasticity estimates ranges from 2.046 to 5.441. These draws vary the historical price sample while holding road costs and climate assumptions fixed. [Bootstrap methods and commands](results/block_bootstrap/README.md) · [Results](results/block_bootstrap/summary.csv)

## What if Peru paves all unpaved national roads?

This separate experiment upgrades approximately **9,708 km**. Under historical yields, the national gain is 0.3378%. Lower household prices account for most of the gain. The population-weighted change in log nominal income is +0.061 points and the change in the log price index is −0.276 points.

| Climate and period | Paving gain | Difference from historical (percentage points) | Provinces gaining | Provinces losing |
|---|---:|---:|---:|---:|
| Historical (1981–2010 yield normal) | 0.3378% | — | 149 | 45 |
| RCP2.6 early (2011–2040) | 0.3390% | +0.0012 | 149 | 45 |
| RCP6.0 early (2011–2040) | 0.3390% | +0.0012 | 149 | 45 |
| RCP8.5 late (2070–2099) | 0.3391% | +0.0013 | 151 | 43 |

The future rows use paired low-input yields. Under late RCP8.5, Aymaraes and Tarma move from small losses to gains. The paving gain rises most in **Chumbivilcas** (+0.798 percentage points) and falls most in **Carabaya** (−0.258 points). With supplemented yields, the national gain falls to 0.3357% under late RCP8.5. The two yield assumptions therefore give opposite signs for the change from the historical gain.

[National results](results/climate_summary.csv) · [All 194 provinces](results/climate_province_welfare.csv) · [Distribution and population shares](results/distribution_summary.csv) · [Provinces that switch between gains and losses](results/distribution_sign_changes.csv)

<details>
<summary>View the full-network maps and yield assumptions</summary>

The share of the model population living in provinces that gain from paving is **86.60%** under historical climate and both early scenarios. It rises to **87.13%** under late RCP8.5 in the paired low-input run and **87.53%** in the supplemented run. The population-weighted median provincial gain stays near **0.14%**. Population weights come from the 2007 census, and each result describes the representative household in a province. [Distribution summary](results/distribution_summary.csv)

![Province maps of the gains and losses from paving under historical climate and three future scenarios. Orange indicates a loss and blue indicates a gain.](figures/paving_gains_and_losses.png)

In the paired low-input late RCP8.5 run, the local return to paving rises most in **Chumbivilcas, Cusco** (+0.798 percentage points) and falls most in **Carabaya, Puno** (−0.258 points). The maps below use a shared percentage-point scale. White circles mark provinces where paving switches from a loss to a gain. All switches occur in late RCP8.5. [Province-level estimates](results/climate_province_welfare.csv) · [Sign changes](results/distribution_sign_changes.csv)

![Maps of changes in the paving return relative to historical climate, for both approaches to filling yield gaps. White circles mark sign changes.](figures/paving_change_from_historical.png)

For each province and crop, the simulation multiplies observed harvest by the scenario's rain-fed yield factor. Each resulting harvest is fixed across the two road networks. The Julia solver clears all crop markets and updates household income using the historical calibration, including the same sourcing elasticity, household budget shares, non-agricultural income, and border assumptions.

The **paired low-input** estimates use the release's fitted low-input ratios on the 1,285 producing pairs with both high- and low-input ratios available. They cover 71.5% of baseline harvested area. The other 752 producing pairs receive a factor of 1. The release estimates future low-input yields from the historical relationship between high- and low-input yields. Nationwide data on future low-input yields are unavailable. In the release's historical holdout, its estimated yield changes had a mean absolute error of 8.99 percentage points compared with 7.74 for a no-change forecast.

The **supplemented low-input** sensitivity uses local estimates, transfers across provinces and survey-based weather proxies. It assigns barley a factor of 1. The national paving gains are 0.3385%, 0.3381% and 0.3357% in scenario order. Late RCP8.5 gives gains in 153 provinces and losses in 41. Concepción (Junín) and Dos de Mayo (Huánuco) also switch to small positive gains in that run. The late-scenario change in the national return to paving is small and its sign depends on the yield assumptions. [Input definitions and provenance](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0) · [Both sets of estimates](results/climate_summary.csv)

</details>

## Evidence from food prices

**Household purchases.** The estimated substitution elasticity across suppliers is 2.66. On 1,170 observations from 37 held-out provinces, the model reduces root mean squared log-price error from 0.2801 to 0.2585, a **7.7% improvement** over the training sample's crop-by-year mean. The test measures price prediction given historical roads and observed economic inputs. Recalibrating at elasticities of 2 and 5 gives historical full-network gains of 0.326% and 0.347%, respectively. [Predictions](results/unit_value_fit.csv) · [Validation by crop and department](results/holdout_validation.csv)

**Lima potato prices.** A separate study of the February 2025 disruptions finds that a fixed basket of five potato varieties cost **15.60% more** during February 13–18 relative to the previous fortnight, after adjusting for the corresponding weekday change in 2024. The model predicts a 1.18% increase in consumer potato prices under a sustained Las Lomas closure. The observed episode involved wholesale prices, pre-event price movements and overlapping restrictions, so the comparison is limited to direction. [Observed prices and uncertainty](closures/treatment_effects.md) · [Closure model](closures/MODEL.md) · [Data and reproduction](closures/README.md)

## Reproduce the run

Download the 2008–2011 historical inputs and road networks from the [v1.0.0 data release](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0). Select the asset named `peru-climate-roads-v1.0.0.zip`. Place it in the repository root. The release includes data, source documentation and the Python data-build scripts. The model uses the release’s freight-cost estimates and fits its own sourcing elasticity from household purchase prices.

From the repository root, run the following commands with Julia 1.10.10, `unzip` and `gzip` available. Julia uses only standard libraries.

```sh
unzip -q peru-climate-roads-v1.0.0.zip
julia --startup-file=no run.jl
```

The entry point loads `peru-climate-roads/data/` and writes the estimates to `results/`. For a data release extracted elsewhere, use `julia --startup-file=no run.jl "/path/to/peru-climate-roads/data"`. The archive’s SHA-256 digest is `115b19fdb15a257f13dece06da63cce7af4811edf7206f9a625575687b4c1de9`.

### Reproduce the 1,000 km search

Use the extracted release's Python dependencies (NumPy, pandas and SciPy) plus Numba. The first command builds a local cache of road costs. Julia then scores the plans and identifies the alternatives that meet each threshold. The final command draws maps using R with `sf` and Cairo graphics.

```sh
python3 section_roads.py peru-climate-roads section-cache
julia -t 3 --startup-file=no section_search.jl peru-climate-roads/data section-cache
python3 section_roads.py peru-climate-roads section-cache --check-winners
julia --startup-file=no near_optimal.jl peru-climate-roads/data section-cache
Rscript --vanilla swap_maps.R peru-climate-roads
```

To classify the archived scores alone, run `julia --startup-file=no near_optimal.jl` from the repository root. To build the paper, run `tectonic paper/main.tex`. [Routing checks](results/section_portfolios/routing_checks.csv) · [Solver checks](results/section_portfolios/solver_checks.csv) · [Bootstrap instructions](results/block_bootstrap/README.md)

### Reproduce the distribution maps and price checks

```sh
Rscript --vanilla distribution.R peru-climate-roads
julia --startup-file=no holdout_validation.jl
```

The R script uses the release's province boundaries. The Julia validation script reads the committed predictions. For the Lima price study, run `do las_lomas.do` in Stata from the `closures` directory, then run `python3 regression_table.py` there. [Detailed instructions](closures/README.md)

<details>
<summary>Earlier experiments, road matching and verification</summary>

### Earlier seven-section search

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

### PE-1SC under historical climate

Paving the **91.459 km of unpaved national route PE-1SC** in the 2011 inventory raises national household real income by **0.000947%**. Of the 194 provinces, **59 gain and 135 lose**. The gaining provinces contain **50.16% of the 2007 census population**. Huaytará gains the most (**+0.2284%**), Ica gains **0.0050%**, and Pachitea has the largest loss (**−0.0078%**). These are gross changes under the historical fixed harvest, before paving and maintenance costs. [All 194 provinces](results/corridor_provinces.csv) · [National results and solver checks](results/corridor_summary.csv)

![Provincial real-income gains and losses from paving PE-1SC, with Ica and Huaytará outlined](figures/corridor_welfare.png)

The pilot was selected for its verifiable inventory match before running the welfare model. Five source features form one continuous chain between the Ica and Huaytará areas. Each matches a distinct existing graph edge by both endpoints, surface and length. Paving those five edges lowers bilateral shipping costs for **1,051 unordered province pairs**. The largest drop is **5.33%** between Ica and Huaytará. Julia uses the new domestic costs and recalculates each province's cheapest access to the three border gateways. [Source features and graph nodes](results/corridor_features.csv) · [Corridor trade-cost matrix](results/corridor_costs.csv.gz)

As a benchmark, Python rerouted both the historical network and the full 9,708 km national paving intervention. All **37,636 entries** in each matrix matched the corresponding v1.0.0 release. Using the original calibration, Julia reproduced the full-network national gain of **0.337783553%**, or **0.3378%**, and matched every previously reported provincial effect within 0.00000001 percentage points. [Routing checks](results/corridor_routing_checks.csv)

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

Use the optional `--source "/path/to/Replication/input/final_arcs3.dta"` on the first command to rebuild the crosswalk from the raw inventory and its companion `pr_ccpp.dta`.

</details>

<details>
<summary>Model details, parameter sources and output files</summary>

### Parameter sources and consequences

The road costs come from Sotelo’s Peruvian network calibration, also reported in Zhang’s Equation 9. The unpaved-distance weight **11.548** determines shortest paths. The freight intercept **−0.104** and distance exponent **0.473** convert those distances into shipping costs. This study follows Zhang’s three port gateways and his comparison of the paving gain across historical and future climates. It reconstructs the yield shocks and estimates its own within-crop sourcing exponent **1.65738** from household purchase prices. The implied substitution elasticity is **2.65738**. The historical nationwide gain of **0.3378%** and the six-section portfolio are outputs of this study’s fixed-harvest model.

In the wholesale-price study, inherited routing assumptions enter the **−8.58%** exposure contrast through estimated route dependence. The **+15.60%** fixed-basket change is calculated directly from observed prices and pre-event tonnes. Zhang’s **0.773** land-regression coefficient serves as a replication benchmark only. [Parameter-by-parameter methods and sensitivity](closures/MODEL.md#parameter-provenance) · [Sotelo (2020)](https://doi.org/10.1086/706859) · [Zhang, *Climate Change and the Local Value of Roads*](https://dl.tufts.edu/concern/pdfs/b8516346t)

### Historical accounts

- Domestic grower receipts equal observed farm-gate price times harvested output. Farm-gate prices are measured in soles per kilogram and quantities in millions of kilograms. Gross crop receipts go to the household in the producing province. Other nominal household income equals non-agricultural employment times the packaged value added per worker. This is an endowment-income model. Production inputs, labor reallocation and non-agricultural price changes would require additional equations.
- National apparent domestic spending on a crop equals domestic grower receipts plus customs import value less farm-gate-equivalent export value. For exports, customs tonnage is valued at the national production-weighted domestic farm price. Customs and farm products can have different processing stages and margins. Imports enter as an outside supplier priced at the observed import unit value. Foreign expenditure on domestic exports stays fixed in soles. Shipments to or from the border use the lowest domestic cost to the Lima, Paita and Islay gateways. Two maize categories have no customs record and are modeled as domestic-only.
- Household purchases appear for 16 crops. Their national domestic spending is allocated across provinces in proportion to observed household crop-expenditure shares times baseline household income, using the release's departmental share estimates. Within the modeled household basket, national crop expenditure proportions are common across provinces. This treats domestic absorption of these crops as household final use, including processed uses in farm-gate-equivalent terms. For alfalfa, cotton, starchy maize and hard yellow maize, domestic buyers' budgets are fixed in soles and allocated in proportion to provincial non-agricultural income. Producers of all 20 crops receive their model revenues. The outside good has price one.
- Historical spending flows are inferred. Bilateral flows and provincial processing purchases are unobserved. For each crop, matrix balancing fits destination spending and supplier revenues. Within a destination, the baseline expenditure share of origin j is proportional to an origin-specific fitted weight times the bilateral delivered-cost multiplier raised to minus the sourcing exponent. The foreign buyer cannot purchase from the foreign supplier. This construction reproduces observed producer receipts and prices at the baseline by design.

### Estimation and held-out prediction

The sourcing exponent is the model's estimated behavioral parameter. For each province, crop and year, predicted spending per kilogram equals the reciprocal of the expenditure-share-weighted mean of inverse delivered origin prices. Estimation minimizes squared log errors against ENAHO purchase unit values. Crop-by-year intercepts absorb common retail markups and unit differences. Each included province–crop–year has at least ten purchase records and receives equal weight. Every fifth province in the ordered census roster is held out before fitting the exponent or intercepts. Output, roads and accounting margins are known for all provinces, so the holdout evaluates household price prediction conditional on those inputs.

The fit uses spatial price variation. Local quality mix, retail margins, errors in the road matrix and the assumed destination margins can also affect that variation. The exponent is a model-based estimate. The crop-year-only comparison uses a mean log price estimated on the same training provinces. The sensitivity file recalibrates bilateral flows at each alternative exponent and solves both networks again.

### Equilibrium and welfare

For a crop with estimated sourcing exponent κ, historical expenditure share πᵢⱼ, proportional farm price p̂ⱼ and proportional iceberg cost d̂ᵢⱼ, new sourcing shares are proportional to πᵢⱼ (p̂ⱼ d̂ᵢⱼ)^(−κ). The within-crop substitution elasticity is 1 + κ. The consumer crop price index changes by the factor [Σⱼ πᵢⱼ (p̂ⱼ d̂ᵢⱼ)^(−κ)]^(−1/κ). The code uses the geometric-mean limit when κ equals zero.

Inside the Julia solver, a Newton step clears each crop market at a given vector of incomes. Nominal sales by every domestic origin must equal the new farm price times its fixed endowment. An outer iteration reconciles each province's spending power with its outside income and new crop receipts. Household budget shares across crop composites and the outside good are fixed, while households can substitute across suppliers of each crop. The foreign supplier faces a fixed border price with elastic supply. Exogenous industrial and foreign buyers keep their nominal crop budgets.

Provincial welfare is the change in nominal income divided by the change in the household cost-of-living index. National welfare is the exponential of the census-population-weighted average provincial log change, expressed as a percentage. The calculation gives the same weight to each resident within a province and uses a representative household there. It does not identify within-province gains by income group.

### Read the outputs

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

</details>
