# Question the baseline model, and question the data.

# Average residual at each value of one variable. A straight line that fits stays near zero.
residual_profile <- function(model, d, var, width) {
  value <- round(d[[var]] / width) * width
  residual <- d$minutes - predict(model, d)
  mean_residual <- tapply(residual, value, mean)
  data.frame(value = as.numeric(names(mean_residual)),
             n = as.vector(table(value)),
             mean_residual = as.vector(mean_residual))
}

# Does letting a variable take any shape beat the baseline's straight line for it?
lack_of_fit <- function(d, vars = c("km", "age", "rating", "condition", "extra_orders")) {
  line <- lm(baseline_formula(), d)
  rows <- lapply(vars, function(v) {
    d$any_shape <- factor(if (v == "km") round(d[[v]]) else d[[v]])
    free <- lm(update(baseline_formula(), . ~ . + any_shape), d)
    test <- anova(line, free)
    data.frame(variable = v, f = test$F[2], p = test[["Pr(>F)"]][2],
               r2_gain = summary(free)$r.squared - summary(line)$r.squared)
  })
  do.call(rbind, rows)
}

# Does the spread of the errors change with the predictors? (Koenker's version of the test.)
breusch_pagan <- function(model) {
  x <- model.matrix(model)
  squared <- residuals(model)^2
  left <- sum(lm.fit(x, squared)$residuals^2)
  statistic <- length(squared) * (1 - left / sum((squared - mean(squared))^2))
  c(statistic = statistic, p = pchisq(statistic, ncol(x) - 1, lower.tail = FALSE))
}

# Does the file behave like records of real deliveries?
audit_data <- function(raw) {
  offset <- function(end, start) {
    abs(as.numeric(raw[[paste0("Delivery_location_", end)]])) -
      abs(as.numeric(raw[[paste0("Restaurant_", start)]]))
  }
  north <- offset("latitude", "latitude")
  east <- offset("longitude", "longitude")

  # The courier ID starts with a code for the city, then "RES".
  city <- sub("RES.*", "", raw$Delivery_person_ID)
  known <- !is.na(raw$Weatherconditions) & !is.na(raw$Time_Orderd)
  weather <- raw$Weatherconditions[known]
  same_moment <- table(paste(city, raw$Order_Date, raw$Time_Orderd)[known], weather)
  pairs <- function(n) sum(n * (n - 1) / 2)
  shared <- pairs(same_moment) / pairs(rowSums(same_moment))
  by_chance <- sum(prop.table(table(weather))^2)

  ages <- tapply(raw$Delivery_person_Age, raw$Delivery_person_ID,
                 function(x) length(unique(x[!is.na(x)])))
  delay <- (minutes_of_day(raw$Time_Order_picked) - minutes_of_day(raw$Time_Orderd)) %% 1440

  timed <- !is.na(raw$Time_Orderd) & !is.na(raw$Road_traffic_density)
  levels_per_time <- tapply(raw$Road_traffic_density[timed], raw$Time_Orderd[timed],
                            function(x) length(unique(x)))
  # Adjusted for the number of couriers, so it stays near 0 when the courier makes no difference.
  minutes <- as.numeric(sub("(min)", "", raw[["Time_taken(min)"]], fixed = TRUE))
  courier <- factor(raw$Delivery_person_ID)
  within <- sum((minutes - ave(minutes, courier))^2) / (length(minutes) - nlevels(courier))
  by_courier <- 1 - within / var(minutes)

  low_rated <- known & as.numeric(raw$Delivery_person_Ratings) < 3.5

  data.frame(
    check = c("Share of customers exactly as far north and east of the restaurant",
              "Number of different distances north",
              "Chance that two orders in the same city and minute have the same weather",
              "Different ages recorded for a typical courier ID",
              "Number of different pickup delays",
              "Clock times that ever have two different traffic levels",
              "Share of orders rated below 3.5 that had sunny weather",
              "Share of the variation in delivery time explained by which courier it was"),
    found = c(mean(abs(north - east) < 2e-6), length(unique(round(north, 2))),
              shared, median(ages), length(unique(delay[!is.na(delay)])),
              sum(levels_per_time > 1),
              mean(raw$Weatherconditions[which(low_rated)] == "conditions Sunny"), by_courier),
    if_real = c("close to 0", "thousands",
                sprintf("close to 1 (pure chance gives %.3f)", by_chance),
                "1, or 2 around a birthday", "dozens",
                paste("most of the", length(levels_per_time)), "about 1 in 6",
                "clearly above 0")
  )
}

# Which kinds of order do the cleaning rules remove?
dropped_rows <- function(raw) {
  clean <- clean_orders(raw)
  count <- function(label, before, after) {
    groups <- sort(unique(before[!is.na(before)]))
    data.frame(group = paste0(label, ": ", groups),
               before = as.vector(table(factor(before, groups))),
               after = as.vector(table(factor(after, groups))))
  }
  rbind(count("vehicle", raw$Type_of_vehicle, as.character(clean$vehicle)),
        count("condition", as.numeric(raw$Vehicle_condition), clean$condition))
}
