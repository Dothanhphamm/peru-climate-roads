include("bootstrap_pairwise.jl")

function archived_scores(masks,cases)
    t = readtable(joinpath(SECTION_RESULTS,"scores.csv"))
    out = zeros(length(cases),length(masks))
    for (j,(spec,scenario)) in enumerate(cases)
        ix = (t["specification"].==spec) .& (t["scenario"].==scenario)
        @assert parse.(Int,t["mask"][ix])==masks
        out[j,:] .= col(t,"national_gain_pct")[ix]
    end
    out
end

# Four adjacent kappa values, including the brackets on both sides of x.
function interpolate(knots,panels,x)
    i = clamp(searchsortedlast(knots,x)-1,1,length(knots)-3)
    inds = i:i+3
    out = zeros(size(panels[i]))
    for a in inds
        weight = prod((x-knots[b])/(knots[a]-knots[b]) for b in inds if b!=a)
        @. out += weight*panels[a]
    end
    out
end

function rank_at_kappa(k, p)
    (;c, cache, masks, fixed, lengths, cases, both, exact, knots, panels, buffer) = p
    initial = interpolate(knots,panels,k)
    contenders = Set(fixed)
    for j in eachindex(cases), ix in both
        g = view(initial,j,ix)
        # Protect both first and second place, including near ties for runner-up.
        cutoff = partialsort(g,2;rev=true)-buffer[j]
        union!(contenders,ix[findall(>=(cutoff),g)])
    end
    extra = sort(collect(setdiff(contenders,fixed)))
    full = copy(initial)
    for (j,(spec,scenario)) in enumerate(cases)
        values = exact[(k,spec,scenario)]
        full[j,fixed] = values .- values[1]
    end
    if !isempty(extra)
        roads = [costs_for_mask(cache,masks[i],c.m.n) for i in extra]
        additional = direct_scores(c,k,roads)
        for (j,(spec,scenario)) in enumerate(cases)
            full[j,extra] .= additional[j,:] .- exact[(k,spec,scenario)][1]
        end
    end
    shortlist = sort(collect(contenders))
    checked_error = maximum(abs.(full[:,shortlist]-initial[:,shortlist]);dims=2)
    rows = NamedTuple[]
    for (j,(specification,scenario)) in enumerate(cases), (design,ix) in zip(("main_13","with_pilot_14"),both)
        # The entire menu participates in sorting; require a direct solution for the top two.
        top = partialsortperm(ix,1:2;by=i->(-full[j,i],lengths[i],masks[i]))
        a,b = ix[top[1]],ix[top[2]]
        @assert a in contenders && b in contenders
        @assert checked_error[j] < buffer[j]/2
        push!(rows,(;specification,scenario,design,winner=masks[a],runner_up=masks[b],
            margin_pp=full[j,a]-full[j,b],reference_regret_pp=full[j,a],
            gap38_pp=-full[j,fixed[2]],gap34e_pp=-full[j,fixed[3]],
            directly_scored=length(contenders),screen_pp=buffer[j],max_contender_gap_error_pp=checked_error[j]))
    end
    @assert length(rows)==2length(cases) && allunique([(r.specification,r.scenario,r.design) for r in rows])
    rows
end

