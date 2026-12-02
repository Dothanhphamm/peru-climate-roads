include("section_search.jl")

const NEAR_RESULTS = joinpath(SECTION_RESULTS, "near_optimal")
const RETENTION = (99.5, 99.0, 98.0, 95.0)

function save_rows(name, rows)
    csv(joinpath(NEAR_RESULTS, name * ".csv"), keys(first(rows)), rows)
end

function classify_portfolios()
    menu, masks = menu_and_checks()
    lengths = Dict(zip(masks, parse.(Int, menu["length_m"])))
    labels = Dict(zip(masks, menu["corridors"]))
    candidates = readtable(joinpath(SECTION_RESULTS, "candidates.csv"))
    bits = 1 .<< parse.(Int, candidates["bit"])
    @assert bits == [1 << i for i in 0:13]
    pilot = last(bits)
    scores = readtable(joinpath(SECTION_RESULTS, "scores.csv"))
    cases = collect(zip(scores["specification"], scores["scenario"]))
    expected = [("historical", "historical"); [(s, r) for (s, _) in CLIMATE_SPECIFICATIONS for r in CLIMATE_SCENARIOS]]
    @assert Set(cases) == Set(expected)
    score_masks = parse.(Int, scores["mask"])
    gains = col(scores, "national_gain_pct")
    @assert all(isfinite, gains) && maximum(col(scores, "max_log_market_residual")) < 1e-11
    @assert parse.(Bool, scores["main_13"]) == iszero.(score_masks .& pilot)
    summary, roster, roads, consensus = NamedTuple[], NamedTuple[], NamedTuple[], NamedTuple[]
    for (design, eligible) in (("main_13", filter(m -> iszero(m & pilot), masks)), ("with_pilot_14", masks))
        sets = Dict(t => Set{Int}[] for t in RETENTION)
        for (specification, scenario) in expected
            rows = findall(==((specification, scenario)), cases)
            @assert sort(score_masks[rows]) == masks
            value = Dict(zip(score_masks[rows], gains[rows]))
            ranked = sort(eligible; by=m -> (-value[m], lengths[m], m))
            best = value[first(ranked)]
            @assert best > 0 && value[0] == 0
            key = (; design, specification, scenario)
            for t in RETENTION
                qualifying = filter(m -> value[m] >= (t / 100) * best, ranked)
                push!(sets[t], Set(qualifying))
                push!(summary, (; key..., retention_pct=t, feasible=length(eligible),
                                  qualifying=length(qualifying), best_gain_pct=best, cutoff_gain_pct=(t/100)*best,
                                  shortest_m=minimum(lengths[m] for m in qualifying),
                                  longest_m=maximum(lengths[m] for m in qualifying)))
                for (i, bit) in enumerate(bits)
                    bit == pilot && design == "main_13" && continue
                    n = count(m -> !iszero(m & bit), qualifying)
                    push!(roads, (; key..., retention_pct=t, corridor=candidates["corridor"][i],
                                    including=n, qualifying=length(qualifying), in_every_plan=n==length(qualifying)))
                end
            end
            for (rank, m) in enumerate(ranked)
                value[m] >= (minimum(RETENTION)/100) * best || break
                push!(roster, (; key..., rank, mask=m, length_m=lengths[m], corridors=labels[m],
                                 gain_pct=value[m], opportunity_cost_pp=best-value[m],
                                 retained_pct=100*(value[m]/best), qualifies_99=value[m] >= 0.99*best))
            end
        end
        for t in RETENTION
            common = sort(collect(intersect(sets[t]...)))
            any_case = union(sets[t]...)
            common_bits = reduce(&, any_case)
            core = candidates["corridor"][.!iszero.(bits .& common_bits)]
            push!(consensus, (; design, retention_pct=t, plans_in_every_case=length(common),
                                plans_in_any_case=length(any_case), all_case_masks=join(common,"|"),
                                sections_in_every_qualifying_plan_in_every_case=join(core,"|")))
        end
    end
    mkpath(NEAR_RESULTS)
    for (name, rows) in (("thresholds", summary), ("portfolios", roster), ("road_inclusion", roads),
                         ("across_climates", consensus))
        save_rows(name, rows)
    end
    roster
end

function province_comparison(root, cache, roster)
    BLAS.set_num_threads(1)
    cal = calibration(root)
    meta = readtable(joinpath(root, "provinces.csv"))
    @assert meta["ubigeo4"] == cal.m.ids && length(unique(cal.m.ids)) == 194
    # Solve each main-design 99% alternative in every case, even where it falls outside the band.
    main = filter(r -> r.design == "main_13", roster)
    selected = sort(unique([r.mask for r in main if r.qualifies_99]))
    rows, totals = NamedTuple[], NamedTuple[]
    case_scores = readtable(joinpath(SECTION_RESULTS, "scores.csv"))
    for (j, run) in enumerate(cal.runs)
        key = (; run.specification, run.scenario)
        ranked = filter(r -> r.specification == key.specification && r.scenario == key.scenario, main)
        reference = only(r.mask for r in ranked if r.rank == 1)
        case_rows = findall(i -> case_scores["specification"][i] == key.specification &&
                                  case_scores["scenario"][i] == key.scenario, eachindex(case_scores["mask"]))
        score = Dict(zip(parse.(Int, case_scores["mask"][case_rows]), parse.(Float64, case_scores["national_gain_pct"][case_rows])))
        effects = Dict{Int,Vector{Float64}}()
        for m in selected
            network = applyroads(cal.m, costs_for_mask(cache, m, cal.m.n))
            eq = equilibrium(network, cal.shares, cal.k, true; harvest=run.harvest, initial=cal.bases[j])
            @assert eq.err < 2e-11 && eq.budgeterr < 3e-11
            loggain = eq.logreal - cal.bases[j].logreal
            @assert abs(national_gain(cal.m, loggain) - score[m]) < 5e-9
            effects[m] = 100 .* expm1.(loggain)
        end
        for m in selected
            gain = effects[m]
            diff = gain - effects[reference]
            tol = 1e-8 # percentage points, same sign convention as the existing provincial results
            better = diff .> tol
            worse = diff .< -tol
            high, low = argmax(diff), argmin(diff)
            common = (; key..., mask=m, reference_mask=reference, qualifies_99=score[m] >= .99*score[reference])
            push!(totals, (; common..., national_gain_pct=score[m], opportunity_cost_pp=score[reference]-score[m],
                            gaining_vs_existing=count(>(tol), gain), losing_vs_existing=count(<(-tol), gain),
                            better_than_winner=count(better), worse_than_winner=count(worse),
                            tied_with_winner=count(.!(better .| worse)), better_population_pct=100sum(cal.m.pop[better]),
                            largest_advantage_province=m==reference ? "" : meta["province"][high], largest_advantage_pp=diff[high],
                            largest_disadvantage_province=m==reference ? "" : meta["province"][low], largest_disadvantage_pp=diff[low]))
            for i in eachindex(gain)
                push!(rows, (; common..., ubigeo4=cal.m.ids[i], department=meta["department"][i],
                               province=meta["province"][i], population_weight=cal.m.pop[i],
                               gain_vs_existing_pct=gain[i], difference_from_winner_pp=diff[i]))
            end
        end
    end
    save_rows("province_comparison", rows)
    save_rows("distribution_summary", totals)
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (0,2) || error("Usage: julia near_optimal.jl [RELEASE/data COST_CACHE]")
    roster = classify_portfolios()
    length(ARGS) == 2 && province_comparison(abspath(ARGS[1]), abspath(ARGS[2]), roster)
end
