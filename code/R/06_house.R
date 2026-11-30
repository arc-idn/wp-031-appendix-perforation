# Step 6. House look of the exhibits: a chart has no title, subtitle or source line of its own (the caption in the text carries all three), and a table
# has no header or source note of its own (the caption and the source line in the text carry both). Reads R/05_load.R (palette, helpers, list A)
# through the setup chunk; writes nothing by itself.

# ---- a chart has no title, subtitle or source line of its own: the caption in the text carries all three ----------------------------
# (the x and y labels are set with ggplot2::labs(), which keeps them; panel titles of two-panel charts are set with ggtitle())
labs <- function(..., title = NULL, subtitle = NULL, caption = NULL) ggplot2::labs(...)

# ---- one-line labels used by the tables of the paper ---------------------------------------------------------------------------------
pc1 <- function(x) paste0(formatC(x, format = "f", digits = 1), "%")

# ---- display labels: the en dash of the age groups (15-24) is shown as a hyphen; the companion csv files keep the labels that the deck builder reads ----
relab <- function(d) { d[] <- lapply(d, function(x) if (is.factor(x)) { levels(x) <- gsub("\u2013", "-", levels(x)); x } else if (is.character(x)) gsub("\u2013", "-", x) else x); d }
