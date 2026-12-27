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

test_that("the claims about other random splits match the results", {
  runs <- result("stability.csv")
  jumps <- result("jumps.csv")
  text <- readme()
  expect_true(all(runs$km == jumps$jump_at[1] & runs$age == jumps$jump_at[2] &
                    runs$rating == jumps$jump_at[3]))
  expect_true(grepl(sprintf("on %d other random splits", nrow(runs)), text, fixed = TRUE))
  span <- function(x) sprintf("%.0f%% to %.0f%%", 100 * min(x), 100 * max(x))
  expect_true(grepl(span(runs$r2_full), text, fixed = TRUE))
})

test_that("the claims about the harder tests match the results", {
  hard <- result("hard_splits.csv")
  share <- sprintf("%.0f%%", 100 * setNames(hard$r2_full, hard$test))
  names(share) <- hard$test
  text <- readme()
  expect_true(grepl(paste("tested on later ones, it explains", share[["Later dates"]]), text, fixed = TRUE))
  expect_true(grepl(sprintf("couriers it never saw it explains %s, and on cities it never saw %s",
                            share[["Unseen couriers"]], share[["Unseen cities"]]), text, fixed = TRUE))
})

test_that("the README shows one picture, and it exists", {
  pictures <- regmatches(readme(), gregexpr("!\\[[^]]+\\]\\((?!http)[^)]+\\)", readme(), perl = TRUE))[[1]]
  files <- sub(".*\\((.*)\\)$", "\\1", pictures)
  expect_length(files, 1)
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
