using DelimitedFiles, LinearAlgebra, Statistics, Printf
BLAS.set_num_threads(2)

function readtable(path)
    source=endswith(path,".gz") ? IOBuffer(read(`gzip -dc $path`)) : path
    rows, head=readdlm(source,',',String;header=true)
    Dict(name=>rows[:,j] for (j,name) in enumerate(vec(head)))
end
col(t,s)=parse.(Float64,t[s])
function readcost(path,ids)
    t=readtable(path)
    @assert t["receiving_ubigeo4"]==ids
    cost=hcat((col(t,id) for id in ids)...)
    @assert issymmetric(cost) && all(isfinite, cost) && all(cost .>= 1) && all(diag(cost) .== 1)
    cost
end
matrixcost(root,name,ids) = readcost(joinpath(root,"roads","matrices",name*".csv"),ids)
function market_costs(D,port,origins,importv,exportv)
    costs = D[:,origins]
    importv > 0 && (costs = hcat(costs,port))
    if exportv > 0
        # The foreign buyer can purchase only from domestic suppliers.
        border = importv > 0 ? vcat(port[origins],Inf) : port[origins]
        costs = vcat(costs,transpose(border))
    end
    costs
end
function road_change(baseline,paved)
    change = ones(size(baseline))
    finite = isfinite.(baseline)
    change[finite] = paved[finite] ./ baseline[finite]
    change
end
function prepare(root; paving_path=joinpath(root,"roads","matrices","pave.csv"))
    p=readtable(joinpath(root,"provinces.csv")); farm=readtable(joinpath(root,"province_crop_baseline.csv"))
    trade=readtable(joinpath(root,"international_prices_flows.csv"))
    survey=readtable(joinpath(root,"household_purchase_unit_values.csv.gz"))
    ids=p["ubigeo4"]; crops=sort(unique(farm["crop"])); n=length(ids); k=length(crops)
    ix=Dict(x=>i for (i,x) in enumerate(ids)); jx=Dict(x=>j for (j,x) in enumerate(crops))
    D=matrixcost(root,"baseline",ids); pave=readcost(paving_path,ids)
    ports=findall(==("True"),p["port_zhang_text"]); port=vec(minimum(D[:,ports];dims=2))
    portp=vec(minimum(pave[:,ports];dims=2))
    q=zeros(n,k); pf=zeros(n,k)
    for r in eachindex(farm["crop"])
        farm["positive_harvested_area"][r]=="True" || continue
        i=ix[farm["ubigeo4"][r]]; j=jx[farm["crop"][r]]
        q[i,j]=parse(Float64,farm["production_t"][r])/1000 # million kg
        pf[i,j]=parse(Float64,farm["farm_gate_soles_kg"][r])
    end
    output=q.*pf # million soles
    other=col(p,"va_per_worker_nonag").*col(p,"workers_nonag")/1000
    inc=other+vec(sum(output;dims=2)); bA=col(p,"food_expenditure_share"); pop=col(p,"population_weight")
    foodarea=bA.*inc; foodarea/=sum(foodarea)
    industrialarea=other/sum(other)
    # Each fifth province in the ordered census roster is held out. No
    # purchase prices enter crop sales, destination margins, or choice of split.
    holdout=[i%5==0 for i in 1:n]
    obs=[NamedTuple[] for _ in 1:k]
    for r in eachindex(survey["crop"])
        lines=parse(Int,survey["purchase_lines"][r]); lines>0 || continue
        uv=parse(Float64,survey["household_unit_value"][r])
        push!(obs[jx[survey["crop"][r]]],(;i=ix[survey["ubigeo4"][r]],year=parse(Int,survey["year"][r]),uv,lines))
    end
    markets=NamedTuple[]
    for (j,crop) in enumerate(crops)
        origins=findall(q[:,j].>0); sales=output[origins,j]; harvest=sum(q[:,j])
        r=findfirst(==(crop),trade["crop"]); known=trade["has_border_record"][r]=="True"
        value(field)=known ? parse(Float64,trade[field][r])/1000 : 0.
        importq=value("total_volumeM"); importv=value("total_value_lcuM")
        exportq=value("total_volumeX")
        exportv=exportq*sum(sales)/harvest   # farm-gate equivalent, common valuation of exports
        domestic=sum(sales)+importv-exportv
        @assert domestic>0 && 0<=exportq<harvest && (importq>0)==(importv>0)
        food=!isempty(obs[j]); spending=domestic.*(food ? foodarea : industrialarea)
        dest=copy(spending); prices=copy(pf[origins,j])
        if importv>0
            push!(sales,importv);push!(prices,importv/importq)
        end
        exportv>0 && push!(dest,exportv)
        dist=market_costs(D,port,origins,importv,exportv)
        change=road_change(dist,market_costs(pave,portp,origins,importv,exportv))
        push!(markets,(;crop,origins,sales,prices,dist,change,dest,food,obs=obs[j],
                       exportv,importv,known,domestic,share=spending./inc))
    end
    foodshare=sum(t.share for t in markets if t.food)
    @assert all(0 .< foodshare .< 1) && length(markets)==20
    (;ids,crops,n,k,output,other,inc,pop,holdout,markets,foodshare,ports)
end

