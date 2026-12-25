builds <- function(p) {
  expect_s3_class(p, "ggplot")
  expect_no_error(ggplot2::ggplot_build(p))
}

test_that("the lead chart draws the original model's own slope", {
  d <- clean_orders(fake_orders(300))
  model <- lm(baseline_formula(), d)
  p <- plot_age_jump(d, model)
  builds(p)
  line <- ggplot2::ggplot_build(p)$data[[1]]
  slope <- diff(range(line$y)) / diff(range(line$x))
  expect_equal(slope, abs(coef(model)[["age"]]), tolerance = 1e-6)
})

test_that("the other charts draw from the result tables", {
  scores <- data.frame(model = c("Original model", "With jumps", "With jumps and interactions",
                                 "Random forest (yardstick)"), r2 = c(0.5, 0.6, 0.7, 0.8))
  builds(plot_scores(scores))
  builds(plot_offsets(fake_orders(50)))
  builds(plot_effects(data.frame(term = c("farTRUE", "olderTRUE"), estimate = c(4, 5),
                                 low = c(3, 4), high = c(5, 6))))
})

test_that("the residual chart draws both views", {
  d <- clean_orders(fake_orders(300))
  builds(plot_two_views(lm(baseline_formula(), d), d))
})
