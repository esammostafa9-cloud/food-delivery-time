<div align="center">

# Food Delivery Time

**A regression model that explains 76% of the variation in food delivery times, and shows what goes with the slow ones.**

[![tests](https://github.com/esammostafa9-cloud/food-delivery-time-r/actions/workflows/tests.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time-r/actions/workflows/tests.yml)
[![security](https://github.com/esammostafa9-cloud/food-delivery-time-r/actions/workflows/security.yml/badge.svg)](https://github.com/esammostafa9-cloud/food-delivery-time-r/actions/workflows/security.yml)
[![R 4.6.1](https://img.shields.io/badge/R-4.6.1-276dc3.svg)](Dockerfile)
[![licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

[Problem](#the-problem) · [Solution](#the-solution) · [Results](#results) · [Run it](#run-it) · [Full report](report/README.md)

</div>

<h2 align="center">The problem</h2>

A food delivery app shows every customer an arrival time. Promise too little and the customer waits. Promise too much and they order somewhere else. To get it right, the team behind the app needs two answers:

1. **How long will this order take?**
2. **What goes with a slow delivery?**

The second question needs a model people can read, so I started with a linear regression, where every effect is a number you can look up.

This project works through that scenario with a public dataset of 45,593 orders. The regression uses the distance, traffic, weather, city type, time of day and festivals, the courier's age and rating, the vehicle and its condition, how many other orders the courier carries, and the delay before pickup.

It fell short. It explained 60% of the variation and was off by 4.7 minutes on average. The chart shows one reason: the model assumes that each year of courier age adds the same small delay, but the real averages stay flat, jump at 30, and stay flat again.

<div align="center">

![Average delivery time at each courier age. It is flat at about 23 minutes up to age 29, jumps to about 29 minutes at age 30, then stays flat. The straight line of a plain regression rises steadily through the gap and misses both sides.](figures/age_jump.png)

</div>

> **About the data:** it looks computer-generated, as [Limits](#limits) explains. Read this project as a tested method, not as facts about real couriers.

<h2 align="center">The solution</h2>

I kept the regression and gave it the two things it was missing.

1. **Jumps.** For distance, courier age and rating, a search finds the one value where delivery time changes most: 9.5 km, age 30 and a rating of 4.5.
2. **Weather.** The size of an effect depends on the weather. I tested 28 pairs of variables and kept the four that clearly cut the error. All four involve the weather.

Then I made sure the improvement was real:

- **The search and the measuring use different orders.** One half of the training orders finds the jumps. The other half measures them, which keeps the 95% intervals honest.
- **The search and the scoring are repeated.** I ran them again on 50 other random splits and on later dates.
- **The data is checked too.** An audit tests whether the file behaves like real deliveries.

<h2 align="center">Results</h2>

I trained the model on 32,282 orders and tested it on 8,071 held-out orders that it never saw. It is off by 3.6 minutes on average. 73% of its predictions land within 5 minutes of the real time, and 97% within 10.

<div align="center">

| Model | Variation explained (R²) | Average error (min) |
|---|---|---|
| **Final model** | 0.765 | 3.62 |
| Linear baseline | 0.597 | 4.74 |
| Random forest | 0.833 | 3.09 |

</div>

The final model cuts the average error by 24% compared with the plain regression, the baseline. The random forest is more accurate but much harder to read. The final model closes 71% of the R² gap between the two.

It could go further, at a price. A regression with every group of three main variables explains 82% but needs 234 coefficients. The final model has 57 coefficients, all listed in [`results/final_model.csv`](results/final_model.csv).

Two of the inputs, the pickup delay and the other orders carried, may not be known yet when the customer orders. Without them it still explains 75%.

### What goes with a slow delivery

The jump at each point, in extra minutes, measured separately for each kind of weather:

<div align="center">

| Weather | Beyond about 9.5 km | Courier aged 30 or over | Courier rated below 4.5 |
|---|---|---|---|
| Sunny | 2.4 | 2.7 | 13.2 |
| Cloudy | 12.2 | 4.3 | 3.9 |
| Fog | 11.7 | 4.5 | 3.8 |
| Sandstorms | 1.4 | 7.3 | 3.8 |
| Stormy | 1.3 | 7.1 | 4.0 |
| Windy | 1.4 | 7.9 | 4.0 |

</div>

Distance matters most in cloudy and foggy weather. A low rating matters most when it's sunny.

The next chart compares these with everything else. It comes from a simpler version of the model that averages over the weather, so the three jumps show up as 4.7, 4.9 and 6.2 minutes. Festival days go with 7.9 more minutes, and three extra orders with 9.5. The type of vehicle makes no clear difference.

<div align="center">

![Extra minutes for each factor, with 95 percent intervals. Three extra orders, a festival day, two extra orders and heavy traffic go with the longest delays. Scooters and electric scooters are close to zero compared with motorcycles. Vehicles in better condition are about four minutes faster.](figures/effects.png)

</div>

### Does it hold up?

Every repeat found the same three jumps, and the score barely moved.

<div align="center">

| Tested on | Variation explained |
|---|---|
| Orders held out at random | 76% |
| 50 other random splits | 76% to 78% |
| Later dates only | 77% |

</div>

The [full report](report/README.md) has every table, interval and check behind these numbers.

<h2 align="center">Run it</h2>

You need [Docker](https://www.docker.com/) and the data file. [data/README.md](data/README.md) says where to get it.

```
git clone https://github.com/esammostafa9-cloud/food-delivery-time-r.git
cd food-delivery-time-r
docker build -t food-delivery-time-r .
docker run --rm -v "${PWD}:/work" food-delivery-time-r
```

The last command rebuilds every table, both charts and the report in under a minute on my laptop. On Windows, use PowerShell. On Linux, if you get "Permission denied", add `--user "$(id -u):$(id -g)" -e HOME=/tmp` after `--rm`. On an Apple Silicon Mac it should run through emulation, more slowly; I haven't tested that.

Two more commands. The tests use made-up orders, so they need no data. The repeats take a minute or two:

```
docker run --rm -v "${PWD}:/work" food-delivery-time-r Rscript tests/testthat.R
docker run --rm -v "${PWD}:/work" food-delivery-time-r Rscript stability.R
```

<h2 align="center">How it is built</h2>

`run.R` does the whole analysis in order: clean the 45,593 raw orders into 40,353 usable ones, fit the baseline, find the jumps, build the final model, score everything on the same held-out orders, and write the report.

<div align="center">

| Path | What it holds |
|---|---|
| `run.R` | The whole analysis, in order |
| `stability.R` | The repeats on other splits |
| `R/` | Cleaning, models, checks and charts |
| `results/`, `figures/` | The tables and charts those scripts write |
| `report/` | The [full report](report/README.md) and its source |
| `tests/` | Tests and lint |

</div>

- **Reproducible.** Docker fixes the R version and the package versions, and every random step has a fixed seed.
- **Checked on every change.** Each pull request runs the tests, the lint and three security scans.
- **Numbers that stay true.** The report reads its numbers from `results/`, and the tests compare the main numbers on this page with the same files.

<h2 align="center">Limits</h2>

**The dataset shows strong signs of being synthetic.** Once flipped signs are corrected, all 45,593 customers are exactly as many degrees north of their restaurant as east of it. Orders in the same city at the same minute share the same weather no more often than chance. Knowing which courier made the delivery explains none of the time it took. So the jumps may describe how the file was made. The method can be used on real orders, but these numbers can't. Don't use them to make decisions about real couriers.

**These are associations, not causes.** A low rating could be the result of slow deliveries, for example.

**The test isn't completely fresh.** I noticed the jumps while exploring the full data, so the scores compare the models fairly with each other but may flatter all of them a little.

**Some orders are left out.** Orders without a valid location or time are dropped. That removes every bicycle and every vehicle in condition 3, so the results say nothing about them.

<h2 align="center">Data and licence</h2>

Gaurav Malik, [Food Delivery Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset), Kaggle, 2022. Kaggle lists its licence as "Other (specified in description)" and the description doesn't give one, so this repository links to the data and doesn't include it.

My code and text are under the [MIT licence](LICENSE), which does not cover the data. [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) credits the dataset and the software, and [CITATION.cff](CITATION.cff) says how to cite this project.

Corrections and ideas are welcome: see [CONTRIBUTING.md](.github/CONTRIBUTING.md). [CHANGELOG.md](CHANGELOG.md) lists what changed.
