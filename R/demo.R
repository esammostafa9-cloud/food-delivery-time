# Data for the interactive page in docs/demo. It holds averages, coefficients and made-up
# orders, never rows from the Kaggle file.

# Average delivery time at each value of one variable, next to what each model predicts for
# those same orders. Averages of only a few orders are left out because they jump around.
demo_profile <- function(d, var, original, corrected, smallest = 20) {
  d$x <- if (var == "km") round(d$km) else round(d[[var]], 1)
  d$original <- predict(original, d)
  d$corrected <- predict(corrected, d)
  rows <- lapply(c("All", levels(d$weather)), function(w) {
    here <- if (w == "All") d else d[d$weather == w, ]
    means <- aggregate(cbind(actual = minutes, original, corrected) ~ x, here, mean)
    cbind(weather = w, means, n = as.vector(table(here$x)))
  })
  rows <- do.call(rbind, rows)
  rows[rows$n >= smallest, ]
}

# Made-up orders with R's own predictions. tests/demo.test.mjs checks that the page agrees.
demo_checks <- function(d, original, corrected, n = 60) {
  set.seed(66807)
  pick <- function(x) sample(x, n, replace = TRUE)
  orders <- data.frame(
    km = pick(seq(1.5, 20.5, 0.5)), age = pick(20:39), rating = pick(seq(3.5, 5, 0.1)),
    condition = pick(sort(unique(d$condition))), extra_orders = pick(sort(unique(d$extra_orders))),
    pickup_delay = pick(c(5, 10, 15)), traffic = pick(levels(d$traffic)), vehicle = pick(levels(d$vehicle)),
    weather = rep_len(levels(d$weather), n), festival = pick(levels(d$festival)),
    city = pick(levels(d$city)), time_of_day = pick(levels(d$time_of_day))
  )
  orders$original <- predict(original, orders)
  jumps <- attr(d, "jumps")
  ready <- add_jumps(orders, jumps)
  orders$corrected <- predict(corrected, ready)
  orders
}

write_demo <- function(path, d, original, corrected, jumps, mae) {
  attr(d, "jumps") <- jumps
  coefs <- function(model) as.list(signif(coef(model)[!is.na(coef(model))], 10))
  profiles <- lapply(c(age = "age", rating = "rating", km = "km"), function(v) {
    p <- demo_profile(d, v, original, corrected)
    p[c("actual", "original", "corrected")] <- round(p[c("actual", "original", "corrected")], 2)
    p
  })
  demo <- list(jumps = as.list(jumps), mae = as.list(round(mae, 2)), orders = nrow(d), profiles = profiles,
               models = list(original = coefs(original), corrected = coefs(corrected)),
               checks = demo_checks(d, original, corrected))
  json <- jsonlite::toJSON(demo, auto_unbox = TRUE, digits = 10)
  writeLines(c("// Written by run.R. Averages, coefficients and made-up orders only.",
               paste0("window.DEMO = ", json, ";")), path)
}
