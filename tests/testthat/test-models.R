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
  good <- c(r2 = 0.59659, rmse = 5.93081, mae = 4.73552)
  expect_true(check_baseline(0.59821, good))
  expect_error(check_baseline(0.5, good), "0.5982")
  expect_error(check_baseline(0.59821, replace(good, "mae", 4.8)), "4.7355")
})

test_that("the jump search finds a planted jump", {
  d <- clean_orders(fake_orders(600, seed = 2))
  set.seed(3)
  d$minutes <- 20 + 6 * (d$age >= 30) - 5 * (d$rating >= 4.5 - 1e-6) + rnorm(nrow(d))
  got <- find_jumps(d)
  expect_named(got, c("km", "age", "rating"))
  expect_equal(got[["age"]], 30)
  expect_equal(got[["rating"]], 4.5)
})

test_that("jump columns switch exactly at the cut", {
  d <- clean_orders(fake_orders(50))
  d$age[1:2] <- c(29, 30)
  d$rating[1:2] <- c(4.4, 4.5)
  d$km[1:2] <- c(9.49, 9.5)
  got <- add_jumps(d, c(km = 9.5, age = 30, rating = 4.5))
  expect_equal(got$older[1:2], c(FALSE, TRUE))
  expect_equal(got$low_rating[1:2], c(TRUE, FALSE))
  expect_equal(got$far[1:2], c(FALSE, TRUE))
  expect_s3_class(got$condition_f, "factor")
  expect_s3_class(got$extra_f, "factor")
})

test_that("cross-validation matches lm and survives a category seen once", {
  d <- clean_orders(fake_orders(100))
  d$fold <- rep(1:5, 20)
  by_hand <- numeric(100)
  for (k in 1:5) {
    fit <- lm(minutes ~ km + city, d[d$fold != k, ])
    by_hand[d$fold == k] <- predict(fit, d[d$fold == k, ])
  }
  expect_equal(cv_rmse(minutes ~ km + city, d), sqrt(mean((d$minutes - by_hand)^2)))
  d$city <- as.character(d$city)
  d$city[1] <- "Nowhere"
  d$city <- relevel(factor(d$city), "Metropolitan")
  expect_true(is.finite(cv_rmse(minutes ~ km + city, d)))
})

jump_ready <- function(n = 1500, seed = 4) {
  d <- clean_orders(fake_orders(n, seed))
  d <- add_jumps(d, c(km = 9.5, age = 30, rating = 4.5))
  d$fold <- rep(1:5, length.out = nrow(d))
  d
}

test_that("a planted interaction is found and nothing else is", {
  d <- jump_ready()
  set.seed(5)
  noise <- rnorm(nrow(d))
  d$minutes <- 20 + 3 * d$far + noise
  expect_equal(nrow(choose_interactions(d)), 0)
  d$minutes <- d$minutes + 6 * (d$far & d$weather == "Fog")
  got <- choose_interactions(d)
  expect_equal(got$term, "far:weather")
  expect_lt(got$rmse, 1.1)
})

test_that("robust intervals use HC3", {
  d <- jump_ready(300)
  m <- lm(minutes ~ km + older, d)
  got <- robust_table(m)
  se <- sqrt(diag(sandwich::vcovHC(m, type = "HC3")))
  expect_equal(got$term, names(coef(m)))
  expect_equal(got$high - got$low, unname(2 * qt(0.975, df.residual(m)) * se))
})

test_that("traffic is compared only inside hours that have two levels", {
  d <- jump_ready()
  d$traffic <- factor(ifelse(d$hour == 11 & seq_len(nrow(d)) %% 2 == 0, "High", "Low"),
                      c("Low", "High", "Jam", "Medium"))
  set.seed(6)
  d$minutes <- 20 + 7 * (d$traffic == "High") + rnorm(nrow(d))
  got <- within_hour_traffic(d)
  expect_equal(got$hour, 11)
  expect_equal(got$contrast, "High vs Low")
  expect_lt(got$low, 7)
  expect_gt(got$high, 7)
})

test_that("a category seen once does not blank out the traffic interval", {
  d <- jump_ready()
  d$traffic <- factor(ifelse(d$hour == 11 & seq_len(nrow(d)) %% 2 == 0, "High", "Low"),
                      c("Low", "High", "Jam", "Medium"))
  d$weather <- as.character(d$weather)
  d$weather[which(d$hour == 11)[1]] <- "Hail"
  d$weather <- relevel(factor(d$weather), "Sunny")
  expect_no_warning(got <- within_hour_traffic(d))
  expect_false(anyNA(got))
})

