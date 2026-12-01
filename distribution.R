#!/usr/bin/env Rscript

suppressPackageStartupMessages(library(sf))

args <- commandArgs(trailingOnly = TRUE)
release <- if (length(args)) args[[1]] else "peru-climate-roads"
file_arg <- grep("^--file=", commandArgs(), value = TRUE)
project <- dirname(normalizePath(sub("^--file=", "", file_arg)))
results <- file.path(project, "results")
figures <- file.path(project, "figures")

read_results <- function(name) {
  read.csv(file.path(results, name), colClasses = c(ubigeo4 = "character"))
}

boundary <- file.path(release, "maps", "provinces.geojson.gz")
if (!file.exists(boundary)) {
  stop("Extract the v1.0.0 data release or pass its directory to distribution.R.")
}
provinces <- st_read(paste0("/vsigzip/", normalizePath(boundary)), quiet = TRUE)
provinces <- st_transform(provinces, "+proj=laea +lat_0=-9 +lon_0=-75 +datum=WGS84 +units=m")
ids <- provinces$ubigeo4
historical <- read_results("province_welfare.csv")
future <- read_results("climate_province_welfare.csv")
national <- read.csv(file.path(results, "climate_summary.csv"))
scenario_labels <- c("RCP2.6_early" = "RCP2.6 early",
                     "RCP6.0_early" = "RCP6.0 early",
                     "RCP8.5_late" = "RCP8.5 late")
period_labels <- c("2011–2040", "2011–2040", "2070–2099")
assumption_labels <- c("paired_low_input" = "Paired low-input",
                        "supplemented_low_input" = "Supplemented low-input")
tie <- 1e-8

align <- function(data) {
  stopifnot(!anyDuplicated(data$ubigeo4), setequal(data$ubigeo4, ids))
  data[match(ids, data$ubigeo4), , drop = FALSE]
}

classify <- function(gain) {
  ifelse(abs(gain) <= tie, "tie", ifelse(gain > 0, "gain", "lose"))
}

stopifnot(length(ids) == 194L, !anyDuplicated(ids), !any(st_is_empty(provinces)),
          length(unique(future$specification)) == length(assumption_labels),
          length(unique(future$scenario)) == length(scenario_labels))
historical <- align(historical)
base_gain <- historical$real_income_change_pct
weights <- historical$population_weight
stopifnot(all(is.finite(base_gain)), all(weights > 0), abs(sum(weights) - 1) < 1e-10)
base_status <- classify(base_gain)
groups <- list()
for (assumption in names(assumption_labels)) {
  groups[[assumption]] <- lapply(names(scenario_labels), function(scenario) {
    d <- align(future[future$specification == assumption & future$scenario == scenario, ])
    stopifnot(all(is.finite(d$paving_gain_pct)), all(abs(d$population_weight - weights) < 1e-12),
              all(abs(d$historical_paving_gain_pct - base_gain) < 1e-9),
              all(abs(d$paving_gain_pct - base_gain - d$paving_gain_change_pp) < 1e-9),
              identical(classify(d$paving_gain_pct), d$paving_status),
              identical(base_status, d$historical_paving_status))
    d
  })
}

population_quantile <- function(values, probability) {
  order <- order(values)
  values[order][which(cumsum(weights[order]) >= probability)[1]]
}

summarize <- function(assumption, scenario, gain) {
  delta <- gain - base_gain
  status <- classify(gain)
  data.frame(
    specification = assumption, scenario = scenario,
    model_provinces = length(gain),
    national_paving_gain_pct = 100 * expm1(sum(weights * log1p(gain / 100))),
    gaining_provinces = sum(status == "gain"),
    losing_provinces = sum(status == "lose"),
    tied_provinces = sum(status == "tie"),
    population_gaining_pct = 100 * sum(weights[status == "gain"]),
    population_losing_pct = 100 * sum(weights[status == "lose"]),
    population_tied_pct = 100 * sum(weights[status == "tie"]),
    population_p10_paving_gain_pct = population_quantile(gain, 0.10),
    population_median_paving_gain_pct = population_quantile(gain, 0.50),
    population_p90_paving_gain_pct = population_quantile(gain, 0.90),
    higher_paving_return_provinces = sum(delta > tie),
    lower_paving_return_provinces = sum(delta < -tie),
    median_absolute_local_change_pp = population_quantile(abs(delta), 0.50),
    loss_to_gain = sum(base_status == "lose" & status == "gain"),
    gain_to_loss = sum(base_status == "gain" & status == "lose")
  )
}

