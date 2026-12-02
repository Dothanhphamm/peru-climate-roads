# Event-study specification and assumptions

The outcome is a wholesale price in soles per kilogram for variety $v$ at Lima’s Gran Mercado Mayorista. The hypothesis is that varieties more dependent on the Las Lomas segment experienced larger price increases during the disruption. Prices and arrivals come from EMMSA. The samples contain Canchan, Huayro, Peruanita, Única and Yungay. [Data sources and sample construction](README.md) · [Estimates and standard errors](treatment_effects.md)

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
