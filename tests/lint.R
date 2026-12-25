# Run from the repository root: Rscript tests/lint.R
files <- c("run.R", "stability.R",
           list.files(c("R", "tests"), pattern = "\\.R$", recursive = TRUE, full.names = TRUE))
found <- unlist(lapply(files, lintr::lint), recursive = FALSE)
if (length(found)) {
  lines <- vapply(found, function(p) sprintf("%s:%d %s", p$filename, p$line_number, p$message), "")
  stop("Style problems:\n", paste(lines, collapse = "\n"), call. = FALSE)
}
message(length(files), " files, no style problems.")
