#!/usr/bin/env Rscript
suppressPackageStartupMessages(library(sf))
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L)
project <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))))
out <- file.path(project, "results")
w <- read.csv(file.path(out, "portfolio_provinces.csv"), colClasses = c(ubigeo4 = "character"))
best <- read.csv(file.path(out, "portfolio_winners.csv"))
areas <- st_read(paste0("/vsigzip/", normalizePath(file.path(args[1], "maps/provinces.geojson.gz"))), quiet = TRUE)
areas <- st_transform(areas, "+proj=laea +lat_0=-9 +lon_0=-75 +datum=WGS84 +units=m")
geometry <- st_geometry(areas)
ids <- areas$ubigeo4
scenarios <- c("historical", "RCP2.6_early", "RCP6.0_early", "RCP8.5_late")
scenarios2 <- c(scenarios, scenarios[-1])
specs <- c("historical", rep("paired_low_input", 3), rep("supplemented_low_input", 3))
titles <- c("Historical", "RCP2.6 early", "RCP6.0 early", "RCP8.5 late")
stopifnot(length(ids) == 194, !anyDuplicated(ids), !any(st_is_empty(areas)),
          nrow(best) == 7, nrow(w) == 7 * 194, !anyDuplicated(best[c("specification", "scenario")]))

ink <- "#162E39"
muted <- "#405B68"
paper <- "#FBFBF7"
colors <- c("#AC512E", "#E6B799", "#D8DADB", "#ACD3CC", "#4A9997", "#17616A")
breaks <- c(-Inf, -0.05, -1e-8, 1e-8, 0.05, 0.25, Inf)
fig <- file.path(project, "figures")
dir.create(fig, showWarnings = FALSE)
png(file.path(fig, "portfolio_welfare.png"), width = 2410, height = 1490, res = 170,
    type = "cairo", bg = paper)
layout(rbind(rep(1,4), 2:5, 6:9, rep(10,4)), heights = c(.7, 2.90, 2.90, .8))
par(family = "sans", fg = ink, cex = .94)
panel <- function() {
  par(mar = rep(0,4))
  plot.new()
  plot.window(c(0,1),c(0,1), xaxs="i", yaxs="i")
}
panel()
text(.035,.67,"Who gains under the 1,000 km paving limit?",adj=0,font=2,cex=1.65,col=ink)
subtitle <- if (length(unique(best$mask)) == 1L) {
  sprintf("All seven cases select the same %.3f km. Each map compares paving with existing roads under that climate.",
          best$length_m[1] / 1000)
} else {
  "Each map compares the best combination of matched corridors with existing roads under the same climate."
}
text(.035,.23,subtitle,adj=0,cex=.93,col=muted)
for (i in seq_along(scenarios2)) {
  if (i == 5) {
    panel()
    text(.13,.79,"Climate assumptions",adj=0,font=2,col=ink,cex=1.05)
    text(.13,.64,"Top row",adj=0,font=2,col=muted,cex=.92)
    text(.13,.54,"Historical and paired",adj=0,col=ink,cex=.92)
    text(.13,.47,"low-input yields",adj=0,col=ink,cex=.92)
    text(.13,.31,"Bottom row",adj=0,font=2,col=muted,cex=.92)
    text(.13,.21,"Supplemented",adj=0,col=ink,cex=.92)
    text(.13,.14,"low-input yields",adj=0,col=ink,cex=.92)
  }
  s <- best[best$scenario == scenarios2[i] & best$specification == specs[i],]
  d <- w[w$scenario == scenarios2[i] & w$specification == specs[i],]
  stopifnot(nrow(s)==1, nrow(d)==194, !anyDuplicated(d$ubigeo4), setequal(d$ubigeo4,ids))
  d <- d[match(ids,d$ubigeo4),]
  pct <- d$gain_pct
  sign <- ifelse(abs(pct)<=1e-8,"tie",ifelse(pct>0,"gain","lose"))
  stopifnot(all(is.finite(pct)), all(d$mask==s$mask), identical(sign,d$status),
            sum(sign=="gain")==s$gaining, sum(sign=="lose")==s$losing, sum(sign=="tie")==s$tied,
            abs(sum(d$population_weight)-1)<1e-10,
            abs(100*expm1(sum(d$population_weight*log1p(pct/100)))-s$national_gain_pct)<1e-9)
  fill <- colors[cut(pct,breaks,labels=FALSE)]
  fill[sign=="tie"] <- colors[3]
  par(mar=c(.08,.1,2.35,.1))
  plot(geometry, col=fill,border=paper,lwd=.45)
  title(main=titles[match(scenarios2[i],scenarios)],line=1.15,cex.main=1.12,col.main=ink)
  mtext(sprintf("%d gain  /  %d lose    ·    %+.4f%% nationally",s$gaining,s$losing,s$national_gain_pct),
        side=3,line=.16,cex=.84,col=muted)
}
panel()
text(.035,.82,"Provincial change in household real income (%)",adj=0,font=2,cex=.98,col=ink)
labels <- c("Loss of 0.05 or more","Loss below 0.05","Numerical tie","Gain up to 0.05","Gain 0.05 to 0.25","Gain above 0.25")
for (i in seq_along(colors)) {
  x <- .035 + (i-1)*.163
  rect(x,.40,x+.016,.55,col=colors[i],border=NA)
  text(x+.022,.475,labels[i],adj=0,cex=.72,col=ink)
}
text(.035,.12,"194 model provinces. Early scenarios cover 2011–2040 and the late scenario covers 2070–2099. Benefits exclude construction and maintenance costs.",
     adj=0,cex=.77,col=muted)
invisible(dev.off())
