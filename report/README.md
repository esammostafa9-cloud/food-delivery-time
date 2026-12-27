# What slows a food delivery?
Esam Alareqi
2026-12-27

## The question

What goes with a slow food delivery, and by how many minutes? I used
45,593 orders from Kaggle to build a regression model that answers both.

The final model explains 76% of the variation in delivery time on orders
it never saw, and is off by 3.6 minutes on average. The main finding is
that delivery time doesn’t climb smoothly with distance, courier age or
rating. It jumps.

## The data

I removed 3,640 orders with zero coordinates and 1,600 with no order
time, which leaves 40,353. Of those, 80% train the models and 20% test
them.

## Why a straight line isn’t enough

The baseline is a plain linear regression on twelve variables. It
explains 60% of the variation on held-out orders, with an average error
of 4.7 minutes.

Its errors show what it misses. At courier age 29 the baseline is 2.4
minutes too high on average, and at 30 it is 1.9 minutes too low. The
delivery times themselves show why:

![Average delivery time is flat at about 23 minutes up to age 29, jumps
to about 29 minutes at age 30, then stays flat. A straight line rises
steadily through the gap.](../figures/age_jump.png)

Age has no effect up to 29, then delivery time jumps, then age has no
effect again. A straight line through that gives a slope of 0.39 minutes
per year, which describes nobody. (The gap in the chart isn’t adjusted
for the other variables. The adjusted jump, below, is 4.9 minutes.)

A lack-of-fit test says the same for the other variables. It asks
whether a variable does better when it can take any shape instead of a
straight line. All five numeric variables I tested do:

| Variable             |      F |        p | R² gained |
|:---------------------|-------:|---------:|----------:|
| Distance             |   84.1 | \< 0.001 |     0.018 |
| Courier age          |   84.7 | \< 0.001 |     0.018 |
| Courier rating       |   95.5 | \< 0.001 |     0.027 |
| Vehicle condition    | 1095.5 | \< 0.001 |     0.013 |
| Extra orders carried |  343.1 | \< 0.001 |     0.008 |

## The final model

I split the training orders in half. On the first half, a search looked
for the single best jump in distance, age and rating. It landed on 9.5
km, age 30 and a rating of 4.5. The second half, which the search never
saw, gave the estimates and intervals below. Finding a jump and
measuring it on the same orders would make the intervals too narrow. No
order lies between 9.4 and 10.3 km, so the distance jump could be
anywhere in that gap. The numbers below come from the model with jumps
and no interactions, so each one is an average over all kinds of
weather.

![Estimated extra minutes with 95 percent intervals. Three extra orders
add the most, about 9.5 minutes. Scooters and electric scooters are
close to zero compared with motorcycles.](../figures/effects.png)

The errors spread more for some orders than for others (Breusch-Pagan
statistic 867.7, p \< 0.001). The intervals use HC3 standard errors,
which stay valid when that happens \[1, 2\].

They treat every order as separate, but orders from the same day may
share something the data doesn’t record. Allowing for that makes the
interval for cloudy weather 3.7 times as wide and the one for a low
rating 1.5 times. Every effect in the chart that was clearly above or
below zero still is.

Then I looked for pairs of variables that work together, adding one at a
time and stopping when the best remaining pair cut cross-validated error
by less than 1%. Four stayed, and all four involve weather:

| Model                   | Cross-validated error (RMSE, min) |
|:------------------------|----------------------------------:|
| Jumps only              |                              5.43 |
| \+ distance and weather |                              5.02 |
| \+ traffic and weather  |                              4.81 |
| \+ rating and weather   |                              4.60 |
| \+ age and weather      |                              4.50 |

So the averages above hide a lot. Here are four of the effects, in extra
minutes, estimated separately for each kind of weather:

| Weather    | Past 9.5 km | Aged 30 or over | Rated below 4.5 | Jam vs low traffic |
|:-----------|------------:|----------------:|----------------:|-------------------:|
| Sunny      |         2.4 |             2.7 |            13.2 |               -0.9 |
| Cloudy     |        12.2 |             4.3 |             3.9 |               10.2 |
| Fog        |        11.7 |             4.5 |             3.8 |                9.3 |
| Sandstorms |         1.4 |             7.3 |             3.8 |                8.1 |
| Stormy     |         1.3 |             7.1 |             4.0 |                9.6 |
| Windy      |         1.4 |             7.9 |             4.0 |                8.6 |

