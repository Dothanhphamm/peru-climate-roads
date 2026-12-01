include("run.jl")

function run_corridor(root)
    out = joinpath(@__DIR__, "results")
    previous = readtable(joinpath(out, "summary.csv"))
    metrics = Dict(zip(previous["metric"], col(previous, "value")))
    kappa = metrics["sourcing_exponent"]
    full = prepare(root)
    pilot = prepare(root; paving_path=joinpath(out, "corridor_costs.csv.gz"))
    province = readtable(joinpath(root, "provinces.csv"))
    @assert full.ids == pilot.ids == province["ubigeo4"]
    shares = [balance(t, kappa) for t in full.markets]
    base = equilibrium(full, shares, kappa, false)
    @assert maximum(abs.(base.logreal)) < 1e-8
    reference = readtable(joinpath(out, "province_welfare.csv"))
    @assert reference["ubigeo4"] == full.ids
    summaries = NamedTuple[]
    for (network, model) in (("all_national_paving", full), ("PE-1SC", pilot))
        paved = equilibrium(model, shares, kappa, true)
        effect = paved.logreal - base.logreal
        pct = 100 .* expm1.(effect)
        national = national_gain(model, effect)
        status = [abs(v) <= 1e-8 ? "tie" : (v > 0 ? "gain" : "lose") for v in pct]
        @assert all(isfinite, pct) && paved.err < 2e-11 && paved.budgeterr < 3e-11
        if network == "all_national_paving"
            @assert abs(national - metrics["paving_welfare_gain_pct"]) < 1e-9
            @assert round(national; digits=4) == 0.3378
            @assert maximum(abs.(pct - col(reference, "real_income_change_pct"))) < 1e-8
        else
            dinc = log.(paved.income ./ base.income)
            price = sum(t.share .* (paved.index[:,j] - base.index[:,j])
                        for (j,t) in enumerate(model.markets) if t.food)
            @assert maximum(abs.(dinc - price - effect)) < 1e-10
            table = [(ubigeo4=id, department=province["department"][i], province=province["province"][i],
                      population_weight=model.pop[i], nominal_income_change_pct=100expm1(dinc[i]),
                      household_price_change_pct=100expm1(price[i]), real_income_change_pct=pct[i],
                      status=status[i]) for (i,id) in enumerate(model.ids)]
            csv(joinpath(out, "corridor_provinces.csv"), keys(first(table)), table)
        end
        push!(summaries, (; network, national_gain_pct=national, gaining=count(==("gain"),status),
                          losing=count(==("lose"),status), tied=count(==("tie"),status),
                          population_gaining_pct=100sum(model.pop[status .== "gain"]),
                          max_crop_residual=paved.err, max_income_residual=paved.budgeterr))
    end
    csv(joinpath(out, "corridor_summary.csv"), keys(first(summaries)), summaries)
    foreach(println, summaries)
end

run_corridor(isempty(ARGS) ? joinpath(@__DIR__, "peru-climate-roads", "data") : abspath(only(ARGS)))
