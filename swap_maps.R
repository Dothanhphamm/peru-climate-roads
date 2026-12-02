#!/usr/bin/env Rscript
suppressPackageStartupMessages(library(sf))

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1L) stop("Usage: Rscript swap_maps.R PATH_TO_UNPACKED_RELEASE")
project <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))))
results <- file.path(project, "results", "section_portfolios", "near_optimal")
paper <- file.path(project, "paper")
w <- read.csv(file.path(results, "province_comparison.csv"), colClasses = c(ubigeo4 = "character"),
              fileEncoding = "UTF-8")
summary <- read.csv(file.path(results, "distribution_summary.csv"))
boundary <- normalizePath(file.path(args[1], "maps", "provinces.geojson.gz"))
areas <- st_read(paste0("/vsigzip/", boundary), quiet = TRUE)
geometry <- st_geometry(st_transform(areas, "+proj=laea +lat_0=-9 +lon_0=-75 +datum=WGS84 +units=m"))
centers <- st_coordinates(st_point_on_surface(geometry))
ids <- areas$ubigeo4
scenario <- c("historical", rep(c("RCP2.6_early", "RCP6.0_early", "RCP8.5_late"), 2))
spec <- c("historical", rep(c("paired_low_input", "supplemented_low_input"), each = 3))
titles <- c("Historical", rep(c("Early RCP2.6", "Early RCP6.0", "Late RCP8.5"), 2))
mask <- c("PE-38" = 7235L, "PE-34E" = 6467L)
winner <- 6215L
tol <- 1e-8
stopifnot(length(ids) == 194L, !anyNA(ids), !anyDuplicated(ids), !any(st_is_empty(geometry)),
          nrow(w) == 194L * 7L * 3L, all(w$reference_mask == winner),
          !anyDuplicated(w[c("scenario", "specification", "mask", "ubigeo4")]))
panel_rows <- function(i, m) {
  v <- w[w$specification == spec[i] & w$scenario == scenario[i] & w$mask == m, ]
  stopifnot(setequal(v$ubigeo4, ids), nrow(v) == length(ids))
  v[match(ids, v$ubigeo4), ]
}
direction <- function(x) ifelse(abs(x) <= tol, 0L, sign(x))
ink <- "#17343B"
muted <- "#405B63"
colors <- c("#99451F", "#E3A786", "#C6CBCD", "#80C6C3", "#006863")
labels <- c("Lower by 0.10 pp or more", "Lower by under 0.10 pp", "Numerical tie",
            "Higher by under 0.10 pp", "Higher by 0.10 pp or more")

blank <- function() {
  par(mar = rep(0, 4))
  plot.new()
  plot.window(c(0, 1), c(0, 1), xaxs = "i", yaxs = "i")
}
stripe <- function(label) {
  blank()
  text(.025, .5, label, adj = 0, font = 2, cex = 1.08, col = ink)
  segments(.56, .5, .975, .5, col = "#C4D1D3")
}

