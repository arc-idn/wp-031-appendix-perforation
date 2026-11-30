# NCD-T-03: copy the raw hospital (FKRTL) diagnosis fields of the appendicitis cohort, for the comorbidity tables.
# Run only to refresh or to create data/comorbid_fkrtl_claims.rds. SELECT only, one read-only snapshot.
# No cleaning, flags, counts or aggregation in SQL: the comorbidity logic is in R/02_corrections.R.
# The cohort is the 21,577 patients of the frozen bundle (pt$pid); every FKRTL claim 2015-2024 of those patients is kept,
# whatever its diagnosis, exactly as the engine's "spf" table did (R/engine_appendix.R, "all FKRTL claims of appendicitis pts").
# Credentials: libpq reads PGPASSWORD or ~/.pgpass; nothing is stored here. Optional: BPJS_DB_HOST, BPJS_DB_PORT,
# BPJS_DB_NAME, BPJS_DB_USER. Run from the project folder: Rscript analysis/R/00_extract_comorbid.R
required <- c("DBI", "RPostgres")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Install first: install.packages(c(", paste(dQuote(missing, FALSE), collapse = ", "), "))")
ROOT <- if (dir.exists("analysis")) "analysis" else "."
DATA <- file.path(ROOT, "data")
dir.create(DATA, recursive = TRUE, showWarnings = FALSE)
B <- readRDS(file.path(ROOT, "appendix_jkn_aggregates.rds"))
pids <- unique(as.character(B$pt$pid))
n_cohort <- length(pids)
# Patients with at least one hospital claim = every patient of the published comorbidity count table (its rows sum to them).
n_expected <- sum(as.numeric(B$comorbid_count$n_pts))
con <- DBI::dbConnect(RPostgres::Postgres(),
  dbname = Sys.getenv("BPJS_DB_NAME"),
  host = Sys.getenv("BPJS_DB_HOST", Sys.getenv("BPJS_DB_HOST")),
  port = as.integer(Sys.getenv("BPJS_DB_PORT")),
  user = Sys.getenv("BPJS_DB_USER", Sys.getenv("BPJS_DB_USER"))
)
DBI::dbExecute(con, "BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
q <- function(sql) DBI::dbGetQuery(con, sql)
rows <- list()
n_sql <- 0L
for (ch in split(pids, ceiling(seq_along(pids) / 2000))) {
  where <- paste0(
    "year BETWEEN 2015 AND 2024 AND (\"PSTV01\"::bigint)::text IN (",
    paste(DBI::dbQuoteLiteral(con, ch), collapse = ","), ")"
  )
  rows[[length(rows) + 1]] <- q(paste0(
    "SELECT (\"PSTV01\"::bigint)::text AS \"PSTV01\", year, \"FKL15A\", \"SDX\" FROM reguler.fkrtl WHERE ", where
  ))
  n_sql <- n_sql + q(paste0("SELECT count(*)::int AS n FROM reguler.fkrtl WHERE ", where))$n
}
x <- do.call(rbind, rows)
if (nrow(x) != n_sql) stop("Row count mismatch: ", nrow(x), " read, ", n_sql, " in the source.")
n_pts <- length(unique(x$PSTV01))
if (n_pts != n_expected) stop("Patients with a hospital claim: ", n_pts, " read, ", n_expected, " expected from the bundle.")
saveRDS(x, file.path(DATA, "comorbid_fkrtl_claims.rds"))
DBI::dbExecute(con, "COMMIT")
DBI::dbDisconnect(con)
message("comorbid_fkrtl_claims.rds: ", nrow(x), " claim rows, ", n_pts, " patients of ", n_cohort, " (expected ", n_expected, " patients)")
f <- file.path(DATA, "comorbid_fkrtl_claims.rds")
write.csv(data.frame(
  file = "comorbid_fkrtl_claims.rds", rows = nrow(x), source_rows = n_sql, patients = n_pts, cohort = n_cohort,
  md5 = unname(tools::md5sum(f)), bytes = file.size(f), extracted = format(Sys.time())
), file.path(DATA, "comorbid_extract_manifest.csv"), row.names = FALSE)
