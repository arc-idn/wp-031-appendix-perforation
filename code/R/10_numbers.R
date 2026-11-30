# Step 10. The register of numbers: every number quoted in the text of the paper is registered here once, computed from the list A, the patient table pt and
# the checks CK, or taken from a source outside the data with the source on the same line. The text reads the numbers as N$key$text; a key that is not
# registered stops the render, and a comparison stated in the text is checked here. Reads the objects of R/05 to R/09; writes nothing (R/07 writes
# outputs/_numbers.csv at the end of the render).

# ---- helpers ---------------------------------------------------------------------------------------------------------------------------------
need <- function(cond, msg) if (!isTRUE(cond)) stop("comparison stated in the text does not hold: ", msg, call. = FALSE)
one <- function(x, what) { if (length(x) != 1) stop("expected one value for ", what, " and found ", length(x), call. = FALSE); x }
t1v <- function(ch, lv_rx, col = "Overall") one(A$table1[[col]][A$table1$char == ch & grepl(lv_rx, A$table1$level)], paste(ch, lv_rx, col))
rv <- function(ch, lv_rx) one(A$repr_index$repr[A$repr_index$char == ch & grepl(lv_rx, A$repr_index$level)], paste(ch, lv_rx))
gp1 <- function(ch, lv_rx) one(A$genpop_dist$pct[A$genpop_dist$char == ch & grepl(lv_rx, A$genpop_dist$level)], paste(ch, lv_rx))
yv <- function(df, y, col) one(df[[col]][df$yr == y], paste(col, y))
M <- 1e6

# ---- sheets of the companion workbook (written by R/11_workbook.R) ------------------------------------------------------------------------
WB_SHEETS <- c("cohort_flow", "strata_type", "perf_year", "perf_prov", "perf_island", "perf_hclass", "referral_perf", "perf_seg", "cost_excess", "prev_year",
               "geo_prov", "served_rate", "table1", "fktp_year", "coverage", "cbg_sev", "los_perf", "care_setting", "referral_geo", "cfr_perf", "surg_access",
               "comorbid", "cost_year", "cost_group", "cbg_top", "equity_segment", "equity_island", "repr_index")

# ---- figures from outside the data, each with its source ------------------------------------------------------------------------------------
num("ferris_ee", 105, f(105, 0))            # Ferris 2017: pooled incidence of appendicitis or appendectomy per 100,000 person-years, Eastern Europe
num("ferris_we", 151, f(151, 0))            # Ferris 2017: Western Europe
num("ferris_kr", 206, f(206, 0))            # Ferris 2017: South Korea, pooled
num("addiss_peak", 23.3, f(23.3, 1))        # Addiss 1990: highest incidence, 10-19 years, per 10,000 population per year
num("addiss_ratio", 1.4, f(1.4, 1))         # Addiss 1990: overall male to female rate ratio
num("drake_n", 9048, f(9048, 0))            # Drake 2014: adults who had an appendectomy, Washington State
num("drake_perf", 15.8, pct(15.8))          # Drake 2014: share perforated at final pathology
num("stewart_70", 70, pct(70, 0))           # Stewart 2014: share of deaths from eleven emergency conditions in low- and middle-income countries, 2010
num("bj_n", 1832, f(1832, 0))               # Beaulieu-Jones 2026: adults with appendicitis at six medical centres
num("bj_sens", 0.59, f(0.59, 2))            # Beaulieu-Jones 2026: sensitivity of billing codes for complicated appendicitis
num("bj_ppv", 0.72, f(0.72, 2))             # Beaulieu-Jones 2026: positive predictive value
num("bj_compl", 21.1, pct(21.1))            # Beaulieu-Jones 2026: share with complicated appendicitis (gold standard)
num("ingram_n", 1051, f(1051, 0))           # Ingram 2024: clinically validated encounters at eight children's hospitals
num("ingram_perf", 36.4, pct(36.4))         # Ingram 2024: share with perforated appendicitis
num("kariya_rr", 1.55, f(1.55, 2))          # Kariya 2022: relative risk of complicated appendicitis during the pandemic
num("n_corr", 11, "11")                     # rows of the table of corrections of Appendix A.1 (checked in the chunk of the table)
num("n_fig_ed3", 34, "34")                  # figure files of edition 3 (count of the files of the archived source)
num("n_tab_ed3", 31, "31")                  # tables of edition 3 (count of the table titles of the archived source)
num("n_refs", length(grep("^@", readLines("references.bib"))), as.character(length(grep("^@", readLines("references.bib")))))   # sources of references.bib
num("n_sheets", length(WB_SHEETS), as.character(length(WB_SHEETS)))   # sheets of the workbook (R/11_workbook.R)

