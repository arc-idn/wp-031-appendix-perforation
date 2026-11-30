# Step 9. Checks of the data, the equity measures and the arithmetic of the tables (Appendix A.1). Reads the list A, the patient table pt and the diagnosis
# fields of the hospital claims of the patients (data/comorbid_fkrtl_claims.rds); writes the list CK that the appendix and the number register read, and
# nothing to disk. A check that fails stops the render.

CK <- list()
stopifnot(isTRUE(A$comorbid_recomputed))

# ---- empty admission diagnosis field (FKL15A) by year, from the raw hospital rows ----------------------------------------------------------------
cl <- readRDS("data/comorbid_fkrtl_claims.rds")
empty15 <- is.na(cl$FKL15A) | trimws(cl$FKL15A) == ""
CK$n_rows <- nrow(cl)
CK$na15_total <- sum(empty15)
CK$na15_year <- do.call(rbind, lapply(split(seq_len(nrow(cl)), cl$year), function(i) data.frame(yr = cl$year[i[1]], rows = length(i), empty = sum(empty15[i]))))
CK$na15_year$share <- 100 * CK$na15_year$empty / CK$na15_year$rows
CK$na15_pts <- sum(tapply(empty15, cl$PSTV01, all))      # patients whose every hospital claim has an empty admission diagnosis field
rm(cl, empty15)

# ---- concentration indexes of the two proportion outcomes (ARC-locked method) and the gradient of inpatient care -------------------------------------
source("R/arc_equity.R")
.r_inp  <- pt |> dplyr::filter(!is.na(seg_lab)) |> group_by(segmen = seg_lab) |> summarise(r = sum(w[any_inp]) / sum(w), .groups = "drop")
.r_perf <- pt |> dplyr::filter(!is.na(seg_lab)) |> group_by(segmen = seg_lab) |> summarise(r = sum(w[perforated]) / sum(w), .groups = "drop")
.j_inp  <- A$ses_gradient |> select(segmen = segmen_code, genpop_wt) |> left_join(.r_inp,  by = "segmen")
.j_perf <- A$ses_gradient |> select(segmen = segmen_code, genpop_wt) |> left_join(.r_perf, by = "segmen")
ci_inp  <- arc_ci(.j_inp$segmen,  .j_inp$genpop_wt,  .j_inp$r,  index = "kakwani")
ci_perf <- arc_ci(.j_perf$segmen, .j_perf$genpop_wt, .j_perf$r, index = "kakwani")
SEG_ADM <- c("Bukan Pekerja" = "Non-worker (BP)", "PBI APBD" = "PBI APBD (regional-subsidised)",
  "PBI APBN" = "PBI APBN (central-subsidised)", "PBPU (Mandiri)" = "PBPU (informal self-paying)", "PPU" = "PPU (formal-sector employee)")
seg_ord2 <- c("Non-worker (BP)", "PBI APBD (regional-subsidised)", "PBI APBN (central-subsidised)", "PBPU (informal self-paying)", "PPU (formal-sector employee)")
pses <- pt |> dplyr::filter(seg_lab %in% names(SEG_ADM))
ses_inp <- pses |> group_by(seg_lab) |>
  summarise(n = dplyr::n(), pct_inp = 100 * sum(w[any_inp]) / sum(w), .groups = "drop") |>
  mutate(Segment = factor(unname(SEG_ADM[seg_lab]), levels = seg_ord2)) |> arrange(Segment)
.tb <- table(pt$seg_lab[pt$seg_lab %in% names(SEG_ADM)], pt$any_inp[pt$seg_lab %in% names(SEG_ADM)])
.ct <- suppressWarnings(chisq.test(.tb))
cramer_v <- sqrt(unname(.ct$statistic) / (sum(.tb) * (min(dim(.tb)) - 1)))

# ---- arithmetic checks: each must hold, or the render stops -------------------------------------------------------------------------------------------
inp_tot <- PI$inp_pooled$tot
chk <- c(
  "The patient table holds the analytic cohort of the cohort flow" = nrow(pt) == A$cohort_flow$analytic_cohort,
  "The patients seen at hospital only, at primary care only and at both levels add up to the cohort" = sum(A$coverage$raw) == nrow(pt),
  "The types of appendicitis add up to the cohort" = sum(A$strata_patient$raw) == nrow(pt),
  "The weighted patients of the types equal the weighted patients of the patient table" = abs(sum(A$strata_patient$weighted) - sum(pt$w)) < 1,
  "The weighted patients of the types equal the weighted patients of the characteristics table" = abs(sum(A$strata_patient$weighted) - A$table1_n$wt[A$table1_n$kolom == "Overall"]) < 1,
  "The inpatient and outpatient claims of the perforation slice add up to the claims of the years" = sum(PI$setting$n) == sum(A$perf_year$tot),
  "The perforation codes of the two settings add up to the perforation codes of the years" = sum(PI$setting$perf) == sum(A$perf_year$perf),
  "The inpatient claims of the years add up to the pooled inpatient claims" = sum(PI$inp_year$tot) == inp_tot && sum(PI$inp_year$perf) == PI$inp_pooled$perf,
  "The claims of the island table equal the claims of the years" = sum(A$perf_island$tot) == sum(A$perf_year$tot),
  "The claims of the hospital class table equal the claims of the years" = sum(A$perf_hclass$tot) == sum(A$perf_year$tot),
  "The claims of the cost table by group equal the claims of the years" = sum(A$cost_group$n_claims) == sum(A$perf_year$tot),
  "The claims of the cost table by perforation code equal the claims of the years" = sum(A$cost_perf$n_claims) == sum(A$perf_year$tot),
  "The inpatient claims of the excess-cost table equal the pooled inpatient claims" = sum(A$cost_excess$n_inp) == inp_tot,
  "The admissions of the entry-path table equal the pooled inpatient claims" = sum(A$referral_perf$tot) == inp_tot,
  "The contacts of the setting table add up to the contacts of the engine" = sum(A$util_year$raw_visits) == A$meta$mh_rows,
  "The rows of the table of the number of conditions add up to the patients with a hospital claim" = sum(A$comorbid_count$n_pts) == A$n_hosp_pts,
  "The episodes of the case fatality equal the episodes of the length of stay" = sum(A$cfr_perf$n_adm) == sum(A$los_perf$n_inp),
  "The patients of the perforation share by segment equal the patients by subsidy status" = sum(A$perf_seg$tot) == sum(A$perf_pbi$tot),
  "The weighted cost by group equals the weighted cost by year" = abs(sum(A$cost_group$total_bil_idr) - sum(A$cost_year$total_bil_idr)) < 0.5)
stopifnot(all(chk))
CK$checks <- chk
