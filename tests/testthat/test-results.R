# The committed tables must come from a complete run whose baseline matched its known scores.
root <- file.path("..", "..")
tables <- list.files(file.path(root, "results"), pattern = "\\.csv$", full.names = TRUE)

test_that("no result is missing", {
  expect_gt(length(tables), 10)
  for (f in tables) expect_false(anyNA(read.csv(f)), info = basename(f))
})

test_that("the committed baseline has its known scores", {
  got <- read.csv(file.path(root, "results", "baseline.csv"))
  got <- setNames(got$value, got$measure)
  expect_true(check_baseline(got[["train_r2"]], c(r2 = got[["test_r2"]], rmse = got[["test_rmse"]],
                                                  mae = got[["test_mae"]])))
})