Those four pairs complete the final model. Every model was then trained
on all the training orders and scored on the held-out ones:

| Model               |    R² | RMSE |  MAE |
|:--------------------|------:|-----:|-----:|
| Linear baseline     | 0.597 | 5.93 | 4.74 |
| Baseline with jumps | 0.664 | 5.41 | 4.32 |
| Final model         | 0.765 | 4.53 | 3.62 |
| Random forest       | 0.833 | 3.81 | 3.09 |

The random forest \[3\] is there to show how much is left. A regression
can reach most of it, if it is allowed to grow:

| Regression                       | Coefficients |    R² |  MAE |
|:---------------------------------|-------------:|------:|-----:|
| Final model                      |           57 | 0.765 | 3.62 |
| Every pair of the main variables |          145 | 0.783 | 3.49 |
| Every group of three             |          234 | 0.820 | 3.19 |

I stopped at 57 coefficients. Nobody can check 234 by eye, and being
able to question each effect was the point. The coefficients of the
final model are in
[`results/final_model.csv`](../results/final_model.csv).

Two of the inputs may not be known at the moment a customer orders: the
delay before pickup and the number of other orders the courier carries.
Leaving out the pickup delay changes nothing (R² 0.765). Leaving out
both gives an R² of 0.750 and an average error of 3.73 minutes.

## Is it a lucky split?

All of this rests on one random split of the orders. So I repeated the
whole procedure on 50 others: search for the jumps and interactions
again, refit, and score on that split’s held-out orders.

| Model               | R², lowest to highest | MAE, lowest to highest |
|:--------------------|----------------------:|-----------------------:|
| Linear baseline     |        0.585 to 0.614 |           4.64 to 4.80 |
| Baseline with jumps |        0.650 to 0.678 |           4.23 to 4.40 |
| Final model         |        0.760 to 0.779 |           3.53 to 3.67 |

Every repeat found the same three jumps and kept the same four
interactions; 5 also kept a fifth, between traffic and vehicle
condition. The ranges don’t overlap. The splits share most of their
orders, so this shows the result doesn’t hang on one draw. It can’t show
that it would hold in other data. The search also looks for exactly one
jump per variable, so the repeats confirm where the jumps are, not that
there is only one.

A random split is also a gentle test, because orders from the same day,
courier and city land on both sides of it. So I ran the procedure three
more times and held out orders the model could know less about:

| Tested on       | Orders | Baseline R² | Final model R² | Final model MAE |
|:----------------|-------:|------------:|---------------:|----------------:|
| Later dates     |  7,641 |       0.595 |          0.768 |            3.59 |
| Unseen couriers |  7,756 |       0.608 |          0.780 |            3.55 |
| Unseen cities   |  7,555 |       0.595 |          0.777 |            3.60 |

The final model does as well as before, and the jumps are in the same
places. The last two rows prove less than they seem to, though. In this
file the courier explains none of the variation in delivery time (see
below), so holding out couriers or cities is close to another random
split.

## What each variable does

| Straight-line baseline | Final shapes |
|:---|:---|
| Each km adds 0.37 min | One jump of 4.7 min at 9.5 km. No clear slope beyond that (-0.01 per km) |
| Each year of courier age adds 0.39 min | One jump of 4.9 min at age 30. No clear slope beyond that (0.00 per year) |
| Each rating point saves 7.5 min | One jump of 6.2 min below 4.5. A slope of only 0.5 min per point is left |
| Each level of vehicle condition saves 2.2 min | Only the worst level differs: levels 1 and 2 are 4.3 and 4.4 min faster than level 0 |
| Each extra order adds 2.8 min | Uneven: 1.6, 7.0 and 9.5 min for 1, 2 and 3 extra orders |
| Scooters are faster and electric scooters slower than motorcycles | No clear difference (95% intervals -0.1 to 0.3 and -0.3 to 0.5 min) |
| Time of day matters | No clear effect once traffic is included |

