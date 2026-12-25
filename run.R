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
