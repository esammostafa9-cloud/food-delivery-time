root <- file.path("..", "..")
result <- function(name) read.csv(file.path(root, "results", name))
readme <- function() paste(readLines(file.path(root, "README.md"), warn = FALSE), collapse = "\n")

test_that("every score in the README matches the results", {
  text <- readme()
  scores <- result("scores.csv")
  shown <- c("Final model", "Linear baseline", "Random forest")
  expect_true(all(shown %in% scores$model))
  for (i in match(shown, scores$model)) {
    row <- sprintf("| %.3f | %.2f | %.2f |", scores$r2[i], scores$rmse[i], scores$mae[i])
    line <- grep(paste0("^\\| \\**", scores$model[i]), strsplit(text, "\n")[[1]], value = TRUE)
    expect_true(grepl(row, line, fixed = TRUE), info = paste(scores$model[i], row))
  }
})

test_that("the jump sizes in the README match the results", {
  text <- readme()
  effects <- result("effects.csv")
  jumps <- result("jumps.csv")
  for (term in c("far", "older", "low_rating")) {
    size <- sprintf("%.1f minutes", effects$estimate[effects$term == paste0(term, "TRUE")])
    expect_true(grepl(size, text, fixed = TRUE), info = paste(term, size))
  }
  at <- setNames(jumps$jump_at, jumps$variable)
  for (phrase in c(paste("aged", at[["age"]], "or over"), paste("beyond about", at[["km"]], "km"),
                   paste("rated below", at[["rating"]]))) {
    expect_true(grepl(phrase, text, fixed = TRUE), info = phrase)
  }
})

test_that("the opening numbers and the order counts match the results", {
  text <- readme()
  scores <- result("scores.csv")
  base <- result("baseline.csv")
  final <- base$value[base$measure == "rows_final"]
  number <- function(x) format(x, big.mark = ",")
  best <- scores[scores$model == "Final model", ]
  for (phrase in c(sprintf("explains %.0f%% of the variation", 100 * best$r2),
                   sprintf("off by %.1f minutes on average", best$mae),
                   paste(number(final), "usable ones"),
                   paste(number(floor(0.8 * final)), "orders"),
                   paste(number(final - floor(0.8 * final)), "held-out orders"),
                   paste("all", number(base$value[base$measure == "rows_raw"]), "customers"))) {
    expect_true(grepl(phrase, text, fixed = TRUE), info = phrase)
  }
})

test_that("the README states the data's source, licence and limits", {
  text <- readme()
  for (phrase in c("strong signs of being synthetic", "Gaurav Malik",
                   "https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset",
                   "Other (specified in description)")) {
    expect_true(grepl(phrase, text, fixed = TRUE), info = phrase)
  }
})

test_that("the weather example in the README matches the results", {
  by_weather <- result("effects_by_weather.csv")
  age <- by_weather[by_weather$term == "olderTRUE", ]
  size <- function(w) sprintf("%.1f", age$estimate[age$weather == w])
  expect_true(grepl(sprintf("%s minutes in sunny weather and %s in windy", size("Sunny"), size("Windy")),
                    readme(), fixed = TRUE))
})

test_that("the table of tests matches the results", {
  runs <- result("stability.csv")
  hard <- result("hard_splits.csv")
  jumps <- result("jumps.csv")
  for (r in list(runs, hard)) {
    expect_true(all(r$km == jumps$jump_at[1] & r$age == jumps$jump_at[2] & r$rating == jumps$jump_at[3]))
  }
  percent <- function(x) sprintf("%.0f%%", 100 * x)
  scores <- result("scores.csv")
  row <- function(name, r2) paste0("| ", name, " | ", paste(unique(percent(r2)), collapse = " to "), " |")
  for (line in c(row("Orders held out at random", scores$r2[scores$model == "Final model"]),
                 row(paste(nrow(runs), "other random splits"), range(runs$r2_full)),
                 row("Later dates only", hard$r2_full[hard$test == "Later dates"]),
                 row("Couriers it never saw", hard$r2_full[hard$test == "Unseen couriers"]),
                 row("Cities it never saw", hard$r2_full[hard$test == "Unseen cities"]))) {
    expect_true(grepl(line, readme(), fixed = TRUE), info = line)
  }
})

test_that("the story of the problem and the solution matches the results", {
  scores <- result("scores.csv")
  row <- function(name) scores[scores$model == name, ]
  line <- row("Linear baseline")
  final <- row("Final model")
  forest <- row("Random forest")
  near <- result("error_sizes.csv")
  near <- near[near$model == "Final model", ]
  effects <- result("effects.csv")
  minutes <- function(term) sprintf("%.1f", effects$estimate[effects$term == term])
  kept <- result("interactions.csv")
  for (phrase in c(sprintf("explained %.0f%% of the variation and was off by %.1f minutes",
                           100 * line$r2, line$mae),
                   sprintf("cuts the average error by %.0f%%", 100 * (1 - final$mae / line$mae)),
                   sprintf("closes %.0f%% of the gap", 100 * (final$r2 - line$r2) / (forest$r2 - line$r2)),
                   sprintf("%.0f%% of its predictions land within 5 minutes", 100 * near$within_5),
                   sprintf("%.0f%% within 10", 100 * near$within_10),
                   sprintf("festival day adds %s minutes", minutes("festivalYes")),
                   sprintf("three extra orders %s", minutes("extra_f3")),
                   sprintf("tested %d pairs", choose(8, 2)),
                   paste("kept the", c("one", "two", "three", "four")[nrow(kept) - 1]))) {
    expect_true(grepl(phrase, readme(), fixed = TRUE), info = phrase)
  }
  expect_true(all(grepl("weather", kept$term[-1])))  # "All four involve the weather"
})

test_that("the README shows two pictures, and they exist", {
  pictures <- regmatches(readme(), gregexpr("!\\[[^]]+\\]\\((?!http)[^)]+\\)", readme(), perl = TRUE))[[1]]
  files <- sub(".*\\((.*)\\)$", "\\1", pictures)
  expect_length(files, 2)
  expect_true(all(file.exists(file.path(root, files))))
})

test_that("every link inside the repository leads to a file", {
  for (page in c("README.md", "report/README.md", "THIRD_PARTY_NOTICES.md")) {
    text <- paste(readLines(file.path(root, page), warn = FALSE), collapse = "\n")
    found <- c(regmatches(text, gregexpr("(?<=\\]\\()(?!http|#)[^)#]+", text, perl = TRUE))[[1]],
               regmatches(text, gregexpr("(?<=src=\")(?!http)[^\"]+", text, perl = TRUE))[[1]])
    expect_gt(length(found), 0)
    for (link in found) {
      expect_true(file.exists(file.path(root, dirname(page), link)), info = paste(page, link))
    }
    # The website exists only while the repository is public, so nothing may depend on it yet.
    expect_false(grepl("esammostafa9-cloud.github.io", text, fixed = TRUE), info = page)
  }
})
