#!/usr/bin/env Rscript
suppressPackageStartupMessages(library(sf))

args <- commandArgs(trailingOnly = TRUE)
release <- if (length(args)) args[[1]] else "peru-climate-roads"
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
project <- dirname(normalizePath(script))
results <- file.path(project, "results")
welfare <- read.csv(file.path(results, "corridor_provinces.csv"), colClasses = c(ubigeo4 = "character"))
summary <- subset(read.csv(file.path(results, "corridor_summary.csv")), network == "PE-1SC")
boundary <- normalizePath(file.path(release, "maps", "provinces.geojson.gz"))
areas <- st_read(paste0("/vsigzip/", boundary), quiet = TRUE)
areas <- st_transform(areas, "+proj=laea +lat_0=-9 +lon_0=-75 +datum=WGS84 +units=m")
stopifnot(nrow(welfare) == 194L, nrow(areas) == 194L, !anyDuplicated(welfare$ubigeo4),
          !anyDuplicated(areas$ubigeo4), setequal(welfare$ubigeo4, areas$ubigeo4),
          all(!st_is_empty(areas)), nrow(summary) == 1L)
w <- welfare[match(areas$ubigeo4, welfare$ubigeo4), ]
pct <- w$real_income_change_pct
direction <- ifelse(abs(pct) <= 1e-8, "tie", ifelse(pct > 0, "gain", "lose"))
counts <- table(factor(direction, levels = c("gain", "lose", "tie")))
stopifnot(all(is.finite(pct)), identical(direction, w$status),
          all(as.integer(counts) == c(summary$gaining, summary$losing, summary$tied)),
          abs(100 * expm1(sum(w$population_weight * log1p(pct / 100))) - summary$national_gain_pct) < 1e-9)

features <- read.csv(file.path(results, "corridor_features.csv"),
                     colClasses = c(node1_nearest_district = "character", node2_nearest_district = "character"))
ends <- c(features$node1, features$node2)
districts <- c(features$node1_nearest_district, features$node2_nearest_district)
terminals <- ends[!duplicated(ends) & !duplicated(ends, fromLast = TRUE)]
terminal_provinces <- paste0(substr(districts[match(terminals, ends)], 1, 4), "00")
near <- match(terminal_provinces, areas$ubigeo4)
stopifnot(length(near) == 2L, !anyNA(near), !anyDuplicated(near))

ink <- "#173340"
muted <- "#49616A"
palette <- c(gain = "#247A89", lose = "#C77645", tie = "#D4D5D0")
paper <- "#FCFBF7"
dir.create(file.path(project, "figures"), showWarnings = FALSE)
png(file.path(project, "figures", "corridor_welfare.png"), width = 1584, height = 1134,
    res = 144, type = "cairo", bg = paper)
layout(matrix(c(1, 1, 2, 3, 4, 4), nrow = 3, byrow = TRUE),
       widths = c(1.18, 1), heights = c(0.95, 5.25, 0.65))
par(family = "sans", fg = ink, cex = 0.96)
panel <- function() {
  par(mar = rep(0, 4))
  plot.new()
  plot.window(c(0, 1), c(0, 1), xaxs = "i", yaxs = "i")
}
panel()
text(.045, .66, "Who gains from paving PE-1SC?", adj = 0, font = 2, cex = 1.75, col = ink)
text(.045, .24, "Provincial changes in household real income under the historical climate",
     adj = 0, cex = 1, col = muted)
par(mar = c(.1, .3, .1, 0))
plot(st_geometry(areas), col = unname(palette[direction]), border = paper, lwd = .5)
plot(st_geometry(areas)[near], add = TRUE, col = NA, border = ink, lwd = 1.7)
panel()
left <- .04
text(left, .91, sprintf("%+.6f%%", summary$national_gain_pct), adj = 0, cex = 2, font = 2, col = ink)
text(left, .83, "Population-weighted national real-income change", adj = 0, cex = .85, col = muted)
for (i in seq_along(counts)) {
  y <- .69 - .080 * (i - 1)
  rect(left, y, left + .048, y + .035, col = palette[[i]], border = NA)
  text(left + .08, y + .017, sprintf("%d provinces %s", counts[i], c("gain", "lose", "tie")[i]),
       adj = 0, cex = 1.02, col = ink)
}
text(left, .40, "Largest provincial changes", adj = 0, font = 2, cex = 1.02, col = ink)
for (i in 1:2) {
  idx <- c(which.max(pct), which.min(pct))[i]
  name <- if (w$ubigeo4[idx] == "090600") "Huaytar\u00e1" else tools::toTitleCase(tolower(w$province[idx]))
  text(left, .35 - i * .07, sprintf("%s   %+.4f%%", name, pct[idx]), adj = 0, cex = 1, col = ink)
}
rect(left, .085, left + .048, .123, col = NA, border = ink, lwd = 1.7)
text(left + .08, .104, "Endpoint areas: Ica and Huaytar\u00e1", adj = 0, cex = .86, col = muted)
panel()
text(.045, .67, "91.459 km upgraded on the 2011 road network. Colors show the sign of each province's modeled change.",
     adj = 0, cex = .82, col = muted)
text(.045, .24, "A tie is within 0.00000001% of zero. Benefits exclude construction and maintenance costs.",
     adj = 0, cex = .82, col = muted)
invisible(dev.off())
