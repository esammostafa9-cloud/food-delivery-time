# Changelog

Versions follow [Semantic Versioning](https://semver.org/).

## 1.1.0

### Changed

- The README and report are built around the final model, with a plain linear regression as the baseline.
- The report is now Markdown, so it opens directly on GitHub.
- The README now explains the problem, how the project solves it and how the result was tested.

### Removed

- The interactive demo, and three charts that repeated a table.

### Fixed

- Orders placed just after midnight now count as late night. They used to count as morning. This affects 396 of the 40,353 orders and moves the final model's average error by less than 0.001 minutes.

### Added

- Harder tests: the model now also faces later dates, couriers and cities it never saw.
- The final model's coefficients, its scores with fewer inputs, and what larger regressions would gain.
- Intervals that allow for orders from the same day being alike, and one more check on whether the data is real.
- A citation file, credits for the dataset and software, and a contributing guide.

## 1.0.0

- A regression model with jumps and weather interactions, tested on held-out orders and on 50 other random splits.
- An interactive demo, a full report and an audit of the dataset.
- One command that rebuilds everything inside a fixed R 4.6.1 image.
