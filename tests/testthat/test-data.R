test_that("missing or wrong files explain themselves", {
  expect_error(read_orders("nope.csv"), "kaggle.com/datasets/gauravmalik26")
  f <- tempfile(fileext = ".csv")
  write.csv(data.frame(ID = "1"), f, row.names = FALSE)
  expect_error(read_orders(f), "Time_taken\\(min\\)")
})

test_that("missing markers never become categories", {
  f <- tempfile(fileext = ".csv")
  raw <- fake_orders(20)
  raw$City[1] <- "NaN "
  raw$Weatherconditions[2] <- "conditions NaN"
  write.csv(raw, f, row.names = FALSE)
  got <- read_orders(f)
  expect_true(is.na(got$City[1]))
  expect_true(is.na(got$Weatherconditions[2]))
})

test_that("distance is right", {
  expect_equal(haversine_km(0, 0, 0, 1), 111.3195, tolerance = 1e-4)
})

test_that("cleaning follows the rules", {
  raw <- fake_orders(50)
  raw$Restaurant_latitude[1] <- "0"      # dropped
  raw$Time_Orderd[2] <- NA               # dropped
  raw$Restaurant_latitude[3] <- "-22.7"  # sign fixed, kept
  raw$Delivery_person_Age[4] <- "15"     # invalid, filled with the median
  raw$Time_Orderd[5] <- "23:55:00"       # picked up after midnight
  raw$Time_Order_picked[5] <- "00:05:00"
  d <- clean_orders(raw)
  expect_equal(unname(attr(d, "rows")), c(50, 49, 48))
  expect_false(anyNA(d))
  expect_gte(min(d$age), 18)
  expect_equal(d$pickup_delay[3], 10)
  expect_equal(levels(d$traffic)[1], "Low")
  expect_true("Metropolitan" %in% levels(d$city))
  expect_equal(nrow(clean_orders(raw, impute = FALSE)), 47)
})

test_that("cleaned rows keep their raw row number", {
  raw <- fake_orders(50)
  raw$Restaurant_latitude[1] <- "0"
  raw$Delivery_person_Age[4] <- NA
  expect_equal(rownames(clean_orders(raw))[1], "2")
  expect_false("4" %in% rownames(clean_orders(raw, impute = FALSE)))
})

test_that("orders just after midnight count as late night, not morning", {
  raw <- fake_orders(50)
  raw$Time_Orderd[1:5] <- c("00:05:00", "23:55:00", "08:00:00", "10:59:00", "11:00:00")
  expect_equal(as.character(clean_orders(raw)$time_of_day[1:5]),
               c("Late Night", "Late Night", "Morning", "Morning", "Lunch"))
})

test_that("gaps are filled with the median or the most common value", {
  raw <- fake_orders(300)
  raw$Delivery_person_Age <- rep(c("20", "22", "39"), 100)
  raw$Type_of_vehicle <- rep(c("scooter", "scooter", "motorcycle"), 100)
  raw$Delivery_person_Age[3] <- raw$Type_of_vehicle[3] <- NA
  got <- clean_orders(raw)["3", ]
  expect_equal(got$age, 22)
  expect_equal(as.character(got$vehicle), "scooter")
})
