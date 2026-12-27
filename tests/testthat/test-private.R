test_that("nothing private is in the repository", {
  root <- file.path("..", "..")
  skip_if_not(file.exists(file.path(root, ".git")), "a git checkout")
  files <- system2("git", c("-c", "safe.directory=*", "-C", root, "ls-files", "--cached",
                            "--others", "--exclude-standard"), stdout = TRUE)
  expect_gt(length(files), 10)  # an empty list would make this test pass without checking
  expect_equal(grep("^data/", files, value = TRUE), "data/README.md")
  unwanted <- "\\.(zip|xlsx|rds|RData|Rhistory|pdf|docx)$"
  expect_length(grep(unwanted, files, value = TRUE, ignore.case = TRUE), 0)

  private <- c(local_path = "[Cc]:[/\\\\]+Users",
               courier_id = "RES\\d+DEL\\d+",  # every Kaggle row has one
               email = "[A-Za-z0-9._]+@(gmail|outlook|hotmail|yahoo)\\.")
  # The tests hold these patterns and made-up courier IDs, so they would always match.
  text_files <- grep("\\.png$|^tests/testthat/", files, value = TRUE, invert = TRUE)
  for (f in text_files[file.exists(file.path(root, text_files))]) {
    text <- paste(readLines(file.path(root, f), warn = FALSE), collapse = "\n")
    for (kind in names(private)) {
      expect_false(grepl(private[[kind]], text, perl = TRUE), info = paste(kind, "in", f))
    }
  }
})
