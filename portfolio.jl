include("run.jl")

function climateruns(root, model)
    panel = readtable(joinpath(root, "province_crop_climate.csv.gz"))
    keys = Dict((panel["scenario"][r],panel["ubigeo4"][r],panel["crop"][r]) => r
                for r in eachindex(panel["crop"]))
    @assert length(keys) == length(panel["crop"])
    runs = NamedTuple[(specification="historical", scenario="historical", harvest=nothing)]
    for (specification,field) in CLIMATE_SPECIFICATIONS, scenario in CLIMATE_SCENARIOS
        rows = [[keys[(scenario,model.ids[i],t.crop)] for i in t.origins] for t in model.markets]
        @assert all(r -> panel["positive_harvested_area"][r] == "True", Iterators.flatten(rows))
        harvest = [parse.(Float64,panel[field][r]) for r in rows]
        @assert all(x -> isfinite(x) && x > 0, Iterators.flatten(harvest))
        push!(runs,(;specification,scenario,harvest))
    end
    runs
end

function applyroads(model, D)
    port = vec(minimum(D[:,model.ports]; dims=2))
    markets = [merge(t,(change=road_change(t.dist,market_costs(D,port,t.origins,t.importv,t.exportv)),))
               for t in model.markets]
    merge(model,(;markets))
end

function portfolios(root, cache)
    BLAS.set_num_threads(1)
    out = joinpath(@__DIR__,"results")
    features = readtable(joinpath(out,"portfolio_features.csv"))
    names = sort(unique(features["corridor"]))
    meters = [sum(parse.(Int,features["length_met"][features["corridor"] .== name])) for name in names]
    plans = readtable(joinpath(cache,"plans.csv"))
    masks = parse.(Int,plans["mask"])
    # Independently enumerate the integer-metre budget and verify every routed bundle.
    planlength(mask) = sum((meters[i] for i in eachindex(names) if !iszero(mask & (1 << (i-1))));init=0)
    @assert masks == [m for m in 0:(2^length(names)-1) if planlength(m) <= 1_000_000]
    @assert planlength.(masks) == parse.(Int,plans["length_m"])
    for (mask,label) in zip(masks,plans["corridors"])
        selected = [names[i] for i in eachindex(names) if !iszero(mask & (1 << (i-1)))]
        @assert label == (isempty(selected) ? "none" : join(selected,"|"))
    end
    model = prepare(root)
    meta = readtable(joinpath(root,"provinces.csv"))
    params = readtable(joinpath(out,"summary.csv"))
    metrics = Dict(zip(params["metric"],col(params,"value")))
    kappa = metrics["sourcing_exponent"]
    shares = [balance(t,kappa) for t in model.markets]
    runs = climateruns(root,model)
    baselines = [equilibrium(model,shares,kappa,false; harvest=r.harvest) for r in runs]
    published = readtable(joinpath(out,"climate_summary.csv"))
    allroads = [metrics["paving_welfare_gain_pct"]; col(published,"paving_gain_pct")]
    @assert [(r.specification,r.scenario) for r in runs[2:end]] == collect(zip(published["specification"],published["scenario"]))
    for (j,r) in enumerate(runs)
        check = equilibrium(model,shares,kappa,true; harvest=r.harvest,initial=baselines[j])
        @assert abs(national_gain(model,check.logreal-baselines[j].logreal) - allroads[j]) < 1e-8
    end
    @assert round(allroads[1];digits=4) == 0.3378
    pilot = readtable(joinpath(out,"corridor_provinces.csv"))
    @assert pilot["ubigeo4"] == model.ids == meta["ubigeo4"]
    best_effects = [zeros(model.n) for _ in runs]
    best_keys = [(Inf,typemax(Int),typemax(Int)) for _ in runs]
    scores = NamedTuple[]
    for (i,mask) in enumerate(masks)
        name = plans["corridors"][i]
        length_m = planlength(mask)
        D = readcost(joinpath(cache,"$mask.csv.gz"),model.ids)
        network = applyroads(model,D)
        for (j,r) in enumerate(runs)
            eq = mask == 0 ? baselines[j] : equilibrium(network,shares,kappa,true;
                                                         harvest=r.harvest,initial=baselines[j])
            @assert eq.err < 2e-11 && eq.budgeterr < 3e-11
            effect = eq.logreal - baselines[j].logreal
            national = national_gain(model,effect)
            if j == 1 && name == "PE-1SC_1703"
                @assert maximum(abs.(100expm1.(effect) - col(pilot,"real_income_change_pct"))) < 1e-8
            end
            key = (-national,length_m,mask)
            if key < best_keys[j]
                best_keys[j] = key
                best_effects[j] = effect
            end
            push!(scores,(;r.specification,r.scenario,mask,corridors=name,length_m,
                           national_gain_pct=national,crop_residual=eq.err,income_residual=eq.budgeterr))
        end
        i % 10 == 0 && (println("Evaluated $i / $(length(masks)) portfolios in all seven cases"); flush(stdout))
    end
    winners, provinces = NamedTuple[], NamedTuple[]
    for (j,r) in enumerate(runs)
        ranking = sort(filter(s -> (s.specification,s.scenario)==(r.specification,r.scenario),scores),
                       by=s -> (-s.national_gain_pct,s.length_m,s.mask))
        top, next = ranking[1:2]
        @assert top.mask == best_keys[j][3] && length(ranking) == length(masks)
        pct = 100expm1.(best_effects[j])
        status = [abs(v) <= 1e-8 ? "tie" : (v > 0 ? "gain" : "lose") for v in pct]
        push!(winners,(;top.specification,top.scenario,top.mask,top.corridors,top.length_m,
                        unused_m=1_000_000-top.length_m,top.national_gain_pct,
                        runner_up_mask=next.mask,runner_up_gain_pct=next.national_gain_pct,
                        margin_pp=top.national_gain_pct-next.national_gain_pct,
                        feasible_portfolios=length(masks),gaining=count(==("gain"),status),
                        losing=count(==("lose"),status),tied=count(==("tie"),status),
                        population_gaining_pct=100sum(model.pop[status .== "gain"])))
        for i in eachindex(pct)
            push!(provinces,(;r.specification,r.scenario,top.mask,ubigeo4=model.ids[i],
                              department=meta["department"][i],province=meta["province"][i],
                              population_weight=model.pop[i],gain_pct=pct[i],status=status[i]))
        end
    end
    for (file,rows) in (("portfolio_scores",scores),("portfolio_winners",winners),("portfolio_provinces",provinces))
        csv(joinpath(out,"$file.csv"),keys(first(rows)),rows)
    end
    foreach(println,winners)
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 2 || error("Usage: julia portfolio.jl RELEASE/data ROUTING_CACHE")
    portfolios(abspath(ARGS[1]),abspath(ARGS[2]))
end
