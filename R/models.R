# Fit, search and score the models.

split_rows <- function(d, seed = 66804) {
  set.seed(seed)
  i <- sample(seq_len(nrow(d)), floor(0.8 * nrow(d)))
  list(train = d[i, ], test = d[-i, ])
}

baseline_formula <- function() {
  minutes ~ km + traffic + vehicle + weather + condition + extra_orders +
    festival + city + time_of_day + age + rating + pickup_delay
}

score <- function(actual, predicted) {
  error <- actual - predicted
  c(r2 = 1 - sum(error^2) / sum((actual - mean(actual))^2),
    rmse = sqrt(mean(error^2)),
    mae = mean(abs(error)))
}

# The published numbers. If the rebuild drifts from them, nothing after it is a fair comparison.
BASELINE <- c(train_r2 = 0.5981, r2 = 0.5963, rmse = 5.9328, mae = 4.7376)

check_baseline <- function(train_r2, test_scores) {
  actual <- round(c(train_r2 = train_r2, test_scores[c("r2", "rmse", "mae")]), 4)
  if (!isTRUE(all.equal(actual, BASELINE, tolerance = 1e-9))) {
    show <- function(x) paste(names(x), sprintf("%.4f", x), collapse = ", ")
    stop("Baseline not reproduced. Expected ", show(BASELINE), "; got ", show(actual), ".", call. = FALSE)
  }
  invisible(TRUE)
}
