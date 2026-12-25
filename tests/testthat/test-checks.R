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
