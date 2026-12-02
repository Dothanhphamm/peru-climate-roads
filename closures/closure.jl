include(joinpath(@__DIR__, "..", "run.jl"))

function run_closure(root, costs, output)
    params = readtable(joinpath(@__DIR__, "..", "results", "summary.csv"))
    kappa = only(col(params, "value")[params["metric"] .== "sourcing_exponent"])
    model = prepare(root; paving_path=joinpath(@__DIR__, costs))
    shares = [balance(t, kappa) for t in model.markets]
    baseline = equilibrium(model, shares, kappa, false)
    closed = equilibrium(model, shares, kappa, true)
    @assert maximum(abs.(baseline.logreal)) < 1e-8 && closed.err < 2.1e-11 && closed.budgeterr < 3.1e-11
    lima = only(findall(==("150100"), model.ids))
    rows = [(crop=m.crop, lima_price_change_pct=100expm1(closed.index[lima,j]-baseline.index[lima,j]))
            for (j,m) in pairs(model.markets) if m.food]
    csv(joinpath(@__DIR__, output), keys(first(rows)), rows)
    println("Permanent full blockage on the historical network. Lima potato index change (%) = ",
            only(r.lima_price_change_pct for r in rows if r.crop=="potato"))
end

run_closure(only(ARGS), "closure_costs.csv.gz", "julia_lima_prices.csv")
run_closure(only(ARGS), "closure_costs_moving_cap.csv.gz", "julia_lima_prices_moving_cap.csv")
