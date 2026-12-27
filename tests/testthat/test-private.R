test_that("nothing private is in the repository", {
  root <- file.path("..", "..")
  skip_if_not(file.exists(file.path(root, ".git")), "a git checkout")
  files <- system2("git", c("-c", "safe.directory=*", "-C", root, "ls-files", "--cached",
                            "--others", "--exclude-standard"), stdout = TRUE)
  expect_gt(length(files), 10)  # an empty list would make this test pass without checking
  expect_length(grep("^data/.*\\.csv$|\\.RData$|\\.Rhistory$|\\.pdf$", files, value = TRUE), 0)

  private <- c(personal_id = "(?<![0-9A-Za-z.])03\\d{5}(?![0-9A-Za-z])",
               local_path = "[Cc]:[/\\\\]+Users",
               email = "[A-Za-z0-9._]+@(gmail|outlook|hotmail|yahoo)\\.")
  # This file holds the patterns, so it would always match itself.
  text_files <- grep("\\.(png|gif)$|test-private\\.R$", files, value = TRUE, invert = TRUE)
  for (f in text_files[file.exists(file.path(root, text_files))]) {
    text <- paste(readLines(file.path(root, f), warn = FALSE), collapse = "\n")
    text <- gsub("base64,[A-Za-z0-9+/=]+", "", text)  # embedded images and fonts
    for (kind in names(private)) {
      expect_false(grepl(private[[kind]], text, perl = TRUE), info = paste(kind, "in", f))
    }
  }
})
