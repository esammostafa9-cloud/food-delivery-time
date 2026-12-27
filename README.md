<div align="center">

# Food Delivery Time

**A regression model that explains 76% of the variation in food delivery times, and shows what adds the minutes.**

[![tests](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml)
[![security](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/security.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/security.yml)
[![R 4.6.1](https://img.shields.io/badge/R-4.6.1-276dc3.svg)](Dockerfile)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

[Report](report/README.md) · [Demo](#demo) · [Run it](#run-it) · [Data and licence](#data-and-licence)

![The demo page. Dots show the real average delivery time at each courier age: flat until 29, then a jump at 30. The final model follows the jump, while a straight line cuts through it. The weather and the variable then change, and the same thing happens for distance and rating.](docs/demo.gif)

</div>

<h2 align="center">Results</h2>

The model was trained on 32,282 orders and scored on 8,071 held-out orders. Its predictions are off by 3.6 minutes on average.

<div align="center">

| Model | R² | RMSE (min) | MAE (min) |
|---|---|---|---|
| **Final model** | 0.765 | 4.53 | 3.62 |
| Linear baseline | 0.597 | 5.93 | 4.74 |
| Random forest | 0.833 | 3.81 | 3.09 |

</div>

The baseline is a plain linear regression on the same variables. The random forest marks how far a model nobody can read gets on them. The final model closes most of the gap and is still a regression, so every effect can be looked up.

<h2 align="center">What adds the minutes</h2>

**Delivery time jumps instead of climbing.** Distance, courier age and rating each make almost no difference until a certain point, and then add several minutes at once:

<div align="center">

| Orders | Average extra time |
|---|---|
| Courier rated below 4.5 | 6.2 minutes |
| Courier aged 30 or over | 4.9 minutes |
| Distance beyond about 9.5 km | 4.7 minutes |

</div>

**Weather changes the size of each jump.** The one at age 30 is 2.7 minutes in sunny weather and 7.9 in windy weather. The final model gives each kind of weather its own effects.

**It isn't a lucky split.** I repeated the whole search on 50 other random splits. Every one found the same three jumps, and the final model explained 76% to 78% of the variation.

**It holds on harder tests.** Trained on earlier dates and tested on later ones, it explains 77%. On couriers it never saw it explains 78%, and on cities it never saw 78%.

<h2 align="center">Demo</h2>

The page in the recording lets you explore each variable and try the model on an order of your own. It is plain HTML, CSS and JavaScript, so after cloning, open `docs/index.html` in any browser.

<h2 align="center">Run it</h2>

You need [Docker](https://www.docker.com/) and the data file. [data/README.md](data/README.md) says where to get it.

```
git clone https://github.com/esammostafa9-cloud/food-delivery-time.git
cd food-delivery-time
docker build -t food-delivery-time .
docker run --rm -v "${PWD}:/work" food-delivery-time
```

The last command rebuilds the tables, the charts, the report and the demo's data in under a minute on my laptop. On Windows, use PowerShell. On an Apple Silicon Mac it should run through emulation, more slowly; I haven't tested that.

Two more commands. The tests use made-up orders, so they need no data. The 50 repeats and the harder tests take a minute or two:

```
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript tests/testthat.R
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript stability.R
```

<h2 align="center">How it works</h2>

1. **Clean.** `R/data.R` turns 45,593 raw orders into 40,353 usable ones.
2. **Find the jumps.** `R/models.R` searches one half of the training orders for the best jump in each variable, then for pairs of variables that work together.
3. **Measure them.** The other half, which the search never saw, gives the size of each effect and its 95% interval.
4. **Test.** All models are scored on the same held-out orders. The tests also check this page's numbers against the result tables.

<div align="center">

| Path | What it holds |
|---|---|
| `run.R` | The whole analysis, in order |
| `stability.R` | The 50 repeats and the harder tests |
| `R/` | Cleaning, models, checks, charts and the demo's data |
| `results/`, `figures/` | The tables and charts those scripts write |
| `report/` | The [full report](report/README.md) |
| `docs/` | The demo page |
| `tests/` | Tests and lint, run on every pull request with the security scans |

</div>

<h2 align="center">Limits</h2>

The dataset shows strong signs of being synthetic. Once flipped signs are corrected, all 45,593 customers are exactly as many degrees north of their restaurant as east of it, and orders in the same city at the same minute share the same weather no more often than chance. So the jumps may describe how the file was made. Don't use them to make decisions about real couriers.

<h2 align="center">Data and licence</h2>

Gaurav Malik, [Food Delivery Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset), Kaggle, 2022. Kaggle lists its licence as "Other (specified in description)" and the description doesn't give one, so this repository links to the data and doesn't include it.

My code and text are under the [MIT licence](LICENSE), which does not cover the data. [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) credits the dataset and the software, and [CITATION.cff](CITATION.cff) says how to cite this project.

Corrections and ideas are welcome: see [CONTRIBUTING.md](.github/CONTRIBUTING.md). [CHANGELOG.md](CHANGELOG.md) lists what changed.