# ---- data: sample, cohort, checks ---------------------------------------------------------------------------------------------------------------
cf <- A$cohort_flow
num("n_members", cf$member_cohort, f(cf$member_cohort, 0))
num("n_any_fkrtl", cf$any_fkrtl_claim, f(cf$any_fkrtl_claim, 0))
num("n_pat", nrow(pt), f(nrow(pt), 0))
num("wt_pat", sum(pt$w), f(sum(pt$w), 0))
num("n_fkrtl_pts", cf$fkrtl_fcode_pts, f(cf$fkrtl_fcode_pts, 0))
num("n_fktp_pts", cf$fktp_fcode_pts, f(cf$fktp_fcode_pts, 0))
num("n_both", cf$fkrtl_fcode_pts + cf$fktp_fcode_pts - nrow(pt), f(cf$fkrtl_fcode_pts + cf$fktp_fcode_pts - nrow(pt), 0))
need(N$n_both$value == A$coverage$raw[A$coverage$grpc == "FKTP + FKRTL"], "patients at both levels")
num("n_hosp_pts", A$n_hosp_pts, f(A$n_hosp_pts, 0))
num("n_no_hosp", A$n_no_hosp_pts, f(A$n_no_hosp_pts, 0))
num("n_rows_hosp", CK$n_rows, f(CK$n_rows, 0))
num("w_members", sum(A$genpop_seg$wt) / M, f(sum(A$genpop_seg$wt) / M, 1))
num("djsn24", jkn24 / M, f(jkn24 / M, 1))
num("mem_excess", 100 * (sum(A$genpop_seg$wt) / jkn24 - 1), pct(100 * (sum(A$genpop_seg$wt) / jkn24 - 1), 1))
num("na15_rows", CK$na15_total, f(CK$na15_total, 0))
num("na15_share", 100 * CK$na15_total / CK$n_rows, pct(100 * CK$na15_total / CK$n_rows, 1))
cy <- A$cost_year
num("med16", yv(cy, 2016, "median_cost") / M, f(yv(cy, 2016, "median_cost") / M, 2))
num("med17", yv(cy, 2017, "median_cost") / M, f(yv(cy, 2017, "median_cost") / M, 2))
num("mean16", yv(cy, 2016, "mean_cost") / M, f(yv(cy, 2016, "mean_cost") / M, 2))
num("mean17", yv(cy, 2017, "mean_cost") / M, f(yv(cy, 2017, "mean_cost") / M, 2))
sp <- A$los_perf; spf <- as.character(sp$perf) == "TRUE"
num("strict_inp", sum(sp$n_inp), f(sum(sp$n_inp), 0))
num("strict_perf", sp$n_inp[spf], f(sp$n_inp[spf], 0))
num("inp_n", PI$inp_pooled$tot, f(PI$inp_pooled$tot, 0))
num("perf_inp_n", PI$inp_pooled$perf, f(PI$inp_pooled$perf, 0))
num("out_n", PI$setting$n[PI$setting$s == "out"], f(PI$setting$n[PI$setting$s == "out"], 0))
num("perf_out_n", PI$setting$perf[PI$setting$s == "out"], f(PI$setting$perf[PI$setting$s == "out"], 0))
num("perf_all_n", sum(A$perf_year$perf), f(sum(A$perf_year$perf), 0))
num("perf_out_share", 100 * N$perf_out_n$value / N$perf_all_n$value, pct(100 * N$perf_out_n$value / N$perf_all_n$value, 1))
num("perf_inp_pool", PI$inp_pooled$perf_pct, pct(PI$inp_pooled$perf_pct, 2))
num("inp_pool", PI$inp_pooled$perf_pct, pct(PI$inp_pooled$perf_pct, 2))
piy <- PI$inp_year
num("inp24", yv(piy, 2024, "perf_pct"), pct(yv(piy, 2024, "perf_pct"), 2))
num("inp24_n", yv(piy, 2024, "perf"), f(yv(piy, 2024, "perf"), 0))
num("inp24_tot", yv(piy, 2024, "tot"), f(yv(piy, 2024, "tot"), 0))
num("inp21_n", yv(piy, 2021, "perf"), f(yv(piy, 2021, "perf"), 0))
num("inp21_tot", yv(piy, 2021, "tot"), f(yv(piy, 2021, "tot"), 0))
# rule of 10: the range is quoted over the years with at least 10 codes; the other years are only counted
pbig <- piy[piy$perf >= 10, ]
nw_ <- function(k) c("one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten")[k]
num("inp_n_big", nrow(pbig), nw_(nrow(pbig))); num("inp_n_small", nrow(piy) - nrow(pbig), nw_(nrow(piy) - nrow(pbig)))
num("inp_lo", min(pbig$perf_pct), pct(min(pbig$perf_pct), 2))
num("inp_hi", max(pbig$perf_pct), pct(max(pbig$perf_pct), 2))
need(piy$yr[which.max(piy$perf_pct)] == 2021, "the highest inpatient ratio falls in 2021")
num("inp_ev_lo", min(pbig$perf), f(min(pbig$perf), 0))
num("inp_ev_hi", max(pbig$perf), f(max(pbig$perf), 0))
py <- A$perf_year
num("perf_claim15", yv(py, 2015, "perf_pct"), pct(yv(py, 2015, "perf_pct"), 1))
num("perf_claim24", yv(py, 2024, "perf_pct"), pct(yv(py, 2024, "perf_pct"), 1))
num("claim15", yv(py, 2015, "perf_pct"), pct(yv(py, 2015, "perf_pct"), 1))
need(yv(py, 2015, "perf_pct") < 1, "the 2015 claim-level ratio is under 1% (the text says so)")
num("claim17", yv(py, 2017, "perf_pct"), pct(yv(py, 2017, "perf_pct"), 1))
num("claim24", yv(py, 2024, "perf_pct"), pct(yv(py, 2024, "perf_pct"), 1))
num("claim_lo", min(py$perf_pct[py$yr >= 2021]), pct(min(py$perf_pct[py$yr >= 2021]), 1))
num("claim_hi", max(py$perf_pct[py$yr >= 2021]), pct(max(py$perf_pct[py$yr >= 2021]), 1))
num("prov_unk_n", sum(pt$prov == 99, na.rm = TRUE), f(sum(pt$prov == 99, na.rm = TRUE), 0))
num("prov_unk_w", 100 * sum(pt$w[pt$prov == 99], na.rm = TRUE) / sum(pt$w), pct(100 * sum(pt$w[pt$prov == 99], na.rm = TRUE) / sum(pt$w), 1))
num("cc3_old", A$ed2_comorbid_count$n_pts[A$ed2_comorbid_count$n_komorbid == "3+"], f(A$ed2_comorbid_count$n_pts[A$ed2_comorbid_count$n_komorbid == "3+"], 0))
num("cc3_new", A$comorbid_count$n_pts[A$comorbid_count$n_komorbid == "3+"], f(A$comorbid_count$n_pts[A$comorbid_count$n_komorbid == "3+"], 0))

