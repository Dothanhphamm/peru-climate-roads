include("model.jl")
include("climate.jl")

function csv_value(value)
    s = string(value)
    return occursin(r"[,\n\r\"]", s) ? "\"" * replace(s, "\"" => "\"\"") * "\"" : s
end

function csv(path,header,rows)
    open(path,"w") do io
        println(io,join(header,","))
        for row in rows
            println(io,join((csv_value(value) for value in row),","))
        end
    end
end
function main()
    root=isempty(ARGS) ? joinpath(@__DIR__,"peru-climate-roads","data") : abspath(ARGS[1])
    isfile(joinpath(root,"provinces.csv")) || error("Missing Peru release data at $root. Extract the v1.0.0 data archive or pass its data directory as the first argument.")
    out=joinpath(@__DIR__,"results"); mkpath(out)
    m=prepare(root)
    kappa,grid,loss=estimate(m)
    shares=[balance(t,kappa) for t in m.markets]
    @printf("Estimated sourcing exponent %.5f\n",kappa)
    base=equilibrium(m,shares,kappa,false)
    pave=equilibrium(m,shares,kappa,true)
    effect=pave.logreal-base.logreal;gain=national_gain(m,effect)
    climate_experiments(root,out,m,shares,kappa,base,pave)
    predictions=score(m,kappa;rows=true)
    train=filter(r->!r.held,predictions); test=filter(r->r.held,predictions)
    rmse(data,column)=sqrt(mean((r.observed-getproperty(r,column))^2 for r in data))
    aggregate=sum((t.food ? t.share.*(pave.index[:,j]-base.index[:,j]) : zeros(m.n)) for (j,t) in enumerate(m.markets))
    dinc=log.(pave.income./base.income)
    @assert maximum(abs.(dinc-aggregate-effect))<1e-10
    baselineprice=maximum(maximum(abs.(expm1.(x))) for x in base.logprices)
    @assert baselineprice<1e-7 && maximum(abs.(base.logreal))<1e-8
    margins=maximum(maximum(abs.((pi'*t.dest)./t.sales.-1)) for (pi,t) in zip(shares,m.markets))
    csv(joinpath(out,"fit_profile.csv"),["sourcing_exponent","training_mean_squared_log_error"],zip(grid,loss))
    csv(joinpath(out,"unit_value_fit.csv"),["crop","year","ubigeo4","held_out","observed_log_unit_value","predicted_log_unit_value","crop_year_only_prediction"],(Tuple(r) for r in predictions))
    csv(joinpath(out,"province_welfare.csv"),["ubigeo4","population_weight","income_change_pct","household_price_index_change_pct","real_income_change_pct"],
        ((m.ids[i],m.pop[i],100expm1(dinc[i]),100expm1(aggregate[i]),100expm1(effect[i])) for i in 1:m.n))
    csv(joinpath(out,"farmgate_fit.csv"),["ubigeo4","crop","observed_price_soles_kg","baseline_price_soles_kg","paved_price_soles_kg"],
        ((m.ids[i],t.crop,t.prices[o],t.prices[o]*exp(base.logprices[j][o]),t.prices[o]*exp(pave.logprices[j][o]))
         for (j,t) in enumerate(m.markets) for (o,i) in enumerate(t.origins)))
    csv(joinpath(out,"crop_accounts.csv"),["crop","domestic_producing_provinces","household_basket","has_customs_record","farm_receipts_million_soles","imports_million_soles","exports_farmgate_equivalent_million_soles","domestic_absorption_million_soles"],
        ((t.crop,length(t.origins),t.food,t.known,sum(t.sales[1:length(t.origins)]),t.importv,t.exportv,t.domestic) for t in m.markets))
    sensitivity=Tuple{Float64,Float64,Float64}[]
    for alternative in (1.,kappa,4.)
        if alternative==kappa
            push!(sensitivity,(alternative,gain,pave.err))
        else
            flows=[balance(t,alternative) for t in m.markets]
            unchanged=equilibrium(m,flows,alternative,false)
            changed=equilibrium(m,flows,alternative,true)
            @assert maximum(abs.(unchanged.logreal))<1e-8
            push!(sensitivity,(alternative,100expm1(dot(m.pop,changed.logreal-unchanged.logreal)),changed.err))
        end
    end
    csv(joinpath(out,"sensitivity.csv"),["sourcing_exponent","paving_gain_pct","max_relative_crop_market_residual"],sensitivity)
    metrics=[
        "sourcing_exponent"=>kappa,"within_crop_substitution_elasticity"=>1+kappa,
        "provinces"=>m.n,"crop_markets"=>m.k,"household_basket_crops"=>count(t->t.food,m.markets),
        "estimation_observations"=>length(train),"holdout_observations"=>length(test),
        "holdout_provinces_with_qualifying_prices"=>length(unique(r.province for r in test)),
        "training_log_price_rmse"=>rmse(train,:fitted),"holdout_log_price_rmse"=>rmse(test,:fitted),
        "holdout_crop_year_only_log_price_rmse"=>rmse(test,:plain),
        "max_baseline_sales_margin_relative_error"=>margins,
        "max_baseline_farmgate_price_relative_error"=>baselineprice,
        "baseline_max_crop_market_relative_residual"=>base.err,"paved_max_crop_market_relative_residual"=>pave.err,
        "baseline_max_income_relative_residual"=>base.budgeterr,"paved_max_income_relative_residual"=>pave.budgeterr,
        "baseline_income_iterations"=>base.iterations,"paved_income_iterations"=>pave.iterations,
        "weighted_income_log_change_pp"=>100dot(m.pop,dinc),"weighted_cost_of_living_log_change_pp"=>100dot(m.pop,aggregate),
        "paving_welfare_gain_pct"=>gain,"provinces_gaining"=>count(>(0),effect)]
    csv(joinpath(out,"summary.csv"),["metric","value"],(Tuple(r) for r in metrics))
    foreach(println,metrics)
end
if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
