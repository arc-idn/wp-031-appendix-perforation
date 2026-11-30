## ==========================================================================
## NCD-T-03: APENDISITIS & PERFORASI APENDIKS in Indonesia's JKN
## (BPJS Sample Data 2015-2024) - ENGINE, DEMAND side.
## Built on schema `reguler` (true 1% HOUSEHOLD sample) so trends / population
## rates / equity are unbiased (codebook sampling rule).
##
## CASE DEF (appendicitis universe): primary dx FKL15A 3-char in (K35,K36,K37)
##   OR carried in FKL16/FKL17A/FKL18 OR SDX prefix. FKTP: FKP14A/FKP15.
## CENTRAL KPI - PERFORATION: an appendicitis claim is "perforated/complicated"
##   when the SECONDARY dx (SDX) carries K35.2 (generalized peritonitis),
##   K35.3 (localized peritonitis / abscess) or K65 (peritonitis).
##   The 3-char primary FKL15A has NO decimal in this sample, so perforation is
##   read from SDX (4-char) - verified: SDX K352/K353/K65 present. A SECOND,
##   independent severity axis = INA-CBG tier (PROSEDUR APPENDIK RINGAN/SEDANG/
##   BERAT) from FKL19A. Perforation ratio = perforated / all appendicitis = a
##   SURGICAL-ACCESS / referral-timing KPI (late arrival -> rupture).
## COST = FKL48 (biaya verifikasi / verified-paid), sum(FKL48*PSTV15)/1e9=MILIAR.
## Demographics via MEMBER-join (DISTINCT ON pid latest member_year);
## death=max(PSTV18). Weighted PSTV15. count(*) -> bit64 numeric. Geo NA sanitized.
## ==========================================================================
## NOTE (edition 3, 8 Nov 2026): Pillar G (A$comorbid, A$comorbid_count) and the mean-visit columns (A$visit_rate,
## A$equity_segment$mean_visits, A$equity_island$mean_visits) written below are superseded in the report by
## R/02_corrections.R: the SQL of Pillar G sends a patient with a missing diagnosis field to "3+" (NULL sum) and the shares
## are divided by the whole cohort, and round(mean(integer64)) truncates the visit means. The engine is kept as it ran
## for the frozen bundle; the report recomputes those tables from raw hospital rows (R/00_extract_comorbid.R).
suppressPackageStartupMessages({
  library(DBI); library(RPostgres); library(bit64); library(dplyr); library(tidyr); library(lubridate)
})
## Run from the project folder (open NCD-T-03.Rproj): the bundle is written to analysis/, the log to analysis/data/.
OUT <- if (dir.exists("analysis")) "analysis" else "."
LOG <- file.path(OUT,"data","engine.log"); cat("", file=LOG)
lg <- function(...) cat(sprintf("[%s] ",format(Sys.time(),"%H:%M:%S")), ..., "\n", file=LOG, append=TRUE)
con <- dbConnect(RPostgres::Postgres(), dbname = Sys.getenv("BPJS_DB_NAME"), host = Sys.getenv("BPJS_DB_HOST"), port = as.integer(Sys.getenv("BPJS_DB_PORT")),
                 user = Sys.getenv("BPJS_DB_USER"), password=Sys.getenv("BPJS_DB_PASSWORD"))
q <- function(s) dbGetQuery(con,s); ex <- function(s) dbExecute(con,s)
lg("connected (reguler schema)")