# Entropy/gravity allocation of the historical spending margins. Origin
# attractiveness is free within crop; the common distance exponent is estimated.
function balance(t,kappa)
    kernel=t.dist.^(-kappa); kernel[.!isfinite.(t.dist)].=0.; attractiveness=ones(length(t.sales))
    for it in 1:12000
        den=kernel*attractiveness; purchases=t.dest./den
        implied=attractiveness.*(kernel'*purchases)
        gap=maximum(abs.(implied./t.sales .-1))
        if gap<2e-10
            return (kernel.*attractiveness')./den
        end
        attractiveness .*= t.sales./implied
        attractiveness ./= maximum(attractiveness)
    end
    error("Origin sales failed to balance for "*t.crop*" at kappa=$kappa")
end

# A purchase unit value is spending divided by kilograms. In a mixture of
# suppliers it is the harmonic mean of delivered prices under spending weights.
function unitvalues(t,pi,n)
    1 ./vec(sum(view(pi,1:n,:)./(view(t.dist,1:n,:).*t.prices');dims=2))
end

function score(m,kappa; rows=false)
    records=NamedTuple[]
    for t in m.markets
        t.food || continue
        # Estimate price gradients only where pooled surveys contain >=10 purchases.
        data=filter(o->o.lines>=10,t.obs)
        isempty(data) && continue
        predicted=log.(unitvalues(t,balance(t,kappa),m.n))
        for year in 2008:2011
            yr=filter(o->o.year==year,data)
            train=filter(o->!m.holdout[o.i],yr)
            isempty(train) && continue
            # Crop-year constants absorb common processing and retail price levels.
            margin=mean(log(o.uv)-predicted[o.i] for o in train)
            plain=mean(log(o.uv) for o in train)
            for o in yr
                push!(records,(;crop=t.crop,year,province=m.ids[o.i],held=m.holdout[o.i],
                               observed=log(o.uv),fitted=predicted[o.i]+margin,plain))
            end
        end
    end
    rows && return records
    train=filter(r->!r.held,records)
    mean((r.observed-r.fitted)^2 for r in train)
end

function estimate(m)
    grid=[0.,0.5,1.,2.,4.,8.,12.,20.,32.]
    loss=Float64[]
    for x in grid
        push!(loss,score(m,x));@printf("sourcing exponent %.3f  training MSE %.7f\n",x,last(loss));flush(stdout)
    end
    ix=argmin(loss)
    ix==length(grid) && error("Expand estimation grid; no upper bracket.")
    left=grid[max(ix-1,1)];right=grid[ix+1]
    ratio=(sqrt(5)-1)/2
    c=right-ratio*(right-left); d=left+ratio*(right-left)
    fc=score(m,c);fd=score(m,d)
    while right-left>0.002
        if fc<fd
            right,d,fd=d,c,fc;c=right-ratio*(right-left);fc=score(m,c)
        else
            left,c,fc=c,d,fd;d=left+ratio*(right-left);fd=score(m,d)
        end
    end
    x=(left+right)/2
    if loss[ix]<score(m,x)
        x=grid[ix]
    end
    x,grid,loss
end

function equilibrium(m,shares,kappa,paving; harvest=nothing, initial=nothing)
    logprices = initial === nothing ? [zeros(length(t.prices)) for t in m.markets] : copy.(initial.logprices)
    income = copy(initial === nothing ? m.inc : initial.income)
    index=zeros(m.n,m.k)
    # Factor CES weights into a fixed bilateral term and a changing producer-price term.
    kernels = paving ? [pi .* t.change.^(-kappa) for (pi,t) in zip(shares,m.markets)] : shares
    err=Inf; budgeterr=Inf; iterations=0
    for outer in 1:700
        receipts=zeros(m.n); err=0.
        for (j,t) in enumerate(m.markets)
            pi=shares[j]; x=logprices[j]; localcols=1:length(t.origins)
            endowment_value = t.sales[localcols]
            if harvest !== nothing
                endowment_value = endowment_value .* harvest[j]
            end
            spending=copy(t.dest)
            if t.food
                spending[1:m.n]=t.share.*income
            end
            for it in 1:100
                w=kernels[j].*transpose(exp.(-kappa .* x)); den=vec(sum(w;dims=2)); w./=den
                domestic=view(w,:,localcols)
                demand=domestic'*spending
                supply=endowment_value.*exp.(x[localcols])
                excess=supply-demand; residual=maximum(abs.(excess./supply))
                if residual<2e-11
                    if kappa == 0
                        changes = paving ? log.(t.change) .+ transpose(x) : transpose(x)
                        index[:,j] = vec(sum(pi .* changes;dims=2))[1:m.n]
                    else
                        index[:,j] = -log.(den[1:m.n])/kappa
                    end
                    receipts[t.origins]+=supply
                    err=max(err,residual)
                    break
                end
                it==100 && error("Crop equilibrium failed for "*t.crop)
                # Derivative of value supply minus CES demand in log producer prices.
                J=Diagonal(supply.+kappa.*demand)-kappa.*(domestic'*(spending.*domestic))
                dx=cholesky(Symmetric(J))\excess
                x[localcols]-=dx*min(1.,0.5/max(norm(dx,Inf),1e-12))
            end
        end
        target=m.other+receipts;budgeterr=maximum(abs.(target./income.-1))
        iterations=outer
        budgeterr<3e-11 && break
        income=target
        outer==700 && error("Regional incomes failed to converge")
    end
    logreal=log.(income./m.inc)
    for (j,t) in enumerate(m.markets)
        if t.food
            logreal-=t.share.*index[:,j]
        end
    end
    (;logprices,income,index,logreal,err,budgeterr,iterations)
end
