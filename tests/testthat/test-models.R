test_that("scores are computed by hand-checkable rules", {
  got <- score(c(1, 2, 3), c(1, 2, 5))
  expect_equal(got, c(r2 = -1, rmse = sqrt(4 / 3), mae = 2 / 3))
})

test_that("the split repeats and keeps test rows in order", {
  d <- clean_orders(fake_orders(400))
  s <- split_rows(d)
  expect_identical(s, split_rows(d))
  expect_equal(c(nrow(s$train), nrow(s$test)), c(320, 80))
  expect_false(is.unsorted(as.numeric(rownames(s$test))))
  expect_length(intersect(rownames(s$train), rownames(s$test)), 0)
})

test_that("a baseline that does not match stops the run", {
  good <- c(r2 = 0.59632, rmse = 5.93281, mae = 4.73762)
  expect_true(check_baseline(0.59811, good))
  expect_error(check_baseline(0.5, good), "0.5981")
  expect_error(check_baseline(0.59811, replace(good, "mae", 4.8)), "4.7376")
})