# ---- results: patients served -------------------------------------------------------------------------------------------------------------------
pyt <- A$prev_year_total
for (y in c(15, 19, 20, 21, 22, 23, 24)) num(paste0("y", y), yv(pyt, 2000 + y, "wt_pts"), f(yv(pyt, 2000 + y, "wt_pts"), 0))
num("raw15", yv(pyt, 2015, "raw_pts"), f(yv(pyt, 2015, "raw_pts"), 0))
num("raw24", yv(pyt, 2024, "raw_pts"), f(yv(pyt, 2024, "raw_pts"), 0))
num("fold", N$y24$value / N$y15$value, f(N$y24$value / N$y15$value, 1))
num("mem15", denom$jkn[denom$yr == 2015] / M, f(denom$jkn[denom$yr == 2015] / M, 1))
num("mem24", jkn24 / M, f(jkn24 / M, 1))
num("memfold", jkn24 / denom$jkn[denom$yr == 2015], f(jkn24 / denom$jkn[denom$yr == 2015], 1))
rate_of <- function(y) yv(pyt, y, "wt_pts") / denom$jkn[denom$yr == y] * 1e5
for (y in c(15, 20, 21, 24)) num(paste0("rate", y), rate_of(2000 + y), f(rate_of(2000 + y), 1))
need(all(diff(sapply(2021:2024, rate_of)) > 0), "the annual rate rises every year after 2021")
need(N$fold$value > N$memfold$value, "patients grew faster than membership")
inc <- A$incidence
for (y in c(18, 20, 21, 24)) num(paste0("new", y), yv(inc, 2000 + y, "wt_new"), f(yv(inc, 2000 + y, "wt_new"), 0))
num("newraw24", yv(inc, 2024, "raw_new"), f(yv(inc, 2024, "raw_new"), 0))
cov <- A$coverage
num("cov_fkrtl_only", cov$pct[cov$grpc == "FKRTL only"], pct(cov$pct[cov$grpc == "FKRTL only"]))
num("cov_both", cov$pct[cov$grpc == "FKTP + FKRTL"], pct(cov$pct[cov$grpc == "FKTP + FKRTL"]))
num("cov_fktp_only", cov$pct[cov$grpc == "FKTP only"], pct(cov$pct[cov$grpc == "FKTP only"]))
num("fktp_any", cov$pct[cov$grpc == "FKTP + FKRTL"] + cov$pct[cov$grpc == "FKTP only"], pct(cov$pct[cov$grpc == "FKTP + FKRTL"] + cov$pct[cov$grpc == "FKTP only"]))
need(cov$pct[cov$grpc == "FKRTL only"] > cov$pct[cov$grpc == "FKTP only"], "hospital only exceeds primary care only")
spt <- A$strata_patient
num("k35", spt$pct_w[grepl("K35", spt$grp)], pct(spt$pct_w[grepl("K35", spt$grp)]))
num("k36", spt$pct_w[grepl("K36", spt$grp)], pct(spt$pct_w[grepl("K36", spt$grp)]))
num("k37", spt$pct_w[grepl("K37", spt$grp)], pct(spt$pct_w[grepl("K37", spt$grp)]))
num("k35_raw", spt$raw[grepl("K35", spt$grp)], f(spt$raw[grepl("K35", spt$grp)], 0))
num("k36_raw", spt$raw[grepl("K36", spt$grp)], f(spt$raw[grepl("K36", spt$grp)], 0))
num("k37_raw", spt$raw[grepl("K37", spt$grp)], f(spt$raw[grepl("K37", spt$grp)], 0))

# ---- results: who the patients are ---------------------------------------------------------------------------------------------------------------
num("age1524", t1v("Age group", "^15"), pct(t1v("Age group", "^15")))
num("age1524_mem", t1v("Age group", "^15", "GeneralPop"), pct(t1v("Age group", "^15", "GeneralPop")))
num("age2544", t1v("Age group", "^25"), pct(t1v("Age group", "^25")))
num("age60", t1v("Age group", "60"), pct(t1v("Age group", "60")))
num("age60_mem", t1v("Age group", "60", "GeneralPop"), pct(t1v("Age group", "60", "GeneralPop")))
num("fem", t1v("Sex", "^Female"), pct(t1v("Sex", "^Female")))
num("fem_mem", t1v("Sex", "^Female", "GeneralPop"), pct(t1v("Sex", "^Female", "GeneralPop")))
fs <- function(rx) { d <- pt[!is.na(pt$age_kat) & grepl(rx, pt$age_kat) & pt$sex_lab %in% c("Male", "Female"), ]; 100 * sum(d$w[d$sex_lab == "Female"]) / sum(d$w) }
num("f1524", fs("^15"), pct(fs("^15")))
num("f2544", fs("^25"), pct(fs("^25")))
fs_all <- sapply(levels(pt$age_kat), function(k) fs(paste0("^", substr(k, 1, 2))))
need(all(fs_all[c(2, 3)] > 50) && all(fs_all[c(1, 4, 5)] < 50), "women outnumber men in two age groups and men in three")
num("seg_ppu", t1v("Membership segment", "^PPU"), pct(t1v("Membership segment", "^PPU")))
num("seg_ppu_mem", t1v("Membership segment", "^PPU", "GeneralPop"), pct(t1v("Membership segment", "^PPU", "GeneralPop")))
num("seg_apbn", t1v("Membership segment", "APBN"), pct(t1v("Membership segment", "APBN")))
num("seg_apbn_mem", t1v("Membership segment", "APBN", "GeneralPop"), pct(t1v("Membership segment", "APBN", "GeneralPop")))
num("seg_apbd", t1v("Membership segment", "APBD"), pct(t1v("Membership segment", "APBD")))
num("seg_apbd_mem", t1v("Membership segment", "APBD", "GeneralPop"), pct(t1v("Membership segment", "APBD", "GeneralPop")))
num("ri_ppu", rv("Membership segment", "^PPU"), f(rv("Membership segment", "^PPU"), 2))
num("ri_apbn", rv("Membership segment", "APBN"), f(rv("Membership segment", "APBN"), 2))
num("ri_apbd", rv("Membership segment", "APBD"), f(rv("Membership segment", "APBD"), 2))
num("k1", t1v("Ward class", "Class I$"), pct(t1v("Ward class", "Class I$")))
num("k1_mem", t1v("Ward class", "Class I$", "GeneralPop"), pct(t1v("Ward class", "Class I$", "GeneralPop")))
num("k3", t1v("Ward class", "Class III"), pct(t1v("Ward class", "Class III")))
num("k3_mem", t1v("Ward class", "Class III", "GeneralPop"), pct(t1v("Ward class", "Class III", "GeneralPop")))
need(N$ri_ppu$value > 1 && N$ri_apbn$value < 1 && N$ri_apbd$value < 1, "formal-sector over-represented, subsidised under-represented")

