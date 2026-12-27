# Contributing

Corrections and ideas are welcome. For anything bigger than a small fix, please open an issue first. Everyone taking part is expected to follow the [code of conduct](CODE_OF_CONDUCT.md).

1. Set the project up as the [README](../README.md#run-it) describes.
2. Branch from `main` and keep each pull request to one change.
3. Add or update a test when you change what the code does.
4. Run the checks. They use made-up orders, so you don't need the data:

   ```
   docker run --rm -v "${PWD}:/work" food-delivery-time-r Rscript tests/testthat.R
   docker run --rm -v "${PWD}:/work" food-delivery-time-r Rscript tests/lint.R
   ```

5. If a result changes, run `run.R` and `stability.R` and commit the new files in `results/`, `figures/` and `report/`. The tests compare the README with them. GitHub has no copy of the data, so it checks the functions and the committed results but never runs these two scripts.

Never commit the Kaggle data. Its licence is unclear, so Git ignores everything in `data/`, and a test fails if a file there or a courier ID gets in.
