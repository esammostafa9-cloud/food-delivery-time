# Charts for the README and the report.
library(ggplot2)

BLUE <- "#257de0"
ORANGE <- "#f47230"
GREY <- "#b8b8b8"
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
             label = sprintf("Original model: %+.2f min per year", slope)) +
    annotate("text", x = 31, y = max(by_age$minutes) + 0.7, colour = INK, hjust = 0, size = 4,
             label = "Actual average at each age") +
    scale_x_continuous(breaks = seq(20, 38, 2)) +
    labs(title = "The model drew a slope. The data has a step.",
         subtitle = "Average delivery time by courier age, training orders",
         x = "Courier age", y = "Minutes") +
    chart_theme()
}

# The same errors twice: against the prediction, then against one variable.
plot_two_views <- function(model, d) {
  average <- function(x, view) {
    y <- tapply(residuals(model), x, mean)
    data.frame(view = view, x = as.numeric(names(y)), y = as.vector(y))
  }
  views <- c("By predicted minutes", "By courier age")
  breaks <- quantile(fitted(model), 0:15 / 15)
  middle <- (breaks[-1] + breaks[-16]) / 2
  bins <- middle[cut(fitted(model), breaks, labels = FALSE, include.lowest = TRUE)]
  points <- rbind(average(bins, views[1]), average(d$age, views[2]))
  points$view <- factor(points$view, views)
  ggplot(points, aes(x, y)) +
    geom_hline(yintercept = 0, colour = MUTED, linewidth = 0.4) +
    geom_point(colour = BLUE, size = 2.6) +
    facet_wrap(~view, scales = "free_x") +
    labs(title = "The first view hints at a problem. The second shows where it is.",
         subtitle = "Average error of the original model (actual minus predicted)", x = NULL, y = "Minutes") +
    chart_theme() +
    theme(strip.text = element_text(colour = INK, hjust = 0), panel.spacing = unit(24, "pt"))
}

plot_scores <- function(scores) {
  scores$model <- factor(scores$model, rev(scores$model))
  scores$mine <- grepl("interactions", scores$model)
  ggplot(scores, aes(r2, model, fill = mine)) +
    geom_col(width = 0.5) +
    geom_text(aes(label = sprintf("%.3f", r2)), hjust = -0.2, colour = INK, size = 4.2) +
    scale_fill_manual(values = c(`TRUE` = BLUE, `FALSE` = GREY), guide = "none") +
    scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
    labs(title = "Steps and weather interactions close most of the gap",
         subtitle = "Share of variation in delivery time explained (R\u00b2), held-out orders",
         x = NULL, y = NULL) +
    chart_theme() +
    theme(panel.grid.major.y = element_blank(), axis.text.y = element_text(colour = INK))
}

plot_offsets <- function(raw) {
  size <- function(column) abs(as.numeric(raw[[column]]))
  spots <- as.data.frame(table(
    east = round(size("Delivery_location_longitude") - size("Restaurant_longitude"), 2),
    north = round(size("Delivery_location_latitude") - size("Restaurant_latitude"), 2)
  ), responseName = "orders", stringsAsFactors = FALSE)
  spots <- spots[spots$orders > 0, ]
  spots$east <- as.numeric(spots$east)
  spots$north <- as.numeric(spots$north)
  ggplot(spots, aes(east, north)) +
    annotate("point", x = 0, y = 0, shape = 4, size = 3.5, stroke = 1.2, colour = INK) +
    annotate("text", x = 0.006, y = -0.004, label = "Restaurant", hjust = 0, colour = INK, size = 4) +
    geom_point(colour = BLUE, size = 3.2) +
    coord_equal() +
    labs(title = "Every customer is on the same line",
         subtitle = sprintf("Where %s customers are, measured from their restaurant",
                            format(nrow(raw), big.mark = ",")),
         x = "Degrees east", y = "Degrees north") +
    chart_theme()
}

EFFECT_LABELS <- c(
  farTRUE = "Distance: beyond the jump", olderTRUE = "Courier age: past the jump",
  low_ratingTRUE = "Courier rating: below the jump", condition_f1 = "Vehicle condition 1 vs 0",
  condition_f2 = "Vehicle condition 2 vs 0", extra_f1 = "1 extra order", extra_f2 = "2 extra orders",
  extra_f3 = "3 extra orders", trafficMedium = "Medium traffic vs low", trafficHigh = "High traffic vs low",
  trafficJam = "Traffic jam vs low", festivalYes = "Festival day",
  vehiclescooter = "Scooter vs motorcycle", vehicleelectric_scooter = "Electric scooter vs motorcycle"
)

plot_effects <- function(effects) {
  shown <- effects[effects$term %in% names(EFFECT_LABELS), ]
  shown$label <- reorder(EFFECT_LABELS[shown$term], shown$estimate)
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
