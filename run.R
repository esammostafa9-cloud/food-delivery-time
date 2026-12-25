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
spread <- breusch_pagan(baseline)
save_table(data.frame(test = "breusch_pagan", statistic = spread[["statistic"]], p = spread[["p"]]),
           "assumptions.csv")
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
message("Jumps found at: ", paste(names(jumps), jumps, collapse = ", "))

# 3. Correct the model.
half_a <- add_jumps(half_a, jumps)
half_b <- add_jumps(half_b, jumps)
interactions <- choose_interactions(half_a)
save_table(rbind(data.frame(term = "none", rmse = cv_rmse(jump_formula(), half_a)), interactions),
           "interactions.csv")
effects <- robust_table(lm(jump_formula(), half_b))
save_table(effects, "effects.csv")
save_table(within_hour_traffic(half_b), "within_hour_traffic.csv")
save_table(effects_by_weather(half_b), "effects_by_weather.csv")
message("Interactions kept: ", paste(interactions$term, collapse = ", "))

# 4. Compare every model on the same held-out orders.
train <- add_jumps(train, jumps)
test <- add_jumps(test, jumps)
forest <- ranger::ranger(baseline_formula(), train, num.trees = 500, seed = 66806,
                         num.threads = min(4, parallel::detectCores()))
corrected <- lm(jump_formula(interactions$term), train)
predictions <- list(
  "Original model" = predict(baseline, test),
  "With jumps" = predict(lm(jump_formula(), train), test),
  "With jumps and interactions" = predict(corrected, test),
  "Random forest (yardstick)" = predict(forest, test)$predictions
)
scores <- data.frame(model = names(predictions),
                     t(vapply(predictions, function(p) score(test$minutes, p), numeric(3))))
save_table(scores, "scores.csv")

# 5. Test the result and the data.
save_table(audit_data(raw), "audit.csv")
save_table(dropped_rows(raw), "dropped_rows.csv")
no_gaps <- rownames(clean_orders(raw, impute = FALSE))
effects_no_gaps <- robust_table(lm(jump_formula(), half_b[rownames(half_b) %in% no_gaps, ]))
key <- c("farTRUE", "olderTRUE", "low_ratingTRUE", "condition_f1", "condition_f2",
         "trafficHigh", "trafficJam", "trafficMedium", "festivalYes")
save_table(data.frame(
  term = key,
  all_rows = effects$estimate[match(key, effects$term)],
  without_filled_rows = effects_no_gaps$estimate[match(key, effects_no_gaps$term)]
), "sensitivity.csv")
save_table(data.frame(
  variable = names(jumps), jump_at = jumps,
  # The step could be anywhere between these two values, because no order lies between them.
  last_before = vapply(names(jumps), function(v) max(orders[[v]][!at_least(orders[[v]], jumps[[v]])]), 0),
  first_after = vapply(names(jumps), function(v) min(orders[[v]][at_least(orders[[v]], jumps[[v]])]), 0),
  without_filled_rows = find_jumps(half_a[rownames(half_a) %in% no_gaps, ])
), "jumps.csv")

# What the original model claimed, and what is left of its slopes once the jumps are in.
save_table(robust_table(baseline), "original_effects.csv")
# The interactions stay in: the lowest ratings occur only in sunny weather, where a low rating
# costs far more, and without the interactions that would pass for a slope in the rating.
slopes <- robust_table(lm(jump_formula(c(interactions$term, "km", "age", "rating")), half_b))
save_table(slopes[slopes$term %in% c("km", "age", "rating"), ], "leftover_slopes.csv")

# The rating has more shape than one step: the lowest ratings are slower still.
half_b$below_4 <- !at_least(half_b$rating, 4)
lowest <- robust_table(lm(update(jump_formula(interactions$term), . ~ . + below_4), half_b))
save_table(lowest[lowest$term == "below_4TRUE", ], "lowest_ratings.csv")

# 6. Write the demo's data, draw the charts and render the report.
dir.create("docs/demo", showWarnings = FALSE, recursive = TRUE)
write_demo("docs/demo/data.js", test, baseline, corrected, jumps,
           c(original = scores$mae[1], corrected = scores$mae[3]))
dir.create("figures", showWarnings = FALSE)
save_chart <- function(plot, name, height = 4.5) {
  ggsave(file.path("figures", name), plot, width = 8, height = height, dpi = 160)
}
save_chart(plot_age_jump(train, baseline), "age_jump.png")
save_chart(plot_two_views(baseline, train), "residuals.png", 4)
save_chart(plot_scores(scores), "scores.png", 3.2)
save_chart(plot_offsets(raw), "offsets.png", 6)
save_chart(plot_effects(effects), "effects.png", 5.5)
if (file.exists("report/index.qmd") && nzchar(Sys.which("quarto"))) {
  status <- system2("quarto", c("render", "report/index.qmd", "--output-dir", "../docs", "--quiet"))
  if (status != 0) stop("The report did not render.", call. = FALSE)
}
message("Done. See results/, figures/ and docs/index.html.")
