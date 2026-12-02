include("portfolio.jl")
using SHA
const SECTION_RESULTS = joinpath(@__DIR__,"results","section_portfolios")

function costs_for_mask(cache,mask,n)
    bytes = read(joinpath(cache,"$mask.bin"))
    packed = reinterpret(UInt32,bytes)
    @assert length(packed)==n*(n-1)÷2
    D=ones(n,n)
    k=0
    for i in 1:n, j in i+1:n
        k+=1
        D[i,j]=D[j,i]=ltoh(packed[k])/1e8
    end
    D
end

function calibration(root)
    m=prepare(root)
    metrics=readtable(joinpath(@__DIR__,"results","summary.csv"))
    k=col(metrics,"value")[findfirst(==("sourcing_exponent"),metrics["metric"])]
    shares=[balance(t,k) for t in m.markets]
    runs=climateruns(root,m)
    bases=[equilibrium(m,shares,k,false; harvest=r.harvest) for r in runs]
    D=matrixcost(root,"baseline",m.ids)
    port=vec(minimum(D[:,m.ports];dims=2))
    (;m,k,shares,runs,bases,D,port)
end

# These arrays solve climate cases as columns sharing a single bilateral road kernel.
struct MarketBatch
    origins::Vector{Int}
    logprices::UnitRange{Int}
    food::Bool
    budgetshare::Vector{Float64}
    endowment::Matrix{Float64}
    kernel::Matrix{Float64}
    spending::Matrix{Float64}
    pricepower::Matrix{Float64}
    denom::Matrix{Float64}
    purchases::Matrix{Float64}
    demand::Matrix{Float64}
    sales::Matrix{Float64}
end

function workspace(c)
    m=c.m; cases=length(c.runs)
    batch=MarketBatch[]
    prior=Matrix{Float64}[]
    offset=0
    for (j,t) in enumerate(m.markets)
        nd,no=size(t.dist); h=length(t.origins); range=offset+1:offset+h
        endowment=hcat((r.harvest===nothing ? t.sales[1:h] : t.sales[1:h].*r.harvest[j] for r in c.runs)...)
        push!(prior,hcat((b.logprices[j][1:h] for b in c.bases)...))
        push!(batch,MarketBatch(t.origins,range,t.food,t.share,endowment,zeros(nd,no),
                                repeat(t.dest,1,cases),ones(no,cases),zeros(nd,cases),
                                zeros(nd,cases),zeros(no,cases),zeros(h,cases)))
        offset+=h
    end
    X=reduce(vcat,prior); depth=4
    (;batch,X=copy(X),initial=X,income=zeros(m.n,cases),res=similar(X),lastres=similar(X),
      lastX=similar(X),dR=zeros(length(X),depth),dX=zeros(length(X),depth),delta=zeros(length(X)))
end

function kernels!(w,c,D)
    factor=(D ./ c.D).^(-c.k)
    port=(vec(minimum(D[:,c.m.ports];dims=2)) ./ c.port).^(-c.k)
    for (j,b) in enumerate(w.batch)
        kernel=b.kernel
        pi=c.shares[j]
        for (o,origin) in enumerate(b.origins)
            for i in 1:c.m.n
                kernel[i,o]=pi[i,o]*factor[i,origin]
            end
            if size(kernel,1)>c.m.n
                kernel[end,o]=pi[end,o]*port[origin]
            end
        end
        if size(kernel,2)>length(b.origins)
            for i in 1:c.m.n
                kernel[i,end]=pi[i,end]*port[i]
            end
            size(kernel,1)>c.m.n && (kernel[end,end]=0.)
        end
    end
end

function residual!(w,other,k)
    income=w.income
    income .= other
    for b in w.batch
        x=view(w.X,b.logprices,:)
        @inbounds for s in axes(x,2), o in eachindex(b.origins)
            sale=b.endowment[o,s]*exp(x[o,s])
            b.sales[o,s]=sale
            income[b.origins[o],s]+=sale
            b.pricepower[o,s]=exp(-k*x[o,s])
        end
    end
    for b in w.batch
        mul!(b.denom,b.kernel,b.pricepower)
        if b.food
            @inbounds for s in axes(income,2), i in axes(income,1)
                b.spending[i,s]=b.budgetshare[i]*income[i,s]
            end
        end
        @. b.purchases=b.spending/b.denom
        mul!(b.demand,transpose(b.kernel),b.purchases)
        res=view(w.res,b.logprices,:)
        @inbounds for s in axes(res,2),o in axes(res,1)
            # Value demanded / value supplied equals one at the root.
            res[o,s]=log(b.demand[o,s]*b.pricepower[o,s]/b.sales[o,s])/(1+k)
        end
    end
end

