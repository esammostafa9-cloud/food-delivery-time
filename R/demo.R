# Data for the interactive page in docs/demo. It holds averages, coefficients and made-up
# orders, never rows from the Kaggle file.

# Averages of only a few orders jump around, so join each small group to its neighbours until it
# holds enough. Groups never cross the step.
pool_small <- function(x, cut, smallest) {
  value <- factor(x)
  sizes <- as.vector(table(value))
  group <- seq_along(sizes)
  for (side in split(group, at_least(as.numeric(levels(value)), cut))) {
    start <- side[1]
    total <- 0
    last_full <- NULL
    for (i in side) {
      group[i] <- start
      total <- total + sizes[i]
      if (total >= smallest) {
        last_full <- start
        start <- i + 1
        total <- 0
      }
    }
    if (total > 0 && !is.null(last_full)) group[side[side >= start]] <- last_full
  }
  as.numeric(levels(value))[group[as.integer(value)]]
}

# Average delivery time along one variable, next to what each model predicts for those same orders.
demo_profile <- function(d, var, cut, original, corrected, smallest = 20) {
  d$x <- if (var == "km") round(d$km) else round(d[[var]], 1)
  d$original <- predict(original, d)
  d$corrected <- predict(corrected, d)
  rows <- lapply(c("All", levels(d$weather)), function(w) {
    here <- if (w == "All") d else d[d$weather == w, ]
    group <- pool_small(here$x, cut, smallest)
    means <- aggregate(here[c("x", "minutes", "original", "corrected")], list(group = group), mean)
    data.frame(weather = w, x = round(means$x, 1), actual = means$minutes, original = means$original,
               corrected = means$corrected, n = as.vector(table(group)))
  })
  rows <- do.call(rbind, rows)
  rows[rows$n >= smallest, ]
}

# How much longer orders on the slow side of each step took. tests/demo.test.mjs checks the page's
# headlines against these.
demo_gaps <- function(d) {
  slow <- list(age = d$older, rating = d$low_rating, km = d$far)
  rows <- expand.grid(weather = c("All", levels(d$weather)), variable = names(slow), stringsAsFactors = FALSE)
  rows$gap <- mapply(function(w, v) {
    here <- w == "All" | d$weather == w
    mean(d$minutes[here & slow[[v]]]) - mean(d$minutes[here & !slow[[v]]])
  }, rows$weather, rows$variable)
  rows
}

# Made-up orders with R's own predictions. tests/demo.test.mjs checks that the page agrees.
demo_checks <- function(d, original, corrected, jumps, n = 60) {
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
  orders$corrected <- predict(corrected, add_jumps(orders, jumps))
  orders
}

write_demo <- function(path, d, original, corrected, jumps, mae) {
  coefs <- function(model) as.list(signif(coef(model)[!is.na(coef(model))], 10))
  profiles <- lapply(c(age = "age", rating = "rating", km = "km"), function(v) {
    p <- demo_profile(d, v, jumps[[v]], original, corrected)
    p[c("actual", "original", "corrected")] <- round(p[c("actual", "original", "corrected")], 2)
    p
  })
  demo <- list(jumps = as.list(jumps), mae = as.list(round(mae, 2)), orders = nrow(d), profiles = profiles,
               models = list(original = coefs(original), corrected = coefs(corrected)),
               gaps = demo_gaps(d), checks = demo_checks(d, original, corrected, jumps))
  json <- jsonlite::toJSON(demo, auto_unbox = TRUE, digits = 10)
  writeLines(c("// Written by run.R. Averages, coefficients and made-up orders only.",
               paste0("window.DEMO = ", json, ";")), path)
}
