root <- file.path("..", "..")
result <- function(name) read.csv(file.path(root, "results", name))
readme <- function() paste(readLines(file.path(root, "README.md"), warn = FALSE), collapse = "\n")

test_that("every score in the README matches the results", {
  text <- readme()
  scores <- result("scores.csv")
  for (i in seq_len(nrow(scores))) {
    row <- sprintf("%.3f | %.2f | %.2f", scores$r2[i], scores$rmse[i], scores$mae[i])
    expect_true(grepl(row, text, fixed = TRUE), info = paste(scores$model[i], row))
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
  for (phrase in c(paste("no difference until", at[["age"]]), paste("beyond about", at[["km"]], "km"),
                   paste("rated below", at[["rating"]]))) {
    expect_true(grepl(phrase, text, fixed = TRUE), info = phrase)
  }
})

test_that("the opening numbers and the order counts match the results", {
  text <- readme()
  scores <- result("scores.csv")
  base <- result("baseline.csv")
  final <- base$value[base$measure == "rows_final"]
  slope <- result("original_effects.csv")
  number <- function(x) format(x, big.mark = ",")
  for (phrase in c(sprintf("university explained %.0f%%", 100 * scores$r2[1]),
                   sprintf("corrected model explains %.0f%%", 100 * scores$r2[3]),
                   sprintf("adds %.2f minutes", slope$estimate[slope$term == "age"]),
                   paste(number(floor(0.8 * final)), "orders"),
                   paste(number(final - floor(0.8 * final)), "held-out orders"),
                   paste("all", number(base$value[base$measure == "rows_raw"]), "customers"))) {
    expect_true(grepl(phrase, text, fixed = TRUE), info = phrase)
  }
})

test_that("the README is honest about the data and the origin", {
  text <- readme()
  expect_true(grepl("strong signs of being synthetic", text, fixed = TRUE))
  expect_true(grepl(paste("This project grew out of a university group assignment. The code,",
    "corrected analysis and report in this repository are my own later rebuild."), text, fixed = TRUE))
})

test_that("the README does not call the original diagnostics clean", {
  expect_false(grepl("passed its assumption checks", readme(), fixed = TRUE))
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
  expect_true(grepl(span(runs$r2_original), text, fixed = TRUE))
  expect_true(grepl(span(runs$r2_full), text, fixed = TRUE))
})

test_that("the README shows at most two pictures, and both exist", {
  pictures <- regmatches(readme(), gregexpr("!\\[[^]]+\\]\\((?!http)[^)]+\\)", readme(), perl = TRUE))[[1]]
  files <- sub(".*\\((.*)\\)$", "\\1", pictures)
  expect_lte(length(files), 2)
  expect_true(all(file.exists(file.path(root, files))))
})
