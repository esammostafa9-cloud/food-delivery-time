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

# Share of predictions that land within so many minutes of the truth.
share_within <- function(actual, predicted, minutes) {
  error <- abs(actual - predicted)
  setNames(vapply(minutes, function(m) mean(error <= m), numeric(1)), paste0("within_", minutes))
}

# The baseline's known scores. If a change to the cleaning or the split moves them, every
# comparison after it moves too, so stop and make that change a deliberate one.
BASELINE <- c(train_r2 = 0.5982, r2 = 0.5966, rmse = 5.9308, mae = 4.7355)

check_baseline <- function(train_r2, test_scores) {
  actual <- round(c(train_r2 = train_r2, test_scores[c("r2", "rmse", "mae")]), 4)
  if (!isTRUE(all.equal(actual, BASELINE, tolerance = 1e-9))) {
    show <- function(x) paste(names(x), sprintf("%.4f", x), collapse = ", ")
    stop("The baseline scores changed. Expected ", show(BASELINE), "; got ", show(actual), ".", call. = FALSE)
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

jump_formula <- function(interactions = character()) {
  reformulate(c("far", "older", "low_rating", "condition_f", "extra_f", "traffic", "vehicle",
                "weather", "festival", "city", "time_of_day", "pickup_delay", interactions),
              response = "minutes")
}

# Run f on every item, on several cores. A worker that fails stops the run with its own
# message; mclapply() alone would only return the message as if it were a result.
run_parallel <- function(items, f, cores = 4) {
  # Windows cannot fork, so it works through the items one after another.
  cores <- if (.Platform$OS.type == "windows") 1 else min(cores, parallel::detectCores())
  results <- parallel::mclapply(items, function(item) tryCatch(f(item), error = identity), mc.cores = cores)
  for (r in results) {
    if (inherits(r, "error")) stop("A worker failed: ", conditionMessage(r), call. = FALSE)
    if (is.null(r)) stop("A worker was killed, most likely because memory ran out.", call. = FALSE)
  }
  if (all(lengths(results) == 1)) unlist(results) else results
}

# Add the most useful pair, one at a time, until the best one left cuts the error by under 1%.
choose_interactions <- function(d, min_gain = 0.01, cores = 4) {
  pairs <- combn(c("far", "traffic", "weather", "condition_f", "extra_f", "festival",
                   "older", "low_rating"), 2, paste, collapse = ":")
  chosen <- data.frame(term = character(), rmse = numeric())
  best <- cv_rmse(jump_formula(), d)
  repeat {
    left <- setdiff(pairs, chosen$term)
    if (!length(left)) break
    errors <- run_parallel(left, function(p) cv_rmse(jump_formula(c(chosen$term, p)), d), cores)
    if (min(errors) > best * (1 - min_gain)) break
    best <- min(errors)
    chosen[nrow(chosen) + 1, ] <- list(left[which.min(errors)], best)
  }
  chosen
}

# Harder tests than a random split: orders from dates, couriers or cities the model never saw.
# A courier ID starts with a code for the city, then "RES".
hard_splits <- function(orders, raw) {
  from <- raw[rownames(orders), ]
  day <- as.Date(from$Order_Date, "%d-%m-%Y")
  some <- function(x) x %in% sample(unique(x), ceiling(length(unique(x)) / 5))
  set.seed(66808)
  list("Later dates" = day > sort(day)[floor(0.8 * length(day))],
       "Unseen couriers" = some(from$Delivery_person_ID),
       "Unseen cities" = some(sub("RES.*$", "", from$Delivery_person_ID)))
}

# The whole procedure again on a different split: find the steps and interactions on half of the
# training orders, fit on all of them, score on the held-out ones. The split is random unless
# is_test marks the held-out orders.
repeat_analysis <- function(orders, seed, is_test = NULL) {
  set.seed(seed)
  parts <- if (is.null(is_test)) split_rows(orders, seed) else
    list(train = orders[!is_test, ], test = orders[is_test, ])
  half <- parts$train[sample(nrow(parts$train), floor(nrow(parts$train) / 2)), ]
  half$fold <- sample(rep(1:5, length.out = nrow(half)))
  jumps <- find_jumps(half)
  terms <- choose_interactions(add_jumps(half, jumps), cores = 1)$term
  train <- add_jumps(parts$train, jumps)
  test <- add_jumps(parts$test, jumps)
  formulas <- list(baseline = baseline_formula(), steps = jump_formula(), full = jump_formula(terms))
  scores <- unlist(lapply(formulas, function(f) {
    score(test$minutes, predict(lm(f, train), test))[c("r2", "mae")]
  }))
  names(scores) <- sub("(.*)\\.(.*)", "\\2_\\1", names(scores))
  data.frame(seed = seed, as.list(jumps), interactions = paste(sort(terms), collapse = " + "),
             as.list(scores))
}

# Estimates with 95% intervals that stay valid when the spread of the errors varies. Given the
# day of each order, they also allow orders from the same day to share their errors.
robust_table <- function(model, day = NULL) {
  stopifnot(!anyNA(coef(model)))
  estimate <- coef(model)
  variance <- if (is.null(day)) {
    sandwich::vcovHC(model, type = "HC3")
  } else {
    sandwich::vcovCL(model, cluster = day)
  }
  freedom <- if (is.null(day)) df.residual(model) else length(unique(day)) - 1
  margin <- qt(0.975, freedom) * sqrt(diag(variance))
  data.frame(term = names(estimate), estimate = unname(estimate),
             low = unname(estimate - margin), high = unname(estimate + margin))
}

# Fit the jump model to one slice of the orders, leaving out whatever does not vary there.
fit_slice <- function(d, leave_out) {
  terms <- setdiff(all.vars(jump_formula()), c("minutes", leave_out))
  varies <- vapply(d[terms], function(x) length(unique(x)) > 1, logical(1))
  model <- lm(reformulate(terms[varies], "minutes"), d)
  # An order that is the only one of its kind fits itself perfectly. It tells us nothing
  # about the rest and makes the HC3 error undefined, so refit without it.
  alone <- hatvalues(model) > 1 - 1e-8
  if (any(alone)) model <- lm(formula(model), droplevels(d[!alone, ]))
  model
}

# Traffic is set by the clock. Four hours contain a switch from one level to another, so
# orders placed shortly before and after it can be compared.
within_hour_traffic <- function(d) {
  rows <- lapply(sort(unique(d$hour)), function(h) {
    here <- d[d$hour == h, ]
    levels_here <- intersect(c("Low", "Medium", "High", "Jam"), unique(as.character(here$traffic)))
    if (length(levels_here) < 2) return(NULL)
    here$traffic <- factor(here$traffic, levels_here)
    effects <- robust_table(fit_slice(here, "time_of_day"))
    effects <- effects[startsWith(effects$term, "traffic"), ]
    data.frame(hour = h,
               contrast = paste(sub("^traffic", "", effects$term), "vs", levels_here[1]),
               effects[c("estimate", "low", "high")])
  })
  do.call(rbind, rows)
}

# The interactions all involve weather, so estimate the main effects once per kind of weather.
effects_by_weather <- function(d, terms = c("farTRUE", "olderTRUE", "low_ratingTRUE", "trafficJam")) {
  do.call(rbind, lapply(levels(d$weather), function(w) {
    effects <- robust_table(fit_slice(d[d$weather == w, ], "weather"))
    cbind(weather = w, effects[effects$term %in% terms, ])
  }))
}
