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

# Nearly every candidate is a decimal, so compare with a small margin: 4.5 must count as 4.5.
at_least <- function(x, cut) x >= cut - 1e-6

# Start with straight lines for distance, age and rating. Twice over, swap each one for the
# single step that leaves the smallest squared error, holding the other two as they stand.
find_jumps <- function(d) {
  candidates <- list(km = seq(2, 20, 0.5), age = 21:39, rating = seq(3.9, 5, 0.1))
  others <- model.matrix(
    ~ traffic + vehicle + weather + factor(condition) + factor(extra_orders) +
      festival + city + time_of_day + pickup_delay, d)
  current <- as.matrix(d[names(candidates)])
  cuts <- c(km = NA_real_, age = NA_real_, rating = NA_real_)
  for (pass in 1:2) {
    for (v in names(candidates)) {
      squared_error <- vapply(candidates[[v]], function(cut) {
        current[, v] <- at_least(d[[v]], cut)
        sum(lm.fit(cbind(others, current), d$minutes)$residuals^2)
      }, numeric(1))
      cuts[v] <- candidates[[v]][which.min(squared_error)]
      current[, v] <- at_least(d[[v]], cuts[v])
    }
  }
  cuts
}

add_jumps <- function(d, jumps) {
  d$far <- at_least(d$km, jumps[["km"]])
  d$older <- at_least(d$age, jumps[["age"]])
  d$low_rating <- !at_least(d$rating, jumps[["rating"]])
  d$condition_f <- factor(d$condition)
  d$extra_f <- factor(d$extra_orders)
  d
}

# Cross-validated error, using the fold numbers in d$fold.
cv_rmse <- function(formula, d) {
  x <- model.matrix(formula, d)
  predicted <- rep(NA_real_, nrow(d))
  for (k in unique(d$fold)) {
    held_out <- d$fold == k
    coefs <- lm.fit(x[!held_out, ], d$minutes[!held_out])$coefficients
    coefs[is.na(coefs)] <- 0
    predicted[held_out] <- x[held_out, ] %*% coefs
    # A category the model never saw has no estimate, so leave those rows out of the score.
    unseen <- colSums(x[!held_out, ] != 0) == 0
    predicted[held_out][rowSums(x[held_out, unseen, drop = FALSE] != 0) > 0] <- NA
  }
  sqrt(mean((d$minutes - predicted)^2, na.rm = TRUE))
}
