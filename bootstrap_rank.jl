include("bootstrap_fit.jl")
using Serialization

const FIXED = [6215,7235,6467]  # PE-08B winner and the otherwise identical PE-38 and PE-34E swaps

function recalibrate(c,k)
    shares = [balance(t,k) for t in c.m.markets]
    bases = [equilibrium(c.m,shares,k,false; harvest=r.harvest, initial=c.bases[j]) for (j,r) in enumerate(c.runs)]
    merge(c,(;k,shares,bases))
end

function sweep(c,k,masks,cache)
    z = recalibrate(c,k)
    g = Matrix{Float64}(undef,length(z.runs),length(masks))
    workers = Threads.nthreads()
    Threads.@threads :static for worker in 1:workers
        w = workspace(z)
        for i in worker:workers:length(masks)
            if masks[i]==0
                g[:,i] .= 0
            else
                value,err = solve_batch!(w,z,costs_for_mask(cache,masks[i],c.m.n))
                @assert err < 1e-11
                g[:,i] .= value
            end
        end
    end
    g
end

function anchor_scores(root,cache,scratch; validation_only=false)
    BLAS.set_num_threads(1)
    c = calibration(root)
    _,masks = menu_and_checks()
    draws = readtable(joinpath(BOOT,"draws.csv"))
    ks = col(draws,"kappa")[2:end]
    lo,hi = extrema(ks)
    # More nodes in the longer upper interval. The published estimate is an existing exact sweep.
    knots = [lo,hi,(c.k+hi)/2,(lo+c.k)/2,c.k+(hi-c.k)/4,c.k+3*(hi-c.k)/4,
             lo+(c.k-lo)/4,lo+3*(c.k-lo)/4]
    mkpath(scratch)
    ordered = sort(ks)
    audits = ordered[round.(Int, 1 .+ [.1,.9].*(length(ordered)-1))]
    @assert isempty(intersect(knots,audits))
    jobs = [(k=k, kind="audit") for k in audits]
    if !validation_only
        prepend!(jobs, [(;k,kind="sweep") for k in knots])
    end
    # Never reuse a numerical checkpoint after its calibration, road inputs or sweep code changes.
    signature = (basename(score_directory(root,cache)), bytes2hex(open(sha256,@__FILE__)),
                 bytes2hex(open(sha256,joinpath(BOOT,"draws.csv"))))
    for (k,kind) in jobs
        path = joinpath(scratch,"$kind-$k.jls")
        if isfile(path)
            prior = deserialize(path)
            if hasproperty(prior,:signature) && prior.signature == signature && prior.masks == masks
                continue
            end
        end
        println("Starting exhaustive $kind at kappa=$k");flush(stdout)
        g = sweep(c,k,masks,cache)
        serialize(path*".part",(;k,masks,g,signature))
        mv(path*".part",path;force=true)
        println("Finished exhaustive $kind at kappa=$k");flush(stdout)
    end
end

if abspath(PROGRAM_FILE)==@__FILE__
    length(ARGS)==3 || error("Usage: julia -t 4 bootstrap_rank.jl RELEASE/data COST_CACHE NEW_SCRATCH")
    anchor_scores(abspath.(ARGS)...)
end
