library(animint2)

# Use raw_quakes to avoid colliding with R's built-in datasets::quakes
raw_quakes <- read.csv("data/query.csv", stringsAsFactors = FALSE)

# Clean the earthquake data
quakes_clean <- raw_quakes[
  !is.na(raw_quakes$latitude) &
    !is.na(raw_quakes$longitude) &
    !is.na(raw_quakes$depth) &
    !is.na(raw_quakes$mag) &
    !is.na(raw_quakes$time) &
    !duplicated(raw_quakes$id) &
    raw_quakes$latitude >= 0 & raw_quakes$latitude <= 40 &
    raw_quakes$longitude >= 60 & raw_quakes$longitude <= 100 &
    raw_quakes$mag >= 4.5,
]

quakes_clean$date <- substr(quakes_clean$time, 1, 10)
quakes_clean$year <- as.integer(substr(quakes_clean$time, 1, 4))

# Skip 2006 since it has only one record
quakes_clean <- quakes_clean[quakes_clean$year >= 2007, ]

quakes_clean$depth_group <- cut(
  quakes_clean$depth,
  breaks = c(-Inf, 70, 300, Inf),
  labels = c(
    "Shallow (<=70 km)",
    "Intermediate (70-300 km)",
    "Deep (>300 km)"
  )
)

quakes_clean$tooltip_text <- paste0(
  quakes_clean$place,
  " | Date: ", quakes_clean$date,
  " | Mag: ", quakes_clean$mag,
  " | Depth: ", round(quakes_clean$depth, 1), " km"
)

# Yearly stats
year_stats <- do.call(rbind, lapply(
  split(quakes_clean, quakes_clean$year),
  function(df) {
    data.frame(
      year = df$year[1],
      count = nrow(df),
      max_mag = max(df$mag),
      median_depth = round(median(df$depth), 1),
      stringsAsFactors = FALSE
    )
  }
))

year_stats$tooltip_text <- paste0(
  "Year: ", year_stats$year,
  " | Count: ", year_stats$count,
  " | Max M: ", year_stats$max_mag,
  " | Median depth: ", year_stats$median_depth, " km"
)

year_stats$selected_label <- paste0(
  year_stats$year, ": ", year_stats$count,
  " quakes | max M ", year_stats$max_mag,
  " | median depth ", year_stats$median_depth, " km"
)

# Number of earthquakes with magnitude >= m
cum_freq <- do.call(rbind, lapply(
  split(quakes_clean, quakes_clean$year),
  function(df) {
    mags <- sort(unique(df$mag))
    counts <- sapply(mags, function(m) sum(df$mag >= m))
    
    data.frame(
      year = df$year[1],
      mag = mags,
      cum_count = counts,
      tooltip_text = paste0(
        df$year[1], " | M >= ", mags,
        ": ", counts, " earthquakes"
      ),
      stringsAsFactors = FALSE
    )
  }
))

# Validate cleaned data and summaries
source("tests/validate.R")

# Use coastlines instead of country borders
coast <- maps::map(
  "world",
  xlim = c(58, 102),
  ylim = c(-2, 42),
  interior = FALSE,
  plot = FALSE
)

na_idx <- is.na(coast$x)
groups <- cumsum(na_idx) + 1L

coastlines <- data.frame(
  long = coast$x[!na_idx],
  lat = coast$y[!na_idx],
  group = groups[!na_idx]
)

start_year <- max(year_stats$year)
start_id <- quakes_clean$id[quakes_clean$year == start_year][1]

depth_colors <- c(
  "Shallow (<=70 km)" = "#59A14F",
  "Intermediate (70-300 km)" = "#F28E2B",
  "Deep (>300 km)" = "#E15759"
)

# Earthquakes per year
p_counts <- ggplot() +
  geom_bar(
    data = year_stats,
    aes(x = year, y = count, tooltip = tooltip_text),
    stat = "identity",
    fill = "#A0CBE8",
    color = "white",
    clickSelects = "year",
    title = "Yearly counts",
    help = "Click a bar to select a year."
  ) +
  geom_bar(
    data = year_stats,
    aes(x = year, y = count, tooltip = tooltip_text),
    stat = "identity",
    position = "identity",
    fill = "#1D3557",
    color = "white",
    showSelected = "year",
    title = "Selected year",
    help = "The selected year is shown in dark blue."
  ) +
  geom_text(
    data = year_stats,
    aes(
      x = mean(range(year_stats$year)),
      y = max(year_stats$count) * 1.12,
      label = selected_label
    ),
    size = 11,
    color = "#1D3557",
    showSelected = "year",
    title = "Yearly summary",
    help = "Count, maximum magnitude and median depth."
  ) +
  scale_x_continuous(
    breaks = seq(min(year_stats$year), max(year_stats$year), by = 3)
  ) +
  ylim(0, max(year_stats$count) * 1.24) +
  labs(
    title = "1. Earthquakes per year (click a bar)",
    x = "Year",
    y = "Number of earthquakes"
  ) +
  theme_bw() +
  theme_animint(width = 500, height = 270)

