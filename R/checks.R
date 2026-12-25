# Question the baseline model, and question the data.

# Average residual at each value of one variable. A straight line that fits stays near zero.
residual_profile <- function(model, d, var, width) {
  value <- round(d[[var]] / width) * width
  residual <- d$minutes - predict(model, d)
  mean_residual <- tapply(residual, value, mean)
  data.frame(value = as.numeric(names(mean_residual)),
             n = as.vector(table(value)),
             mean_residual = as.vector(mean_residual))
}

# Does letting a variable take any shape beat the baseline's straight line for it?
lack_of_fit <- function(d, vars = c("km", "age", "rating", "condition", "extra_orders")) {
  line <- lm(baseline_formula(), d)
  rows <- lapply(vars, function(v) {
    d$any_shape <- factor(if (v == "km") round(d[[v]]) else d[[v]])
    free <- lm(update(baseline_formula(), . ~ . + any_shape), d)
    test <- anova(line, free)
    data.frame(variable = v, f = test$F[2], p = test[["Pr(>F)"]][2],
               r2_gain = summary(free)$r.squared - summary(line)$r.squared)
  })
  do.call(rbind, rows)
}
