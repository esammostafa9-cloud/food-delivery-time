<div align="center">

# Food Delivery Time

**A regression model that explains 76% of the variation in food delivery times, and shows what adds the minutes.**

[![tests](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/tests.yml)
[![security](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/security.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time/actions/workflows/security.yml)
[![R 4.6.1](https://img.shields.io/badge/R-4.6.1-276dc3.svg)](Dockerfile)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

[Problem](#the-problem) · [Solution](#the-solution) · [Results](#results) · [Run it](#run-it) · [Full report](report/README.md)

</div>

<h2 align="center">The problem</h2>

A food delivery app shows every customer an arrival time. Promise too little and the customer waits. Promise too much and they order somewhere else. To get it right, the team behind the app needs two answers:

1. **How long will this order take?**
2. **What is making it slow?**

The second answer rules out a model that nobody can read. So the usual first choice is a linear regression, where every effect is a number you can look up.

This project works through that scenario with a public dataset of 45,593 orders. A plain linear regression fell short: it explained 60% of the variation and was off by 4.7 minutes on average. The chart shows one reason. The model assumes each year of courier age adds the same small delay, but the real averages stay flat, jump at 30, and stay flat again.

<div align="center">

![Average delivery time at each courier age. It is flat at about 23 minutes up to age 29, jumps to about 29 minutes at age 30, then stays flat. The straight line of a plain regression rises steadily through the gap and misses both sides.](figures/age_jump.png)

</div>

Distance and courier rating behave the same way. A straight line can't follow a jump, so it gives a wrong time and a wrong explanation.

<h2 align="center">The solution</h2>

I kept the regression, so it stays readable, and changed what it is allowed to see.

| What went wrong | How this project solves it |
|---|---|
| Straight lines miss sudden jumps | A search finds the one value where delivery time jumps, for distance, age and rating |
| The same cause costs more in some weather | I tested 28 pairs of variables and kept the four that clearly cut the error. All four involve the weather |
| Finding a pattern and measuring it on the same orders makes it look too certain | The search runs on one half of the training orders. The other half, which it never saw, measures the effects |
| Some orders are harder to predict than others | The 95% intervals use robust (HC3) standard errors, which allow for that |
| One lucky split can flatter a model | Everything is repeated on 50 other random splits, then on dates, couriers and cities the model never saw |
| A public dataset may not be what it claims | An audit checks whether the file behaves like real deliveries. [It doesn't](#limits) |

<h2 align="center">Results</h2>

The model was trained on 32,282 orders and scored on 8,071 held-out orders. Its predictions are off by 3.6 minutes on average. 73% of its predictions land within 5 minutes of the real time, and 97% within 10.

<div align="center">

| Model | R² | RMSE (min) | MAE (min) |
|---|---|---|---|
| **Final model** | 0.765 | 4.53 | 3.62 |
| Linear baseline | 0.597 | 5.93 | 4.74 |
| Random forest | 0.833 | 3.81 | 3.09 |

</div>

The final model cuts the average error by 24% compared with the plain regression. The random forest shows how far a model that is hard to read gets with the same variables. The final model closes 71% of the gap between the two, and you can still look up every effect.

### What adds the minutes

Distance, courier age and rating each make almost no difference until a certain point, and then add several minutes at once:

| Orders | Average extra time |
|---|---|
| Courier rated below 4.5 | 6.2 minutes |
| Courier aged 30 or over | 4.9 minutes |
| Distance beyond about 9.5 km | 4.7 minutes |

Other causes matter too. A festival day adds 7.9 minutes and carrying three extra orders 9.5. The type of vehicle makes no clear difference.

<div align="center">

![Extra minutes for each cause, with 95 percent intervals. Three extra orders, a festival day, two extra orders and heavy traffic add the most. Scooters and electric scooters are close to zero compared with motorcycles. Vehicles in better condition are about four minutes faster.](figures/effects.png)

</div>

**Weather changes the size of each jump.** The one at age 30 is 2.7 minutes in sunny weather and 7.9 in windy weather. The final model gives each kind of weather its own effects.

### Does it hold up?

I repeated the whole search on other splits of the data. Every repeat found the same three jumps.

| Tested on | Variation explained |
|---|---|
| Orders held out at random | 76% |
| 50 other random splits | 76% to 78% |
| Later dates only | 77% |
| Couriers it never saw | 78% |
| Cities it never saw | 78% |

The [full report](report/README.md) has every table, interval and check behind these numbers.

<h2 align="center">Run it</h2>

You need [Docker](https://www.docker.com/) and the data file. [data/README.md](data/README.md) says where to get it.

```
git clone https://github.com/esammostafa9-cloud/food-delivery-time.git
cd food-delivery-time
docker build -t food-delivery-time .
docker run --rm -v "${PWD}:/work" food-delivery-time
```

The last command rebuilds every table, both charts and the report in under a minute on my laptop. On Windows, use PowerShell. On an Apple Silicon Mac it should run through emulation, more slowly; I haven't tested that.

Two more commands. The tests use made-up orders, so they need no data. The repeats take a minute or two:

```
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript tests/testthat.R
docker run --rm -v "${PWD}:/work" food-delivery-time Rscript stability.R
```

<h2 align="center">How it is built</h2>

`run.R` does the whole analysis in order: clean the 45,593 raw orders into 40,353 usable ones, fit the baseline, find the jumps, build the final model, score everything on the same held-out orders, and write the report.

| Path | What it holds |
|---|---|
| `run.R` | The whole analysis, in order |
| `stability.R` | The repeats on other splits |
| `R/` | Cleaning, models, checks and charts |
| `results/`, `figures/` | The tables and charts those scripts write |
| `report/` | The [full report](report/README.md) and its source |
| `tests/` | Tests and lint |

- **Same result everywhere.** Docker fixes the R version and the package versions, and every random step has a fixed seed.
- **Checked on every change.** Each pull request runs the tests, the lint and three security scans.
- **No stale numbers.** The report reads its numbers from `results/`, and the tests compare the numbers on this page with the same files.

<h2 align="center">Limits</h2>

**The dataset shows strong signs of being synthetic.** Once flipped signs are corrected, all 45,593 customers are exactly as many degrees north of their restaurant as east of it. Orders in the same city at the same minute share the same weather no more often than chance. So the jumps may describe how the file was made. The method carries over to real orders, but these numbers don't. Don't use them to make decisions about real couriers.

**These are associations, not causes.** I also noticed the jumps while exploring the full data, so the test scores compare the models fairly with each other but aren't a completely fresh trial.

<h2 align="center">Data and licence</h2>

Gaurav Malik, [Food Delivery Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset), Kaggle, 2022. Kaggle lists its licence as "Other (specified in description)" and the description doesn't give one, so this repository links to the data and doesn't include it.

My code and text are under the [MIT licence](LICENSE), which does not cover the data. [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) credits the dataset and the software, and [CITATION.cff](CITATION.cff) says how to cite this project.

Corrections and ideas are welcome: see [CONTRIBUTING.md](.github/CONTRIBUTING.md). [CHANGELOG.md](CHANGELOG.md) lists what changed.