The jump sizes are averages over all kinds of weather. The slopes left
over were measured with the weather interactions in the model. The
rating has a little more shape than one jump: couriers rated below 4.0
are slower still, by 1.7 minutes (95% interval 1.2 to 2.1). I left that
out of the model because it hardly changes its accuracy.

Festivals and traffic hold up. Festival days go with deliveries about
7.9 minutes longer. Heavier traffic goes with slower deliveries in every
kind of weather except sunny, where a jam makes no clear difference.

Traffic needed a closer look. In this file the time on the clock decides
the traffic level completely, so traffic could be standing in for time
of day. In four hours the level switches part-way through. Orders placed
shortly before and after the switch have the time of day in common, so
comparing them, adjusted for the other variables, is a fairer test:

| Hour  | Comparison     | Extra minutes | 95% interval |
|:------|:---------------|--------------:|-------------:|
| 11:00 | High vs Low    |           6.3 |   5.2 to 7.5 |
| 15:00 | High vs Medium |           2.3 |  -1.1 to 5.6 |
| 19:00 | Jam vs Medium  |           3.4 |   2.5 to 4.3 |
| 22:00 | Jam vs Low     |           6.6 |   5.5 to 7.7 |

Three of the four are clearly above zero and close to what the full
model says. The 15:00 estimate is close to it as well, but it rests on
too few orders to be sure.

## The data looks synthetic

Jumps this sharp are odd. Real couriers don’t slow down by five minutes
on their 30th birthday. So I checked whether the file behaves like
records of real deliveries.

| Check | Found | Expected in real data |
|:---|---:|:---|
| Share of customers exactly as far north and east of the restaurant | All of them | close to 0 |
| Number of different distances north | 12 | thousands |
| Chance that two orders in the same city and minute have the same weather | 0.166 | close to 1 (pure chance gives 0.167) |
| Different ages recorded for a typical courier ID | 17 | 1, or 2 around a birthday |
| Number of different pickup delays | 3 | dozens |
| Clock times that ever have two different traffic levels | None | most of the 176 |
| Share of orders rated below 3.5 that had sunny weather | All of them | about 1 in 6 |
| Share of the variation in delivery time explained by which courier it was | None | clearly above 0 |

The positions are measured after correcting a few hundred restaurant
coordinates with a flipped sign.

The file shows strong signs of being synthetic. The locations, weather,
traffic and courier details look generated or shuffled. That doesn’t
tell us who did it or how, and the Kaggle page doesn’t say.

## Limits

- The jumps may describe how the file was made. They are not evidence
  about real couriers, and nothing here should guide decisions about
  people.
- These are associations. The data can’t show that any of them causes a
  slow delivery. A low rating could even be the result of slow
  deliveries.
- I noticed the jumps while exploring the full data, before settling on
  this design. The test scores compare the models fairly with each
  other, but they aren’t a fresh trial. The same goes for the intervals:
  the search never saw the second half of the training orders, but I
  had.
- The cleaning rules drop all 68 bicycle orders and all 520 orders with
  vehicle condition 3, so the results say nothing about them.
- Some gaps were filled with typical values. Leaving those orders out
  finds the same three jumps and moves the main effects by about 0.2
  minutes at most.

## References

Data: Gaurav Malik, [Food Delivery
Dataset](https://www.kaggle.com/datasets/gauravmalik26/food-delivery-dataset),
Kaggle, 2022.

1.  MacKinnon, J. G. and White, H. (1985). Some
    heteroskedasticity-consistent covariance matrix estimators with
    improved finite sample properties. *Journal of Econometrics*, 29(3),
    305–325.
    [doi:10.1016/0304-4076(85)90158-7](https://doi.org/10.1016/0304-4076%2885%2990158-7)
2.  Zeileis, A. (2004). Econometric computing with HC and HAC covariance
    matrix estimators. *Journal of Statistical Software*, 11(10).
    [doi:10.18637/jss.v011.i10](https://doi.org/10.18637/jss.v011.i10)
3.  Wright, M. N. and Ziegler, A. (2017). ranger: a fast implementation
    of random forests for high dimensional data in C++ and R. *Journal
    of Statistical Software*, 77(1).
    [doi:10.18637/jss.v077.i01](https://doi.org/10.18637/jss.v077.i01)