distribution <- list(summarize("historical", "historical", base_gain))
switches <- list()
for (assumption in names(groups)) {
  for (d in groups[[assumption]]) {
    row <- summarize(assumption, d$scenario[1], d$paving_gain_pct)
    check <- national[national$specification == assumption & national$scenario == d$scenario[1], ]
    stopifnot(nrow(check) == 1L,
              abs(row$national_paving_gain_pct - check$paving_gain_pct) < 1e-9,
              row$gaining_provinces == check$provinces_gaining,
              row$losing_provinces == check$provinces_losing,
              row$loss_to_gain == check$loss_to_gain, row$gain_to_loss == check$gain_to_loss,
              abs(row$population_gaining_pct - 100 * check$population_share_gaining) < 1e-8)
    distribution[[length(distribution) + 1L]] <- row
    switches[[length(switches) + 1L]] <- d[d$paving_status != base_status,
      c("specification", "scenario", "ubigeo4", "department", "province",
        "historical_paving_gain_pct", "paving_gain_pct", "paving_gain_change_pp",
        "historical_paving_status", "paving_status")]
  }
}

dir.create(figures, showWarnings = FALSE, recursive = TRUE)
write.csv(do.call(rbind, distribution), file.path(results, "distribution_summary.csv"), row.names = FALSE)
write.csv(do.call(rbind, switches), file.path(results, "distribution_sign_changes.csv"), row.names = FALSE)

ink <- "#182B38"
muted <- "#456170"
paper <- "#FAFBF8"
bounds <- st_bbox(provinces)
geometry <- st_geometry(provinces)
label_points <- st_coordinates(st_point_on_surface(geometry))

map_panel <- function(fill, title, subtitle, switched = integer()) {
  par(mar = c(0.18, 0.15, 2.1, 0.15))
  plot.new()
  plot.window(xlim = bounds[c("xmin", "xmax")], ylim = bounds[c("ymin", "ymax")],
              asp = 1, xaxs = "i", yaxs = "i")
  plot(geometry, add = TRUE, col = fill, border = "#F8F9F6", lwd = 0.54)
  if (length(switched)) {
    points(label_points[switched, , drop = FALSE], pch = 21, col = ink, bg = "white",
           lwd = 1.2, cex = 0.9)
  }
  mtext(title, side = 3, line = 0.96, font = 2, cex = 0.94, col = ink)
  mtext(subtitle, side = 3, line = 0.05, cex = 0.70, col = muted)
}

text_panel <- function() {
  par(mar = rep(0, 4))
  plot.new()
  plot.window(c(0, 1), c(0, 1), xaxs = "i", yaxs = "i")
}

heading <- function(title, subtitle) {
  text_panel()
  text(0.045, 0.67, title, adj = 0, cex = 1.50, font = 2, col = ink)
  text(0.045, 0.26, subtitle, adj = 0, cex = 0.83, col = muted)
}

key <- function(colors, labels, caption, footer, ring = FALSE) {
  text_panel()
  text(0.045, 0.84, caption, adj = 0, cex = 0.83, font = 2, col = ink)
  x <- seq(0.045, 0.92, length.out = length(colors) + 1)
  for (i in seq_along(colors)) {
    rect(x[i], 0.45, x[i + 1] - 0.006, 0.61, col = colors[i], border = NA)
    text((x[i] + x[i+1] - 0.006) / 2, 0.34, labels[i], cex = 0.72, col = ink)
  }
  if (ring) points(0.054, 0.11, pch = 21, bg = "white", col = ink, lwd = 1.2, cex = 0.8)
  text(if (ring) 0.068 else 0.045, 0.11, footer, adj = 0, cex = 0.71, col = muted)
}

