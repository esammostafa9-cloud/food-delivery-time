builds <- function(p) {
  expect_s3_class(p, "ggplot")
  expect_no_error(ggplot2::ggplot_build(p))
}

test_that("the lead chart draws the baseline's own slope", {
  d <- clean_orders(fake_orders(300))
  model <- lm(baseline_formula(), d)
  p <- plot_age_jump(d, model)
  builds(p)
  line <- ggplot2::ggplot_build(p)$data[[1]]
  slope <- diff(range(line$y)) / diff(range(line$x))
  expect_equal(slope, abs(coef(model)[["age"]]), tolerance = 1e-6)
})

test_that("the effects chart draws from the result table", {
  p <- plot_effects(data.frame(term = c("farTRUE", "olderTRUE"), estimate = c(4, 5),
                               low = c(3, 4), high = c(5, 6)), c(km = 9.5, age = 30, rating = 4.5))
  builds(p)
  expect_setequal(p$data$label, c("Distance beyond 9.5 km", "Courier aged 30 or over"))
})
