d <- clean_orders(fake_orders(1500))
jumps <- c(km = 9.5, age = 30, rating = 4.5)
d <- add_jumps(d, jumps)
original <- lm(baseline_formula(), d)
corrected <- lm(jump_formula("weather:older"), d)

test_that("profiles average the same orders for the data and both models", {
  p <- demo_profile(d, "age", 30, original, corrected, smallest = 1)
  at_25 <- d$age == 25
  row <- p[p$weather == "All" & p$x == 25, ]
  expect_equal(row$n, sum(at_25))
  expect_equal(row$actual, mean(d$minutes[at_25]))
  expect_equal(row$original, mean(predict(original, d[at_25, ])))
  expect_equal(row$corrected, mean(predict(corrected, d[at_25, ])))
  expect_setequal(p$weather, c("All", levels(d$weather)))
})

test_that("small groups are pooled, so no order is lost and none crosses the step", {
  x <- rep(1:6, c(30, 5, 5, 30, 3, 40))
  expect_equal(as.vector(table(pool_small(x, cut = 4, smallest = 20))), c(40, 30, 43))
  expect_equal(unique(pool_small(c(1, 1, 5, 5), cut = 4, smallest = 20)), c(1, 5))
  p <- demo_profile(d, "rating", 4.5, original, corrected, smallest = 20)
  expect_true(all(p$n >= 20))
  expect_equal(sum(p$n[p$weather == "All"]), nrow(d))
})

test_that("the gaps come straight from the orders", {
  gaps <- demo_gaps(d)
  fog <- d[d$weather == "Fog", ]
  expect_equal(gaps$gap[gaps$variable == "rating" & gaps$weather == "Fog"],
               mean(fog$minutes[fog$low_rating]) - mean(fog$minutes[!fog$low_rating]))
  expect_equal(nrow(gaps), 3 * (1 + nlevels(d$weather)))
})

test_that("the demo file holds both models and made-up orders to check them with", {
  file <- tempfile(fileext = ".js")
  write_demo(file, d, original, corrected, jumps, c(original = 4.7, corrected = 3.6))
  text <- paste(readLines(file), collapse = "\n")
  expect_match(text, "^// Written by run.R")
  demo <- jsonlite::fromJSON(sub(";\\s*$", "", sub("^.*?window.DEMO = ", "", text)))
  expect_equal(demo$models$original$age, coef(original)[["age"]], tolerance = 1e-6)
  expect_false(anyNA(unlist(demo$models)))
  expect_gte(nrow(demo$checks), 50)
  expect_equal(demo$checks$original, unname(predict(original, demo$checks)), tolerance = 1e-4)
})