function report(root,cache,scratch)
    BLAS.set_num_threads(1)
    c = calibration(root)
    cases = [(r.specification,r.scenario) for r in c.runs]
    menu,masks = menu_and_checks()
    position = Dict(m=>i for (i,m) in enumerate(masks))
    lengths = parse.(Int,menu["length_m"])
    main = findall(<(8192),masks)
    both = (main,eachindex(masks))
    fixed = [position[m] for m in FIXED]
    draws = readtable(joinpath(BOOT,"draws.csv"))
    draw_k = col(draws,"kappa")
    @assert draw_k[1] == c.k && parse.(Int,draws["draw"]) == collect(0:length(draw_k)-1)
    ks = sort(unique(draw_k))
    loaded = [deserialize(f) for f in readdir(scratch;join=true) if startswith(basename(f),"sweep-") && endswith(f,".jls")]
    @assert all(a -> a.masks==masks && all(isfinite,a.g), loaded)
    loaded = [(k=a.k,masks=a.masks,g=a.g) for a in loaded]
    push!(loaded,(k=c.k,masks=masks,g=archived_scores(masks,cases)))
    sort!(loaded;by=a->a.k)
    knots = [a.k for a in loaded]
    @assert length(knots)==9 && allunique(knots) && extrema(knots)==extrema(ks)
    # Work in gaps to PE-08B. This removes shifts in the welfare level shared by many plans.
    panels = [a.g .- a.g[:,fixed[1]] for a in loaded]
    checks = NamedTuple[]
    maxerr = zeros(length(cases))
    for i in 2:length(knots)-1
        use = eachindex(knots) .!= i
        approx = interpolate(knots[use],panels[use],knots[i])
        for (j,(spec,scenario)) in enumerate(cases)
            err = maximum(abs.(approx[j,:]-panels[i][j,:]))
            maxerr[j] = max(maxerr[j],err)
            for (design,ix) in zip(("main_13","with_pilot_14"),both)
                direct = ix[argmax(panels[i][j,ix])]
                estimated = ix[argmax(approx[j,ix])]
                push!(checks,(;validation="omitted_grid_node",kappa=knots[i],specification=spec,scenario,design,
                       max_gap_error_pp=maximum(abs.(approx[j,ix]-panels[i][j,ix])),
                       exact_winner=masks[direct],interpolated_winner=masks[estimated]))
            end
        end
    end
    # If each approximated gap is off by e, the ranking margin may be off by 2e.
    # Use four times the largest observed omitted-node error; this is an empirical screen.
    buffer = max.(4 .* maxerr, 1e-5)
    writeout(name,rows) = csv(joinpath(BOOT,name*".csv"),keys(first(rows)),rows)
    audit = [deserialize(f) for f in readdir(scratch;join=true) if startswith(basename(f),"audit-") && endswith(f,".jls")]
    @assert length(audit)==2 && all(a->a.masks==masks && a.k in ks && !(a.k in knots),audit)
    for a in audit
        pred = interpolate(knots,panels,a.k)
        gaps = a.g .- a.g[:,fixed[1]]
        for (j,(spec,scenario)) in enumerate(cases), (design,ix) in zip(("main_13","with_pilot_14"),both)
            best = ix[argmax(gaps[j,ix])]
            top = ix[argmax(pred[j,ix])]
            @assert pred[j,top]-pred[j,best] <= buffer[j]
            push!(checks,(;validation="off_grid_bootstrap_draw",kappa=a.k,specification=spec,scenario,design,
                max_gap_error_pp=maximum(abs.(pred[j,ix]-gaps[j,ix])),
                exact_winner=masks[best],interpolated_winner=masks[top]))
        end
    end
    writeout("grid_checks",checks)
    direct = readtable(joinpath(BOOT,"direct_comparisons.csv"))
    exact = Dict((parse(Float64,direct["kappa"][i]),direct["specification"][i],direct["scenario"][i]) =>
                 [parse(Float64,direct[field][i]) for field in ("pe08b_gain_pct","pe38_gain_pct","pe34e_gain_pct")]
                 for i in eachindex(direct["kappa"]))
    @assert length(exact) == length(ks)*length(cases)
    # Re-solve the union of close competitors across both menus and all cases at the actual draw estimate.
    rankings = Vector{Vector{NamedTuple}}(undef,length(ks))
    inputs = (;c,cache,masks,fixed,lengths,cases,both,exact,knots,panels,buffer)
    Threads.@threads :static for h in eachindex(ks)
        rankings[h] = rank_at_kappa(ks[h],inputs)
    end
    rows = [(;draw=d-1,kappa=k,r...) for (d,k) in enumerate(draw_k) for r in rankings[searchsortedfirst(ks,k)]]
    @assert length(rows)==length(draw_k)*length(cases)*2
    for a in audit, r in rankings[searchsortedfirst(ks,a.k)]
        j = only(findall(==((r.specification,r.scenario)),cases))
        ix = r.design=="main_13" ? main : eachindex(masks)
        exact_order = partialsortperm(a.g[j,ix],1:2;rev=true)
        @assert (r.winner,r.runner_up)==Tuple(masks[ix[exact_order]])
    end
    writeout("draw_rankings",rows)
    tol = 1e-8
    summary = NamedTuple[]
    for (specification,scenario) in cases, design in ("main_13","with_pilot_14")
        v = filter(r->r.draw>0 && (r.specification,r.scenario,r.design)==(specification,scenario,design),rows)
        @assert length(v)==length(draw_k)-1 && allunique([r.draw for r in v])
        gap38 = getproperty.(v,:gap38_pp)
        gap34 = getproperty.(v,:gap34e_pp)
        q38 = quantile(gap38,[.025,.5,.975])
        q34 = quantile(gap34,[.025,.5,.975])
        push!(summary,(;specification,scenario,design,draws=length(v),
            pe08b_beats_pe38=count(>(tol),gap38),ties_pe38=count(x->abs(x)<=tol,gap38),
            pe08b_beats_pe34e=count(>(tol),gap34),ties_pe34e=count(x->abs(x)<=tol,gap34),
            pe08b_beats_both=count(i->min(gap38[i],gap34[i])>tol,eachindex(v)),
            pe08b_unique_first=count(r->r.winner==FIXED[1] && r.margin_pp>tol,v),
            top_ties=count(r->r.margin_pp<=tol,v),
            gap38_p025_pp=q38[1],gap38_median_pp=q38[2],gap38_p975_pp=q38[3],
            gap34e_p025_pp=q34[1],gap34e_median_pp=q34[2],gap34e_p975_pp=q34[3]))
    end
    writeout("summary",summary)
    climate_label = Dict("historical"=>"Historical","RCP2.6_early"=>"Early RCP2.6",
                         "RCP6.0_early"=>"Early RCP6.0","RCP8.5_late"=>"Late RCP8.5")
    yield_label = Dict("historical"=>"Common","paired_low_input"=>"Paired","supplemented_low_input"=>"Supplemented")
    open(joinpath(@__DIR__,"paper","bootstrap_table.tex"),"w") do io
        for (spec,sc) in cases
            mainrow,pilotrow = filter(r->r.specification==spec && r.scenario==sc,summary)
            cells = (climate_label[sc],yield_label[spec],mainrow.pe08b_beats_pe38,mainrow.pe08b_beats_pe34e,
                     mainrow.pe08b_unique_first,pilotrow.pe08b_unique_first)
            println(io,join(cells," & "), " ", Char(92),Char(92))
        end
    end
    # Export the fully solved knots so a reader can audit the global menu and interpolation checks.
    path = joinpath(BOOT,"equilibrium_grid.csv.gz")
    open(pipeline(`gzip -n -c`;stdout=path),"w") do io
        println(io,"kappa,mask,",join((s*"_"*r for (s,r) in cases),","))
        for a in loaded, i in eachindex(masks)
            println(io,join((a.k,masks[i],a.g[:,i]...),","))
        end
    end
    println("Completed ",length(rows)," ranking rows; screen buffers (pp) ",buffer)
end
if abspath(PROGRAM_FILE)==@__FILE__
    length(ARGS)==3 || error("Usage: julia -t 4 bootstrap_report.jl RELEASE/data COST_CACHE SCRATCH")
    report(abspath.(ARGS)...)
end
