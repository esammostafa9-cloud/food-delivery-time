# Food delivery time: a model re-examined

[![tests](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml)
[![security](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/security.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/security.yml)
[![R 4.6.1](https://img.shields.io/badge/R-4.6.1-276dc3.svg)](Dockerfile)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

A delivery-time model from university explained 60% of the variation, and its residual plot was read as fine. I went back, found what was behind a small bend in that plot, and fixed it. The corrected model explains 76%.

![The demo page. Dots show the real average delivery time at each courier age: flat until 29, then a jump at 30. The original model draws a slope through the jump, and the corrected model follows it. The weather and the variable then change, and the same thing happens for distance and rating.](docs/demo/demo.gif)

**[Try the demo](https://esammostafa9-cloud.github.io/food-delivery-time/demo/)** · **[Read the full report](https://esammostafa9-cloud.github.io/food-delivery-time/)**

## Results

Every model was trained on the same 32,282 orders and scored on the same 8,071 held-out orders.

| Model | R² | RMSE (min) | MAE (min) |
|---|---|---|---|
| Original model | 0.596 | 5.93 | 4.74 |
| With jumps | 0.664 | 5.41 | 4.32 |
| **With jumps and interactions** | 0.765 | 4.53 | 3.62 |
| Random forest, for comparison | 0.833 | 3.82 | 3.09 |

The corrected model is still a linear regression, so its effects can be read directly. The report shows the main ones for each kind of weather. The forest shows there is more to find.

## What went wrong

**Three slopes were really steps.** The original model said each year of courier age adds 0.39 minutes. In the data, age makes no difference until 30, and from then on deliveries take 4.9 minutes longer. Orders beyond about 9.5 km take 4.7 minutes longer, and couriers rated below 4.5 take 6.2 minutes longer. These are averages, adjusted for the other variables.

**The usual residual plot only hinted at it.** Errors plotted against predictions show a mild bend that is easy to dismiss. The same errors plotted against one variable show exactly where the model breaks:

![The original model's average error, seen two ways. Against predicted minutes it traces a shallow curve. Against courier age it falls steadily to about minus 2.4 minutes at 29, jumps to plus 1.9 at 30, then falls again.](figures/residuals.png)

**Weather changes the size of the other effects.** The step at age 30 is 2.7 minutes in sunny weather and 7.9 in windy weather. The original model gave each kind of weather one fixed cost.

## Why I trust the result

- **It isn't a lucky split.** I repeated the whole search on 50 other random splits. Every one found the same three steps. The original model explained 58% to 61% of the variation, and the corrected one 76% to 78%.
- **The comparison starts from the right place.** The run stops unless it first reproduces the original model's scores to four decimals.
- **Finding and measuring are separate.** The steps were found on one half of the training orders and measured on the other. The report lists what that can't rule out.
- **The main numbers are tested.** Tests compare this README's main figures with the result tables, and the demo's predictions and headlines with R's.

## The data looks synthetic

The dataset is popular on Kaggle, and it shows strong signs of being synthetic. Once flipped signs are corrected, all 45,593 customers are exactly as many degrees north of their restaurant as east of it. Orders in the same city at the same minute share the same weather no more often than chance.

So treat this as a study of how a model can look fine and still be wrong. It says little about real deliveries.

## Run it

You need [Docker](https://www.docker.com/) and the data file, which I don't include because its licence is unclear. [data/README.md](data/README.md) says where to get it.

```
git clone https://github.com/esammostafa9-cloud/food-delivery-time.git
cd food-delivery-time
docker build -t food-delivery-time .
docker run --rm -v "${PWD}:/work" food-delivery-time
```

The last command rebuilds the charts, the report, the demo's data and every table except the 50 repeats, in under a minute on my laptop. On Windows, use PowerShell. On an Apple Silicon Mac it should run through emulation, more slowly; I haven't tested that.

The tests use made-up orders, so they run without the data:

```
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript tests/testthat.R
```

The 50 repeats take a minute or two:

```
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript stability.R
```

## Find your way around

| Path | What it holds |
|---|---|
| `run.R` | The whole analysis, in order |
| `stability.R` | The 50 repeats on other random splits |
| `R/` | Cleaning, checks, models, charts and the demo's data |
| `results/`, `figures/` | The tables and charts those scripts write |
| `report/index.qmd` | The report, rendered to `docs/index.html` |
| `docs/demo/` | The demo: plain HTML, CSS and JavaScript, no libraries |
| `tests/` | Tests and lint, run on every pull request with the security scans |

## Credits

This project grew out of a university group assignment. The code, corrected analysis and report in this repository are my own later rebuild.

Data: [Food Delivery Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset) by Gaurav Malik on Kaggle. The code is under the [MIT licence](LICENSE), which does not cover the data.
