const CLIMATE_SCENARIOS = ("RCP2.6_early", "RCP6.0_early", "RCP8.5_late")
const CLIMATE_SPECIFICATIONS = (
    ("paired_low_input", "paired_low_factor"),
    ("supplemented_low_input", "full_neutral_barley_factor"),
)

function climate_experiments(root, out, model, shares, kappa, historical_base, historical_pave)
    climate = readtable(joinpath(root, "province_crop_climate.csv.gz"))
    provinces = readtable(joinpath(root, "provinces.csv"))
    @assert model.ids == provinces["ubigeo4"]
    row_index = Dict((climate["scenario"][r], climate["ubigeo4"][r], climate["crop"][r]) => r
                     for r in eachindex(climate["scenario"]))
    @assert length(row_index) == length(climate["scenario"]) "Duplicate province–crop climate keys"
    @assert Set(climate["scenario"]) == Set(CLIMATE_SCENARIOS)
    historical_effect = historical_pave.logreal - historical_base.logreal
    historical_gain = national_gain(model, historical_effect)
    historical_province_gain = 100 .* expm1.(historical_effect)
    # Only levels below this threshold are treated as numerical ties.
    status(gain) = abs(gain) <= 1e-8 ? "tie" : (gain > 0 ? "gain" : "lose")
    historical_status = status.(historical_province_gain)

    national_rows = NamedTuple[]
    province_rows = NamedTuple[]
    for (specification, factor) in CLIMATE_SPECIFICATIONS, scenario in CLIMATE_SCENARIOS
        rows = [[row_index[(scenario, model.ids[i], market.crop)] for i in market.origins]
                for market in model.markets]
        harvest = [parse.(Float64, climate[factor][indices]) for indices in rows]
        all(x -> isfinite(x) && x > 0, Iterators.flatten(harvest)) ||
            error("Expected positive fixed-harvest factors for $scenario, $factor")
        @assert all(r -> climate["positive_harvested_area"][r] == "True", Iterators.flatten(rows))

        baseline = equilibrium(model, shares, kappa, false; harvest)
        paved = equilibrium(model, shares, kappa, true; harvest)
        effect = paved.logreal - baseline.logreal
        gain = national_gain(model, effect)
        provincial_gain = 100 .* expm1.(effect)
        provincial_status = status.(provincial_gain)
        base_impact = baseline.logreal - historical_base.logreal
        paved_impact = paved.logreal - historical_pave.logreal
        @assert isapprox(effect - historical_effect, paved_impact - base_impact; atol=1e-12)

        push!(national_rows, (; specification, scenario,
            paving_gain_pct=gain, historical_paving_gain_pct=historical_gain,
            paving_gain_change_pp=gain-historical_gain,
            climate_effect_baseline_roads_pct=national_gain(model, base_impact),
            climate_effect_paved_roads_pct=national_gain(model, paved_impact),
            provinces_gaining=count(==("gain"), provincial_status),
            provinces_losing=count(==("lose"), provincial_status),
            provinces_tied=count(==("tie"), provincial_status),
            gain_to_loss=count(i -> historical_status[i]=="gain" && provincial_status[i]=="lose", 1:model.n),
            loss_to_gain=count(i -> historical_status[i]=="lose" && provincial_status[i]=="gain", 1:model.n),
            population_share_gaining=sum(model.pop[provincial_status .== "gain"]),
            producing_pairs=sum(length, harvest),
            producing_pairs_with_changed_harvest=count(!=(1.), Iterators.flatten(harvest)),
            baseline_crop_market_residual=baseline.err, paved_crop_market_residual=paved.err,
            baseline_income_residual=baseline.budgeterr, paved_income_residual=paved.budgeterr))

        for i in 1:model.n
            push!(province_rows, (; specification, scenario, ubigeo4=model.ids[i],
                department=provinces["department"][i], province=provinces["province"][i],
                population_weight=model.pop[i], historical_paving_gain_pct=historical_province_gain[i],
                paving_gain_pct=provincial_gain[i], paving_gain_change_pp=provincial_gain[i]-historical_province_gain[i],
                historical_paving_status=historical_status[i], paving_status=provincial_status[i],
                climate_effect_baseline_roads_pct=100expm1(base_impact[i]),
                climate_effect_paved_roads_pct=100expm1(paved_impact[i])))
        end
    end
    csv(joinpath(out, "climate_summary.csv"), keys(first(national_rows)), national_rows)
    csv(joinpath(out, "climate_province_welfare.csv"), keys(first(province_rows)), province_rows)
end

national_gain(model, log_effect) = 100expm1(dot(model.pop, log_effect))
