# Rebuild every table and chart from data/train.csv.
for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f)
dir.create("results", showWarnings = FALSE)
save_table <- function(x, name) {
  is_number <- vapply(x, is.numeric, logical(1))
  x[is_number] <- lapply(x[is_number], signif, 6)
  write.csv(x, file.path("results", name), row.names = FALSE)
}

raw <- read_orders()
orders <- clean_orders(raw)
parts <- split_rows(orders)
train <- parts$train
test <- parts$test

# 1. Reproduce the original model.
baseline <- lm(baseline_formula(), train)
baseline_scores <- score(test$minutes, predict(baseline, test))
check_baseline(summary(baseline)$r.squared, baseline_scores)
save_table(data.frame(
  measure = c("rows_raw", "rows_valid_gps", "rows_final", "train_r2", "test_r2", "test_rmse", "test_mae"),
  value = c(attr(orders, "rows"), summary(baseline)$r.squared, baseline_scores)
), "baseline.csv")
message("Baseline reproduced.")

# 2. Find what the original checks missed.
save_table(lack_of_fit(train), "lack_of_fit.csv")
widths <- c(km = 1, age = 1, rating = 0.1)
save_table(do.call(rbind, lapply(names(widths), function(v) {
  cbind(variable = v, residual_profile(baseline, train, v, widths[[v]]))
})), "residual_profiles.csv")

# Choose shapes on half A and estimate effects on half B. Doing both on the same rows
# would make the intervals too narrow.
set.seed(66805)
in_a <- sample(nrow(train), floor(nrow(train) / 2))
half_a <- train[in_a, ]
half_b <- train[-in_a, ]
half_a$fold <- sample(rep(1:5, length.out = nrow(half_a)))
jumps <- find_jumps(half_a)
save_table(data.frame(variable = names(jumps), jump_at = jumps), "jumps.csv")
message("Jumps found at: ", paste(names(jumps), jumps, collapse = ", "))
