# NCD-T-03: corrections to the frozen bundle for edition 3. Needs A and pt from R/01_bundle.R. The bundle itself is not changed.
#
# Fault 1, Table G.1 (comorbid shares). The conditions are read from HOSPITAL (FKRTL) diagnosis fields, FKL15A and SDX
# (engine "spf": every FKRTL claim of the cohort patients), but edition 2 divided them by all 21,577 patients of the analytic
# cohort, which also holds patients without any hospital claim (primary care only), who have no hospital diagnosis field.
# The denominator is now the patients with at least one hospital claim, the patients whose fields were read.
# Fault 2, Table G.2 (number of comorbidities). In the engine SQL a patient whose claims leave a diagnosis field empty gets a
# NULL in the sum of conditions, and a NULL fell into the ELSE branch, "3+". Edition 2 printed 3+ = 7.7% (1,599 patients), more
# than the recorded conditions can hold. The table is rebuilt in R from the raw hospital rows (data/comorbid_fkrtl_claims.rds,
# made by R/00_extract_comorbid.R), where a missing field is "no diagnosis here" and every flag is TRUE or FALSE.
# Fault 3, Table I.1 (mean visits). The engine took round(mean()) of an integer64 column, which truncates to a whole number
# (2, 2 and 6 visits for 2.5, 2.3 and 6.0). The means are recomputed from the patient table.
stopifnot(nrow(pt) == A$cohort_flow$analytic_cohort, A$n_pts == nrow(pt))

# ---- Fault 1: patients with at least one hospital claim -----------------------------------------------------------
# Every patient with a hospital claim falls in exactly one row of the edition-2 count table (a NULL term sent a patient to
# "3+", it never dropped one), so its rows sum to the number of patients whose hospital diagnosis fields were read.
HOSP_PTS <- sum(A$comorbid_count$n_pts)
stopifnot(HOSP_PTS <= nrow(pt), HOSP_PTS >= A$cohort_flow$fkrtl_fcode_pts) # 18,933 have a hospital appendicitis claim
A$n_hosp_pts <- HOSP_PTS
A$n_no_hosp_pts <- nrow(pt) - HOSP_PTS
A$ed2_comorbid <- A$comorbid
A$comorbid$pct <- round(100 * A$comorbid$n_pts / HOSP_PTS, 1)

# ---- Fault 2: Table G.2 from the raw hospital rows ----------------------------------------------------------------
# Same rule as the engine: ICD code at the start of FKL15A, or in SDX not preceded by a letter. Eight conditions in Table G.1,
# six of them counted in Table G.2 (the engine's choice; anaemia and gastric/duodenal disorders are not counted).
COM_RX <- c(
  perit = "K65", dm = "E1[0-4]", ht = "I1[0-5]", anemia = "D6[34]",
  sepsis = "A41", ileus = "K56", gastro = "K2[5-9]", uti = "N39"
)
COM_SIX <- c("perit", "dm", "ht", "sepsis", "ileus", "uti")
COM_KEY <- c(
  "Hipertensi (I10-15)" = "ht", "Infeksi saluran kemih (N39)" = "uti", "Gangguan lambung/duodenum (K25-29)" = "gastro",
  "Diabetes (E10-14)" = "dm", "Anemia (D63-64)" = "anemia", "Peritonitis (K65)" = "perit",
  "Ileus paralitik / obstruksi (K56)" = "ileus", "Sepsis (A41)" = "sepsis"
)
comorbid_from_claims <- function(cl) {
  up <- function(x) toupper(as.character(x))
  dx <- up(cl$FKL15A)
  sdx <- up(cl$SDX)
  # a missing field is "no diagnosis here", never a missing answer: every flag is TRUE or FALSE
  has <- function(rx) {
    (!is.na(dx) & grepl(paste0("^", rx), dx, perl = TRUE)) | (!is.na(sdx) & grepl(paste0("(^|[^A-Z])", rx), sdx, perl = TRUE))
  }
  flags <- sapply(COM_RX, function(rx) as.integer(has(rx)))
  rowsum(flags, cl$PSTV01, reorder = TRUE) > 0 # one row per patient with a hospital claim
}
comorbid_tables <- function(flags) {
  n_pts <- colSums(flags)
  e1 <- data.frame(key = names(n_pts), n_pts = as.numeric(n_pts), row.names = NULL)
  ncc <- rowSums(flags[, COM_SIX, drop = FALSE])
  lab <- ifelse(ncc >= 3, "3+", as.character(ncc))
  e2 <- data.frame(n_komorbid = c("0", "1", "2", "3+"))
  e2$n_pts <- as.numeric(vapply(e2$n_komorbid, function(k) sum(lab == k), numeric(1)))
  e2$pct <- round(100 * e2$n_pts / sum(e2$n_pts), 1)
  list(e1 = e1, e2 = e2)
}
claims_file <- "data/comorbid_fkrtl_claims.rds"
A$ed2_comorbid_count <- A$comorbid_count
A$comorbid_count <- NULL # no corrected Table G.2 until the raw hospital rows are in data/
A$comorbid_recomputed <- FALSE
if (file.exists(claims_file)) {
  flags <- comorbid_from_claims(readRDS(claims_file))
  stopifnot(nrow(flags) == HOSP_PTS) # the same patients as the cohort of Table G.1
  tb <- comorbid_tables(flags)
  # the counts in Table G.1 must come back exactly from the raw rows
  old <- setNames(A$ed2_comorbid$n_pts, COM_KEY[A$ed2_comorbid$komorbid])
  stopifnot(all(tb$e1$n_pts[match(names(old), tb$e1$key)] == old))
  A$comorbid_count <- tb$e2
  A$comorbid_recomputed <- TRUE
}

# ---- Fault 3: mean visits per patient (integer64 truncated in the engine) -----------------------------------------
vt <- as.numeric(pt$visits_total)
grp_mean <- function(key, tab, col) {
  m <- tapply(vt, key, mean)
  n <- tapply(vt, key, length)
  stopifnot(all(n[tab[[col]]] == tab$n_pts)) # the same groups of patients as the table
  round(unname(m[tab[[col]]]), 1)
}
A$ed2_equity_segment <- A$equity_segment # kept to quote the old values in the revision history
A$ed2_equity_island <- A$equity_island
A$equity_segment$mean_visits <- grp_mean(ifelse(is.na(pt$pbi), "Missing", as.character(pt$pbi)), A$equity_segment, "pbi")
A$equity_island$mean_visits <- grp_mean(ifelse(is.na(pt$island), "Tidak diketahui", as.character(pt$island)), A$equity_island, "island")
for (v in c("fktp", "rjtl", "ritl")) {
  m <- tapply(as.numeric(pt[[paste0("n_", v)]]), as.character(pt$grp), mean)
  A$visit_rate[[paste0("mean_", v)]] <- round(unname(m[as.character(A$visit_rate$grp)]), if (v == "ritl") 2 else 1)
}
A$visit_rate$mean_total <- round(unname(tapply(vt, as.character(pt$grp), mean)[as.character(A$visit_rate$grp)]), 1)
