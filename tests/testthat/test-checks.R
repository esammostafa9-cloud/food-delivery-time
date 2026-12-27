# Orders whose delivery time jumps by 6 minutes at age 30 and depends on nothing else.
age_jump_orders <- function() {
  d <- clean_orders(fake_orders(600, seed = 2))
  set.seed(3)
  d$minutes <- 20 + 6 * (d$age >= 30) + rnorm(nrow(d))
  d
}

test_that("the lack-of-fit test catches a jump that a straight line hides", {
  got <- lack_of_fit(age_jump_orders())
  expect_equal(got$variable, c("km", "age", "rating", "condition", "extra_orders"))
  expect_lt(got$p[got$variable == "age"], 0.001)
  expect_gt(got$p[got$variable == "condition"], 0.001)
})

test_that("average residuals show where the line is wrong", {
  d <- data.frame(minutes = c(1, 3, 10, 20), age = c(20, 20, 21, 25))
  flat <- lm(minutes ~ 1, d)
  got <- residual_profile(flat, d, "age", width = 1)
  expect_equal(got$value, c(20, 21, 25))
  expect_equal(got$n, c(2, 1, 1))
  expect_equal(got$mean_residual, c(-6.5, 1.5, 11.5))
})

found <- function(audit, pattern) audit$found[grepl(pattern, audit$check)]

test_that("the audit measures customers placed on a perfect diagonal", {
  raw <- fake_orders(4)
  expect_equal(found(audit_data(raw), "north and east"), 1)
  raw$Delivery_location_latitude[1] <- as.character(as.numeric(raw$Delivery_location_latitude[1]) + 0.5)
  expect_equal(found(audit_data(raw), "north and east"), 0.75)
})

test_that("the audit compares weather for orders in the same city and minute", {
  raw <- fake_orders(4)
  raw$Order_Date <- "01-03-2022"
  raw$Time_Orderd <- c("10:00:00", "10:00:00", "11:00:00", "12:00:00")
  raw$Weatherconditions <- c("conditions Fog", "conditions Fog", "conditions Sunny", "conditions Fog")
  expect_equal(found(audit_data(raw), "same weather"), 1)
  raw$Weatherconditions[2] <- "conditions Sunny"
  expect_equal(found(audit_data(raw), "same weather"), 0)
})

test_that("the audit counts ages per courier and pickup delays", {
  raw <- fake_orders(4)
  raw$Delivery_person_ID <- c("AAARES01DEL01", "AAARES01DEL01", "AAARES01DEL01", "BBBRES01DEL01")
  raw$Delivery_person_Age <- c("20", "30", "40", "25")
  raw$Time_Orderd <- "10:00:00"
  raw$Time_Order_picked <- c("10:05:00", "10:05:00", "10:10:00", "10:10:00")
  got <- audit_data(raw)
  expect_equal(found(got, "ages"), 2)
  expect_equal(found(got, "pickup delays"), 2)
})

test_that("rows lost in cleaning are counted by group", {
  raw <- fake_orders(50)
  raw$Type_of_vehicle[1:2] <- "bicycle"
  raw$Restaurant_latitude[1:2] <- "0"
  got <- dropped_rows(raw)
  bike <- got[got$group == "vehicle: bicycle", ]
  expect_equal(c(bike$before, bike$after), c(2, 0))
  expect_equal(sum(got$after[startsWith(got$group, "condition")]), 48)
})

test_that("the Breusch-Pagan test separates even from uneven spread", {
  set.seed(8)
  x <- runif(2000)
  even <- lm(y ~ x, data.frame(x, y = x + rnorm(2000)))
  uneven <- lm(y ~ x, data.frame(x, y = x + rnorm(2000, sd = 0.2 + x)))
  expect_gt(breusch_pagan(even)[["p"]], 0.01)
  expect_lt(breusch_pagan(uneven)[["p"]], 1e-10)
})

test_that("the audit counts clock times that have two traffic levels", {
  raw <- fake_orders(3)
  raw$Time_Orderd <- c("10:00:00", "10:00:00", "11:00:00")
  raw$Road_traffic_density <- c("Low", "Low", "Jam")
  expect_equal(found(audit_data(raw), "traffic"), 0)
  raw$Road_traffic_density[2] <- "Jam"
  expect_equal(found(audit_data(raw), "traffic"), 1)
})

test_that("the audit checks the weather on the lowest-rated orders", {
  raw <- fake_orders(4)
  raw$Delivery_person_Ratings <- c("2.5", "3", "3.4", "4.8")
  raw$Weatherconditions <- c("conditions Sunny", "conditions Sunny", NA, "conditions Fog")
  expect_equal(found(audit_data(raw), "rated below 3.5"), 1)
  raw$Weatherconditions[2] <- "conditions Fog"
  expect_equal(found(audit_data(raw), "rated below 3.5"), 0.5)
})

test_that("the audit measures how much the courier explains", {
  raw <- fake_orders(400)
  raw$Delivery_person_ID <- rep(sprintf("CITYRES%02dDEL01", 1:20), 20)
  set.seed(9)
  minutes <- 20 + sample(20)[rep(1:20, 20)]
  raw[["Time_taken(min)"]] <- paste("(min)", minutes)
  expect_equal(found(audit_data(raw), "which courier"), 1)
  raw[["Time_taken(min)"]] <- paste("(min)", sample(minutes))
  expect_lt(abs(found(audit_data(raw), "which courier")), 0.1)
})
