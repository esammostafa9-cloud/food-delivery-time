# Food delivery time: a model re-examined

[![tests](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

A delivery-time model from university passed its assumption checks and explained 60% of the variation. I went back, found what the checks missed, and fixed it.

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

The corrected model is still a plain linear regression, so each effect can be read off a table. The random forest shows there is more to find: about 0.07 of R² is still out of reach.

## What the checks missed

1. **Three of the slopes were really steps.** The original model said each year of courier age adds 0.39 minutes. In the data, age makes no difference until 30. From then on, deliveries take 4.9 minutes longer with everything else held equal. (The gap in the chart is wider because it isn't adjusted for the other variables.) Distance has a step of 4.7 minutes near 9.5 km, and couriers rated below 4.5 take 6.2 minutes longer.
2. **The usual residual plot hid them.** Plotting errors against predictions mixes every variable together, and the steps blur into noise. Plotting the average error against each variable shows them at once.
3. **Weather changes the size of the other effects.** The original model gave weather one fixed cost. Letting it interact with distance, traffic, rating and age took cross-validated error from 5.43 to 4.50 minutes.

## This data looks synthetic

The dataset is popular on Kaggle, and it shows strong signs of being synthetic. All 45,593 customers sit exactly north-east of their restaurant, at one of 12 distances, and orders in the same city at the same minute share the same weather no more often than chance.

So treat this as a study of how a model can pass its checks and still be wrong. It says little about real deliveries.

## Run it

You need [Docker](https://www.docker.com/) and the data file, which I don't include because its licence is unclear. [data/README.md](data/README.md) says where to get it.

```
docker build -t food-delivery-time .
docker run --rm -v "${PWD}:/work" food-delivery-time
```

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
| `tests/` | Tests, run on every push |

## Credits

This project grew out of a university group assignment. The code, corrected analysis and report in this repository are my own later rebuild.

Data: [Food Delivery Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset) by Gaurav Malik on Kaggle. The code is under the [MIT licence](LICENSE), which does not cover the data.
