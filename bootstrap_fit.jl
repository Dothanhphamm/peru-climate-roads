include("section_search.jl")
using Random
const BOOT = joinpath(@__DIR__, "results", "block_bootstrap")
const BOOT_SEED = 20261201

function bootstrap_fit(root; draws=999)
    BLAS.set_num_threads(1)
    m = prepare(root)
    provinces = readtable(joinpath(root, "provinces.csv"))
    department = Dict(zip(provinces["ubigeo4"], provinces["department_id"]))
    sample = filter(r -> !r.held, score(m, 1.0; rows=true))
    blocks = sort(unique([department[r.province] for r in sample]))
    groups = unique([(r.crop, r.year) for r in sample])
    bi = [findfirst(==(department[r.province]), blocks) for r in sample]
    gi = [findfirst(==((r.crop,r.year)), groups) for r in sample]
    nb, ng = length(blocks), length(groups)
    counts = zeros(Int, ng, nb)
    for (g,b) in zip(gi,bi)
        counts[g,b] += 1
    end
    # Draw whole departments. Crop-year intercepts are profiled anew using row multiplicities.
    rng = MersenneTwister(BOOT_SEED)
    weights = zeros(Int, nb, draws+1)
    weights[:,1] .= 1
    for d in 2:draws+1, b in rand(rng, 1:nb, nb)
        weights[b,d] += 1
    end
    totals = counts * weights
    sizes = vec(sum(totals; dims=1))
    # Cache block sufficient statistics at the exponent values shared by the golden searches.
    cache = Dict{Float64,Tuple{Matrix{Float64},Vector{Float64}}}()
    function stats(k)
        get!(cache,k) do
            firsts = zeros(ng,nb)
            squares = zeros(nb)
            idx = 0
            for t in m.markets
                t.food || continue
                predicted = log.(unitvalues(t, balance(t,k), m.n))
                for year in 2008:2011, o in t.obs
                    o.year == year && o.lines >= 10 && !m.holdout[o.i] || continue
                    idx += 1
                    # The same crop/year/province order as score(m,k; rows=true).
                    r = sample[idx]
                    @assert r.province == m.ids[o.i] && r.year == year && r.crop == t.crop
                    residual = log(o.uv) - predicted[o.i]
                    firsts[gi[idx],bi[idx]] += residual
                    squares[bi[idx]] += residual^2
                end
            end
            @assert idx == length(sample)
            firsts,squares
        end
    end
    function loss(k,d)
        firsts,squares = stats(k)
        weights_d = view(weights,:,d)
        sums = firsts*weights_d
        (dot(squares,weights_d) - sum(sums[g]^2/totals[g,d] for g in 1:ng if totals[g,d]>0))/sizes[d]
    end
    function fit(d)
        grid = [0.,0.5,1.,2.,4.,8.,12.,20.,32.]
        losses = [loss(k,d) for k in grid]
        j = argmin(losses)
        j < length(grid) || error("Upper estimation bracket exhausted at draw $d")
        lo,hi = grid[max(1,j-1)],grid[j+1]
        phi = (sqrt(5)-1)/2
        a,b = hi-phi*(hi-lo),lo+phi*(hi-lo)
        fa,fb = loss(a,d),loss(b,d)
        while hi-lo > .002
            if fa < fb
                hi,b,fb = b,a,fa
                a = hi-phi*(hi-lo)
                fa = loss(a,d)
            else
                lo,a,fa = a,b,fb
                b = lo+phi*(hi-lo)
                fb = loss(b,d)
            end
        end
        k = (lo+hi)/2
        losses[j] < loss(k,d) ? grid[j] : k
    end
    mkpath(BOOT)
    roster = [(department_id=b,training_provinces=length(unique([r.province for r in sample if department[r.province]==b])),
               training_rows=sum(counts[:,i])) for (i,b) in enumerate(blocks)]
    csv(joinpath(BOOT,"blocks.csv"), keys(first(roster)), roster)
    @assert abs(loss(1.0,1)-score(m,1.0)) < 1e-12
    fitted = [fit(d) for d in 1:draws+1]
    summary = readtable(joinpath(@__DIR__,"results","summary.csv"))
    k0 = only(col(summary,"value")[summary["metric"].=="sourcing_exponent"])
    @assert abs(fitted[1]-k0)<1e-8
    # Cross-check sufficient statistics against literal repeated observations for three draws.
    for d in (2, 1 + draws ÷ 2, draws + 1)
        k = fitted[d]
        raw = filter(r -> !r.held, score(m,k;rows=true))
        groupsums = [Float64[] for _ in groups]
        for (i,r) in enumerate(raw), copy in 1:weights[bi[i],d]
            push!(groupsums[gi[i]],r.observed-r.fitted)
        end
        brute = sum(sum(abs2, a .- mean(a)) for a in groupsums if !isempty(a))/sizes[d]
        @assert abs(brute-loss(k,d)) < 1e-12
    end
    csv(joinpath(BOOT,"draws.csv"),["draw","kappa","elasticity","training_rows","distinct_blocks","block_multiplicities"],
        ((d-1,k,1+k,sizes[d],count(>(0),weights[:,d]),join(weights[:,d],"|")) for (d,k) in enumerate(fitted)))
    println("Blocks=$nb, prices=$(length(sample)), unique exponents=$(length(unique(fitted))), range=$(extrema(fitted)), sigma percentiles=",quantile(1 .+ fitted[2:end],[.025,.5,.975]))
end

if abspath(PROGRAM_FILE)==@__FILE__
    length(ARGS)==1 || error("Usage: julia bootstrap_fit.jl RELEASE/data")
    bootstrap_fit(abspath(ARGS[1]))
end