function solve_batch!(w,c,D)
    kernels!(w,c,D)
    w.X .= w.initial
    depth=size(w.dR,2)
    for it in 1:100
        residual!(w,c.m.other,c.k)
        err=maximum(abs,w.res)*(1+c.k)
        if err<1e-11
            real=log.(w.income ./ c.m.inc)
            for b in w.batch
                b.food || continue
                @inbounds for s in axes(real,2),i in axes(real,1)
                    real[i,s]+=b.budgetshare[i]*log(b.denom[i,s])/c.k
                end
            end
            return [national_gain(c.m,real[:,s]-c.bases[s].logreal) for s in axes(real,2)],err
        end
        if it>1
            idx=mod1(it-1,depth)
            @views w.dR[:,idx] .= vec(w.res) .- vec(w.lastres)
            @views w.dX[:,idx] .= vec(w.X) .- vec(w.lastX)
        end
        copyto!(w.lastres,w.res); copyto!(w.lastX,w.X)
        w.X .+= w.res
        if it>1
            inds=1:min(it-1,depth)
            R=view(w.dR,:,inds); X=view(w.dX,:,inds)
            gram=Symmetric(R'*R)
            # The relative ridge handles nearly collinear residual differences.
            coeff=(gram+I*(eps()*max(tr(gram),eps()^2))) \ (R'*vec(w.res))
            mul!(w.delta,R,coeff)
            mul!(w.delta,X,coeff,1.,1.)
            vec(w.X) .-= w.delta
        end
    end
    error("Simultaneous portfolio market clearing failed")
end

function menu_and_checks()
    menu=readtable(joinpath(SECTION_RESULTS,"plans.csv"))
    candidates=readtable(joinpath(SECTION_RESULTS,"candidates.csv"))
    @assert candidates["corridor"][end]=="PE-1SC_1703"
    lens=parse.(Int,candidates["length_m"])
    lengths=[sum((lens[i] for i in eachindex(lens) if !iszero(mask & (1<<(i-1))));init=0)
             for mask in 0:(1<<length(lens))-1]
    masks=findall(<=(1_000_000),lengths).-1
    @assert masks==parse.(Int,menu["mask"]) && lengths[masks.+1]==parse.(Int,menu["length_m"])
    @assert count(<(8192),masks)==3920 && length(masks)==6839
    for (mask,label) in zip(masks,menu["corridors"])
        names=[candidates["corridor"][i] for i in eachindex(lens) if !iszero(mask & (1<<(i-1)))]
        @assert label == (isempty(names) ? "none" : join(names,"|"))
    end
    menu,masks
end

function test_batch(w,c,root)
    published=readtable(joinpath(@__DIR__,"results","climate_summary.csv"))
    expected=[0.33778355269225335;col(published,"paving_gain_pct")]
    g,_=solve_batch!(w,c,matrixcost(root,"pave",c.m.ids))
    @assert maximum(abs.(g-expected))<5e-9
    gain,_=solve_batch!(w,c,c.D)
    @assert maximum(abs,gain)<3e-9
    println("Replicated historical and six climate full-paving benchmarks");flush(stdout)
end

function score_directory(root,cache)
    # A changed calibration or changed code gets its own checkpoint directory.
    project=@__DIR__
    inputs=[joinpath(project,f) for f in ("section_search.jl","portfolio.jl","model.jl",
           "climate.jl","section_roads.py","portfolio_roads.py","results/summary.csv")]
    append!(inputs,[joinpath(root,f) for f in ("provinces.csv","province_crop_baseline.csv",
            "international_prices_flows.csv","household_purchase_unit_values.csv.gz",
            "province_crop_climate.csv.gz","roads/matrices/baseline.csv","roads/matrices/pave.csv")])
    append!(inputs,[joinpath(SECTION_RESULTS,f) for f in ("features.csv","plans.csv")])
    push!(inputs,joinpath(cache,"routing_inputs.sha256"))
    digest=sha256(join([bytes2hex(open(sha256,f)) for f in inputs]))
    joinpath(cache,"scores-"*bytes2hex(digest)[1:16])
end

function search(root,cache)
    BLAS.set_num_threads(1)
    menu,masks=menu_and_checks()
    c=calibration(root)
    test_batch(workspace(c),c,root)
    scores=score_directory(root,cache); mkpath(scores)
    # Independent masks share immutable calibration. Atomic score files support interruption.
    pending=Set(filter(mask->!isfile(joinpath(scores,"$mask.csv")),masks))
    while !isempty(pending)
        ready=sort!([mask for mask in pending if isfile(joinpath(cache,"$mask.bin"))])
        isempty(ready) && error("No pending cost matrices are ready. Finish the routing run and restart.")
        workers=min(Threads.nthreads(),length(ready))
        Threads.@threads :static for worker in 1:workers
            w=workspace(c)
            for idx in worker:workers:length(ready)
                mask=ready[idx]
                D=costs_for_mask(cache,mask,c.m.n)
                gains,err=solve_batch!(w,c,D)
                target=joinpath(scores,"$mask.csv"); partial=target*".partial"
                open(partial,"w") do f
                    println(f,join([gains;err],","))
                end
                mv(partial,target;force=true)
            end
        end
        setdiff!(pending,ready)
        println("Scored ",length(masks)-length(pending)," / ",length(masks));flush(stdout)
    end
    summarize(root,cache,c,menu,masks,scores)
end

function summarize(root,cache,c,menu,masks,score_dir)
    table=reduce(hcat,(parse.(Float64,split(strip(read(joinpath(score_dir,"$mask.csv"),String)),',')) for mask in masks))
    @assert size(table)==(length(c.runs)+1,6839) && all(isfinite,table) && maximum(table[end,:])<1e-11
    @assert masks[1]==0 && maximum(abs,table[1:end-1,1])<3e-9
    table[1:end-1,1].=0. # The control compares identical roads and harvest.
    lens=parse.(Int,menu["length_m"])
    scores=NamedTuple[]; winners=NamedTuple[]; crosschecks=NamedTuple[]
    old=readtable(joinpath(@__DIR__,"results","portfolio_scores.csv"))
    new_masks=Dict(zip(menu["corridors"],eachindex(masks)))
    cases=Dict((r.specification,r.scenario)=>j for (j,r) in enumerate(c.runs))
    mapped=Dict(Tuple(sort(split(label,'|')))=>idx for (label,idx) in new_masks)
    old_error=maximum(abs(table[cases[(old["specification"][i],old["scenario"][i])],
        mapped[Tuple(sort(split(old["corridors"][i],'|')))]]-parse(Float64,old["national_gain_pct"][i]))
        for i in eachindex(old["mask"]))
    @assert old_error<5e-9
    push!(crosschecks,(check="previous seven-corridor scores",observations=length(old["mask"]),max_error_pp=old_error))
    original_error=0.; original_checks=0
    for (j,r) in enumerate(c.runs)
        for (i,mask) in enumerate(masks)
            push!(scores,(;mask,main_13=mask<8192,r.specification,r.scenario,national_gain_pct=table[j,i],
                           max_log_market_residual=table[end,i]))
        end
        for (design,lastmask) in (("main_13",8191),("with_pilot_14",16383))
            ranking=sort(findall(<=(lastmask),masks);by=i->(-table[j,i],lens[i],masks[i]))
            best,next=ranking[1:2]
            for i in (best,next)
                model=applyroads(c.m,costs_for_mask(cache,masks[i],c.m.n))
                eq=equilibrium(model,c.shares,c.k,true;harvest=r.harvest,initial=c.bases[j])
                err=abs(national_gain(c.m,eq.logreal-c.bases[j].logreal)-table[j,i])
                @assert err<5e-9
                original_error=max(original_error,err)
                original_checks+=1
            end
            pilot=findall(i->masks[i]>=8192,ranking)
            push!(winners,(;design,r.specification,r.scenario,mask=masks[best],corridors=menu["corridors"][best],
                           length_m=lens[best],unused_m=1_000_000-lens[best],national_gain_pct=table[j,best],
                           runner_up_mask=masks[next],runner_up_gain_pct=table[j,next],
                           margin_pp=table[j,best]-table[j,next],feasible_portfolios=length(ranking),
                           best_with_pilot_mask=isempty(pilot) ? missing : masks[ranking[first(pilot)]],
                           best_with_pilot_gain_pct=isempty(pilot) ? missing : table[j,ranking[first(pilot)]]))
        end
    end
    push!(crosschecks,(check="original solver on winners and runners-up",observations=original_checks,max_error_pp=original_error))
    csv(joinpath(SECTION_RESULTS,"solver_checks.csv"),keys(first(crosschecks)),crosschecks)
    csv(joinpath(SECTION_RESULTS,"scores.csv"),keys(first(scores)),scores)
    csv(joinpath(SECTION_RESULTS,"winners.csv"),keys(first(winners)),winners)
    benchmark=readtable(joinpath(@__DIR__,"results","climate_summary.csv"))
    params=readtable(joinpath(@__DIR__,"results","summary.csv"))
    historical_full=col(params,"value")[only(findall(==("paving_welfare_gain_pct"),params["metric"]))]
    full=[historical_full;col(benchmark,"paving_gain_pct")]
    comparison=NamedTuple[]
    for (j,r) in enumerate(c.runs)
        main,pilot=winners[2j-1:2j]
        @assert pilot.national_gain_pct>=main.national_gain_pct
        push!(comparison,(;r.specification,r.scenario,main_mask=main.mask,sensitivity_mask=pilot.mask,
                main_gain_pct=main.national_gain_pct,sensitivity_gain_pct=pilot.national_gain_pct,
                sensitivity_minus_main_pp=pilot.national_gain_pct-main.national_gain_pct,
                main_change_from_historical_pp=main.national_gain_pct-winners[1].national_gain_pct,
                sensitivity_change_from_historical_pp=pilot.national_gain_pct-winners[2].national_gain_pct,
                pilot_in_sensitivity_winner=pilot.mask>=8192,full_network_gain_pct=full[j]))
    end
    csv(joinpath(SECTION_RESULTS,"comparison.csv"),keys(first(comparison)),comparison)
end

if abspath(PROGRAM_FILE)==@__FILE__
    length(ARGS)==2 || error("Usage: julia -t 3 section_search.jl RELEASE/data COST_CACHE")
    search(abspath(ARGS[1]),abspath(ARGS[2]))
end