make_map <- function(road) {
  historical <- panel_rows(1, mask[[road]])
  delta <- matrix(NA_real_, nrow = length(ids), ncol = length(scenario))
  counts <- matrix(0L, nrow = length(scenario), ncol = 2)
  for (i in seq_along(scenario)) {
    alt <- panel_rows(i, mask[[road]])
    ref <- panel_rows(i, winner)
    d <- alt$gain_vs_existing_pct - ref$gain_vs_existing_pct
    stopifnot(all(is.finite(d)), all(abs(d - alt$difference_from_winner_pp) < 1e-12))
    delta[, i] <- alt$difference_from_winner_pp
    sign_i <- direction(delta[, i])
    s <- summary[summary$specification == spec[i] & summary$scenario == scenario[i] &
                   summary$mask == mask[[road]], ]
    counts[i, ] <- c(sum(sign_i > 0), sum(sign_i < 0))
    stopifnot(nrow(s) == 1L, all(counts[i, ] == c(s$better_than_winner, s$worse_than_winner)),
              sum(sign_i == 0) == s$tied_with_winner)
  }

  # The same five classes, projection and map extent apply to all fourteen panels.
  extremes <- c(which.min(delta[, 1]), which.max(delta[, 1]))
  map_panel <- function(i) {
    d <- delta[, i]
    category <- ifelse(d <= -.10, 1L, ifelse(d < -tol, 2L, ifelse(d <= tol, 3L,
                       ifelse(d < .10, 4L, 5L))))
    stopifnot(all(sign(category - 3L) == direction(d)))
    par(mar = c(.05, .03, 2.35, .03))
    plot(geometry, col = colors[category], border = "#FAFAF7", lwd = .32)
    if (i == 1L) {
      xy <- centers[extremes, , drop = FALSE]
      label_x <- xy[, 1] + c(-1, 1) * 0.13 * diff(par("usr")[1:2])
      segments(xy[, 1], xy[, 2], label_x, xy[, 2], col = ink, lwd = .9)
      points(label_x, xy[, 2], pch = 21, bg = "white", col = ink, cex = 1.65)
      text(label_x, xy[, 2], c("A", "B"), cex = .66, font = 2, col = ink)
    } else {
      changed <- direction(d) != direction(delta[, 1])
      if (any(changed)) points(centers[changed, , drop = FALSE], pch = 1, col = ink, lwd = 1.4, cex = 1.15)
    }
    title(main = titles[i], line = 1.1, cex.main = 1.12, col.main = ink)
    mtext(sprintf("%d higher   /   %d lower", counts[i, 1], counts[i, 2]), side = 3,
          line = .15, cex = .88, col = muted)
  }

  png(file.path(paper, paste0("swap_", road, ".png")), width = 1950, height = 2010,
      res = 195, type = "cairo", bg = "white")
  on.exit(dev.off())
  layout(rbind(c(1,1,1), c(2,3,3), c(4,4,4), 5:7, c(8,8,8), 9:11),
         heights = c(.53, 2.78, .34, 2.78, .34, 2.78))
  par(family = "sans", cex = 1)
  blank()
  text(.025, .67, paste(road, "in place of PE-08B"), adj = 0, font = 2, cex = 1.65, col = ink)
  text(.025, .19, "Difference in household real-income gains relative to the PE-08B winner",
       adj = 0, cex = 1.04, col = muted)
  map_panel(1)
  blank()
  text(.05, .92, "Change in provincial gain", adj = 0, font = 2, cex = 1.1, col = ink)
  text(.05, .81, "Percentage points (pp), swap minus winner", adj = 0, col = muted, cex = .93)
  for (j in seq_along(colors)) {
    y <- .66 - (j - 1) * .11
    rect(.05, y - .027, .089, y + .027, col = colors[j], border = NA)
    text(.108, y, labels[j], adj = 0, cex = .98, col = ink)
  }
  text(.59, .81, "Historical extremes", adj = 0, font = 2, cex = .99, col = ink)
  province_names <- c("RODRIGUEZ DE MENDOZA" = "Rodríguez de Mendoza", "EL COLLAO" = "El Collao",
                      "CAYLLOMA" = "Caylloma")
  names_to_plot <- historical$province[extremes]
  names_to_plot <- ifelse(names_to_plot %in% names(province_names), province_names[names_to_plot], names_to_plot)
  text(.59, c(.66,.39), paste(c("A", "B"), names_to_plot), adj = 0, cex = .96, col = ink)
  text(.59, c(.55,.28), sprintf("%+.3f pp", delta[extremes, 1]), adj = 0, cex = .97, font = 2, col = ink)
  points(.069, .071, pch = 1, col = ink, lwd = 1.4, cex = 1.15)
  text(.108, .071, "Province changes sign from its historical swap effect", adj = 0, cex = .88, col = muted)
  stripe("Future climate with paired yields")
  for (i in 2:4) map_panel(i)
  stripe("Future climate with supplemented yields")
  for (i in 5:7) map_panel(i)

  colnames(delta) <- c("historical", paste(c(rep("paired", 3), rep("supplemented", 3)), scenario[-1], sep = "_"))
  data.frame(swap = road, reference = "PE-08B", historical[c("ubigeo4", "department", "province")], delta)
}

lookup <- do.call(rbind, lapply(names(mask), make_map))
lookup <- lookup[order(lookup$swap, lookup$ubigeo4), ]
write.csv(lookup, file.path(results, "swap_provinces_pp.csv"), row.names = FALSE, fileEncoding = "UTF-8")
