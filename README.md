# Food delivery time: a model re-examined

[![tests](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

A delivery-time model from university explained 60% of the variation, and its residual plot was read as fine. I went back, found what was behind a small bend in that plot, and fixed it.

![Average delivery time by courier age. The averages are flat at about 23 minutes up to age 29, jump to about 29 minutes at age 30, and stay flat. The original model draws a straight rising line through them.](figures/age_jump.png)

[Read the full report](https://esammostafa9-cloud.github.io/food-delivery-time/)

## Results

All four models were trained on the same 32,282 orders and scored on the same 8,071 held-out orders.

| Model | R² | RMSE (min) | MAE (min) |
|---|---|---|---|
| Original model | 0.596 | 5.93 | 4.74 |
| With jumps | 0.664 | 5.41 | 4.32 |
| With jumps and interactions | 0.765 | 4.53 | 3.62 |
| Random forest (yardstick) | 0.833 | 3.82 | 3.09 |

The corrected model is still a linear regression, so its effects fit in a small table. The random forest shows there is more to find: it explains about 7 percentage points more.

## What the checks missed

1. **Three of the slopes were really steps.** The original model said each year of courier age adds 0.39 minutes. In the data, age makes no difference until 30. From then on, deliveries take 4.9 minutes longer on average, after adjusting for the other variables. (The gap in the chart is wider because it isn't adjusted.) Distance has a step of 4.7 minutes near 9.5 km, and couriers rated below 4.5 take 6.2 minutes longer.
2. **The usual residual plot only hinted at them.** Plotting errors against predictions gave a mild bend, which is easy to dismiss and doesn't say which variable is at fault. Plotting the average error against each variable shows the steps at once.
3. **Weather changes the size of the other effects.** The step at age 30, for example, is 2.7 minutes in sunny weather and 7.9 in windy weather. The original model gave each kind of weather one fixed cost. Letting it interact with distance, traffic, rating and age took cross-validated error from 5.43 to 4.50 minutes.

## This data looks synthetic

The dataset is popular on Kaggle, and it shows strong signs of being synthetic. Once flipped signs are corrected, all 45,593 customers are exactly as many degrees north of their restaurant as east of it, at one of 12 distances. Orders in the same city at the same minute share the same weather no more often than chance. The traffic level depends only on the time on the clock.

So treat this as a study of how a model can pass its checks and still be wrong. It says little about real deliveries.

## Run it

You need [Docker](https://www.docker.com/) and the data file, which I don't include because its licence is unclear. [data/README.md](data/README.md) says where to get it.

```
docker build -t food-delivery-time .
docker run --rm -v "${PWD}:/work" food-delivery-time
```

On Windows, use PowerShell. On an Apple Silicon Mac it should run through emulation, more slowly; I haven't tested that.

The second command rebuilds every table, chart and the report in under a minute on my laptop. It stops if the original model's numbers don't come out the same to four decimals.

The tests use made-up orders, so they run without the data:

```
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript tests/testthat.R
```

## Files

| Path | What it holds |
|---|---|
| `run.R` | Runs the whole analysis in order |
| `R/` | Cleaning, checks, models and charts |
| `results/`, `figures/` | The tables and charts it writes |
| `report/index.qmd` | The report, rendered to `docs/` |
| `tests/` | Tests, run on every push to `main` and every pull request |

## Credits

This project grew out of a university group assignment. The code, corrected analysis and report in this repository are my own later rebuild.

Data: [Food Delivery Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset) by Gaurav Malik on Kaggle. The code is under the [MIT licence](LICENSE), which does not cover the data.
