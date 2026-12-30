# Earthquakes in and around India (animint2)

**Question:** Where do deeper earthquakes occur in and around India?

- **Live visualization:** https://Khushisgh01.github.io/india-earthquakes-viz/
- **Source code:** `india_earthquakes.R`

## Data
Downloaded from the [USGS Earthquake Catalog](https://earthquake.usgs.gov/earthquakes/search/) on 2026-12-30 (`query.csv`).
- Query: `minmagnitude=4.5`, `starttime=2006-12-30`, `endtime=2026-12-30`, `minlatitude=0`, `maxlatitude=40`, `minlongitude=60`, `maxlongitude=100`
- Raw rows: 8,099 (0 duplicate IDs, 0 missing required values, 0 out-of-range coordinates, 0 below M4.5)
- Filtered out: 1 row from 2006 (incomplete year), leaving **8,098** earthquakes from 2007–2026

## How to Run
```r
install.packages(c("maps", "remotes"))
remotes::install_github("animint/animint2")
source("india_earthquakes.R")
source("tests/validate.R")
```

## Visualization
Four linked `animint2` plots with a 3-second animation over `year`:
1. **Earthquakes per year:** click a bar to select a year (dark blue bar + summary label showing count, max magnitude, and median depth).
2. **Map by year:** coastlines only (`maps::map(..., interior = FALSE)`), point size = magnitude, color = depth group. Click a quake to highlight it.
3. **Depth vs. magnitude:** reversed y-axis so deeper quakes appear lower; shares the `Depth` legend and selected-quake ring with the map.
4. **Cumulative magnitude-frequency:** count of earthquakes with magnitude >= M for the selected year on a log10 y-axis.

## Findings & Limitations
- Intermediate-depth earthquakes (70–300 km) cluster in the Hindu Kush / northwest, along the India–Myanmar region, and near Sumatra.
- Only **2** earthquakes in 2007–2026 are deeper than 300 km.
- **3,182** of 8,098 quakes (39.3%) have depth recorded as exactly `10 km`, which USGS uses as a default when depth is poorly constrained.
- Plain coastlines are used instead of country borders to avoid showing disputed boundaries.
- `chunk_vars = character()` is used so switching years during animation does not flash per-year chunk download banners over the plot titles.

## Validation
`tests/validate.R` runs four `stopifnot()` checks (missing/duplicate/range checks, annual count sum, depth labels, and non-increasing cumulative counts per year). Both `source("india_earthquakes.R")` and `source("tests/validate.R")` passed in a fresh R session.

## ggplot2 Conflict
Loading `ggplot2` after `animint2` overwrites 15 S3 methods and masks `animint2` functions like `ggplot()`, `aes()`, and `geom_point()`. Passing a `ggplot2` object to `animint()` fails:

```text
> library(animint2)
> library(ggplot2)
> p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
> animint(p = p)
Error in animint2dir(x, x$out.dir, ...) : 
  list items must be ggplots or option lists, problem: p
```

Because `animint2` is a separate fork of `ggplot2`, loading both mixes incompatible plot objects. Always restart R and load only `library(animint2)`.

## AI Use
I used an AI assistant to debug `animint2` options (`position = "identity"`, `chunk_vars = character()`, `help`) and outline this README. I downloaded the data, ran all code and checks, tested the interactions, and reviewed the findings myself.