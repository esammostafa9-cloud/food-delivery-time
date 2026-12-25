# Is the result a lucky split? Repeat the whole procedure on 50 other random splits.
# Takes about a minute on 12 cores and a few on 4, so it is separate from run.R.
for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f)
orders <- clean_orders(read_orders())
runs <- run_parallel(1:50, function(seed) repeat_analysis(orders, seed),
                     cores = max(1, parallel::detectCores() %/% 2))
runs <- do.call(rbind, runs)
is_number <- vapply(runs, is.numeric, logical(1))
runs[is_number] <- lapply(runs[is_number], signif, 6)
write.csv(runs, file.path("results", "stability.csv"), row.names = FALSE)
message("Steps found: ", paste(unique(paste(runs$km, runs$age, runs$rating, sep = " / ")), collapse = "; "))
message("Held-out R2 of the corrected model: ", paste(range(runs$r2_full), collapse = " to "))
