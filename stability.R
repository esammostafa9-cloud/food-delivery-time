# Is the result a lucky split? Repeat the whole procedure on 50 other random splits, then on
# dates, couriers and cities the model never saw.
# Takes about a minute on 12 cores and a few on 4, so it is separate from run.R.
for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f)
raw <- read_orders()
orders <- clean_orders(raw)
cores <- max(1, parallel::detectCores() %/% 2)
save_runs <- function(runs, name) {
  runs <- do.call(rbind, runs)
  is_number <- vapply(runs, is.numeric, logical(1))
  runs[is_number] <- lapply(runs[is_number], signif, 6)
  write.csv(runs, file.path("results", name), row.names = FALSE)
  runs
}
splits <- hard_splits(orders, raw)
hard <- run_parallel(names(splits), function(name) {
  cbind(test = name, orders = sum(splits[[name]]), repeat_analysis(orders, 1, splits[[name]]))
}, cores)
hard <- save_runs(hard, "hard_splits.csv")
message(paste0(hard$test, ": R2 ", hard$r2_full, collapse = "; "))

runs <- save_runs(run_parallel(1:50, function(seed) repeat_analysis(orders, seed), cores), "stability.csv")
message("Steps found: ", paste(unique(paste(runs$km, runs$age, runs$rating, sep = " / ")), collapse = "; "))
message("Held-out R2 of the final model: ", paste(range(runs$r2_full), collapse = " to "))