# Magnitude-frequency plot
p_freq <- ggplot() +
  geom_line(
    data = cum_freq,
    aes(x = mag, y = cum_count),
    color = "#1D3557",
    size = 0.8,
    showSelected = "year",
    chunk_vars = character(),
    title = "Cumulative frequency",
    help = "Number of earthquakes with magnitude >= M."
  ) +
  geom_point(
    data = cum_freq,
    aes(x = mag, y = cum_count, tooltip = tooltip_text),
    color = "#1D3557",
    size = 2.2,
    alpha = 0.85,
    showSelected = "year",
    chunk_vars = character(),
    title = "Frequency points",
    help = "Hover over a point to see the count."
  ) +
  scale_y_log10() +
  labs(
    title = "4. Cumulative magnitude-frequency",
    x = "Magnitude threshold (M)",
    y = "Count >= M (log10)"
  ) +
  theme_bw() +
  theme_animint(width = 430, height = 270)

# Map of earthquake locations
p_map <- ggplot() +
  geom_path(
    data = coastlines,
    aes(x = long, y = lat, group = group),
    color = "#666666",
    size = 0.5,
    title = "Coastlines",
    help = "Country borders are not included."
  ) +
  geom_point(
    data = quakes_clean,
    aes(
      x = longitude,
      y = latitude,
      size = mag,
      color = depth_group,
      tooltip = tooltip_text
    ),
    alpha = 0.75,
    showSelected = "year",
    clickSelects = "id",
    chunk_vars = character(),
    title = "Earthquake locations",
    help = "Size represents magnitude and color represents depth. Click a point to select it."
  ) +
  geom_point(
    data = quakes_clean,
    aes(x = longitude, y = latitude, tooltip = tooltip_text),
    color = "black",
    fill = NA,
    size = 7,
    showSelected = c("year", "id"),
    chunk_vars = character(),
    title = "Selected earthquake",
    help = "Highlights the earthquake selected in either plot."
  ) +
  coord_cartesian(
    xlim = c(60, 100),
    ylim = c(0, 40)
  ) +
  scale_size_continuous(
    name = "Magnitude",
    range = c(2, 7)
  ) +
  scale_color_manual(
    name = "Depth",
    values = depth_colors
  ) +
  labs(
    title = "2. Map by year (click a quake)",
    x = "Longitude (deg E)",
    y = "Latitude (deg N)"
  ) +
  theme_bw() +
  theme_animint(width = 500, height = 420)

# Depth vs magnitude
p_depth <- ggplot() +
  geom_point(
    data = quakes_clean,
    aes(
      x = mag,
      y = depth,
      color = depth_group,
      tooltip = tooltip_text
    ),
    size = 3.5,
    alpha = 0.75,
    showSelected = "year",
    clickSelects = "id",
    chunk_vars = character(),
    title = "Depth vs magnitude",
    help = "Deeper earthquakes appear lower. USGS may use 10 km when the depth is poorly constrained."
  ) +
  geom_point(
    data = quakes_clean,
    aes(x = mag, y = depth, tooltip = tooltip_text),
    color = "black",
    fill = NA,
    size = 7,
    showSelected = c("year", "id"),
    chunk_vars = character(),
    title = "Selected earthquake",
    help = "Shows the same selected earthquake as the map."
  ) +
  scale_y_reverse() +
  scale_color_manual(
    name = "Depth",
    values = depth_colors
  ) +
  labs(
    title = "3. Depth vs. magnitude",
    x = "Magnitude",
    y = "Depth (km, deeper is lower)"
  ) +
  theme_bw() +
  theme(legend.position = "none") +
  theme_animint(width = 430, height = 420)

# Combine the four plots
viz <- animint(
  title = "Where do deeper earthquakes occur around India? Mostly Hindu Kush, India-Myanmar and Sumatra",
  source = "https://github.com/Khushisgh01/india-earthquakes-src/blob/main/india_earthquakes.R",
  counts = p_counts,
  freq = p_freq,
  map = p_map,
  depth = p_depth,
  time = list(variable = "year", ms = 3000),
  first = list(year = start_year, id = start_id),
  selector.types = list(year = "single", id = "single")
)

animint2dir(viz, out.dir = "out", open.browser = TRUE)

# Publish to GitHub Pages
# animint2pages(viz, "india-earthquakes-viz")