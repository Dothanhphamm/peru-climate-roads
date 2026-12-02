* Run from the closures directory: do las_lomas.do
version 17
clear all
set more off
set type double

* 1. Match recorded arrivals with network-based potential exposure by origin.
import delimited using origin_exposure.csv, clear varnames(1) encoding(utf8)
keep department route_share
isid department
tempfile routes origins weights volumes rain exposure paired results slopes bulletin origin_rain
save `routes'
import delimited using shipments.csv, clear varnames(1) encoding(utf8)
gen day = daily(date,"YMD")
format day %td
isid day department variety
assert tonnes >= 0 & !missing(tonnes,day)
merge m:1 department using `routes', keep(master match)
assert _merge==3 & !missing(route_share)
drop _merge date
save `origins'

* Require a full calendar month for every reported department-variety series.
gen month_id=mofd(day)
bysort variety department month_id: assert _N==dofm(month_id+1)-dofm(month_id)
drop month_id
preserve
collapse (sum) origin_t=tonnes, by(day variety)
tempfile origin_totals
save `origin_totals'
import delimited using daily_market_volumes.csv, clear varnames(1)
gen day=daily(date,"YMD")
isid variety day
assert _N==159*5
assert inrange(listed,0,1) & (listed==!missing(daily_table_t))
merge 1:1 variety day using `origin_totals', keep(master match)
assert _merge==3 & !missing(origin_t)
assert daily_table_t==origin_t if listed
assert origin_t==0 if !listed
keep date variety origin_t daily_table_t listed
export delimited using volume_reconciliation.csv, replace
restore

* 2. Freeze variety sourcing weights before the first 2025 outcome date.
keep if inrange(day,td(01dec2024),td(14jan2025))
gen tonnes_dec=tonnes*(month(day)==12)
gen tonnes_jan=tonnes*(month(day)==1)
collapse (sum) tonnes tonnes_dec tonnes_jan, by(variety department route_share)
bys variety: egen pre_tonnes = total(tonnes)
keep if pre_tonnes>0
gen share = tonnes/pre_tonnes
gen weighted_route = share*route_share
bys variety: egen exposure = total(weighted_route)
foreach month in dec jan {
    bys variety: egen total_`month'=total(tonnes_`month')
    gen part_`month'=tonnes_`month'*route_share/total_`month'
    bys variety: egen dose_`month'=total(part_`month')
    assert total_`month'>0
}
keep variety department share pre_tonnes exposure dose_dec dose_jan
save `weights'
preserve
bys variety: keep if _n==1
keep variety exposure pre_tonnes dose_dec dose_jan
sort exposure
quietly summarize exposure
scalar exposure_low = r(min)
scalar exposure_spread = r(max)-r(min)
gen dose = (exposure-scalar(exposure_low))/scalar(exposure_spread)
assert inrange(dose,0,1.0000001)
export delimited using variety_exposure.csv, replace
save `exposure'
restore

* 3. Fixed-origin-weight rainfall and daily variety totals.
import delimited using origin_rain.csv, clear varnames(1) encoding(utf8)
gen day=daily(date,"YMD")
keep if !missing(rain7_mm)
keep department day rain7_mm
isid department day
save `origin_rain'
joinby department using `weights'
gen contribution=rain7_mm*share
collapse (sum) rain7=contribution weightsum=share, by(variety day)
assert abs(weightsum-1)<1e-8
drop weightsum
save `rain'
use `origins', clear
collapse (sum) tonnes, by(day variety)
merge m:1 variety using `exposure', keep(match) nogen
keep if year(day)==2025 | year(day)==2024 & month(day)<=3
merge 1:1 variety day using `rain', keep(master match) nogen
save `volumes'
import delimited using prices.csv, clear varnames(1) encoding(utf8)
gen day=daily(date,"YMD")
isid variety day
keep variety day soles_kg
assert soles_kg>0 & !missing(soles_kg)
rename soles_kg bulletin_kg
save `bulletin'
import delimited using market_prices.csv, clear varnames(1) encoding(utf8)
gen day=daily(date,"YMD")
isid variety day
assert min_kg>0 & inrange(market_kg,min_kg,max_kg)
keep variety day market_kg
merge 1:1 variety day using `volumes', keep(match using) nogen
merge 1:1 variety day using `bulletin', keep(master match) nogen
format day %td
local event=td(12feb2025)
gen yr=year(day)
gen rel=day-(`event'-364*(yr==2024))
keep if inrange(rel,-28,28)
isid yr rel variety
assert _N==570
assert !missing(tonnes, rain7, exposure) & tonnes>=0
bysort yr rel: assert _N==5
label variable market_kg "EMMSA reported mean price (soles/kg)"
label variable bulletin_kg "MIDAGRI daily issue, current price (soles/kg)"
label variable tonnes "EMMSA arrivals at GMML, tonnes"
label variable exposure "Predicted pre-event route-dependent supply share"
label variable rain7 "Pre-sourcing-weighted 7-day rainfall (mm)"
order day yr rel variety market_kg bulletin_kg tonnes exposure dose rain7 pre_tonnes
sort day variety
save analysis_panel.dta, replace
export delimited using analysis_panel.csv, replace

