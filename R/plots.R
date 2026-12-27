# Charts for the report.
library(ggplot2)

BLUE <- "#257de0"
ORANGE <- "#f47230"
INK <- "#191919"
MUTED <- "#666666"

chart_theme <- function() {
  theme_minimal(base_size = 13) +
    theme(text = element_text(colour = INK), axis.text = element_text(colour = MUTED),
          axis.title = element_text(colour = MUTED), plot.subtitle = element_text(colour = MUTED),
          plot.title = element_text(face = "bold"), plot.title.position = "plot",
          panel.grid.minor = element_blank(),
          panel.grid.major = element_line(colour = "#e8e8e8", linewidth = 0.3),
          plot.background = element_rect(fill = "white", colour = NA),
          plot.margin = margin(14, 18, 12, 14))
}

plot_age_jump <- function(d, model) {
  slope <- coef(model)[["age"]]
  by_age <- aggregate(minutes ~ age, d, mean)
  line <- data.frame(age = range(by_age$age))
  line$minutes <- mean(d$minutes) + slope * (line$age - mean(d$age))
  ggplot(by_age, aes(age, minutes)) +
    geom_line(data = line, colour = ORANGE, linewidth = 1) +
    geom_point(colour = "white", size = 4.6) +
    geom_point(colour = BLUE, size = 3.2) +
    annotate("text", x = 20, y = line$minutes[1] + slope * 9, colour = INK, hjust = 0, size = 4,
             label = sprintf("Straight line: %+.2f min per year", slope)) +
    annotate("text", x = 31, y = max(by_age$minutes) + 0.7, colour = INK, hjust = 0, size = 4,
             label = "Actual average at each age") +
    scale_x_continuous(breaks = seq(20, 38, 2)) +
    labs(title = "Age makes no difference until 30, then deliveries take longer",
         subtitle = "Average delivery time by courier age, training orders",
         x = "Courier age", y = "Minutes") +
    chart_theme()
}

EFFECT_LABELS <- c(
  farTRUE = "Distance beyond %s km", olderTRUE = "Courier aged %s or over",
  low_ratingTRUE = "Courier rated below %s", condition_f1 = "Vehicle condition 1 vs 0",
  condition_f2 = "Vehicle condition 2 vs 0", extra_f1 = "1 extra order", extra_f2 = "2 extra orders",
  extra_f3 = "3 extra orders", trafficMedium = "Medium traffic vs low", trafficHigh = "High traffic vs low",
  trafficJam = "Traffic jam vs low", festivalYes = "Festival day",
  vehiclescooter = "Scooter vs motorcycle", vehicleelectric_scooter = "Electric scooter vs motorcycle"
)

plot_effects <- function(effects, jumps) {
  labels <- EFFECT_LABELS
  at <- c("farTRUE", "olderTRUE", "low_ratingTRUE")
  labels[at] <- mapply(sprintf, labels[at], jumps[c("km", "age", "rating")])
  shown <- effects[effects$term %in% names(labels), ]
  shown$label <- reorder(labels[shown$term], shown$estimate)
  ggplot(shown, aes(estimate, label)) +
    geom_vline(xintercept = 0, colour = MUTED, linewidth = 0.4) +
    geom_linerange(aes(xmin = low, xmax = high), colour = BLUE, linewidth = 1) +
    geom_point(colour = BLUE, size = 2) +
    labs(title = "What goes with a longer delivery",
         subtitle = "Extra minutes with 95% intervals, all else equal, on orders not used to find the jumps",
         x = "Minutes", y = NULL) +
    chart_theme() +
    theme(panel.grid.major.y = element_blank(), axis.text.y = element_text(colour = INK))
}