# ---- results: where the patients live ------------------------------------------------------------------------------------------------------------
gi <- A$geo_island
num("isl_java", gi$pct[gi$island == "Java"], pct(gi$pct[gi$island == "Java"]))
num("isl_sum", gi$pct[gi$island == "Sumatra"], pct(gi$pct[gi$island == "Sumatra"]))
num("isl_two", gi$pct[gi$island == "Java"] + gi$pct[gi$island == "Sumatra"], pct(gi$pct[gi$island == "Java"] + gi$pct[gi$island == "Sumatra"]))
num("isl_java_mem", gp1("Island", "^Java"), pct(gp1("Island", "^Java")))
need(N$isl_java$value < N$isl_java_mem$value, "Java holds a smaller share of the patients than of the members")
gpv <- A$geo_prov
need(identical(gpv$prov_name[1:3], c("Jawa Barat", "Jawa Tengah", "Jawa Timur")), "the three provinces with most patients")
for (i in 1:3) num(paste0("prov", i), gpv$pct[i], pct(gpv$pct[i]))
srv <- A$served_rate_prov |> dplyr::filter(!grepl("diketahui|unknown", prov_name, ignore.case = TRUE), rate_per100k > 0) |>
  mutate(rate_raw = app_wt / genpop_wt * 1e5) |> arrange(desc(rate_raw))   # ranked on the unrounded rate, because two provinces share the rounded rate of 318
num("srp_top1_name", srv$prov_name[1], srv$prov_name[1])
num("srp_top1", srv$rate_per100k[1], f(srv$rate_per100k[1], 0))
num("srp_low1_name", srv$prov_name[nrow(srv)], srv$prov_name[nrow(srv)])
num("srp_low1", srv$rate_per100k[nrow(srv)], f(srv$rate_per100k[nrow(srv)], 0))
num("srp_ratio", srv$rate_raw[1] / srv$rate_raw[nrow(srv)], f(srv$rate_raw[1] / srv$rate_raw[nrow(srv)], 1))
num("natrate", sum(pt$w) / sum(A$genpop_seg$wt) * 1e5, f(sum(pt$w) / sum(A$genpop_seg$wt) * 1e5, 0))
num("srp_jatim", srv$rate_per100k[srv$prov_name == "Jawa Timur"], f(srv$rate_per100k[srv$prov_name == "Jawa Timur"], 0))
num("srp_jabar", srv$rate_per100k[srv$prov_name == "Jawa Barat"], f(srv$rate_per100k[srv$prov_name == "Jawa Barat"], 0))
low12 <- tail(srv, 12)
num("des_lo_per1000", min(low12$rate_per100k) / 100, f(min(low12$rate_per100k) / 100, 1))
num("des_hi_per1000", max(low12$rate_per100k) / 100, f(max(low12$rate_per100k) / 100, 1))
rawp <- gpv$raw_pts[match(low12$prov_name, gpv$prov_name)]
num("des_n_lo", min(rawp), f(min(rawp), 0))
num("des_n_hi", max(rawp), f(max(rawp), 0))
mgp <- A$mf_geo_prov |> left_join(tibble::tibble(prov = gpv$prov, prov_name = gpv$prov_name), by = "prov")
num("mf_kab", A$mf_geo$same_kab, pct(A$mf_geo$same_kab))
num("mf_prov", A$mf_geo$same_prov, pct(A$mf_geo$same_prov))
mfp <- function(nm) mgp[mgp$prov_name == nm, ]
num("mf_papbar", one(mfp("Papua Barat")$pct_same_kab, "Papua Barat"), pct(mfp("Papua Barat")$pct_same_kab))
num("mf_papbar_n", mfp("Papua Barat")$members, f(mfp("Papua Barat")$members, 0))
num("mf_jkt", one(mfp("DKI Jakarta")$pct_same_kab, "DKI Jakarta"), pct(mfp("DKI Jakarta")$pct_same_kab))
num("mf_jkt_n", mfp("DKI Jakarta")$members, f(mfp("DKI Jakarta")$members, 0))
num("mf_diy", one(mfp("DI Yogyakarta")$pct_same_kab, "DI Yogyakarta"), pct(mfp("DI Yogyakarta")$pct_same_kab))
num("mf_diy_n", mfp("DI Yogyakarta")$members, f(mfp("DI Yogyakarta")$members, 0))
low3 <- (mgp |> dplyr::filter(!is.na(prov_name), prov_name != "Unknown") |> arrange(pct_same_kab))$prov_name[1:3]
need(identical(low3, c("Papua Barat", "DKI Jakarta", "DI Yogyakarta")), "the three provinces with the lowest registration near home")

