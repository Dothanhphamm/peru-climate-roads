# Event-study specification and assumptions

The outcome is a wholesale price in soles per kilogram for variety $v$ at Lima’s Gran Mercado Mayorista. The hypothesis is that varieties more dependent on the Las Lomas segment experienced larger price increases during the disruption. Prices and arrivals come from EMMSA. The samples contain Canchan, Huayro, Peruanita, Única and Yungay. [Data sources and sample construction](README.md) · [Estimates and standard errors](treatment_effects.md)

## Parameter provenance

| Source and status | Parameter or calculation used in this project | Consequence for the results |
|---|---|---|
| Sotelo’s replication archive and published freight calibration, also reported by Zhang (Eq. 9) | On high-quality edges the distance weight is 1. On other modeled surfaces it is 11.548. With shortest weighted distance D in thousands of km, the district freight surcharge is exp(−0.104) × D^0.473. The project reconstructs the province matrices using the archive’s aggregation convention. The separate coffee-data refit checks the reconstruction. The main experiments use the published triplet. | The surface weight can change the shortest path and hence the Stata exposure measure. The intercept and exponent convert a selected path’s distance to a freight surcharge and enter Julia’s trade costs. All three influence the structural comparison through the freight matrices. [Routing code](route.py) · [Data and source-build release](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0) |
| Historical data from Sotelo’s archive and public statistical sources | The 194-province, 20-crop baseline combines historical output, farm-gate prices, population and economic accounts. Survey unit values are constructed from expenditure and purchased kilograms. These are measured inputs. | Quantities and prices anchor grower receipts. Balancing origin sales and destination spending infers baseline flows. Historical farm-gate price fit follows from calibration. The separate household-price holdout tests prediction. [Baseline accounting and fit](../model.jl) |
| Zhang’s gateway convention | Callao (Lima), Paita and Matarani (Islay). Julia reads the three province flags and takes the cheapest domestic freight cost to any eligible gateway separately for each network. | A road upgrade can change access to foreign suppliers or buyers, including which gateway is cheapest. This channel enters structural welfare and portfolio scores. [Border-cost implementation](../model.jl) |
| Zhang’s climate-by-road experiment, adapted here | Compute the paved-versus-existing welfare gain within each climate, then subtract the historical paving gain. Use early RCP2.6, early RCP6.0 and late RCP8.5. The project reconstructs province–crop yield ratios from GAEZ v4 and applies them to fixed harvests. The release estimates low-input changes from historical high/low-input relationships. Zhang’s future low-input numerators and zero-denominator treatment remain unverified. | In the paired specification, 1,285 producing pairs receive matched factors and the other 752 receive a neutral factor of 1. The supplemented specification tests this coverage decision. The same six sections win under both specifications in the tested cases. This is conditional on the candidate set, budget and shock construction. [Climate calculations](../climate.jl) · [Portfolio results](../results/section_portfolios/winners.csv) |
| Zhang benchmarks outside the independent solver | Zhang’s Eq. 12 slope 0.773 implies land heterogeneity of about 1.294. The release compares a reconstructed regression slope against 0.773. Zhang’s across-crop demand elasticity of 2.878 and production factor shares belong to his production model. | The independent solver holds crop harvests fixed within each road comparison and fixes household budget shares across crop composites. It does not use those land or demand coefficients. Zhang’s nationwide paving gain of 1.873% is a comparison across models. The difference from 0.3378% cannot be assigned to a single parameter without a common-model decomposition. |
| Estimated in this project | Julia fits the sourcing exponent κ = 1.657381 by minimizing mean squared log purchase-price prediction error with crop-by-year intercepts on 5,354 training observations. Within-crop substitution elasticity is derived as 1 + κ = 2.657381. Sotelo’s similarly numbered land-heterogeneity estimate of 1.658 concerns a different mechanism. | Higher κ makes buyers more responsive to relative delivered costs. Recalibrating at κ = 1, 1.657381 and 4 gives historical nationwide paving gains of 0.32618%, 0.33778% and 0.34692%, respectively. Held-out log-price RMSE is 0.2585 across 1,170 observations. [Fit](../results/summary.csv) · [Sensitivity](../results/sensitivity.csv) |
| Project design and model outputs | The 1,000 km cap, 100 km main eligibility cutoff, 13-section roster, pilot exception and population-weighted welfare objective define the portfolio problem. Julia ranks feasible combinations. For the closure comparison the project freezes the cost assigned to already-disconnected pairs. | The winning portfolio uses 936.881 km. The closure predicts a 1.175256% rise in Lima’s potato consumer price index, versus 1.177742% when the missing-route replacement varies. These are conditional simulation outputs. [Portfolio comparison](../results/section_portfolios/comparison.csv) · [Closure audit](AUDIT.md) |
| Estimated from 2024–25 wholesale data in this project | Stata estimates the daily exposure slopes, event coefficients and Newey–West standard errors. Origin shares use observed pre-event shipments. Event dates, comparison year, exposure construction, sourcing windows and five-lag inference are research-design choices. | The −8.58% relative price estimate uses historical shortest-path exposure. It becomes −4.06% with January sourcing alone and +11.45% when Única is omitted. The +15.60% fixed-quantity basket, +17.31% geometric index and total recorded arrivals use prices or tonnes directly and are independent of the freight coefficients, port list, climate shocks and Julia sourcing estimate. The overlapping PE-1S restrictions limit road-specific causal interpretation. [Stata code](las_lomas.do) · [Estimates and standard errors](treatment_effects.md) |

