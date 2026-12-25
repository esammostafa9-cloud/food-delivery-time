# Run from the repository root: Rscript tests/testthat.R
for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f)
testthat::test_dir("tests/testthat", load_package = "none", stop_on_failure = TRUE)