## ---- appendicitis code fragments (3-char primary; 4-char SDX prefix) --------
APP3 <- "^K3[5-7]"                       # K35 acute, K36 other, K37 unspecified
## perforation / complication regex on SDX: K35.2 (K352), K35.3 (K353), K65 peritonitis
PERF_RX <- "(^|[^A-Z])(K352|K353|K65)"
fc <- function(col) sprintf("CASE WHEN upper(left(trim(%1$s),3)) ~ '%2$s' THEN upper(left(trim(%1$s),3)) END", col, APP3)
APP_FKRTL <- sprintf(
 "(upper(left(trim(\"FKL15A\"),3)) ~ '%1$s' OR upper(left(trim(\"FKL16\"),3)) ~ '%1$s'
   OR upper(left(trim(\"FKL17A\"),3)) ~ '%1$s' OR upper(left(trim(\"FKL18\"),3)) ~ '%1$s'
   OR upper(\"SDX\") ~ '(^|[^A-Z])K3[5-7]')", APP3)
FCODE_BROAD <- sprintf("COALESCE(%s,%s,%s,%s, 'K3'||substring(upper(\"SDX\") from 'K3([5-7])'))",
  fc('"FKL15A"'), fc('"FKL17A"'), fc('"FKL16"'), fc('"FKL18"'))
## clinical type rank: 1 acute K35, 2 other K36, 3 unspecified K37
grank <- function(code) sprintf("CASE WHEN %1$s='K35' THEN 1 WHEN %1$s='K36' THEN 2 WHEN %1$s='K37' THEN 3 ELSE 9 END", code)
RANK_LAB <- c("Apendisitis akut (K35)","Apendisitis lain (K36)","Apendisitis tak-spesifik (K37)","Lainnya")
glab <- function(r) ifelse(!is.na(r)&r>=1&r<=3, RANK_LAB[r], "Lainnya")
## INA-CBG appendectomy severity from FKL19A text
CBG_SEV <- "CASE
  WHEN upper(cbg) ~ 'APPENDIK BERAT|INTESTINAL KOMPLEKS|PROSEDUR.*BERAT' THEN 'Berat / Kompleks'
  WHEN upper(cbg) ~ 'APPENDIK SEDANG|PROSEDUR.*SEDANG' THEN 'Sedang'
  WHEN upper(cbg) ~ 'APPENDIK RINGAN|PROSEDUR.*RINGAN' THEN 'Ringan'
  ELSE 'Tidak tergrup / non-bedah' END"

## ---- discover reguler.fktp partitions (7) ----------------------------------
fktp_tabs <- q("SELECT table_name FROM information_schema.tables WHERE table_schema='reguler' AND table_name ~ '^fktp_' ORDER BY table_name")$table_name
lg("fktp partitions:", paste(fktp_tabs, collapse=","))
fktp_select <- function(tab){
  has14a <- q(sprintf("SELECT count(*) n FROM information_schema.columns WHERE table_schema='reguler' AND table_name='%s' AND column_name='FKP14A'", tab))$n>0
  dxcol <- if(has14a) "upper(left(trim(\"FKP14A\"),3))" else "upper(left(trim(\"FKP15\"),3))"
  sprintf("SELECT (\"PSTV01\"::bigint)::text pid, \"PSTV15\"::numeric w, \"PSTV05\"::int sex,
     \"PSTV03\"::date birth, \"PSTV08\"::int seg, \"PSTV07\"::int kelas, \"PSTV09\"::int prov, \"PSTV10\"::int kab,
     NULL::int dyear, EXTRACT(YEAR FROM date_kap)::int yr, 'FKTP' src, 'fktp' lvl, date_kap::date d, date_kap::date dis,
     NULL::numeric cost, NULL::int fkl14, NULL::int own, NULL::int htype, NULL::int poli, NULL::text cbg,
     CASE WHEN %1$s ~ '%2$s' THEN %1$s END code, false perf, true app_strict
   FROM reguler.%3$s WHERE EXTRACT(YEAR FROM date_kap) BETWEEN 2015 AND 2024 AND %1$s ~ '%2$s'",
   dxcol, APP3, tab)
}
fktp_union <- paste(sapply(fktp_tabs, fktp_select), collapse="\n  UNION ALL\n  ")

## ===========================================================================
## BUILD temp table of appendicitis visit universe (FKRTL + FKTP) ============
## ===========================================================================
lg("building temp table mh (appendicitis)")
ex("DROP TABLE IF EXISTS mh")
ex(sprintf("
CREATE TEMP TABLE mh AS
WITH u AS (
  SELECT (\"PSTV01\"::bigint)::text pid, \"PSTV15\"::numeric w, \"PSTV05\"::int sex, \"PSTV03\"::date birth,
         \"PSTV08\"::int seg, \"PSTV07\"::int kelas, \"PSTV09\"::int prov, \"PSTV10\"::int kab,
         \"PSTV18\"::int dyear, year::int yr, 'FKRTL' src,
         CASE WHEN \"FKL10\"=2 THEN 'fkrtl_inp' ELSE 'fkrtl_out' END lvl,
         \"FKL03\"::date d, \"FKL04\"::date dis,
         CASE WHEN \"FKL48\">0 THEN \"FKL48\"::numeric END cost, \"FKL14\"::int fkl14,
         \"FKL07\"::int own, \"FKL09\"::int htype, \"FKL11\"::int poli, upper(trim(\"FKL19A\")) cbg,
         %s code,
         (upper(\"SDX\") ~ '%s') perf,
         (upper(left(trim(\"FKL15A\"),3)) ~ '%s' OR upper(left(trim(\"FKL17A\"),3)) ~ '%s') app_strict
  FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %s
  UNION ALL
  %s
)
SELECT u.*, %s grank FROM u",
  FCODE_BROAD, PERF_RX, APP3, APP3, APP_FKRTL, fktp_union, grank("code")))
ex("CREATE INDEX ON mh(pid)"); ex("CREATE INDEX ON mh(pid,d)"); ex("ANALYZE mh")
nmh <- q("SELECT count(*) n, count(DISTINCT pid) p FROM mh")
lg("mh rows:", as.numeric(nmh$n), " pids:", as.numeric(nmh$p))
ex("DROP TABLE IF EXISTS mhpid"); ex("CREATE TEMP TABLE mhpid AS SELECT DISTINCT pid FROM mh")
ex("CREATE INDEX ON mhpid(pid)"); ex("ANALYZE mhpid")

## all FKRTL claims (any dx) of appendicitis patients for comorbidity/cost-split
lg("materialize spf (all claims of appendicitis pts)")
ex("DROP TABLE IF EXISTS spf")
ex("CREATE TEMP TABLE spf AS SELECT (f.\"PSTV01\"::bigint)::text pid, f.year::int yr, f.\"PSTV15\"::numeric w,
   upper(f.\"FKL15A\") dx, upper(f.\"SDX\") sdx, f.\"FKL48\"::numeric cost, f.\"FKL10\"::int fkl10
   FROM reguler.fkrtl f JOIN mhpid p ON (f.\"PSTV01\"::bigint)::text=p.pid WHERE f.year BETWEEN 2015 AND 2024")
ex("CREATE INDEX ON spf(pid)"); ex("ANALYZE spf")

A <- list()
A$meta <- list(built=as.character(Sys.time()), source="the BPJS Kesehatan sample database (BPJS_DB_NAME) schema reguler (sampel rumah tangga 1%)",
  case_def="Apendisitis = ICD K35 (akut), K36 (lain), K37 (tak-spesifik) di diagnosis masuk/primer/sekunder (FKL15A/17A/16/18/SDX); FKTP: FKP14A/FKP15. PERFORASI/komplikasi = SDX membawa K35.2 (peritonitis generalisata), K35.3 (peritonitis/abses lokal) atau K65 (peritonitis). Lapis severitas kedua = tier INA-CBG (PROSEDUR APPENDIK RINGAN/SEDANG/BERAT). Rasio perforasi = perforasi / seluruh apendisitis = KPI akses bedah & ketepatan rujukan.",
  cost_field="FKL48 (biaya verifikasi / verified-paid)",
  years="2015-2024", weight="PSTV15 (proyeksi nasional)", rank_lab=RANK_LAB,
  perf_rx="SDX ~ K352|K353|K65",
  mh_rows=as.numeric(nmh$n), mh_pids=as.numeric(nmh$p),
  note="Dibangun pada reguler (sampel rumah tangga) -> tren & rate populasi tak-bias (aturan desain sampel codebook). Cakupan FKRTL bermula efektif 2017.")

## ---- province lookup --------------------------------------------------------
prov_lu <- tibble::tribble(~prov,~prov_name,~island,
 11,"Aceh","Sumatera",12,"Sumatera Utara","Sumatera",13,"Sumatera Barat","Sumatera",14,"Riau","Sumatera",
 15,"Jambi","Sumatera",16,"Sumatera Selatan","Sumatera",17,"Bengkulu","Sumatera",18,"Lampung","Sumatera",
 19,"Kep. Bangka Belitung","Sumatera",21,"Kepulauan Riau","Sumatera",31,"DKI Jakarta","Jawa",
 32,"Jawa Barat","Jawa",33,"Jawa Tengah","Jawa",34,"DI Yogyakarta","Jawa",35,"Jawa Timur","Jawa",36,"Banten","Jawa",
 51,"Bali","Bali-Nusra",52,"Nusa Tenggara Barat","Bali-Nusra",53,"Nusa Tenggara Timur","Bali-Nusra",
 61,"Kalimantan Barat","Kalimantan",62,"Kalimantan Tengah","Kalimantan",63,"Kalimantan Selatan","Kalimantan",
 64,"Kalimantan Timur","Kalimantan",65,"Kalimantan Utara","Kalimantan",71,"Sulawesi Utara","Sulawesi",
 72,"Sulawesi Tengah","Sulawesi",73,"Sulawesi Selatan","Sulawesi",74,"Sulawesi Tenggara","Sulawesi",
 75,"Gorontalo","Sulawesi",76,"Sulawesi Barat","Sulawesi",81,"Maluku","Maluku-Papua",82,"Maluku Utara","Maluku-Papua",
 91,"Papua Barat","Maluku-Papua",94,"Papua","Maluku-Papua",95,"Papua Barat","Maluku-Papua",
 96,"Papua Selatan","Maluku-Papua",97,"Papua Tengah","Maluku-Papua")

## ---- LAYER 0 cohort flow ----------------------------------------------------
lg("L0 cohort flow")
A$cohort_flow <- q(sprintf("SELECT
  (SELECT count(DISTINCT (\"PSTV01\"::bigint)::text) FROM reguler.member) member_cohort,
  (SELECT count(DISTINCT (\"PSTV01\"::bigint)::text) FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024) any_fkrtl_claim,
  (SELECT count(DISTINCT pid) FROM mh WHERE src='FKRTL') fkrtl_fcode_pts,
  (SELECT count(DISTINCT pid) FROM mh WHERE src='FKTP')  fktp_fcode_pts,
  (SELECT count(*) FROM mhpid) analytic_cohort")) |> mutate(across(everything(), as.numeric))

## ---- PATIENT backbone (demographics via MEMBER-join) ------------------------
lg("member-join demographics")
ex("DROP TABLE IF EXISTS regmemb")
ex("CREATE TEMP TABLE regmemb AS SELECT DISTINCT ON ((\"PSTV01\"::bigint)::text) (\"PSTV01\"::bigint)::text pid,
   \"PSTV15\"::numeric w, \"PSTV05\"::int sex, \"PSTV03\"::date birth, \"PSTV08\"::int seg, \"PSTV07\"::int kelas,
   \"PSTV09\"::int prov, \"PSTV10\"::int kab, \"PSTV13\"::int fprov, \"PSTV14\"::int fkab
   FROM reguler.member ORDER BY (\"PSTV01\"::bigint)::text, member_year DESC NULLS LAST")
ex("CREATE INDEX ON regmemb(pid)"); ex("ANALYZE regmemb")
ex("DROP TABLE IF EXISTS regdeath")
ex("CREATE TEMP TABLE regdeath AS SELECT (\"PSTV01\"::bigint)::text pid, max(\"PSTV18\"::int) dyear
   FROM reguler.member WHERE \"PSTV18\" IS NOT NULL GROUP BY 1")
ex("CREATE INDEX ON regdeath(pid)")

vis <- q("SELECT pid, min(yr) first_yr, max(yr) last_yr,
  count(*) FILTER (WHERE lvl='fktp') n_fktp, count(*) FILTER (WHERE lvl='fkrtl_out') n_rjtl,
  count(*) FILTER (WHERE lvl='fkrtl_inp') n_ritl, sum(cost) total_cost, min(grank) primary_rank,
  max(perf::int) ever_perf, max((fkl14=3)::int) ever_died_inhosp FROM mh GROUP BY pid")
mem <- q("SELECT m.pid, m.w, m.sex, m.birth, m.seg, m.kelas, m.prov, m.kab, d.dyear
   FROM regmemb m JOIN mhpid p USING(pid) LEFT JOIN regdeath d USING(pid)")
pt <- mem |> left_join(vis, by="pid")
vmem <- q("SELECT pid, max(sex) v_sex, min(birth) v_birth, max(seg) v_seg, max(kelas) v_kelas,
   max(prov) v_prov, max(kab) v_kab, max(w) v_w FROM mh GROUP BY pid")
pt <- pt |> left_join(vmem, by="pid") |>
  mutate(w=coalesce(w,v_w), sex=coalesce(sex,v_sex), birth=coalesce(birth,v_birth),
         seg=coalesce(seg,v_seg), kelas=coalesce(kelas,v_kelas), prov=coalesce(prov,v_prov), kab=coalesce(kab,v_kab)) |>
  select(-starts_with("v_"))
lg("patients:", nrow(pt))
pt <- pt |> mutate(grp=factor(glab(primary_rank), levels=RANK_LAB),
  perforated=coalesce(ever_perf,0L)>0,
  age=first_yr-year(birth), age=ifelse(age<0|age>110,NA,age),
  age_kat=cut(age,c(-Inf,14,24,44,59,Inf),labels=c("<15","15–24","25–44","45–59","≥60")),
  sex_lab=recode(sex,`1`="Laki-laki",`2`="Perempuan",.default="Tidak diketahui"),
  seg_lab=recode(seg,`1`="Bukan Pekerja",`2`="PBI APBN",`3`="PBI APBD",`4`="PBPU (Mandiri)",`5`="PPU",.default="Missing"),
  pbi=case_when(seg %in% c(2,3)~"PBI (Disubsidi)", seg %in% c(1,4,5)~"Non-PBI", TRUE~"Missing"),
  kelas_lab=recode(kelas,`1`="Kelas I",`2`="Kelas II",`3`="Kelas III",.default="Missing"),
  visits_total=coalesce(n_fktp,0L)+coalesce(n_rjtl,0L)+coalesce(n_ritl,0L),
  any_inp=coalesce(n_ritl,0L)>0, any_fktp=coalesce(n_fktp,0L)>0, any_fkrtl=(coalesce(n_rjtl,0L)+coalesce(n_ritl,0L))>0,
  died_inhosp=coalesce(ever_died_inhosp,0L)>0,
  perf_lab=ifelse(perforated,"Perforasi / komplikasi","Tanpa komplikasi"),
  island=coalesce(prov_lu$island[match(prov,prov_lu$prov)],"Tidak diketahui"))

A$strata_patient <- pt |> count(grp,wt=w,name="weighted") |>
  left_join(count(pt,grp,name="raw"),by="grp") |>
  mutate(pct_w=round(100*weighted/sum(weighted),1)) |> arrange(desc(weighted))
A$perf_dist <- pt |> count(perf_lab,wt=w,name="weighted") |>
  left_join(count(pt,perf_lab,name="raw"),by="perf_lab") |>
  mutate(pct_w=round(100*weighted/sum(weighted),1)) |> arrange(desc(weighted))

## ---- PILLAR A burden / prevalence / incidence / geography -------------------
lg("Pilar A")
A$prev_year <- q("WITH vr AS (SELECT pid, max(w) w, yr, min(grank) grank FROM mh GROUP BY pid, yr)
  SELECT yr, grank, count(*) raw_pts, round(sum(w)) wt_pts FROM vr GROUP BY yr,grank ORDER BY yr,grank") |>
  mutate(across(c(raw_pts,wt_pts),as.numeric), grp=factor(glab(grank),levels=RANK_LAB))
A$prev_year_total <- A$prev_year |> group_by(yr) |> summarise(raw_pts=sum(raw_pts), wt_pts=sum(wt_pts), .groups="drop")
A$incidence <- pt |> filter(first_yr>=2018) |> count(first_yr,wt=w,name="wt_new") |>
  left_join(count(filter(pt,first_yr>=2018),first_yr,name="raw_new"),by="first_yr") |> rename(yr=first_yr)
A$geo_prov <- pt |> count(prov,wt=w,name="wt_pts") |> left_join(count(pt,prov,name="raw_pts"),by="prov") |>
  left_join(prov_lu,by="prov") |> mutate(prov_name=coalesce(prov_name,"Tidak diketahui"),
   island=coalesce(island,"Tidak diketahui"), pct=round(100*wt_pts/sum(wt_pts),1)) |> arrange(desc(wt_pts))
A$geo_island <- A$geo_prov |> group_by(island) |> summarise(wt_pts=sum(wt_pts),raw_pts=sum(raw_pts),.groups="drop") |>
  mutate(pct=round(100*wt_pts/sum(wt_pts),1)) |> arrange(desc(wt_pts))
A$district_prev <- pt |> filter(!is.na(kab)) |> count(kab,wt=w,name="wt_pts") |>
  left_join(count(filter(pt,!is.na(kab)),kab,name="raw_pts"),by="kab") |> arrange(desc(wt_pts))

## =========================================================================
## CENTRAL KPI: PERFORATION RATIO ==========================================
## =========================================================================
lg("perforation KPI")
## claim-level perforation ratio by year (the headline access KPI)
A$perf_year <- q(sprintf("SELECT year::int yr,
   count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s') perf, count(*) tot,
   round((100.0*count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s')/count(*))::numeric,1) perf_pct
   FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %2$s GROUP BY yr ORDER BY yr", PERF_RX, APP_FKRTL)) |>
   mutate(across(everything(),as.numeric))
## perforation ratio by province (the geographic access KPI)
A$perf_prov <- q(sprintf("SELECT \"PSTV09\"::int prov,
   count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s') perf, count(*) tot,
   round((100.0*count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s')/count(*))::numeric,1) perf_pct
   FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %2$s AND \"PSTV09\" IS NOT NULL
   GROUP BY 1 HAVING count(*)>=30 ORDER BY perf_pct DESC", PERF_RX, APP_FKRTL)) |>
   mutate(across(c(prov,perf,tot,perf_pct),as.numeric)) |>
   left_join(prov_lu,by="prov") |> mutate(prov_name=coalesce(prov_name,"Tidak diketahui"), island=coalesce(island,"Tidak diketahui"))
## perforation ratio by island
A$perf_island <- q(sprintf("SELECT CASE WHEN \"PSTV09\" BETWEEN 11 AND 21 THEN 'Sumatera' WHEN \"PSTV09\" BETWEEN 31 AND 36 THEN 'Jawa'
     WHEN \"PSTV09\" BETWEEN 51 AND 53 THEN 'Bali-Nusra' WHEN \"PSTV09\" BETWEEN 61 AND 65 THEN 'Kalimantan'
     WHEN \"PSTV09\" BETWEEN 71 AND 76 THEN 'Sulawesi' WHEN \"PSTV09\">=81 THEN 'Maluku-Papua' END island,
   count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s') perf, count(*) tot,
   round((100.0*count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s')/count(*))::numeric,1) perf_pct
   FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %2$s AND \"PSTV09\" IS NOT NULL
   GROUP BY 1 ORDER BY perf_pct DESC", PERF_RX, APP_FKRTL)) |>
   mutate(across(c(perf,tot,perf_pct),as.numeric)) |> filter(!is.na(island))
## perforation ratio by hospital class (referral / facility-level access)
hclass_sql <- "CASE WHEN htype IN (1,5,9) THEN 'RS Kelas A' WHEN htype IN (2,6,10) THEN 'RS Kelas B'
  WHEN htype IN (3,7,11) THEN 'RS Kelas C' WHEN htype IN (4,8,12) THEN 'RS Kelas D'
  WHEN htype=25 THEN 'Klinik' WHEN htype IN (13,14,15,16,17,19,20,21,22,23,24,26) THEN 'RS Khusus' ELSE 'Lainnya/Missing' END"
A$perf_hclass <- q(sprintf("SELECT %s kelas_rs, count(*) FILTER(WHERE perf) perf, count(*) tot,
   round((100.0*count(*) FILTER(WHERE perf)/count(*))::numeric,1) perf_pct
   FROM mh WHERE src='FKRTL' GROUP BY 1 HAVING count(*)>=30 ORDER BY perf_pct DESC", hclass_sql)) |> mutate(across(c(perf,tot,perf_pct),as.numeric))
## perforation ratio by membership segment (equity)
A$perf_seg <- pt |> filter(seg %in% 1:5) |> group_by(seg_lab) |>
  summarise(perf=sum(perforated), tot=n(), perf_pct=round(100*mean(perforated),1), .groups="drop") |> arrange(desc(perf_pct))
A$perf_pbi <- pt |> filter(pbi!="Missing") |> group_by(pbi) |>
  summarise(perf=sum(perforated), tot=n(), perf_pct=round(100*mean(perforated),1), .groups="drop")

## ---- PILLAR B FKTP / coverage ----------------------------------------------
lg("Pilar B")
A$fktp_dx <- q("SELECT grank, count(*) raw, round(sum(w)) wt FROM mh WHERE src='FKTP' GROUP BY grank ORDER BY wt DESC") |>
  mutate(across(c(raw,wt),as.numeric), grp=factor(glab(grank),levels=RANK_LAB))
A$fktp_year <- q("SELECT yr, count(*) raw, round(sum(w)) wt FROM mh WHERE src='FKTP' GROUP BY yr ORDER BY yr") |> mutate(across(everything(),as.numeric))
ptc <- pt |> mutate(grpc=case_when(any_fktp&any_fkrtl~"FKTP + FKRTL", any_fktp&!any_fkrtl~"FKTP saja",
  !any_fktp&any_fkrtl~"FKRTL saja", TRUE~"Lainnya"))
A$coverage <- ptc |> count(grpc,wt=w,name="wt") |> left_join(count(ptc,grpc,name="raw"),by="grpc") |>
  mutate(pct=round(100*wt/sum(wt),1)) |> arrange(desc(wt))
A$util_year <- q("SELECT yr, lvl, count(*) raw_visits, round(sum(w)) wt_visits FROM mh GROUP BY yr,lvl ORDER BY yr,lvl") |>
  mutate(across(c(raw_visits,wt_visits),as.numeric),
   level=recode(lvl, fktp="FKTP (Primer)", fkrtl_out="FKRTL Rawat Jalan", fkrtl_inp="FKRTL Rawat Inap"))

## ---- PILLAR C FKRTL surgery / LOS / setting --------------------------------
lg("Pilar C")
A$visit_rate <- pt |> group_by(grp) |>
  summarise(n_pts=n(), mean_fktp=round(mean(n_fktp,na.rm=TRUE),1), mean_rjtl=round(mean(n_rjtl,na.rm=TRUE),1),
    mean_ritl=round(mean(n_ritl,na.rm=TRUE),2), mean_total=round(mean(visits_total),1),
    pct_ever_inp=round(100*mean(any_inp),1), .groups="drop") |> arrange(desc(n_pts))
## LOS by perforation status (perforated cases stay longer)
A$los_perf <- q("SELECT perf, count(*) n_inp, round(avg(los)::numeric,1) mean_los,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY los) median_los,
  percentile_cont(0.25) WITHIN GROUP (ORDER BY los) q1, percentile_cont(0.75) WITHIN GROUP (ORDER BY los) q3
  FROM (SELECT perf,(dis-d) los FROM mh WHERE lvl='fkrtl_inp' AND app_strict AND dis IS NOT NULL AND d IS NOT NULL
        AND (dis-d) BETWEEN 0 AND 365) z GROUP BY perf ORDER BY perf") |>
  mutate(across(c(n_inp,mean_los,median_los,q1,q3),as.numeric),
         perf_lab=ifelse(perf,"Perforasi / komplikasi","Tanpa komplikasi"))
A$los_class <- q(sprintf("SELECT kelas_rs, count(*) n_inp, round(avg(los)::numeric,1) mean_los,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY los) median_los,
  percentile_cont(0.25) WITHIN GROUP (ORDER BY los) q1, percentile_cont(0.75) WITHIN GROUP (ORDER BY los) q3
  FROM (SELECT %s kelas_rs, (dis-d) los FROM mh WHERE lvl='fkrtl_inp' AND app_strict AND dis IS NOT NULL AND d IS NOT NULL AND (dis-d) BETWEEN 0 AND 365) z
  GROUP BY kelas_rs ORDER BY n_inp DESC", hclass_sql)) |> mutate(across(-1,as.numeric))
A$care_setting_year <- q(sprintf("SELECT yr, %s kelas_rs, count(*) raw, round(sum(w)) wt FROM mh
  WHERE src='FKRTL' GROUP BY yr,kelas_rs", hclass_sql)) |> mutate(across(c(raw,wt),as.numeric)) |>
  group_by(yr, setting=kelas_rs) |> summarise(raw=sum(raw), wt=sum(wt), .groups="drop")
A$care_setting_total <- A$care_setting_year |> group_by(setting) |> summarise(wt=sum(wt),.groups="drop") |>
  mutate(pct=round(100*wt/sum(wt),1)) |> arrange(desc(wt))
A$ownership <- q("SELECT CASE WHEN own=9 THEN 'Swasta' WHEN own BETWEEN 1 AND 8 THEN 'Publik' ELSE 'Lainnya' END owner,
  count(*) raw, round(sum(w)) wt FROM mh WHERE src='FKRTL' GROUP BY 1 ORDER BY wt DESC") |> mutate(across(c(raw,wt),as.numeric))
A$setting_split_year <- q("SELECT yr, count(*) FILTER(WHERE lvl='fkrtl_inp') raw_inp,
  count(*) FILTER(WHERE lvl='fkrtl_out') raw_out, round(sum(w) FILTER(WHERE lvl='fkrtl_inp')) wt_inp,
  round(sum(w) FILTER(WHERE lvl='fkrtl_out')) wt_out FROM mh WHERE src='FKRTL' GROUP BY yr ORDER BY yr") |> mutate(across(everything(),as.numeric))

## ---- INA-CBG severity (appendectomy tiers) ---------------------------------
lg("INA-CBG severity tiers")
A$cbg_sev <- q(sprintf("SELECT %s sev, count(*) raw, round(sum(w)) wt, round(avg(cost)) mean_cost
  FROM mh WHERE lvl='fkrtl_inp' AND cbg IS NOT NULL GROUP BY 1 ORDER BY 2 DESC", CBG_SEV)) |>
  mutate(across(c(raw,wt,mean_cost),as.numeric))
A$cbg_sev_year <- q(sprintf("SELECT yr, %s sev, count(*) raw FROM mh WHERE lvl='fkrtl_inp' AND cbg IS NOT NULL
  GROUP BY 1,2 ORDER BY 1,2", CBG_SEV)) |> mutate(across(c(yr,raw),as.numeric))
A$cbg_top <- q("SELECT cbg, count(*) n_claims, round(sum(cost*w)/1e9,2) total_bil_idr, round(avg(cost)) mean_cost
  FROM mh WHERE src='FKRTL' AND cbg IS NOT NULL AND cbg<>'' GROUP BY cbg ORDER BY n_claims DESC LIMIT 15") |> mutate(across(c(n_claims,total_bil_idr,mean_cost),as.numeric))

## ---- PILLAR D referral & connectivity --------------------------------------
lg("Pilar D")
A$referral_rate_year <- q(sprintf("SELECT year::int yr,
   round((100.0*count(*) FILTER(WHERE \"FKP02\" IS NOT NULL AND trim(\"FKP02\")<>'')/count(*))::numeric,1) pct_via_fktp
   FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %s GROUP BY yr ORDER BY yr", APP_FKRTL)) |> mutate(across(everything(),as.numeric))
## referral pathway vs perforation: did self-referral (no FKTP referral) -> higher perforation?
A$referral_perf <- q(sprintf("SELECT CASE WHEN \"FKP02\" IS NOT NULL AND trim(\"FKP02\")<>'' THEN 'Via rujukan FKTP' ELSE 'Langsung / IGD' END pathway,
   count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s') perf, count(*) tot,
   round((100.0*count(*) FILTER(WHERE upper(\"SDX\") ~ '%1$s')/count(*))::numeric,1) perf_pct
   FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %2$s AND \"FKL10\"=2 GROUP BY 1 ORDER BY tot DESC", PERF_RX, APP_FKRTL)) |>
   mutate(across(c(perf,tot,perf_pct),as.numeric))
A$referrer_type <- q(sprintf("SELECT \"FKL28\"::int code, count(*) raw FROM reguler.fkrtl
   WHERE year BETWEEN 2015 AND 2024 AND %s AND \"FKL10\"=2 AND \"FKL28\" IS NOT NULL AND \"FKL28\"<>98 GROUP BY 1 ORDER BY raw DESC", APP_FKRTL)) |>
  mutate(raw=as.numeric(raw), perujuk=recode(code,`1`="Puskesmas",`2`="Rumah Sakit",`3`="Klinik Pratama",`4`="Dokter Umum",
    `5`="Klinik Utama",`6`="Apotik",`7`="Dokter Gigi",`8`="Laboratorium",`9`="Pemerintah",.default="Lainnya"),
    pct=round(100*raw/sum(raw),1))
A$referral_geo <- q(sprintf("SELECT count(*) FILTER(WHERE \"FKL05\"=\"FKL25\" AND \"FKL06\"=\"FKL26\") same_kab,
   count(*) FILTER(WHERE \"FKL05\"=\"FKL25\" AND \"FKL06\"<>\"FKL26\") cross_kab,
   count(*) FILTER(WHERE \"FKL05\"<>\"FKL25\") cross_prov, count(*) tot
   FROM reguler.fkrtl WHERE year BETWEEN 2015 AND 2024 AND %s AND \"FKL10\"=2 AND \"FKL25\" IS NOT NULL AND \"FKL25\"<>98", APP_FKRTL)) |> mutate(across(everything(),as.numeric))
A$flow_levels <- q("WITH p AS (SELECT pid, bool_or(src='FKTP') f_fktp, bool_or(lvl='fkrtl_out') f_rjtl,
     bool_or(lvl='fkrtl_inp') f_ritl FROM mh GROUP BY pid)
   SELECT count(*) n_pts, count(*) FILTER(WHERE f_fktp) ever_fktp, count(*) FILTER(WHERE f_rjtl) ever_rjtl,
     count(*) FILTER(WHERE f_ritl) ever_ritl, count(*) FILTER(WHERE f_fktp AND NOT f_rjtl AND NOT f_ritl) fktp_only FROM p") |> mutate(across(everything(),as.numeric))

## ---- PILLAR E member-faskes geography --------------------------------------
lg("Pilar E")
A$mf_geo <- q("SELECT count(*) tot, round((100.0*count(*) FILTER(WHERE prov=fprov)/count(*))::numeric,1) same_prov,
   round((100.0*count(*) FILTER(WHERE kab=fkab)/count(*))::numeric,1) same_kab
   FROM regmemb m JOIN mhpid p USING(pid) WHERE prov IS NOT NULL AND fprov IS NOT NULL") |> mutate(across(everything(),as.numeric))
A$mf_geo_prov <- q("SELECT prov, count(*) members, round((100.0*count(*) FILTER(WHERE kab=fkab)/count(*))::numeric,1) pct_same_kab
   FROM regmemb m JOIN mhpid p USING(pid) WHERE prov IS NOT NULL AND fprov IS NOT NULL GROUP BY 1 HAVING count(*)>=30") |> mutate(across(c(prov,members,pct_same_kab),as.numeric))

## ---- PILLAR F process & outcome (CFR, surgical access) ----------------------
lg("Pilar F outcomes")
A$cfr_perf <- q("WITH inp AS (SELECT pid, perf, (fkl14=3)::int died FROM mh WHERE lvl='fkrtl_inp' AND app_strict)
  SELECT perf, count(*) n_adm, sum(died) deaths, round((100.0*sum(died)/count(*))::numeric,2) cfr
  FROM inp GROUP BY perf ORDER BY perf") |> mutate(across(c(n_adm,deaths,cfr),as.numeric),
   perf_lab=ifelse(perf,"Perforasi / komplikasi","Tanpa komplikasi"))
A$cfr_year <- q("WITH inp AS (SELECT yr, perf, (fkl14=3)::int died FROM mh WHERE lvl='fkrtl_inp' AND app_strict)
  SELECT yr, count(*) n_adm, sum(died) deaths, round((100.0*sum(died)/count(*))::numeric,2) cfr,
   round((100.0*sum(died) FILTER(WHERE perf)/NULLIF(count(*) FILTER(WHERE perf),0))::numeric,2) cfr_perf
  FROM inp GROUP BY yr ORDER BY yr") |> mutate(across(c(yr,n_adm,deaths,cfr,cfr_perf),as.numeric))
## surgical / inpatient access rate (share of appendicitis pts that reach inpatient surgery)
A$surg_access_year <- q("SELECT yr, count(DISTINCT pid) tot_pts,
   count(DISTINCT pid) FILTER(WHERE lvl='fkrtl_inp') inp_pts,
   round((100.0*count(DISTINCT pid) FILTER(WHERE lvl='fkrtl_inp')/count(DISTINCT pid))::numeric,1) pct_inp
   FROM mh GROUP BY yr ORDER BY yr") |> mutate(across(everything(),as.numeric))
## mortality (in-hospital by year + PSTV18)
A$mort_inhosp <- q("SELECT yr, count(*) raw_deaths, round(sum(w)) wt_deaths FROM mh WHERE src='FKRTL' AND fkl14=3 GROUP BY yr ORDER BY yr") |> mutate(across(everything(),as.numeric))
A$mort_overall <- list(n_pts=nrow(pt), deaths_pstv18=sum(!is.na(pt$dyear)),
  deaths_inhosp=sum(pt$died_inhosp), crude_inhosp_pct=round(100*mean(pt$died_inhosp),2))

## ---- PILLAR G comorbidity ---------------------------------------------------
lg("Pilar G comorbidity (FKL15A+SDX)")
N_PTS <- nrow(pt); A$n_pts <- N_PTS
cmd <- function(rx) sprintf("count(DISTINCT CASE WHEN dx ~ '^%1$s' OR sdx ~ '(^|[^A-Z])%1$s' THEN pid END)", rx)
A$comorbid <- q(sprintf("SELECT %s perit, %s dm, %s ht, %s anemia, %s sepsis, %s ileus, %s gastro, %s uti
  FROM spf", cmd('K65'),cmd('E1[0-4]'),cmd('I1[0-5]'),cmd('D6[34]'),cmd('A41'),cmd('K56'),cmd('K2[5-9]'),cmd('N39'))) |>
  mutate(across(everything(),as.numeric)) |>
  tidyr::pivot_longer(everything(), names_to="key", values_to="n_pts") |>
  mutate(komorbid=recode(key, perit="Peritonitis (K65)", dm="Diabetes (E10-14)", ht="Hipertensi (I10-15)",
    anemia="Anemia (D63-64)", sepsis="Sepsis (A41)", ileus="Ileus paralitik / obstruksi (K56)",
    gastro="Gangguan lambung/duodenum (K25-29)", uti="Infeksi saluran kemih (N39)"),
    pct=round(100*n_pts/N_PTS,1)) |> arrange(desc(n_pts)) |> select(komorbid,n_pts,pct)
A$comorbid_count <- q("WITH c AS (SELECT pid,
   max((dx ~ '^K65' OR sdx ~ '(^|[^A-Z])K65')::int)+max((dx ~ '^E1[0-4]' OR sdx ~ '(^|[^A-Z])E1[0-4]')::int)+
   max((dx ~ '^I1[0-5]' OR sdx ~ '(^|[^A-Z])I1[0-5]')::int)+max((dx ~ '^A41' OR sdx ~ '(^|[^A-Z])A41')::int)+
   max((dx ~ '^K56' OR sdx ~ '(^|[^A-Z])K56')::int)+max((dx ~ '^N39' OR sdx ~ '(^|[^A-Z])N39')::int) ncc
   FROM spf GROUP BY pid)
  SELECT CASE WHEN ncc=0 THEN '0' WHEN ncc=1 THEN '1' WHEN ncc=2 THEN '2' ELSE '3+' END n_komorbid, count(*) n_pts
  FROM c GROUP BY 1 ORDER BY 1") |> mutate(n_pts=as.numeric(n_pts), pct=round(100*n_pts/sum(n_pts),1))

## ---- PILLAR H economics (FKL48 verified-paid) ------------------------------
lg("Pilar H economics (FKL48)")
A$cost_year <- q("SELECT yr, count(*) n_claims, round(sum(cost*w)/1e9,1) total_bil_idr,
  round(avg(cost)) mean_cost, percentile_cont(0.5) WITHIN GROUP (ORDER BY cost) median_cost
  FROM mh WHERE src='FKRTL' AND cost IS NOT NULL GROUP BY yr ORDER BY yr") |> mutate(across(everything(),as.numeric))
## cost by perforation status x setting (perforated cases far costlier)
A$cost_perf <- q("SELECT perf, CASE WHEN lvl='fkrtl_inp' THEN 'Rawat Inap' ELSE 'Rawat Jalan' END setting,
  count(*) n_claims, round(sum(cost*w)/1e9,2) total_bil_idr, round(avg(cost)) mean_cost,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY cost) median_cost
  FROM mh WHERE src='FKRTL' AND cost IS NOT NULL GROUP BY perf,setting ORDER BY perf,setting") |>
  mutate(across(c(n_claims,total_bil_idr,mean_cost,median_cost),as.numeric),
         perf_lab=ifelse(perf,"Perforasi / komplikasi","Tanpa komplikasi"))
A$cost_group <- q("SELECT grank, CASE WHEN lvl='fkrtl_inp' THEN 'Rawat Inap' ELSE 'Rawat Jalan' END setting,
  count(*) n_claims, round(sum(cost*w)/1e9,2) total_bil_idr, round(avg(cost)) mean_cost,
  percentile_cont(0.5) WITHIN GROUP (ORDER BY cost) median_cost
  FROM mh WHERE src='FKRTL' AND cost IS NOT NULL GROUP BY grank,setting ORDER BY grank,setting") |>
  mutate(across(c(n_claims,total_bil_idr,mean_cost,median_cost),as.numeric), grp=factor(glab(grank),levels=RANK_LAB))
pc <- pt |> filter(!is.na(total_cost) & total_cost>0) |> arrange(desc(total_cost)) |>
  mutate(wc=total_cost*w, cum=cumsum(wc)/sum(wc), cump=cumsum(w)/sum(w))
A$pareto <- data.frame(top_pct=c(1,5,10,20),
  spend_share=sapply(c(.01,.05,.10,.20), function(p) round(100*pc$cum[which(pc$cump>=p)[1]],1)))
A$cost_total_bil <- round(sum(pt$total_cost*pt$w, na.rm=TRUE)/1e9,1)
## mean cost: perforated vs non-perforated inpatient (excess cost of late presentation)
A$cost_excess <- q("SELECT perf, count(*) n_inp, round(avg(cost)) mean_cost,
   percentile_cont(0.5) WITHIN GROUP (ORDER BY cost) median_cost
   FROM mh WHERE lvl='fkrtl_inp' AND cost IS NOT NULL GROUP BY perf ORDER BY perf") |>
   mutate(across(c(n_inp,mean_cost,median_cost),as.numeric), perf_lab=ifelse(perf,"Perforasi","Tanpa komplikasi"))

## ---- PILLAR I equity --------------------------------------------------------
lg("Pilar I equity + Table 1 + general pop")
A$equity_segment <- pt |> group_by(pbi) |>
  summarise(n_pts=n(), wt_pts=round(sum(w)), mean_visits=round(mean(visits_total),1),
    pct_inp=round(100*mean(any_inp),1), pct_perf=round(100*mean(perforated),1),
    median_cost=round(median(total_cost,na.rm=TRUE)), .groups="drop")
A$equity_island <- pt |> group_by(island) |>
  summarise(n_pts=n(), wt_pts=round(sum(w)), mean_visits=round(mean(visits_total),1),
    pct_inp=round(100*mean(any_inp),1), pct_perf=round(100*mean(perforated),1), .groups="drop") |> arrange(desc(wt_pts))

## General Pop = reguler.member deduped
ex("DROP TABLE IF EXISTS genm")
ex("CREATE TEMP TABLE genm AS SELECT DISTINCT ON ((\"PSTV01\"::bigint)::text) (\"PSTV01\"::bigint)::text pid,
   \"PSTV15\"::numeric w, \"PSTV05\"::int sex, \"PSTV08\"::int seg, \"PSTV07\"::int kelas, \"PSTV09\"::int prov,
   (2024 - EXTRACT(YEAR FROM \"PSTV03\"::date))::int age
   FROM reguler.member ORDER BY (\"PSTV01\"::bigint)::text, member_year DESC NULLS LAST")
ex("ANALYZE genm")
A$genpop_prov <- q("SELECT prov, count(*) raw, round(sum(w)) wt FROM genm WHERE prov IS NOT NULL GROUP BY prov") |> mutate(across(everything(),as.numeric))
A$genpop_seg  <- q("SELECT seg, count(*) raw, round(sum(w)) wt FROM genm WHERE seg IN (1,2,3,4,5) GROUP BY seg") |> mutate(across(everything(),as.numeric))
gp_n <- q("SELECT count(*) raw, round(sum(w)) wt FROM genm") |> mutate(across(everything(),as.numeric))

## Table 1
wdist <- function(df,var,lab){ df |> filter(!is.na(.data[[var]]) & !.data[[var]] %in% c("Missing","Tidak diketahui")) |>
    count(level=as.character(.data[[var]]), wt=w, name="n") |> mutate(pct=round(100*n/sum(n),1), char=lab) |> select(char,level,pct) }
col_long <- function(df,with_grp){ out <- bind_rows(wdist(df,"sex_lab","Jenis Kelamin"), wdist(df,"age_kat","Kelompok Usia"),
    wdist(df,"seg_lab","Segmentasi (Membership)"), wdist(df,"kelas_lab","Kelas Rawat"), wdist(df,"island","Pulau"))
  if(with_grp) out <- bind_rows(out, wdist(df,"perf_lab","Status Perforasi")); out }
char_order <- c("Jenis Kelamin","Kelompok Usia","Segmentasi (Membership)","Kelas Rawat","Pulau","Status Perforasi")
gen <- q("SELECT chr, level, round((100.0*sum(w)/sum(sum(w)) OVER (PARTITION BY chr))::numeric,1) pct, count(*) n FROM (
    SELECT w,'Jenis Kelamin' chr, CASE sex WHEN 1 THEN 'Laki-laki' WHEN 2 THEN 'Perempuan' END level FROM genm WHERE sex IN (1,2)
    UNION ALL SELECT w,'Kelompok Usia', CASE WHEN age<15 THEN '<15' WHEN age<25 THEN '15-24' WHEN age<45 THEN '25-44' WHEN age<60 THEN '45-59' ELSE '>=60' END FROM genm WHERE age BETWEEN 0 AND 110
    UNION ALL SELECT w,'Segmentasi (Membership)', CASE seg WHEN 1 THEN 'Bukan Pekerja' WHEN 2 THEN 'PBI APBN' WHEN 3 THEN 'PBI APBD' WHEN 4 THEN 'PBPU (Mandiri)' WHEN 5 THEN 'PPU' END FROM genm WHERE seg IN (1,2,3,4,5)
    UNION ALL SELECT w,'Kelas Rawat', CASE kelas WHEN 1 THEN 'Kelas I' WHEN 2 THEN 'Kelas II' WHEN 3 THEN 'Kelas III' END FROM genm WHERE kelas IN (1,2,3)
    UNION ALL SELECT w,'Pulau', CASE WHEN prov BETWEEN 11 AND 21 THEN 'Sumatera' WHEN prov BETWEEN 31 AND 36 THEN 'Jawa'
       WHEN prov BETWEEN 51 AND 53 THEN 'Bali-Nusra' WHEN prov BETWEEN 61 AND 65 THEN 'Kalimantan'
       WHEN prov BETWEEN 71 AND 76 THEN 'Sulawesi' WHEN prov>=81 THEN 'Maluku-Papua' END FROM genm WHERE prov IS NOT NULL
  ) z WHERE level IS NOT NULL GROUP BY chr, level") |> mutate(pct=as.numeric(pct), n=as.numeric(n))
gen <- gen |> mutate(level=dplyr::case_when(level=="15-24"~"15–24", level=="25-44"~"25–44", level=="45-59"~"45–59", level==">=60"~"≥60", TRUE~level))
A$genpop_dist <- gen |> rename(char=chr)
o  <- col_long(pt,TRUE) |> rename(Overall=pct)
ff <- col_long(filter(pt,any_fktp),TRUE) |> rename(FKTP=pct)
fr <- col_long(filter(pt,any_fkrtl),TRUE) |> rename(FKRTL=pct)
gp <- gen |> transmute(char=chr, level, GeneralPop=pct)
A$table1 <- ff |> full_join(fr,by=c("char","level")) |> full_join(o,by=c("char","level")) |>
  full_join(gp,by=c("char","level")) |> mutate(char=factor(char,levels=char_order)) |>
  arrange(char, desc(Overall)) |> select(char,level,FKTP,FKRTL,Overall,GeneralPop)
A$table1_n <- data.frame(kolom=c("FKTP","FKRTL","Overall","GeneralPop"),
  wt=c(round(sum(pt$w[pt$any_fktp])), round(sum(pt$w[pt$any_fkrtl])), round(sum(pt$w)), gp_n$wt),
  raw=c(sum(pt$any_fktp), sum(pt$any_fkrtl), nrow(pt), gp_n$raw))
## served-rate per province (reguler num & denom) - appendicitis served per 100k
A$served_rate_prov <- A$geo_prov |> select(prov,prov_name,island,app_wt=wt_pts) |>
  left_join(A$genpop_prov |> select(prov,genpop_wt=wt),by="prov") |>
  filter(!is.na(genpop_wt)&genpop_wt>0&!is.na(prov_name)) |>
  mutate(rate_per100k=round(app_wt/genpop_wt*1e5,0)) |> arrange(desc(rate_per100k))
seg_lab_map <- c(`1`="Bukan Pekerja",`2`="PBI APBN",`3`="PBI APBD",`4`="PBPU (Mandiri)",`5`="PPU")
app_seg <- pt |> filter(seg %in% 1:5) |> count(seg,wt=w,name="app_wt")
A$ses_gradient <- app_seg |> left_join(A$genpop_seg |> select(seg,genpop_wt=wt),by="seg") |>
  mutate(segmen=seg_lab_map[as.character(seg)], pbi=ifelse(seg %in% c(2,3),"PBI (disubsidi)","Non-PBI"),
         rate_per100k=round(app_wt/genpop_wt*1e5,1)) |> arrange(desc(rate_per100k))
A$repr_index <- A$table1 |> filter(!is.na(GeneralPop)&GeneralPop>0) |>
  mutate(repr=round(Overall/GeneralPop,2)) |> select(char,level,Overall,GeneralPop,repr)

## ---- latest-year (2024) headline panel --------------------------------------
A$latest2024 <- list(
  prev_wt = A$prev_year_total$wt_pts[A$prev_year_total$yr==2024],
  prev_raw = A$prev_year_total$raw_pts[A$prev_year_total$yr==2024],
  perf_pct = A$perf_year$perf_pct[A$perf_year$yr==2024],
  perf_n = A$perf_year$perf[A$perf_year$yr==2024],
  cost_bil = A$cost_year$total_bil_idr[A$cost_year$yr==2024],
  cfr = A$cfr_year$cfr[A$cfr_year$yr==2024],
  cfr_perf = A$cfr_year$cfr_perf[A$cfr_year$yr==2024],
  inp_pts = A$surg_access_year$inp_pts[A$surg_access_year$yr==2024])

## save A$pt LAST (all derived cols present)
A$pt <- pt
saveRDS(A, file.path(OUT,"appendix_jkn_aggregates.rds"))
lg("SAVED bundle. DONE.")
dbDisconnect(con)
cat("\n== HEADLINES ==\n"); print(A$cohort_flow); print(A$strata_patient); print(A$perf_dist)
cat("Perforation ratio by year:\n"); print(A$perf_year)
cat("2024 prev wt:", A$latest2024$prev_wt, " 2024 perf%:", A$latest2024$perf_pct, "\n")
print(A$cfr_perf); print(A$cost_excess); print(A$pareto)
cat("total cost bil (FKL48):", A$cost_total_bil, "\n")
cat("DONE\n")