# ---- results: how the patients reach care --------------------------------------------------------------------------------------------------------
num("fktp15", yv(A$fktp_year, 2015, "wt"), f(yv(A$fktp_year, 2015, "wt"), 0))
num("fktp24", yv(A$fktp_year, 2024, "wt"), f(yv(A$fktp_year, 2024, "wt"), 0))
ssy <- A$setting_split_year
oshare <- function(y) 100 * yv(ssy, y, "raw_out") / (yv(ssy, y, "raw_out") + yv(ssy, y, "raw_inp"))
num("out_sh15", oshare(2015), pct(oshare(2015)))
num("out_sh24", oshare(2024), pct(oshare(2024)))
num("out_sh_all", 100 * N$out_n$value / (N$out_n$value + N$inp_n$value), pct(100 * N$out_n$value / (N$out_n$value + N$inp_n$value)))
ct <- A$care_setting_total
for (k in c("A", "B", "C", "D")) num(paste0("cls_", tolower(k)), ct$pct[ct$setting == paste("Hospital Class", k)], pct(ct$pct[ct$setting == paste("Hospital Class", k)]))
ow <- A$ownership
num("own_priv", 100 * ow$wt[ow$owner == "Private"] / sum(ow$wt), pct(100 * ow$wt[ow$owner == "Private"] / sum(ow$wt)))
num("own_pub", 100 * ow$wt[ow$owner == "Public"] / sum(ow$wt), pct(100 * ow$wt[ow$owner == "Public"] / sum(ow$wt)))
rr <- A$referral_rate_year
num("ref18", yv(rr, 2018, "pct_via_fktp"), pct(yv(rr, 2018, "pct_via_fktp")))
num("ref24", yv(rr, 2024, "pct_via_fktp"), pct(yv(rr, 2024, "pct_via_fktp")))
gate <- read.csv("data/frozen/edition2/ref_gate.csv", check.names = FALSE)
gi_ <- gate$pct_via_fkp02[grepl("Inpatient", gate$setting)]; go_ <- gate$pct_via_fkp02[grepl("Outpatient", gate$setting)]
num("gate_inp_lo", min(gi_), pct(min(gi_))); num("gate_inp_hi", max(gi_), pct(max(gi_)))
num("gate_out_lo", min(go_), pct(min(go_))); num("gate_out_hi", max(go_), pct(max(go_)))
need(max(gi_) < min(go_), "admissions carry a referral link less often than outpatient claims")
rp <- A$referral_perf
num("via_n", rp$tot[rp$pathway == "Via FKTP referral"], f(rp$tot[rp$pathway == "Via FKTP referral"], 0))
num("via_perf", rp$perf[rp$pathway == "Via FKTP referral"], f(rp$perf[rp$pathway == "Via FKTP referral"], 0))
num("direct_n", rp$tot[rp$pathway == "Direct / ED"], f(rp$tot[rp$pathway == "Direct / ED"], 0))
num("direct_perf", rp$perf[rp$pathway == "Direct / ED"], f(rp$perf[rp$pathway == "Direct / ED"], 0))
num("gate_inp_all", 100 * N$via_n$value / N$inp_n$value, pct(100 * N$via_n$value / N$inp_n$value))
rg <- A$referral_geo
num("refgeo_tot", rg$tot, f(rg$tot, 0))
num("refgeo_same", 100 * rg$same_kab / rg$tot, pct(100 * rg$same_kab / rg$tot))
num("refgeo_cross_kab", 100 * rg$cross_kab / rg$tot, pct(100 * rg$cross_kab / rg$tot))
num("refgeo_cross_prov", 100 * rg$cross_prov / rg$tot, pct(100 * rg$cross_prov / rg$tot))
rtp <- function(nm) one(A$referrer_type$pct[A$referrer_type$perujuk == nm], nm)
num("ref_hosp", rtp("Hospital"), pct(rtp("Hospital")))
num("ref_puskesmas", rtp("Community health centre (Puskesmas)"), pct(rtp("Community health centre (Puskesmas)")))
num("ref_clinic", rtp("Primary clinic"), pct(rtp("Primary clinic")))

# ---- results: perforation ratio by place ------------------------------------------------------------------------------------------------------------
pis <- A$perf_island |> arrange(desc(perf_pct))
need(pis$island[1] == "Maluku-Papua" && pis$island[nrow(pis)] == "Sulawesi", "the claim-level ratio is highest in Maluku-Papua and lowest in Sulawesi")
num("isl_hi", pis$perf_pct[1], pct(pis$perf_pct[1])); num("isl_lo", pis$perf_pct[nrow(pis)], pct(pis$perf_pct[nrow(pis)]))
pii <- en_df(PI$inp_island) |> arrange(desc(perf_pct))
need(pii$island[1] == "Maluku-Papua" && pii$island[nrow(pii)] == "Sumatra", "the inpatient ratio is highest in Maluku-Papua and lowest in Sumatra")
num("inpisl_hi", pii$perf_pct[1], pct(pii$perf_pct[1], 2)); num("inpisl_hi_n", pii$perf[1], f(pii$perf[1], 0)); num("inpisl_hi_tot", pii$tot[1], f(pii$tot[1], 0))
num("inpisl_lo", pii$perf_pct[nrow(pii)], pct(pii$perf_pct[nrow(pii)], 2))
ppv <- A$perf_prov |> arrange(desc(perf_pct))
need(identical(ppv$prov_name[1:3], c("Papua", "Maluku Utara", "Maluku")) && ppv$prov_name[4] == "Jawa Timur", "the four provinces with the highest claim-level ratio")
for (i in 1:3) { num(paste0("pp", i, "_name"), ppv$prov_name[i], ppv$prov_name[i]); num(paste0("pp", i), ppv$perf_pct[i], pct(ppv$perf_pct[i])); num(paste0("pp", i, "_n"), ppv$perf[i], f(ppv$perf[i], 0)) }
num("pp_jatim", ppv$perf_pct[4], pct(ppv$perf_pct[4])); num("pp_jatim_n", ppv$tot[4], f(ppv$tot[4], 0))
hc <- A$perf_hclass; hcm <- hc[grepl("Class [A-D]$", hc$kelas_rs), ]
need(hcm$kelas_rs[which.max(hcm$perf_pct)] == "Hospital Class B" && hcm$kelas_rs[which.min(hcm$perf_pct)] == "Hospital Class A", "class B highest and class A lowest among classes A to D")
num("hc_lo", min(hcm$perf_pct), pct(min(hcm$perf_pct))); num("hc_hi", max(hcm$perf_pct), pct(max(hcm$perf_pct)))
num("hc_spec", hc$perf_pct[hc$kelas_rs == "Specialty hospital"], pct(hc$perf_pct[hc$kelas_rs == "Specialty hospital"]))
num("hc_b", hc$perf_pct[hc$kelas_rs == "Hospital Class B"], pct(hc$perf_pct[hc$kelas_rs == "Hospital Class B"])); num("hc_b_n", hc$tot[hc$kelas_rs == "Hospital Class B"], f(hc$tot[hc$kelas_rs == "Hospital Class B"], 0))
num("hc_a", hc$perf_pct[hc$kelas_rs == "Hospital Class A"], pct(hc$perf_pct[hc$kelas_rs == "Hospital Class A"])); num("hc_a_n", hc$tot[hc$kelas_rs == "Hospital Class A"], f(hc$tot[hc$kelas_rs == "Hospital Class A"], 0))

