# Wholesale potato prices during the February 2025 road disruptions in Peru

The cost of buying fixed quantities of five potato varieties at Lima’s Gran Mercado Mayorista increased **15.60%** during February 13–18 relative to the preceding fortnight, after subtracting the corresponding weekday-matched change in 2024 (95% interval **8.72% to 22.92%**). The fitted relative price response across the PE-30A exposure range was **−8.58%**. It changes to **+11.45%** when Única is omitted. Historical routes exposed to Las Lomas also depended on two PE-1S segments restricted during the same week. The estimates describe the regional disruption at one wholesale market. [Regression table with standard errors](treatment_effects.md) · [Econometric model and assumptions](MODEL.md) · [Rechecks and corrections](AUDIT.md) · [Stata dataset](analysis_panel.dta)

## 1. Date the disruption

The Ministry of Transport and Communications records an interruption on **February 12, 2025** at Las Lomas near Nasca and closes the incident record on **February 19**. The concessionaire reported traffic control during cleanup on February 13, and INDECI reported restricted traffic on February 16. PE-1S at km 416 and km 429 was restricted February 12–20. All 258 district capitals with a longer modeled route to Lima after removing the Las Lomas edge also incurred a detour when either PE-1S segment was individually removed. Each PE-1S segment served 500 modeled district routes. Restriction intensity varied. [Road overlap](road_overlap.csv) The analysis uses **February 13–18** as the disruption window, with February 12 and 19 in a separate transition indicator. The reference period is **January 29–February 11**. [MTC incident record, p. 21](https://www3.congreso.gob.pe/Docs/comisiones2021/CES-emergencias-desastres-covid19/files/ppt2025/acciones_de_preparaci%C3%93n_y_respuesta_en_la_region_ica._mtc.pdf#page=21) · [Concessionaire update](https://www.survial.com.pe/noticias-y-comunicados/survial-contin%C3%BAa-con-los-trabajos-de-limpieza-en-la-v%C3%ADa-dv-nazca-dv-pampa-chiri/) · [INDECI situation report, p. 5](https://portal.indeci.gob.pe/wp-content/uploads/2025/02/REPORTE-COMPLEMENTARIO-N.%C2%BA-2065-16FEB2025-LLUVIAS-INTENSAS-EN-EL-DEPARTAMENTO-DE-ICA-8.pdf#page=5)

## 2. Assemble outcomes and measure route exposure before the event

The panel has five potato varieties on 57 dates in each year, **570 variety-days**. The 2025 window runs from January 15 through March 12. Each date has a comparison exactly 364 days earlier so the weekdays match. EMMSA reports an average wholesale price in soles per kilogram and daily arrivals in tonnes by variety and origin department. The variety is the finest common level for price and shipment comparisons. [EMMSA wholesale prices](https://old.emmsa.com.pe/emmsa_spv/website/rpt07_out.php) · [EMMSA arrivals by origin](https://old.emmsa.com.pe/emmsa_spv/website/rpt06_out.php)

| Variety | Recorded tonnes, Dec 1, 2024–Jan 14, 2025 | Estimated share using the affected segment |
|---|---:|---:|
| Única | 4,736 | 0.26% |
| Yungay | 5,647 | 0.71% |
| Huayro | 2,859 | 0.86% |
| Canchan | 5,820 | 1.61% |
| Peruanita | 39 | 3.16% |

The route calculation matches the reported kilometre to original road feature 2539 and removes its edge between nodes 2997 and 3078. Before removal, the reconstructed province cost matrix matches the project's baseline exactly. Removal lengthens the route from 258 district capitals to Santa Anita and adds no disconnected district pairs. Within each province, connected district capitals receive equal weight. Historical potato production supplies the weights across provinces in each department. Finally, each variety's observed pre-event origin shares determine its exposure. This uses historical routes and modeled origins within departments. Actual 2025 truck paths are unobserved. [Project data release](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0) · [Department exposure](origin_exposure.csv) · [Variety exposure](variety_exposure.csv)

**Coverage and missing values.** There are 565 valid EMMSA price quotes. All five are missing on February 5, 2025. Fifteen of the 16 Sundays reproduce every Saturday quote, so the primary price regression excludes Sundays. Including Sundays gives −8.51%. Published MIDAGRI bulletins provide 415 alternative price observations in the matched panel. The analysis uses the current issue's current-day price and keeps absent quotes missing. EMMSA's source series supply nonnegative arrivals for all 570 variety-days. Explicit shipment zeros enter as zero. A department absent from a monthly chart supplies no observation. Daily variety totals sum the origins the operator actually reported. Huamantanga and Perricholi lack positive matched sourcing in the calibration window, and the source's broader yellow-potato category cannot identify Tumbay separately. [Price log](market_price_sources.csv) · [Shipment log](shipment_sources.csv) · [MIDAGRI issues and hashes](sources.csv)

The separate daily volume table covers 795 variety-days on 159 dates including the sourcing period. All 485 positive totals match the sums across origin departments. The operator explicitly lists two further zeros and omits 308 variety-day entries for which the chart sums to zero. The do-file checks monthly date coverage and reconciles origin sums before constructing weights. [Daily totals and source hashes](daily_market_volumes.csv) · [Reconciliation](volume_reconciliation.csv)

## 3. Estimate the price and shipment responses in Stata

1. For each variety and date, subtract the log price on the matched 2024 weekday from the log price in 2025.
2. On each date with every included variety observed, regress that change on the variety's route exposure with an intercept. Scale exposure so zero and one correspond to the least and most exposed varieties in that specification. The price comparison uses equal variety weights.
3. Regress the resulting daily slopes on indicators for the disruption, the preceding placebo window, two subsequent windows and the transition dates. Subtracting the reference-period slope removes persistent differences across varieties. Report log coefficients as `100 × (exp(b) − 1)`. The main price regression uses 48 paired dates, five during the disruption. The 95% pointwise intervals use Newey–West standard errors with five lags in observed-date order and a residual-degrees-of-freedom t critical value.
4. Check physical arrivals using the difference in tonnes between matched years. For a direct comparison of routes, retain 19 variety–department pairs with positive pre-event sourcing and complete daily reports in both windows. Within each variety, estimate the differential across origin departments spanning 0% to 12.32% potential route dependence. Four varieties and six departments contribute. Screening on continuous reporting limits what this check can say about suppliers that enter or disappear.
5. Re-estimate with the alternative price series, origin-weighted trailing seven-day rainfall, the full 28-day pre-period and each variety dropped in turn. The rainfall measure samples up to three major potato-producing provinces per sourcing department. [Stata code](las_lomas.do) · [ERA5 weather data via Open-Meteo](https://open-meteo.com/en/docs/historical-weather-api) · [Sample for the within-variety shipment comparison](origin_sample.csv)

## 4. Read the results

Every row compares the disruption with the preceding fortnight after subtracting the corresponding change in 2024.

| Outcome | Estimate | 95% interval | Paired disruption dates |
|---|---:|---:|---:|
| Relative price across the five varieties' route exposure range | −8.58% | −12.92% to −4.03% | 5 |
| Same comparison with origin rainfall | −8.67% | −15.41% to −1.39% | 5 |
| Same comparison with MIDAGRI bulletin prices | −14.70% | −20.90% to −8.02% | 4 |
| Relative price with Única omitted | +11.45% | +5.78% to +17.41% | 5 |
| Relative price with Peruanita omitted | −17.94% | −24.49% to −10.82% | 5 |
| Relative price, December sourcing only | −11.59% | −18.21% to −4.43% | 5 |
| Relative price, January 1–14 sourcing only | −4.06% | −8.49% to +0.59% | 5 |
| Fixed-quantity five-variety basket | +15.60% | +8.72% to +22.92% | 5 |
| Tonnage-weighted geometric price index | +17.31% | +9.54% to +25.62% | 5 |
| Total recorded arrivals of the five varieties | +24.36 t/day | −182.77 to +231.48 | 6 |
| Within-variety arrivals across the observed departmental exposure range | +28.74 t/day per variety–origin pair | +2.46 to +55.03 | 6 |

Única's observed price averaged **S/0.79/kg** in the reference fortnight and **S/1.12/kg** in the episode. Peruanita's averaged **S/1.83/kg** and **S/2.04/kg**. Both rose, with a larger proportional increase for Única. These are unadjusted 2025 averages over available quotes, including Sundays. The fitted price comparison uses all varieties and the matched prior year. Each leave-one-out comparison rescales to its remaining exposure range. [Observed prices and volumes](observed_means.csv) · [All estimates](event_estimates.csv) · [Leave-one-out figure](price_sensitivity.png)

In the earlier placebo fortnight the five-variety relative price estimate was +4.23% (95% interval −0.86% to +9.57%) compared with the reference fortnight. The fixed basket was already moving, with an earlier-period estimate of −12.20% (−15.83% to −8.42%). Simultaneous road restrictions, concurrent rainfall and agricultural damage, a single comparison year, coarse origin data and substitution between varieties limit causal attribution. The intervals condition on the estimated route shares and this one episode. [Estimates by period](event_estimates.csv) · [Event study figure](event_study.png)

## 5. Compare with the Julia model

The project's historical equilibrium predicts a **1.175256% increase in Lima province's potato consumer price index** when the road edge becomes fully impassable and markets adjust. Both networks use the historical cost assigned to the 7,322 already-disconnected ordered district pairs. Allowing that replacement to vary by scenario gives +1.177742%. The rule changes 770 ordered province-pair costs, including 630 that increase only under the moving rule. [Comparison of freight conventions](freight_check.csv) · [Moving-cap Julia results](julia_lima_prices_moving_cap.csv)

The observed outcome here is a short-run wholesale price by variety at one market, under varying traffic restrictions. A direct numerical validation would require matching the duration, traffic capacity, geography and price measure. This episode gives no causal estimate of the national return to paving or of the ranking of the 1,000 km portfolios. [Julia price predictions](julia_lima_prices.csv) · [Julia experiment](closure.jl)

## Reproduce the analysis

With Stata 17 or later, set the working directory to this folder and run the commands below. The included CSV inputs are sufficient for every Stata estimate and figure. The verified run used StataNow 19.5.

```stata
log using analysis.log, text replace
do las_lomas.do
log close
```

Generate the formatted regression table with `python3 regression_table.py` after Stata completes. [Formatted estimates](treatment_effects.md) · [Table as CSV](treatment_effects.csv)

The do-file writes [the Stata panel](analysis_panel.dta), [the CSV panel](analysis_panel.csv), [daily slopes](daily_gradients.csv), the estimates and figures. Its final message is `LAS_LOMAS_COMPLETE`. [Verified Stata run](analysis.log)

To refresh the inputs, run the commands below from this folder with Python 3, curl, numpy, pandas, scipy, pdfplumber and pypdf installed. Substitute the paths to the unpacked release and Sotelo's original file. The downloaders cache source files in the supplied directories. The Julia cross-check also uses the parent project's solver and its fitted `results/summary.csv`.

```sh
python3 shipments.py /path/to/cache/shipments
python3 market_prices.py /path/to/cache/prices
python3 daily_volumes.py /path/to/cache/volume-tables
python3 build_panel.py /path/to/cache/bulletins
python3 route.py /path/to/peru-climate-roads /path/to/Replication/input/final_arcs3.dta
python3 weather.py /path/to/peru-climate-roads /path/to/cache/weather
julia --startup-file=no closure.jl /path/to/peru-climate-roads/data
```

[Original road inventory from Sotelo’s replication archive](https://www.journals.uchicago.edu/doi/suppl/10.1086/706859/suppl_file/2016519data.zip) · [Historical data and network release](https://github.com/Dothanhphamm/peru-climate-roads/releases/tag/v1.0.0)
