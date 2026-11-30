# NCD-T-03: English display labels. Needs A and pt (R/01_bundle.R, R/02_corrections.R).
# The engine carries Indonesian category labels. Only the displayed text of category columns is recoded; numbers, variable
# names and structure are unchanged. Two columns keep their canonical Indonesian label because the Concentration Index
# method matches segments by those names: pt$seg_lab and, as segmen_code, A$ses_gradient$segmen.
EN_MAP <- c(
  # appendicitis type, perforation status, severity tier
  "Apendisitis akut (K35)" = "Acute appendicitis (K35)", "Apendisitis lain (K36)" = "Other appendicitis (K36)",
  "Apendisitis tak-spesifik (K37)" = "Unspecified appendicitis (K37)",
  "Perforasi / komplikasi" = "Perforation / complication", "Perforasi" = "Perforation", "Tanpa komplikasi" = "No complication",
  "Ringan" = "Mild", "Sedang" = "Moderate", "Berat / Kompleks" = "Severe / Complex",
  "Tidak tergrup / non-bedah" = "Ungrouped / non-surgical",
  # geography
  "Jawa" = "Java", "Sumatera" = "Sumatra", "Tidak diketahui" = "Unknown", "Kepulauan Riau" = "Riau Islands",
  # membership
  "PBI (Disubsidi)" = "PBI (Subsidised)", "PBI (disubsidi)" = "PBI (Subsidised)",
  "Bukan Pekerja" = "Non-worker (BP)", "PBI APBD" = "PBI APBD (regional-subsidised)", "PBI APBN" = "PBI APBN (central-subsidised)",
  "PBPU (Mandiri)" = "PBPU (informal self-paying)", "PPU" = "PPU (formal-sector employee)",
  # facilities and settings
  "RS Kelas A" = "Hospital Class A", "RS Kelas B" = "Hospital Class B", "RS Kelas C" = "Hospital Class C",
  "RS Kelas D" = "Hospital Class D", "RS Khusus" = "Specialty hospital", "Klinik" = "Clinic",
  "Lainnya/Missing" = "Other/Missing", "Lainnya" = "Other", "Publik" = "Public", "Swasta" = "Private",
  "FKRTL saja" = "FKRTL only", "FKTP saja" = "FKTP only",
  "Rawat Inap" = "Inpatient", "Rawat Jalan" = "Outpatient", "Laki-laki" = "Male", "Perempuan" = "Female",
  "Via rujukan FKTP" = "Via FKTP referral", "Langsung / IGD" = "Direct / ED",
  "FKTP (Primer)" = "FKTP (Primary)", "FKRTL Rawat Jalan" = "FKRTL Outpatient", "FKRTL Rawat Inap" = "FKRTL Inpatient",
  # referring facility type
  "Rumah Sakit" = "Hospital", "Puskesmas" = "Community health centre (Puskesmas)", "Klinik Pratama" = "Primary clinic",
  "Dokter Umum" = "General practitioner", "Klinik Utama" = "Main clinic", "Pemerintah" = "Government",
  # Table 1 characteristics and ward class
  "Jenis Kelamin" = "Sex", "Kelompok Usia" = "Age group", "Segmentasi (Membership)" = "Membership segment",
  "Kelas Rawat" = "Ward class", "Pulau" = "Island", "Status Perforasi" = "Perforation status",
  "Kelas I" = "Class I", "Kelas II" = "Class II", "Kelas III" = "Class III",
  # comorbid conditions
  "Hipertensi (I10-15)" = "Hypertension (I10-15)", "Infeksi saluran kemih (N39)" = "Urinary tract infection (N39)",
  "Gangguan lambung/duodenum (K25-29)" = "Gastric/duodenal disorder (K25-29)", "Anemia (D63-64)" = "Anaemia (D63-64)",
  "Ileus paralitik / obstruksi (K56)" = "Paralytic ileus / obstruction (K56)",
  # INA-CBG group descriptions (official groups, English wording)
  "PERAWATAN LUKA" = "WOUND CARE", "PENYAKIT KRONIS KECIL LAIN-LAIN" = "OTHER MINOR CHRONIC ILLNESS",
  "PROSEDUR APPENDIK RINGAN" = "MILD APPENDIX PROCEDURE", "PROSEDUR ULTRASOUND LAIN-LAIN" = "OTHER ULTRASOUND PROCEDURE",
  "GASTROINTESTINAL AKUT" = "ACUTE GASTROINTESTINAL",
  "PROSEDUR SISTEM PENCERNAAN LAIN-LAIN (RINGAN)" = "OTHER DIGESTIVE-SYSTEM PROCEDURE (MILD)",
  "DIAGNOSIS SISTEM PENCERNAAN LAIN-LAIN (RINGAN)" = "OTHER DIGESTIVE-SYSTEM DIAGNOSIS (MILD)",
  "ADHESIOLISIS PERITONEAL RINGAN" = "MILD PERITONEAL ADHESIOLYSIS",
  "KONSULTASI ATAU PEMERIKSAAN LAIN-LAIN" = "OTHER CONSULTATION OR EXAMINATION",
  "PROSEDUR APPENDIK SEDANG" = "MODERATE APPENDIX PROCEDURE"
)
en_tr <- function(x) {
  if (is.factor(x)) {
    levels(x) <- ifelse(levels(x) %in% names(EN_MAP), EN_MAP[levels(x)], levels(x))
    x
  } else if (is.character(x)) {
    ifelse(x %in% names(EN_MAP), EN_MAP[x], x)
  } else {
    x
  }
}
en_df <- function(d) {
  if (is.data.frame(d)) {
    keep <- names(d) %in% "segmen_code" # canonical labels stay as they are
    d[!keep] <- lapply(d[!keep], en_tr)
    d
  } else {
    d
  }
}
A$ses_gradient$segmen_code <- A$ses_gradient$segmen # canonical Indonesian segment names for the Concentration Index
A <- lapply(A, en_df)
keep_seg <- pt$seg_lab
pt <- en_df(pt)
pt$seg_lab <- keep_seg
