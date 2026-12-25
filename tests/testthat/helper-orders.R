# Made-up orders in the raw Kaggle format, so the tests never need the real file.
fake_orders <- function(n = 400, seed = 1) {
  set.seed(seed)
  pick <- function(x) sample(x, n, replace = TRUE)
  ordered <- 60 * pick(8:22) + pick(seq(0, 55, 5))
  clock <- function(m) sprintf("%02d:%02d:00", (m %/% 60) %% 24, m %% 60)
  lat <- runif(n, 12, 23)
  lon <- runif(n, 73, 80)
  offset <- pick(c(0.01, 0.03, 0.05, 0.07, 0.09, 0.11, 0.13))
  data.frame(
    ID = sprintf("0x%04d", seq_len(n)),
    Delivery_person_ID = sprintf("CITYRES%02dDEL01", pick(1:20)),
    Delivery_person_Age = as.character(pick(20:39)),
    Delivery_person_Ratings = as.character(pick(seq(4, 5, 0.1))),
    Restaurant_latitude = sprintf("%.6f", lat),
    Restaurant_longitude = sprintf("%.6f", lon),
    Delivery_location_latitude = sprintf("%.6f", lat + offset),
    Delivery_location_longitude = sprintf("%.6f", lon + offset),
    Order_Date = sprintf("%02d-03-2022", pick(1:28)),
    Time_Orderd = clock(ordered),
    Time_Order_picked = clock(ordered + pick(c(5, 10, 15))),
    Weatherconditions = paste("conditions", pick(c("Sunny", "Cloudy", "Fog"))),
    Road_traffic_density = pick(c("Low", "Medium", "High", "Jam")),
    Vehicle_condition = as.character(pick(0:2)),
    Type_of_order = pick(c("Snack", "Meal")),
    Type_of_vehicle = pick(c("motorcycle", "scooter", "electric_scooter")),
    multiple_deliveries = as.character(pick(0:2)),
    Festival = pick(c("No", "No", "No", "Yes")),
    City = pick(c("Metropolitian", "Urban")),
    `Time_taken(min)` = paste("(min)", round(rnorm(n, 26, 3))),
    check.names = FALSE
  )
}
