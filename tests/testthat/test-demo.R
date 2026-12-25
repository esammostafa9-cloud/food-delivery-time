d <- clean_orders(fake_orders(1500))
jumps <- c(km = 9.5, age = 30, rating = 4.5)
d <- add_jumps(d, jumps)
original <- lm(baseline_formula(), d)
corrected <- lm(jump_formula("weather:older"), d)

test_that("profiles average the same orders for the data and both models", {
  p <- demo_profile(d, "age", original, corrected, smallest = 1)
  at_25 <- d$age == 25
  row <- p[p$weather == "All" & p$x == 25, ]
  expect_equal(row$n, sum(at_25))
  expect_equal(row$actual, mean(d$minutes[at_25]))
  expect_equal(row$original, mean(predict(original, d[at_25, ])))
  expect_equal(row$corrected, mean(predict(corrected, d[at_25, ])))
  expect_setequal(p$weather, c("All", levels(d$weather)))
})

test_that("averages of only a few orders are left out", {
  p <- demo_profile(d, "age", original, corrected, smallest = 20)
  expect_true(all(p$n >= 20))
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
