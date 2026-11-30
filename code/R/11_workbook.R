# Step 11. Companion workbook: the main tables of the exhibits are written to one workbook, outputs/appendix_jkn_master_tables.xlsx, with one sheet for each
# table (the names and the content of edition 3). The csv file of each exhibit is written by the chunk of the exhibit itself, with the name that the deck
# builder reads. Reads the lists A and the table of the referral geography; writes the workbook.
write_workbook <- function() {
  master <- list(
    cohort_flow = A$cohort_flow, strata_type = A$strata_patient, perf_year = A$perf_year, perf_prov = A$perf_prov,
    perf_island = A$perf_island, perf_hclass = A$perf_hclass, referral_perf = A$referral_perf, perf_seg = A$perf_seg,
    cost_excess = A$cost_excess, prev_year = A$prev_year_total, geo_prov = A$geo_prov, served_rate = A$served_rate_prov,
    table1 = A$table1, fktp_year = A$fktp_year, coverage = A$coverage, cbg_sev = A$cbg_sev, los_perf = A$los_perf,
    care_setting = A$care_setting_total, referral_geo = geo_df, cfr_perf = A$cfr_perf, surg_access = A$surg_access_year,
    comorbid = A$comorbid, cost_year = A$cost_year, cost_group = A$cost_group, cbg_top = A$cbg_top,
    equity_segment = A$equity_segment, equity_island = A$equity_island, repr_index = A$repr_index)
  stopifnot(identical(names(master), WB_SHEETS))
  writexl::write_xlsx(lapply(master, as.data.frame), file.path(OUT_DIR, "appendix_jkn_master_tables.xlsx"))
  invisible(length(master))
}
