# Check cleaned data and yearly counts
stopifnot(
  !anyNA(quakes_clean[, c("latitude", "longitude", "depth", "mag", "time")]),
  !anyDuplicated(quakes_clean$id),
  all(quakes_clean$latitude >= 0 & quakes_clean$latitude <= 40),
  all(quakes_clean$longitude >= 60 & quakes_clean$longitude <= 100),
  all(quakes_clean$mag >= 4.5),
  all(quakes_clean$year >= 2007),
  sum(year_stats$count) == nrow(quakes_clean),
  all(quakes_clean$depth_group[quakes_clean$depth <= 70] == "Shallow (<=70 km)"),
  all(quakes_clean$depth_group[quakes_clean$depth > 70 & quakes_clean$depth <= 300] == "Intermediate (70-300 km)"),
  all(quakes_clean$depth_group[quakes_clean$depth > 300] == "Deep (>300 km)")
)

# Check cumulative magnitude-frequency per year
for (yr in year_stats$year) {
  df <- cum_freq[cum_freq$year == yr, ]
  df <- df[order(df$mag), ]
  
  stopifnot(
    df$cum_count[1] == year_stats$count[year_stats$year == yr],
    all(diff(df$cum_count) <= 0),
    tail(df$cum_count, 1) >= 1
  )
}

cat("All validation checks passed.\n")