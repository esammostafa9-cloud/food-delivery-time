# Changelog

Versions follow [Semantic Versioning](https://semver.org/).

## 1.1.0

### Changed

- The README, report and demo are built around the final model, with a plain linear regression as the baseline.
- The report is now Markdown, so it opens directly on GitHub.
- The demo moved to `docs/`, and three charts that repeated a table are gone.

### Fixed

- Orders placed just after midnight now count as late night. They used to count as morning. This affects 396 of the 40,353 orders and moves the final model's average error by less than 0.001 minutes.

### Added

- Harder tests: the model now also faces later dates, couriers and cities it never saw.
- A citation file, credits for the dataset and software, and a contributing guide.

## 1.0.0

- A regression model with jumps and weather interactions, tested on held-out orders and on 50 other random splits.
- An interactive demo, a full report and an audit of the dataset.
- One command that rebuilds everything inside a fixed R 4.6.1 image.