test_that("effects are reported separately for each kind of weather", {
  d <- jump_ready(3000)
  set.seed(7)
  d$minutes <- 20 + ifelse(d$weather == "Fog", 8, 2) * d$older + rnorm(nrow(d))
  got <- effects_by_weather(d)
  age <- got[got$term == "olderTRUE", ]
  expect_setequal(age$weather, levels(d$weather))
  expect_equal(age$estimate[age$weather == "Fog"], 8, tolerance = 0.05)
  expect_equal(age$estimate[age$weather == "Sunny"], 2, tolerance = 0.15)
  expect_false(anyNA(got))
})

test_that("a failed worker stops the run and says why", {
  expect_equal(run_parallel(1:5, function(i) i^2), (1:5)^2)
  expect_error(suppressWarnings(run_parallel(1:5, function(i) if (i == 3) stop("no memory left") else i)),
               "no memory left")
})

test_that("repeating the analysis finds planted steps and reports every score", {
  d <- clean_orders(fake_orders(1500))
  d$minutes <- 20 + 6 * (d$age >= 30) + 5 * (d$rating < 4.5) + 4 * (d$km >= 9.5) + rnorm(nrow(d))
  once <- repeat_analysis(d, 1)
  expect_equal(once$age, 30)
  expect_equal(once$rating, 4.5)
  expect_gt(once$r2_steps, once$r2_baseline)
  expect_equal(once, repeat_analysis(d, 1))
  expect_false(identical(once$r2_steps, repeat_analysis(d, 2)$r2_steps))
})

test_that("the harder splits keep later dates, couriers and cities out of training", {
  raw <- fake_orders(400)
  raw$Order_Date <- format(as.Date("2022-03-01") + rep(0:9, 40), "%d-%m-%Y")
  raw$Delivery_person_ID <- sprintf("CITY%sRES%02dDEL01", rep(LETTERS[1:8], 50), rep(1:20, 20))
  d <- clean_orders(raw)
  from <- raw[rownames(d), ]
  splits <- hard_splits(d, raw)
  expect_length(splits, 3)
  for (s in splits) expect_true(any(s) && !all(s))
  day <- as.Date(from$Order_Date, "%d-%m-%Y")
  expect_gt(min(day[splits[["Later dates"]]]), max(day[!splits[["Later dates"]]]))
  shared <- function(x, s) intersect(x[s], x[!s])
  expect_length(shared(from$Delivery_person_ID, splits[["Unseen couriers"]]), 0)
  expect_length(shared(substr(from$Delivery_person_ID, 1, 5), splits[["Unseen cities"]]), 0)
})

test_that("share_within counts errors in both directions, up to and including the limit", {
  expect_equal(share_within(c(10, 20, 30, 40), c(15, 14, 30, 60), c(5, 10)),
               c(within_5 = 0.5, within_10 = 0.75))
})

test_that("intervals widen when orders from the same day share their errors", {
  set.seed(10)
  d <- data.frame(day = rep(1:30, each = 40), wet = rep(0:1, each = 40, times = 15))
  d$minutes <- 20 + rnorm(30, sd = 3)[d$day] + rnorm(nrow(d))
  m <- lm(minutes ~ wet, d)
  width <- function(x) (x$high - x$low)[2]
  by_day <- robust_table(m, d$day)
  expect_equal(by_day$estimate, robust_table(m)$estimate)
  expect_gt(width(by_day), 3 * width(robust_table(m)))
})

test_that("repeats train on the training orders only and score the held-out ones", {
  d <- clean_orders(fake_orders(1500))
  d$minutes <- 20 + 6 * (d$age >= 30) + 5 * (d$rating < 4.5) + 4 * (d$km >= 9.5) + rnorm(nrow(d))
  is_test <- seq_len(nrow(d)) > 1200
  got <- repeat_analysis(d, 1, is_test)
  jumps <- unlist(got[c("km", "age", "rating")])
  by_hand <- function(formula) {
    model <- lm(formula, add_jumps(d[!is_test, ], jumps))
    score(d$minutes[is_test], predict(model, add_jumps(d[is_test, ], jumps)))[["r2"]]
  }
  expect_equal(got$r2_baseline, by_hand(baseline_formula()))
  expect_equal(got$r2_steps, by_hand(jump_formula()))
})

test_that("the final model keeps every variable the baseline has", {
  same <- c(km = "far", age = "older", rating = "low_rating", condition = "condition_f",
            extra_orders = "extra_f")
  before <- all.vars(baseline_formula())
  expect_setequal(all.vars(jump_formula()), ifelse(before %in% names(same), same[before], before))
})

test_that("robust_table refuses a model with an effect it could not estimate", {
  d <- data.frame(y = rnorm(20), x = 1:20, same_as_x = 1:20)
  expect_error(robust_table(lm(y ~ x + same_as_x, d)), "coef")
})