# ---- results: hospital care ------------------------------------------------------------------------------------------------------------------------
cs <- A$cbg_sev; csr <- function(k) cs$raw[cs$sev == k]
num("sev_mild", 100 * csr("Mild") / sum(cs$raw), pct(100 * csr("Mild") / sum(cs$raw)))
num("sev_none", 100 * csr("Ungrouped / non-surgical") / sum(cs$raw), pct(100 * csr("Ungrouped / non-surgical") / sum(cs$raw)))
num("sev_mod", 100 * csr("Moderate") / sum(cs$raw), pct(100 * csr("Moderate") / sum(cs$raw)))
num("sev_sev", 100 * csr("Severe / Complex") / sum(cs$raw), pct(100 * csr("Severe / Complex") / sum(cs$raw)))
num("sev_ms", 100 * (csr("Moderate") + csr("Severe / Complex")) / sum(cs$raw), pct(100 * (csr("Moderate") + csr("Severe / Complex")) / sum(cs$raw)))
need(sum(cs$raw) == N$inp_n$value, "the severity groups add up to the inpatient claims")
scm <- function(k) cs$mean_cost[cs$sev == k] / M
num("sevc_mild", scm("Mild"), f(scm("Mild"), 2)); num("sevc_mod", scm("Moderate"), f(scm("Moderate"), 2)); num("sevc_sev", scm("Severe / Complex"), f(scm("Severe / Complex"), 2))
need(scm("Mild") < scm("Moderate") && scm("Moderate") < scm("Severe / Complex"), "the mean amount rises with the tier")
lpf <- function(col, flag) sp[[col]][spf == flag]
num("los_perf", lpf("mean_los", TRUE), f(lpf("mean_los", TRUE), 1)); num("los_noperf", lpf("mean_los", FALSE), f(lpf("mean_los", FALSE), 1))
num("los_perf_med", lpf("median_los", TRUE), f(lpf("median_los", TRUE), 0)); num("los_noperf_med", lpf("median_los", FALSE), f(lpf("median_los", FALSE), 0))
num("los_perf_n", lpf("n_inp", TRUE), f(lpf("n_inp", TRUE), 0)); num("los_noperf_n", lpf("n_inp", FALSE), f(lpf("n_inp", FALSE), 0))
need(N$los_perf$value > N$los_noperf$value, "perforated admissions stay longer")
lc <- A$los_class
for (k in c("A", "B", "C", "D")) num(paste0("los_", tolower(k)), lc$mean_los[lc$kelas_rs == paste("Hospital Class", k)], f(lc$mean_los[lc$kelas_rs == paste("Hospital Class", k)], 1))
need(N$los_a$value > N$los_b$value && N$los_b$value > N$los_c$value && N$los_c$value > N$los_d$value, "the stay lengthens from class D to class A")
num("pct_inp", 100 * mean(pt$any_inp), pct(100 * mean(pt$any_inp)))
sa <- A$surg_access_year
num("acc_lo", min(sa$pct_inp), pct(min(sa$pct_inp))); num("acc_lo_yr", sa$yr[which.min(sa$pct_inp)], as.character(sa$yr[which.min(sa$pct_inp)]))
num("acc_hi", max(sa$pct_inp), pct(max(sa$pct_inp))); num("acc_hi_yr", sa$yr[which.max(sa$pct_inp)], as.character(sa$yr[which.max(sa$pct_inp)]))
ca <- A$cfr_perf
num("cfr_deaths", sum(ca$deaths), f(sum(ca$deaths), 0)); num("cfr_n", sum(ca$n_adm), f(sum(ca$n_adm), 0))
num("cfr_all", 100 * sum(ca$deaths) / sum(ca$n_adm), pct(100 * sum(ca$deaths) / sum(ca$n_adm), 1))
num("cfr_perf_n", ca$n_adm[as.character(ca$perf) == "TRUE"], f(ca$n_adm[as.character(ca$perf) == "TRUE"], 0))
need(ca$deaths[as.character(ca$perf) == "TRUE"] == 0, "no death among perforated episodes")
cfy <- A$cfr_year
num("cfr_yr_lo", min(cfy$cfr), pct(min(cfy$cfr), 2)); num("cfr_yr_hi", max(cfy$cfr), pct(max(cfy$cfr), 2))
num("died_pts", sum(pt$died_inhosp), f(sum(pt$died_inhosp), 0))
cc <- A$comorbid_count
for (k in c("0", "1", "2")) num(paste0("cc", k), cc$pct[cc$n_komorbid == k], pct(cc$pct[cc$n_komorbid == k]))
cmv <- function(rx) A$comorbid$pct[grepl(rx, A$comorbid$komorbid)]
num("cm_ht", cmv("^Hypertension"), pct(cmv("^Hypertension"))); num("cm_uti", cmv("^Urinary"), pct(cmv("^Urinary"))); num("cm_gast", cmv("^Gastric"), pct(cmv("^Gastric")))
num("cm_dm", cmv("^Diabetes"), pct(cmv("^Diabetes"))); num("cm_anem", cmv("^Anaemia"), pct(cmv("^Anaemia"))); num("cm_perit", cmv("^Peritonitis"), pct(cmv("^Peritonitis")))
num("cm_ileus", cmv("^Paralytic"), pct(cmv("^Paralytic"))); num("cm_sepsis", cmv("^Sepsis"), pct(cmv("^Sepsis")))
need(identical(head(A$comorbid$komorbid, 3), c("Hypertension (I10-15)", "Urinary tract infection (N39)", "Gastric/duodenal disorder (K25-29)")), "the three conditions recorded most often")

