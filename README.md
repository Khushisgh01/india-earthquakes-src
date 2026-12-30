# Earthquakes in and around India

Explore where deeper earthquakes occur in and around India (2007–2026) using four linked Animint2 plots.

- [Source repository](https://github.com/Khushisgh01/india-earthquakes-src)
- [Visualization repository](https://github.com/Khushisgh01/india-earthquakes-viz)
- [Live GitHub Pages site](https://khushisgh01.github.io/india-earthquakes-viz/)

## Data and method

Data comes from the [USGS Earthquake Catalog](https://earthquake.usgs.gov/earthquakes/search/), saved in `data/query.csv` on 2026-12-30.

Query parameters:

- `minmagnitude=4.5`
- `starttime=2006-12-30`, `endtime=2026-12-30`
- `minlatitude=0`, `maxlatitude=40`
- `minlongitude=60`, `maxlongitude=100`
- `format=csv`

The raw file has **8,099** rows (0 duplicate IDs, 0 missing required values, 0 out-of-range coordinates, 0 records below M4.5). One record from 2006 is excluded because the query began on 2006-12-30, leaving **8,098** earthquakes across **2007–2026**.

Records are grouped by depth into:

- **Shallow (`<=70 km`)**
- **Intermediate (`70-300 km`)**
- **Deep (`>300 km`)**

Per-year summaries (`year_stats`) record total count, maximum magnitude, and median depth. The empirical cumulative magnitude–frequency table (`cum_freq`) counts `N(M >= m)` for each distinct magnitude `m` within each year.

## Installation

Tested with R 4.6.2, `maps` 3.4.4, `remotes` 2.5.0, `ggplot2` 4.0.5, and `animint2` (installed from GitHub).

```r
install.packages(c("maps", "remotes", "gert", "gh"))
remotes::install_github("animint/animint2")
```

Use a fresh R session and load only `animint2` when running the visualization.

## Run locally

From the project root (`india-earthquakes-src/`):

```r
source("india_earthquakes.R")
```

This cleans `data/query.csv` into `raw_quakes` / `quakes_clean` (avoiding R's built-in `datasets::quakes`), runs the validation checks, writes the interactive site to `out/`, and opens a local preview server on port `4321`.

The four linked plots update together with a 3-second animation over `year`:

1. **Earthquakes per year:** click any bar to select a year. A dark blue overlay and summary label show count, maximum magnitude, and median depth.
2. **Map by year:** plain coastlines from `maps::map("world", interior = FALSE)` to avoid drawing political/disputed borders. Point size encodes magnitude and color encodes depth group. Click a quake to select it.
3. **Depth vs. magnitude:** reversed y-axis so deeper earthquakes appear lower. Shares the `Depth` legend and the selected-quake highlight ring with the map.
4. **Cumulative magnitude–frequency:** shows `N(M >= m)` for the selected year on a `log10` y-axis.

## Checks

Run the validation script from the project root:

```r
source("tests/validate.R")
```

It runs `stopifnot()` checks for:

- no missing required fields, duplicate IDs, or out-of-range coordinates, magnitudes, or years
- annual counts summing to `nrow(quakes_clean)`
- depth labels matching the 70 km and 300 km cutoffs
- cumulative magnitude counts per year starting at that year's total and remaining non-increasing

In a fresh R session, both `source("india_earthquakes.R")` and `source("tests/validate.R")` printed:

```text
All validation checks passed.
```

## ggplot2 conflict

With `ggplot2` 4.0.5 installed, loading `ggplot2` after `animint2` overwrote 15 S3 methods from `animint2` and masked functions including `ggplot()`, `aes()`, and `geom_point()`. Passing the resulting `ggplot2` object to `animint()` produced:

```text
> library(animint2)
> library(ggplot2)
> p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
> animint(p = p)
Saving animint in temporary directory; specify output directory using animint(out.dir="path/to/directory")
Error in animint2dir(x, x$out.dir, ...) :
  list items must be ggplots or option lists, problem: p
```

Restart R and attach only `library(animint2)` before building interactive visualizations.

## Deployment

The generated visualization is kept in a separate repository (`india-earthquakes-viz`) from the R source code (`india-earthquakes-src`). In `india_earthquakes.R`, `source` points to:

`https://github.com/Khushisgh01/india-earthquakes-src/blob/main/india_earthquakes.R`

To publish updates:

```r
source("india_earthquakes.R")
animint2pages(viz, "india-earthquakes-viz")
```

## Findings and limitations

- Intermediate-depth earthquakes (70–300 km) cluster in the Hindu Kush / northwest region, along the India–Myanmar region, and near Sumatra.
- Only **2** earthquakes in 2007–2026 have depths greater than 300 km.
- **3,182** of 8,098 earthquakes (39.3%) have depth recorded as exactly `10 km`, which USGS assigns when depth is poorly constrained.
- `chunk_vars = character()` is set on the filtered layers so year changes during animation do not flash per-year chunk download banners over the plot titles.
- Plain coastlines omit country borders, so geographic reference relies on coastlines and latitude/longitude axes.
