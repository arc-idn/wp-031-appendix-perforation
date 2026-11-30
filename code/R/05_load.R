# Step 5. Loads the frozen aggregate bundle, applies the corrections of edition 3 and the English display labels (R/01_bundle.R, R/02_corrections.R,
# R/03_labels_en.R), and defines the palette, the chart theme, the table helper, the denominators of the rates and the helpers that several exhibits
# share. The bundle holds the Indonesian category strings of the engine; only the display strings change here, never a count.
# Reads: appendix_jkn_aggregates.rds, data/comorbid_fkrtl_claims.rds. Writes: nothing (the exhibits write their companion tables with wcsv(),
# and R/11_workbook.R writes the workbook at the end of the render).

# ---- the bundle, the corrections and the labels (list A, patient table pt) ------------------------------------------------------
source("R/01_bundle.R")
source("R/02_corrections.R")
source("R/03_labels_en.R")
CODE <- "NCD-T-03"

# ---- palette: the colours of the earlier editions, kept (text that names a colour matches these values) ----------------------------
NAVY <- ARC_THEMES$navy[["theme"]]
BLUE <- "#5f8fbf"
RED <- ARC_DEEP
AMBER <- ARC_GOLD
TEAL <- "#1F5E6B"
GREY <- ARC_MUTED
GREEN <- "#7FB6BF"
PURPLE <- "#6E1A34"
ORANGE <- ARC_RUST
COLS6 <- c(NAVY, BLUE, TEAL, AMBER, RED, PURPLE)
GRP_COLS <- c("Acute appendicitis (K35)" = NAVY, "Other appendicitis (K36)" = TEAL, "Unspecified appendicitis (K37)" = AMBER, "Other" = GREY)
PERF_COLS <- c("Perforation / complication" = RED, "Perforation" = RED, "No complication" = TEAL)
LVL_COLS <- c("FKTP (Primary)" = TEAL, "FKRTL Outpatient" = BLUE, "FKRTL Inpatient" = NAVY)
SEV_COLS <- c("Mild" = GREEN, "Moderate" = AMBER, "Severe / Complex" = RED, "Ungrouped / non-surgical" = GREY)
ISL_COLS <- c("Java" = NAVY, "Sumatra" = BLUE, "Sulawesi" = TEAL, "Kalimantan" = AMBER, "Bali-Nusra" = PURPLE, "Maluku-Papua" = RED, "Unknown" = GREY)
th <- function(b = 12) theme_arc(b)             # ARC chart theme: black x and y axes, no grid
gfmt <- function(g) gt_arc(g)                   # ARC table style

# ---- helpers of the exhibits ---------------------------------------------------------------------------------------------------------
CAP <- "Source: BPJS Kesehatan Sample Data 2015-2024 (regular sample) | ICD-10 K35-K37 appendicitis; K35.2/K35.3/K65 perforation | FKTP + FKRTL | weighted PSTV15 (national projection)"   # kept for the chart code; the paper prints the source in each caption
wrapcap <- function(x, n = 100) paste(strwrap(x, n), collapse = "\n")
fmt <- function(x) ifelse(is.na(x), "0", formatC(round(x), format = "d", big.mark = ","))
yrx <- function() scale_x_continuous(breaks = 2015:2024, labels = function(x) paste0("'", substr(x, 3, 4)))
wcsv <- function(df, f) utils::write.csv(df, file.path(OUT_DIR, f), row.names = FALSE)   # companion table of an exhibit (name and content of edition 3)
# DJSN national JKN membership per year (million) is the denominator of the annual rates per 100,000 members.
denom <- tibble::tibble(
  yr = 2015:2024,
  jkn = c(156.79, 171.94, 187.98, 208.05, 224.15, 222.46, 235.72, 248.77, 267.31, 277.86) * 1e6
)
jkn24 <- denom$jkn[denom$yr == 2024]

# ---- inpatient-only perforation slice of the bundle (the primary indicator of the paper) --------------------------------------------
fixn <- function(d) { d[] <- lapply(d, function(c) if (inherits(c, "integer64")) as.numeric(c) else c); d }
PI <- A$perf_inp
PI$inp_year <- fixn(PI$inp_year); PI$inp_pooled <- fixn(PI$inp_pooled)
PI$setting <- fixn(PI$setting); PI$inp_island <- fixn(PI$inp_island)
L <- A$latest2024
CH <- A$cost_headline