# ---- results: spending ---------------------------------------------------------------------------------------------------------------------------
num("cost15", yv(cy, 2015, "total_bil_idr"), f(yv(cy, 2015, "total_bil_idr"), 1))
num("cost24", yv(cy, 2024, "total_bil_idr"), f(yv(cy, 2024, "total_bil_idr"), 1))
num("cost_all", sum(cy$total_bil_idr), f(sum(cy$total_bil_idr), 1))
num("cost_fold", yv(cy, 2024, "total_bil_idr") / yv(cy, 2017, "total_bil_idr"), f(yv(cy, 2024, "total_bil_idr") / yv(cy, 2017, "total_bil_idr"), 1))
num("costmean24", yv(cy, 2024, "mean_cost") / M, f(yv(cy, 2024, "mean_cost") / M, 2))
num("costmed24", yv(cy, 2024, "median_cost") / M, f(yv(cy, 2024, "median_cost") / M, 2))
cg <- A$cost_group
num("adm_share", 100 * sum(cg$total_bil_idr[cg$setting == "Inpatient"]) / sum(cg$total_bil_idr), pct(100 * sum(cg$total_bil_idr[cg$setting == "Inpatient"]) / sum(cg$total_bil_idr)))
num("k35_cost_share", 100 * sum(cg$total_bil_idr[grepl("K35", cg$grp)]) / sum(cg$total_bil_idr), pct(100 * sum(cg$total_bil_idr[grepl("K35", cg$grp)]) / sum(cg$total_bil_idr)))
cgm <- function(k, s) cg$mean_cost[grepl(k, cg$grp) & cg$setting == s] / M
num("cx_k35", cgm("K35", "Inpatient"), f(cgm("K35", "Inpatient"), 2)); num("cx_k36", cgm("K36", "Inpatient"), f(cgm("K36", "Inpatient"), 2)); num("cx_k37", cgm("K37", "Inpatient"), f(cgm("K37", "Inpatient"), 2))
cp <- A$cost_perf
wmean <- function(s) sum(cp$n_claims[cp$setting == s] * cp$mean_cost[cp$setting == s]) / sum(cp$n_claims[cp$setting == s])
num("cx_out", wmean("Outpatient") / M, f(wmean("Outpatient") / M, 2))
num("x_inp_out", wmean("Inpatient") / wmean("Outpatient"), f(wmean("Inpatient") / wmean("Outpatient"), 0))
pa <- A$pareto
for (k in c(1, 5, 10, 20)) num(paste0("par", k), pa$spend_share[pa$top_pct == k], pct(pa$spend_share[pa$top_pct == k]))
cbt <- A$cbg_top
cb <- function(nm, col) one(cbt[[col]][cbt$cbg == nm], paste(nm, col))
num("cbg1_bil", cb("MILD APPENDIX PROCEDURE", "total_bil_idr"), f(cb("MILD APPENDIX PROCEDURE", "total_bil_idr"), 1)); num("cbg1_n", cb("MILD APPENDIX PROCEDURE", "n_claims"), f(cb("MILD APPENDIX PROCEDURE", "n_claims"), 0))
num("cbg2_bil", cb("OTHER DIGESTIVE-SYSTEM PROCEDURE (MILD)", "total_bil_idr"), f(cb("OTHER DIGESTIVE-SYSTEM PROCEDURE (MILD)", "total_bil_idr"), 1)); num("cbg2_n", cb("OTHER DIGESTIVE-SYSTEM PROCEDURE (MILD)", "n_claims"), f(cb("OTHER DIGESTIVE-SYSTEM PROCEDURE (MILD)", "n_claims"), 0))
num("cbg_w_bil", cb("WOUND CARE", "total_bil_idr"), f(cb("WOUND CARE", "total_bil_idr"), 1)); num("cbg_w_n", cb("WOUND CARE", "n_claims"), f(cb("WOUND CARE", "n_claims"), 0))
num("cbg_m_bil", cb("OTHER MINOR CHRONIC ILLNESS", "total_bil_idr"), f(cb("OTHER MINOR CHRONIC ILLNESS", "total_bil_idr"), 1)); num("cbg_m_n", cb("OTHER MINOR CHRONIC ILLNESS", "n_claims"), f(cb("OTHER MINOR CHRONIC ILLNESS", "n_claims"), 0))
num("cbg_w_mean", cb("WOUND CARE", "mean_cost") / M, f(cb("WOUND CARE", "mean_cost") / M, 2)); num("cbg_m_mean", cb("OTHER MINOR CHRONIC ILLNESS", "mean_cost") / M, f(cb("OTHER MINOR CHRONIC ILLNESS", "mean_cost") / M, 2))
need(cbt$cbg[which.max(cbt$total_bil_idr)] == "MILD APPENDIX PROCEDURE" && head(cbt$cbg, 2)[1] == "WOUND CARE", "the largest amount and the most frequent group")
ce <- A$cost_excess
cex <- function(col, nm) one(ce[[col]][ce$perf_lab == nm], paste(col, nm))
num("cx_perf", cex("mean_cost", "Perforation") / M, f(cex("mean_cost", "Perforation") / M, 2)); num("cx_noperf", cex("mean_cost", "No complication") / M, f(cex("mean_cost", "No complication") / M, 2))
num("cx_perf_med", cex("median_cost", "Perforation") / M, f(cex("median_cost", "Perforation") / M, 2)); num("cx_noperf_med", cex("median_cost", "No complication") / M, f(cex("median_cost", "No complication") / M, 2))
num("cx_ratio", cex("mean_cost", "Perforation") / cex("mean_cost", "No complication"), f(cex("mean_cost", "Perforation") / cex("mean_cost", "No complication"), 1))
num("perf_adm_share", 100 * N$perf_inp_n$value / N$inp_n$value, pct(100 * N$perf_inp_n$value / N$inp_n$value))
ip <- cp[cp$setting == "Inpatient", ]
num("perf_amt_share", 100 * ip$total_bil_idr[ip$perf] / sum(ip$total_bil_idr), pct(100 * ip$total_bil_idr[ip$perf] / sum(ip$total_bil_idr)))