open_figure <- function(name, width, height) {
  png(file.path(figures, name), width = width, height = height,
      units = "in", res = 190, type = "cairo", bg = paper)
  par(family = "sans", fg = ink)
}

# Apply one set of magnitude bins across the historical map and all three climates.
effect_colors <- c("#953C11", "#D5834D", "#F2DCC4", "#D9E9ED", "#96C5CD", "#398197", "#125268")
effect_breaks <- c(-Inf, -0.50, -0.10, 0, 0.25, 1, 3, Inf)
effect_labels <- c("≤ −0.50", "−0.50 to −0.10", "−0.10 to 0", "0 to +0.25",
                   "+0.25 to +1", "+1 to +3", "> +3")
effect_fill <- function(gain) {
  ifelse(abs(gain) <= tie, "#D9E0DE",
         effect_colors[cut(gain, breaks = effect_breaks, labels = FALSE)])
}
effect_note <- function(gain) {
  counts <- classify(gain)
  sprintf("%d gain  ·  %d lose", sum(counts == "gain"), sum(counts == "lose"))
}

open_figure("paving_gains_and_losses.png", 13, 5.25)
layout(rbind(rep(1L, 4), 2:5, rep(6L, 4)), heights = c(1.0, 4.0, 1.24))
heading("Who gains from paving Peru’s national roads?",
        "Historical climate and three future scenarios using the paired low-input estimates")
map_panel(effect_fill(base_gain), "Historical", effect_note(base_gain))
for (i in seq_along(scenario_labels)) {
  d <- groups[["paired_low_input"]][[i]]
  map_panel(effect_fill(d$paving_gain_pct), unname(scenario_labels[i]),
            paste(period_labels[i], effect_note(d$paving_gain_pct), sep = "  ·  "))
}
key(effect_colors, effect_labels,
    "Real-income change from paving (%)   |   Orange = loss   ·   Blue = gain",
    "194 model provinces. Each panel compares paved and baseline roads under the same climate.")
invisible(dev.off())

delta_colors <- c("#9C431D", "#D68752", "#F0CBA6", "#E2E9E6", "#B6D6DB", "#5D9BAC", "#225C77")
delta_breaks <- c(-Inf, -0.10, -0.025, -0.005, 0.005, 0.025, 0.10, Inf)
delta_labels <- c("≤ −0.10", "−0.10 to −0.025", "−0.025 to −0.005", "±0.005",
                  "+0.005 to +0.025", "+0.025 to +0.10", "> +0.10")

open_figure("paving_change_from_historical.png", 11.6, 9.0)
layout(rbind(rep(1L, 3), 2:4, 5:7, rep(8L, 3)), heights = c(0.92, 3.55, 3.55, 1.25))
heading("Where climate changes the return to paving",
        "Change in the real-income gain from paving relative to the historical climate")
for (assumption in names(groups)) {
  for (i in seq_along(scenario_labels)) {
    d <- groups[[assumption]][[i]]
    switches_at <- which(d$paving_status != base_status)
    subtitle <- sprintf("%s  ·  %d sign changes", assumption_labels[[assumption]], length(switches_at))
    map_panel(delta_colors[cut(d$paving_gain_change_pp, breaks = delta_breaks, labels = FALSE)],
              unname(scenario_labels[i]), subtitle, switches_at)
  }
}
key(delta_colors, delta_labels,
    "Difference from historical paving gain (percentage points)   |   Orange = lower   ·   Blue = higher",
    "A white circle marks a province that switches from a loss to a gain, or from a gain to a loss.",
    ring = TRUE)
invisible(dev.off())