* 4. Pair each observation with the same variety and weekday 52 weeks earlier.
preserve
keep if inrange(rel,-14,-1) | inrange(rel,1,6)
gen event_window=rel>0
collapse (mean) market_kg bulletin_kg tonnes (count) n_price=market_kg n_bulletin=bulletin_kg n_arrivals=tonnes, by(yr variety event_window)
export delimited using observed_means.csv, replace
restore
* Sunday quotes repeat Saturday for 15 of the 16 Sundays across the two years.
* Keep published Sundays in the panel and as an all-calendar-day sensitivity.
gen lpall=ln(market_kg)
gen lp=ln(market_kg) if dow(day)!=0
gen lb=ln(bulletin_kg)
gen lq=ln(1+tonnes)
keep rel variety yr lp lpall lb lq rain7 tonnes dose dose_dec dose_jan pre_tonnes
reshape wide lp lpall lb lq rain7 tonnes, i(rel variety) j(yr)
gen price=lp2025-lp2024
gen calendar=lpall2025-lpall2024
gen bulletin=lb2025-lb2024
gen volume=lq2025-lq2024
gen rain=rain72025-rain72024
isid variety rel
save `paired'

* 5. One exposure slope per date. Differencing daily slopes between periods
* removes fixed variety differences and common daily market shocks. Keep the
* same varieties on every included date. Each contrast spans the observed exposure range in that sample.
local first=1
foreach outcome in price bulletin calendar volume {
    foreach sample in all omit_peruanita omit_unica omit_canchan omit_huayro omit_yungay december january {
        if "`outcome'"!="price" & inlist("`sample'","omit_canchan","omit_huayro","omit_yungay","december","january") continue
        use `paired', clear
        if "`outcome'"=="calendar" & "`sample'"!="all" continue
        if substr("`sample'",1,5)=="omit_" drop if variety==substr("`sample'",6,.)
        if "`sample'"=="december" replace dose=dose_dec
        if "`sample'"=="january" replace dose=dose_jan
        quietly summarize dose
        scalar low_dose=r(min)
        scalar span=r(max)-r(min)
        replace dose=(dose-scalar(low_dose))/scalar(span)
        drop if missing(`outcome')
        local nvar=cond(substr("`sample'",1,5)=="omit_",4,5)
        bysort rel: keep if _N==`nvar'
        * OLS slope with an intercept for each day, using the same rows for rain.
        by rel: egen mean_dose=mean(dose)
        gen x=dose-mean_dose
        gen xsq=x^2
        gen xy=x*`outcome'
        gen xr=x*rain
        collapse (sum) xsq xy xr, by(rel)
        assert xsq>0
        gen gradient=xy/xsq
        gen rain_grad=xr/xsq
        keep rel gradient rain_grad
        gen str16 sample="`sample'"
        gen str8 outcome="`outcome'"
        if !`first' append using `slopes'
        save `slopes', replace
        local first=0
    }
}
* Within each variety, compare recorded shipments from origins with different
* potential route exposure. Require positive pre-sourcing and two complete windows.
use `origins', clear
merge m:1 variety department using `weights', keep(match) nogen
keep if share>0
gen yr=year(day)
gen rel=day-(`event'-364*(yr==2024))
keep if inrange(rel,-28,28)
bys variety department: keep if _N==114
keep variety department route_share yr rel tonnes day
merge m:1 department day using `origin_rain', keep(master match) nogen
assert !missing(rain7_mm)
drop day
reshape wide tonnes rain7_mm, i(variety department rel) j(yr)
quietly summarize route_share
scalar origin_span=r(max)-r(min)
assert origin_span>0
bys rel variety: egen group_mean=mean(route_share)
gen x=(route_share-group_mean)/scalar(origin_span)
gen xy=x*(tonnes2025-tonnes2024)
gen xr=x*(rain7_mm2025-rain7_mm2024)
gen xx=x^2
preserve
keep if rel==0
keep variety department route_share
sort variety department
export delimited using origin_sample.csv, replace
restore
collapse (sum) xy xr xx, by(rel)
gen gradient=xy/xx
gen rain_grad=xr/xx
keep rel gradient rain_grad
gen str16 sample="all"
gen str8 outcome="origin_t"
append using `slopes'
save `slopes', replace
* Direct check of the quantity channel in physical tonnes across selected varieties.
use `paired', clear
collapse (sum) tonnes2025 tonnes2024 (mean) rain, by(rel)
gen gradient=tonnes2025-tonnes2024
rename rain rain_grad
gen str16 sample="all"
gen str8 outcome="tonnage"
append using `slopes'
save `slopes', replace
* Fixed pre-event tonnage weights give a descriptive five-variety price index.
use `paired', clear
drop if missing(price)
bys rel: keep if _N==5
gen wp=price*pre_tonnes
gen bill25=exp(lp2025)*pre_tonnes
gen bill24=exp(lp2024)*pre_tonnes
gen wr=rain*pre_tonnes
collapse (sum) wp wr pre_tonnes bill25 bill24, by(rel)
gen gradient=wp/pre_tonnes
gen rain_grad=wr/pre_tonnes
gen str16 sample="all"
gen str8 outcome="basket"
expand 2, gen(fixed)
replace gradient=ln(bill25/bill24) if fixed
replace outcome="fixed" if fixed
append using `slopes'
keep outcome sample rel gradient rain_grad
sort outcome sample rel
save `slopes', replace
export delimited using daily_gradients.csv, replace

* 6. Estimate the event window, pre-event placebo and two subsequent windows.
* Omit onset and reopening days because arrivals are recorded early in the morning.
* HAC lags count observed market dates. Intervals describe time-series uncertainty
* within this single episode, conditional on the constructed exposure.
tempname handle
postfile `handle' str8 outcome str16 sample str16 model str16 period double b se lo hi int n_days n_window using `results'
foreach outcome in price bulletin calendar volume tonnage basket fixed origin_t {
    foreach sample in all omit_peruanita omit_unica omit_canchan omit_huayro omit_yungay december january {
        if "`outcome'"!="price" & inlist("`sample'","omit_canchan","omit_huayro","omit_yungay","december","january") continue
        if inlist("`outcome'","basket","calendar","tonnage","origin_t","fixed") & "`sample'"!="all" continue
        use `slopes', clear
        keep if outcome=="`outcome'" & sample=="`sample'"
        sort rel
        gen t=_n
        tsset t
        gen early=inrange(rel,-28,-15)
        gen event=inrange(rel,1,6)
        gen after1=inrange(rel,8,14)
        gen after2=inrange(rel,15,28)
        gen transition=inlist(rel,0,7)
        foreach model in primary rain_control full_pre {
            local covars early event after1 after2 transition
            if "`model'"=="rain_control" local covars `covars' rain_grad
            if "`model'"=="full_pre" local covars event after1 after2 transition
            quietly newey gradient `covars', lag(5)
            foreach period in early event after1 after2 {
                if "`model'"=="full_pre" & "`period'"=="early" continue
                local crit=invttail(e(df_r),.025)
                quietly count if `period'==1 & e(sample)
                post `handle' ("`outcome'") ("`sample'") ("`model'") ("`period'") (_b[`period']) (_se[`period']) (_b[`period']-`crit'*_se[`period']) (_b[`period']+`crit'*_se[`period']) (e(N)) (r(N))
            }
        }
    }
}
postclose `handle'
use `results', clear
isid outcome sample model period
foreach v in b lo hi {
    gen double pct_`v'=100*(exp(`v')-1) if !inlist(outcome,"tonnage","origin_t")
}
export delimited using event_estimates.csv, replace
format pct_* %9.2f
list outcome pct_b pct_lo pct_hi n_days n_window if model=="primary" & sample=="all" & period=="event", noobs
preserve
keep if sample=="all" & model=="primary" & inlist(outcome,"price","volume")
gen x=cond(period=="early",1,cond(period=="event",2,cond(period=="after1",3,4)))
gen y=100*b
gen l=100*lo
gen u=100*hi
twoway (rcap l u x,lcolor(navy)) (scatter y x,mcolor(navy)), by(outcome, cols(1) yrescale note("Pointwise 95% HAC intervals. One regional disruption. Reference = last 14 pre-event days.",size(vsmall))) xlabel(1 "Early pre" 2 "Disruption" 3 "Week after" 4 "Later weeks",labsize(small)) xtitle("") ytitle("Log points x 100") yline(0,lpattern(dash) lcolor(gs9)) legend(off) graphregion(color(white)) name(closure_effects,replace)
graph export event_study.png, width(1600) replace
restore
keep if outcome=="price" & model=="primary" & period=="event" & !inlist(sample,"december","january")
gen row=.
local row=1
foreach spec in all omit_unica omit_yungay omit_huayro omit_canchan omit_peruanita {
    replace row=`row' if sample=="`spec'"
    local ++row
}
isid row
twoway (rcap pct_lo pct_hi row, horizontal lcolor(navy)) ///
    (scatter row pct_b, mcolor(navy)), ///
    ylabel(1 "All five varieties" 2 "Omit Única" 3 "Omit Yungay" 4 "Omit Huayro" ///
    5 "Omit Canchan" 6 "Omit Peruanita", angle(horizontal) nogrid) ///
    yscale(reverse) ytitle("") xline(0, lpattern(dash) lcolor(gs8)) ///
    xlabel(-30(10)20, grid) xtitle("Relative price change (%)") ///
    title("Lima potato prices during the February road disruptions",size(medsmall)) ///
    note("Each row spans the route-exposure range of its included varieties." ///
    "Pointwise 95% Newey–West intervals for this episode.",size(small)) ///
    legend(off) graphregion(color(white)) name(closure_sensitivity,replace)
graph export price_sensitivity.png, width(1500) replace
display "LAS_LOMAS_COMPLETE"
