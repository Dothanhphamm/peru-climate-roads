include("bootstrap_rank.jl")

# A common log-income reference cancels when dividing a road outcome by its own-climate control.
# The reference solution also supplies a warm start. All markets clear at the draw's own kappa.
function direct_scores(c,k,roads)
    shares = [balance(t,k) for t in c.m.markets]
    z = merge(c,(;k,shares))
    w = workspace(z)
    base,_ = solve_batch!(w,z,c.D)
    gain = Matrix{Float64}(undef,length(base),length(roads))
    for (i,D) in enumerate(roads)
        road,_ = solve_batch!(w,z,D)
        gain[:,i] .= (road .- base) ./ (1 .+ base ./ 100)
    end
    gain
end

function pairwise(root,cache)
    BLAS.set_num_threads(1)
    c = calibration(root)
    draws = readtable(joinpath(BOOT,"draws.csv"))
    ks = sort(unique(col(draws,"kappa")))
    @assert minimum(ks)>0 "The batch solver requires the original log-limit solver at kappa = 0"
    roads = [costs_for_mask(cache,m,c.m.n) for m in FIXED]
    values = Array{Float64}(undef,length(c.runs),length(FIXED),length(ks))
    Threads.@threads :static for h in eachindex(ks)
        values[:,:,h] = direct_scores(c,ks[h],roads)
    end
    # Independent Newton solver on both support endpoints and the unweighted estimate.
    checks = NamedTuple[]
    for k in (first(ks), c.k, last(ks))
        z = recalibrate(c,k)
        h = searchsortedfirst(ks,k)
        for (i,D) in enumerate(roads), (j,r) in enumerate(c.runs)
            net = applyroads(c.m,D)
            q = equilibrium(net,z.shares,k,true; harvest=r.harvest,initial=z.bases[j])
            original = national_gain(c.m,q.logreal-z.bases[j].logreal)
            err = abs(original-values[j,i,h])
            @assert err<5e-9
            push!(checks,(;kappa=k,mask=FIXED[i],r.specification,r.scenario,abs_error_pp=err))
        end
    end
    rows = [(;kappa=k,r.specification,r.scenario,pe08b_gain_pct=values[j,1,h],pe38_gain_pct=values[j,2,h],
             pe34e_gain_pct=values[j,3,h],gap38_pp=values[j,1,h]-values[j,2,h],
             gap34e_pp=values[j,1,h]-values[j,3,h]) for (h,k) in enumerate(ks) for (j,r) in enumerate(c.runs)]
    csv(joinpath(BOOT,"direct_comparisons.csv"),keys(first(rows)),rows)
    csv(joinpath(BOOT,"newton_checks.csv"),keys(first(checks)),checks)
    println("Verified $(length(rows)) case/parameter comparisons and $(length(checks)) independent Newton checks.")
end
if abspath(PROGRAM_FILE)==@__FILE__
    length(ARGS)==2 || error("Usage: julia -t 4 bootstrap_pairwise.jl RELEASE/data COST_CACHE")
    pairwise(abspath.(ARGS)...)
end
