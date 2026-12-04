include("run.jl")

function validate_holdout(input, output)
    prices = readtable(input)
    held_out = prices["held_out"] .== "true"
    any(held_out) || error("No held-out predictions in $input")
    province = prices["ubigeo4"][held_out]
    department = first.(province, 2)
    crop = prices["crop"][held_out]
    observed = col(prices, "observed_log_unit_value")[held_out]
    model_error = (observed .- col(prices, "predicted_log_unit_value")[held_out]).^2
    benchmark_error = (observed .- col(prices, "crop_year_only_prediction")[held_out]).^2

    function summarize(sample, group, keep)
        model_rmse = sqrt(mean(model_error[keep]))
        benchmark_rmse = sqrt(mean(benchmark_error[keep]))
        return (sample, group, count(keep), length(unique(province[keep])),
                length(unique(department[keep])), model_rmse, benchmark_rmse,
                100 * (1 - model_rmse / benchmark_rmse))
    end

    rows = [summarize("pooled", "all", trues(length(observed)))]
    for name in sort(unique(crop))
        push!(rows, summarize("crop", name, crop .== name))
    end
    for code in sort(unique(department))
        push!(rows, summarize("omit_department", code, department .!= code))
    end
    header = ("sample", "group", "observations", "provinces", "departments",
              "model_rmse", "benchmark_rmse", "reduction_pct")
    csv(output, header, rows)
end

if abspath(PROGRAM_FILE) == @__FILE__
    results = joinpath(@__DIR__, "results")
    validate_holdout(joinpath(results, "unit_value_fit.csv"),
                     joinpath(results, "holdout_validation.csv"))
end