# ---- results: equity -------------------------------------------------------------------------------------------------------------------------------
pbv <- A$perf_pbi
num("pbi_perf", pbv$perf_pct[grepl("PBI \\(", pbv$pbi)], pct(pbv$perf_pct[grepl("PBI \\(", pbv$pbi)]))
num("nonpbi_perf", pbv$perf_pct[pbv$pbi == "Non-PBI"], pct(pbv$perf_pct[pbv$pbi == "Non-PBI"]))
psv <- A$perf_seg
num("seg_perf_range", max(psv$perf_pct) - min(psv$perf_pct), f(max(psv$perf_pct) - min(psv$perf_pct), 1))
num("sp_apbd", psv$perf_pct[grepl("APBD", psv$seg_lab)], pct(psv$perf_pct[grepl("APBD", psv$seg_lab)]))
num("sp_pbpu", psv$perf_pct[grepl("PBPU", psv$seg_lab)], pct(psv$perf_pct[grepl("PBPU", psv$seg_lab)]))
num("sp_apbn", psv$perf_pct[grepl("APBN", psv$seg_lab)], pct(psv$perf_pct[grepl("APBN", psv$seg_lab)]))
need(psv$seg_lab[which.max(psv$perf_pct)] == "PBI APBD (regional-subsidised)" && psv$seg_lab[which.min(psv$perf_pct)] == "PBI APBN (central-subsidised)", "highest and lowest perforation share by segment")
eiv <- A$equity_island
num("ei_mp", eiv$pct_perf[eiv$island == "Maluku-Papua"], pct(eiv$pct_perf[eiv$island == "Maluku-Papua"])); num("ei_java", eiv$pct_perf[eiv$island == "Java"], pct(eiv$pct_perf[eiv$island == "Java"])); num("ei_sul", eiv$pct_perf[eiv$island == "Sulawesi"], pct(eiv$pct_perf[eiv$island == "Sulawesi"]))
sgr <- A$ses_gradient
pbi_seg <- sgr$pbi == "PBI (Subsidised)"
r_np <- sum(sgr$app_wt[!pbi_seg]) / sum(sgr$genpop_wt[!pbi_seg]) * 1e5; r_p <- sum(sgr$app_wt[pbi_seg]) / sum(sgr$genpop_wt[pbi_seg]) * 1e5
num("icl_nonpbi", r_np, f(r_np, 0)); num("icl_pbi", r_p, f(r_p, 0)); num("icl", r_np / r_p, f(r_np / r_p, 1))
num("sg_ppu", sgr$rate_per100k[grepl("^PPU", sgr$segmen)], f(sgr$rate_per100k[grepl("^PPU", sgr$segmen)], 0)); num("sg_apbn", sgr$rate_per100k[grepl("APBN", sgr$segmen)], f(sgr$rate_per100k[grepl("APBN", sgr$segmen)], 0))
need(sgr$segmen[which.max(sgr$rate_per100k)] == "PPU (formal-sector employee)" && sgr$segmen[which.min(sgr$rate_per100k)] == "PBI APBN (central-subsidised)", "highest and lowest rate by segment")
num("ci_inp", ci_inp$CI, sprintf("%.3f", ci_inp$CI)); num("ci_perf", ci_perf$CI, sprintf("%.3f", ci_perf$CI))
num("ses_lo", min(ses_inp$pct_inp), pct(min(ses_inp$pct_inp))); num("ses_hi", max(ses_inp$pct_inp), pct(max(ses_inp$pct_inp)))
num("chi_p", .ct$p.value, if (.ct$p.value < 0.001) "< 0.001" else paste0("= ", sprintf("%.3f", .ct$p.value)))
num("cramer", cramer_v, sprintf("%.3f", cramer_v))
asg <- read.csv("data/frozen/edition2/age_std_seg.csv", check.names = FALSE)
num("as_ppu", asg$age_std_ratio[grepl("^PPU", asg$segment)], sprintf("%.3f", asg$age_std_ratio[grepl("^PPU", asg$segment)]))
num("as_bp", asg$age_std_ratio[grepl("^Non-worker", asg$segment)], sprintf("%.3f", asg$age_std_ratio[grepl("^Non-worker", asg$segment)]))
mid3 <- asg$age_std_ratio[!grepl("^PPU|^Non-worker", asg$segment)]
num("as_lo3", min(mid3), sprintf("%.3f", min(mid3))); num("as_hi3", max(mid3), sprintf("%.3f", max(mid3)))

# ---- edition 3 corrections quoted in the revision history ---------------------------------------------------------------------------------------------
nm <- c("Hypertension (I10-15)" = "hypertension", "Urinary tract infection (N39)" = "urinary tract infection",
  "Gastric/duodenal disorder (K25-29)" = "gastric/duodenal disorder", "Diabetes (E10-14)" = "diabetes",
  "Anaemia (D63-64)" = "anaemia", "Peritonitis (K65)" = "peritonitis", "Paralytic ileus / obstruction (K56)" = "paralytic ileus",
  "Sepsis (A41)" = "sepsis")
g1_old <- setNames(A$ed2_comorbid$pct, A$ed2_comorbid$komorbid); g1_new <- setNames(A$comorbid$pct, A$comorbid$komorbid)
g1p <- paste(sprintf("%s %.1f%% to %.1f%%", nm[names(g1_new)], g1_old[names(g1_new)], g1_new), collapse = "; ")
num("g1_phrase", g1p, g1p)
g2o <- A$ed2_comorbid_count; g2n <- A$comorbid_count
g2p <- paste0("0 conditions ", sprintf("%.1f%% to %.1f%%, 1 %.1f%% to %.1f%%, 2 %.1f%% to %.1f%%, 3 or more %.1f%% to %.1f%%", g2o$pct[1], g2n$pct[1], g2o$pct[2], g2n$pct[2], g2o$pct[3], g2n$pct[3], g2o$pct[4], g2n$pct[4]))
num("g2_phrase", g2p, g2p)
mvo <- A$ed2_equity_segment; mvn <- A$equity_segment
vp <- paste(sprintf("%s %s to %.1f", c("non-PBI", "PBI"), c(mvo$mean_visits[mvo$pbi == "Non-PBI"], mvo$mean_visits[mvo$pbi == "PBI (Subsidised)"]), c(mvn$mean_visits[mvn$pbi == "Non-PBI"], mvn$mean_visits[mvn$pbi == "PBI (Subsidised)"])), collapse = ", ")
num("vis_phrase", vp, vp)