Primary sources are Sotelo’s *Domestic Trade Frictions and Agriculture* and Zhang’s *Climate Change and the Local Value of Roads*, especially Equations 9, 12 and 13 and the parameter summary. [Sotelo paper](https://doi.org/10.1086/706859) · [Sotelo replication archive](https://www.journals.uchicago.edu/doi/suppl/10.1086/706859/suppl_file/2016519data.zip) · [Zhang thesis](https://dl.tufts.edu/concern/pdfs/b8516346t)

## Exposure before the event

Let $s_{vd}$ be department $d$’s share of recorded arrivals for variety $v$ from December 1, 2024 through January 14, 2025. Let $R_d$ be the estimated fraction of departmental potato production depending on the affected segment. We remove the segment from the historical network and identify district capitals whose shortest route to Santa Anita lengthens. The calculation gives connected capitals equal weight within provinces and uses potato production to weight provinces within departments.

$$
E_v=\sum_d s_{vd}R_d,\qquad D_v=\frac{E_v-\min_j E_j}{\max_j E_j-\min_j E_j}.
$$

The observed exposure range is 0.26% to 3.16%. Each leave-one-out or sourcing-window sensitivity rescales exposure to the range in its own sample. Departmental dispatches are observed. The precise farm origins and actual 2025 truck itineraries are unknown. One 10-tonne Ayacucho shipment accounts for all of Peruanita’s modeled positive exposure in the original 39-tonne sourcing sample. [Variety-level exposure under all three windows](variety_exposure.csv) · [Department estimates](origin_exposure.csv)

## Two-stage price regression

For every matched 2025 date $t$, subtract the 2024 log price for the same variety exactly 364 days earlier. This preserves the weekday. Fit the daily cross-sectional slope by ordinary least squares with equal variety weights and a date-specific intercept.

$$
\log P_{v,t}-\log P_{v,t-364}=a_t+b_t D_v+u_{v,t}.
$$

The second regression compares daily fitted slopes across event periods.

$$
\widehat b_t=\alpha+\beta_E I_{E,t}+\beta_T I_{T,t}+\beta_P I_{P,t}+\beta_1 I_{1,t}+\beta_2 I_{2,t}+\epsilon_t.
$$

| Indicator | 2025 dates | Interpretation |
|---|---|---|
| Omitted reference | Jan 29–Feb 11 | Mean daily slope in the last pre-event fortnight |
| $P$ | Jan 15–28 | Earlier-period diagnostic |
| $T$ | Feb 12 and 19 | Pooled transition days |
| $E$ | Feb 13–18 | Disruption episode |
| $1$ | Feb 20–26 | First subsequent week |
| $2$ | Feb 27–Mar 12 | Later weeks |

The primary null is $H_0:\beta_E=0$. A positive value means that prices rose more for high-exposure varieties, relative to the preceding fortnight and the corresponding weekday changes a year earlier. The fitted contrast spans the measured exposure range. The primary regression uses 48 matched dates, with five in the disruption period. Sundays are excluded because 15 of 16 Sunday price vectors replicated Saturday’s quotes. Missing prices remain missing. The rainfall specification adds the daily exposure slope in the year-over-year change in source-weighted, trailing seven-day precipitation. [Stata implementation](las_lomas.do) · [Outcome and rainfall slopes](daily_gradients.csv)

## Basket and shipment estimands

For the fixed-quantity basket, let $q_v$ be pre-event tonnes and $C_t=\sum_v q_v P_{v,t}$. Use $\log(C_t/C_{t-364})$ as the dependent variable in the period regression. For the geometric index, use $\sum_v (q_v/\sum_j q_j)\log(P_{v,t}/P_{v,t-364})$. These yield +15.60% and +17.31%, respectively.

For total arrivals, the dependent variable is the difference in five-variety tonnes between matched years. For the within-variety origin comparison, the daily slope relates the difference in tonnes to department exposure after removing variety means. It uses 19 continuously reporting variety–department pairs across four varieties and six departments. The reported contrast spans 0% to 12.32% origin exposure. Results for the relative variety-level volume response also use the year difference in $\log(1+\mathrm{tonnes})$ to retain explicit zeros. [Origin sample](origin_sample.csv) · [All event periods and specifications](event_estimates.csv)

## Inference and identification

- Stata reports pointwise 95% intervals using Newey–West standard errors with five lags in observed-date order and a residual-degrees-of-freedom t critical value. The percentage scale is $100[\exp(\beta)-1]$. Its delta-method standard error is $100\exp(\beta)\,\mathrm{SE}(\beta)$. Confidence limits transform the endpoints of the interval on the log scale. For quantities measured in levels, both estimates and standard errors are in tonnes per day.
- Causal identification would require the relative price trend across exposure to have continued through the event, absent the road disruption. The comparison year helps with weekday and seasonal movements. Concurrent harvest shocks, changes in source mix, market substitution and weather-related disruptions can still vary across varieties.
- The road-specific assumption faces a measurable problem. For **all 258 capitals** dependent on PE-30A at km 3, removing either PE-1S segment at km 416 or 429 also lengthens the historical route to Lima. MTC recorded restrictions on those segments during the same dates. This design estimates a regional event association. Actual restriction severity and diversion are unobserved. [Route overlap](road_overlap.csv) · [MTC incident records, pp. 20–22](https://www3.congreso.gob.pe/Docs/comisiones2021/CES-emergencias-desastres-covid19/files/ppt2025/acciones_de_preparaci%C3%93n_y_respuesta_en_la_region_ica._mtc.pdf#page=20)
- The intervals condition on one episode and the constructed exposure. Using January sourcing alone gives −4.06% with an interval crossing zero. Dropping Única reverses the sign. The earlier-period estimate for the fixed basket was −12.20%, showing that this market indicator was already moving before the event. No adjustment for multiple comparisons was applied. [Regression table](treatment_effects.md)
- The Julia benchmark assumes a sustained, fully impassable PE-30A edge on the historical network with equilibrium adjustment. Its Lima provincial potato consumer index, modeled separately from observed 2025 wholesale prices, rises 1.175256% under a fixed replacement cost for disconnected pairs. This is a model prediction and has no sampling standard error in this exercise. [Scenario code](closure.jl) · [Model outputs](julia_lima_prices.csv)
