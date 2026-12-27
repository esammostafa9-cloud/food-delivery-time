# Read and clean the raw Kaggle file.

DATA_URL <- "https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset"

RAW_COLUMNS <- c(
  "Delivery_person_ID", "Delivery_person_Age", "Delivery_person_Ratings",
  "Restaurant_latitude", "Restaurant_longitude",
  "Delivery_location_latitude", "Delivery_location_longitude",
  "Order_Date", "Time_Orderd", "Time_Order_picked", "Weatherconditions",
  "Road_traffic_density", "Vehicle_condition", "Type_of_vehicle",
  "multiple_deliveries", "Festival", "City", "Time_taken(min)"
)

# Everything stays text here, so odd values are handled in one place: clean_orders().
read_orders <- function(path = "data/train.csv") {
  if (!file.exists(path)) {
    stop("No file at ", path, ". Download train.csv from ", DATA_URL,
         " and save it as data/train.csv.", call. = FALSE)
  }
  raw <- read.csv(path, colClasses = "character", check.names = FALSE)
  missing_columns <- setdiff(RAW_COLUMNS, names(raw))
  if (length(missing_columns)) {
    stop(path, " is missing: ", paste(missing_columns, collapse = ", "),
         ". Use Kaggle's train.csv; its test.csv has no delivery times.", call. = FALSE)
  }
  raw[] <- lapply(raw, function(x) {
    x <- trimws(x)
    replace(x, x %in% c("", "NA", "NaN", "conditions NaN"), NA)
  })
  raw
}

# Great-circle distance, using the Earth's radius at the equator.
haversine_km <- function(lat1, lon1, lat2, lon2) {
  rad <- pi / 180
  h <- sin((lat2 - lat1) * rad / 2)^2 +
    cos(lat1 * rad) * cos(lat2 * rad) * sin((lon2 - lon1) * rad / 2)^2
  2 * 6378.137 * asin(pmin(1, sqrt(h)))
}

minutes_of_day <- function(clock) {
  parts <- strsplit(clock, ":", fixed = TRUE)
  vapply(parts, function(p) {
    if (length(p) < 2) NA_real_ else 60 * as.numeric(p[1]) + as.numeric(p[2])
  }, numeric(1))
}

# impute = FALSE drops rows with gaps instead of filling them (sensitivity check).
# Row names stay the raw row numbers, so results can be traced back to the file.
clean_orders <- function(raw, impute = TRUE) {
  number <- function(column) as.numeric(raw[[column]])
  within <- function(x, low, high) replace(x, which(x < low | x > high), NA)
  # Some coordinates have a flipped sign, so use their size.
  lat1 <- abs(number("Restaurant_latitude"))
  lon1 <- abs(number("Restaurant_longitude"))
  lat2 <- abs(number("Delivery_location_latitude"))
  lon2 <- abs(number("Delivery_location_longitude"))
  ordered <- minutes_of_day(raw$Time_Orderd)
  hour <- ordered %/% 60

  d <- data.frame(
    minutes = as.numeric(sub("(min)", "", raw[["Time_taken(min)"]], fixed = TRUE)),
    km = haversine_km(lat1, lon1, lat2, lon2),
    traffic = raw$Road_traffic_density,
    vehicle = raw$Type_of_vehicle,
    weather = sub("^conditions ", "", raw$Weatherconditions),
    condition = number("Vehicle_condition"),
    extra_orders = number("multiple_deliveries"),
    festival = raw$Festival,
    city = sub("Metropolitian", "Metropolitan", raw$City),
    time_of_day = as.character(cut(hour, c(-1, 0, 10, 14, 17, 21, 24),
      c("Late Night", "Morning", "Lunch", "Afternoon", "Dinner", "Late Night"))),
    hour = hour,
    age = within(number("Delivery_person_Age"), 18, 60),
    rating = within(number("Delivery_person_Ratings"), 1, 5),
    # The modulo keeps orders picked up after midnight positive.
    pickup_delay = (minutes_of_day(raw$Time_Order_picked) - ordered) %% 1440
  )

  valid_gps <- lat1 != 0 & lon1 != 0 & lat2 != 0 & lon2 != 0
  keep <- valid_gps & !is.na(ordered)
  d <- d[keep, ]
  counts <- c(raw = nrow(raw), valid_gps = sum(valid_gps), final = sum(keep))

  if (impute) {
    d[names(d) != "minutes"] <- lapply(d[names(d) != "minutes"], function(x) {
      fill <- if (is.numeric(x)) median(x, na.rm = TRUE) else names(which.max(table(x)))
      replace(x, is.na(x), fill)
    })
  } else {
    d <- d[complete.cases(d), ]
  }

  reference <- c(traffic = "Low", vehicle = "motorcycle", weather = "Sunny",
                 festival = "No", city = "Metropolitan", time_of_day = "Morning")
  for (v in names(reference)) d[[v]] <- relevel(factor(d[[v]]), reference[[v]])
  attr(d, "rows") <- counts
  d
}
