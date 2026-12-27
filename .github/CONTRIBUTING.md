# Contributing

Corrections and ideas are welcome. For anything bigger than a small fix, please open an issue first.

1. Set the project up as the [README](../README.md#run-it) describes.
2. Branch from `main` and keep each pull request to one change.
3. Add or update a test when you change what the code does.
4. Run the checks. They use made-up orders, so you don't need the data:

   ```
   docker run --rm -v "${PWD}:/work" food-delivery-time Rscript tests/testthat.R
   docker run --rm -v "${PWD}:/work" food-delivery-time Rscript tests/lint.R
   node --test "tests/*.test.mjs"
   ```

5. If a result changes, run `run.R` and `stability.R` and commit the new files in `results/`, `figures/`, `report/` and `docs/`. The tests compare the README with them.

Never commit the Kaggle data. Its licence is unclear, and a test fails if it is added.
