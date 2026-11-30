# Appendicitis and Perforation in Health Insurance Claims, 2015-2024

ARC Working Paper No. 31, version 1 (29 November 2026). ARC Research Center, Non-Communicable Diseases. ARC Working Papers, Volume 1, Issue 2 (Disease in JKN claims, 2015 to 2024).

- Paper page: https://arcinstitute.or.id/working-papers/31/
- Version 1 PDF: attached to the release [v1](https://github.com/arc-idn/wp-031-appendix-perforation/releases/tag/v1) (ARC-WP-031-v1.pdf)
- Licences: paper text and tables CC BY 4.0 (`LICENSE-text`), code MIT (`LICENSE`)

## The question

Complex appendicitis, defined as gangrenous or perforated, carries more postoperative complications than simple appendicitis. The share of appendicitis cases arriving with perforation is a candidate marker of access to emergency surgery (Bhangu et al., 2015). Claims capture the share only through diagnosis codes. In a multicentre study, billing codes for complicated appendicitis had a sensitivity of 0.59 (Beaulieu-Jones et al., 2026). Little is known from national health insurance scheme (JKN) claims about how many patients with appendicitis the scheme serves, how often a perforation code is recorded, how the share differs by place and membership segment, or what care costs.

<details><summary>Abstract</summary>

Background. Complex appendicitis, defined as gangrenous or perforated, carries more postoperative complications than simple appendicitis. The share of appendicitis cases arriving with perforation is a candidate marker of access to emergency surgery (Bhangu et al., 2015). Claims capture the share only through diagnosis codes. In a multicentre study, billing codes for complicated appendicitis had a sensitivity of 0.59 (Beaulieu-Jones et al., 2026). Little is known from national health insurance scheme (JKN) claims about how many patients with appendicitis the scheme serves, how often a perforation code is recorded, how the share differs by place and membership segment, or what care costs.

Methods. The analysis used the 2015 to 2024 regular sample of the BPJS Kesehatan Sample Data. The regular sample covers one per cent of JKN households and is weighted to national projections. The cohort comprises 21,577 patients with a hospital or primary care claim coded K35 to K37, representing 1,807,485 weighted patients. The analysis describes the number of patients served, patient profiles and geography, routes to care, the share of claims with a perforation code (K35.2, K35.3 or K65 among the secondary diagnoses), hospital care, the amount verified by BPJS Kesehatan, and equity across membership segments and provinces. The paper reports weighted estimates without confidence intervals.

Findings. JKN served 287,958 weighted patients in 2024, compared with 129,077 in 2015. The annual rate of patients served rose to 103.6 per 100,000 members from 82.3 because patient numbers grew faster than membership. Among patients, 26.6% were aged 15 to 24 years, compared with 16.7% of members, and 55.3% of patients were women. Of the weighted patients, 57.9% were seen in hospital only. Among inpatient claims, 0.93% carried a perforation code over the ten years and 0.81% in 2024. By contrast, 95.6% of claims with a perforation code were outpatient claims. The rate of patients served over ten years differed 3.9-fold between provinces with a known code and was 2.2 times as high in unsubsidised as in subsidised segments. An inpatient claim with a perforation code cost 2.3 times as much as one without a perforation code. The verified amount of hospital claims totalled IDR 6,800.5 billion over the ten years, and admissions accounted for 92.0% of the amount.

Interpretation. The claims record patients who reach JKN mostly through hospital, with the largest differences by province and membership segment. The number of patients is a lower bound of the number of people with appendicitis. A perforation code is far rarer in claims than perforation in clinical series, so the coded ratio cannot yet indicate access to emergency surgery without code validation against operative or pathology findings. Yet a perforation code is associated with a higher cost and a longer stay.

Keywords: appendicitis; appendiceal perforation; emergency surgery; national health insurance; claims data; health care costs; health inequality; Indonesia; JKN

</details>

## This repository is the paper

This working paper is published as an open repository. Its text, the code that produces every number in it, and the aggregate tables that passed a disclosure check are here, so anyone can read, rerun, question and improve the analysis. Contributions take the place of peer review: open an issue to report an error or ask a question, or open a pull request with a correction. An ARC editor reviews and merges, and a merged contribution makes its author a co-author of the next version. Each tagged release `vK` is version K of the paper on the ARC website. See `CONTRIBUTING.md`.

## What is in the repository

| Folder | Contents |
|---|---|
| `paper/` | The Quarto source of the paper: `report_appendix_EN.qmd` with its chapters in `paper/sections/`, `_quarto.yml` and the reference list. The links `paper/R` point to the code it runs. |
| `code/` | The analysis code (19 scripts in R, Python, with the style files of the render; 24 files in all). |
| `outputs/` | 1 aggregate tables behind the paper's exhibits that passed the disclosure check below. |
| `.env.example` | The names of the environment variables the code reads (paths and database settings). |

Paths to local folders and names of ARC machines in comments of the code and of the Quarto source were replaced by placeholders or environment variables; the analysis itself is unchanged.

**Not in the repository:** the restricted microdata and every file derived from individual records; 45 tables that did not pass the disclosure check (listed below); figure images, which the render draws again; workbooks that combine many tables; map boundary files; and internal working notes.

## Data access

**BPJS Kesehatan Sample Data (restricted).** The claims come from the BPJS Kesehatan Sample Data (Data Sampel BPJS Kesehatan), a sample of members of Indonesia's national health insurance scheme (JKN) with their primary care (FKTP) and hospital (FKRTL) claims, released by BPJS Kesehatan to registered researchers. Researchers apply to BPJS Kesehatan through its JKN data portal (linked from https://www.bpjs-kesehatan.go.id) or by a written request with a research proposal to the agency's public information office (PPID). The data are released under BPJS Kesehatan's terms of use, so ARC cannot share the files, and no row of them is in this repository.

## How to reproduce the paper

1. Obtain the data through the route above. Keep the files outside this repository, or under `data/`, which git ignores.
2. Install Quarto (1.4 or later); R (4.3 or later) with the packages the code loads (`DBI`, `RPostgres`, `bit64`, `dplyr`, `ggplot2`, `gt`, `jsonlite`, `knitr`, `lubridate`, `ragg`, `rmapshaper`, `sf`, `svglite`, `tibble`, `tidyr`, `writexl`); Python 3 with the modules the scripts import (`arc_deck`, `matplotlib`, `numpy`).
3. Copy `.env.example` to `.Renviron` in the repository folder (or export the variables) and fill in the values.
4. If you work from a PostgreSQL copy of the sample, run the extraction scripts first; they read the connection settings from the `BPJS_DB_*` variables: `code/R/00_extract_comorbid.R`, `code/R/engine_appendix.R`.
5. The render reads intermediate files written by the analysis steps (`appendix_jkn_aggregates.rds`, `comorbid_fkrtl_claims.rds`); these hold results computed from individual records and are not in the repository, so they are rebuilt from the data by the code.
6. Render the paper from the `paper/` folder: `cd paper && quarto render report_appendix_EN.qmd`. The header comment of `report_appendix_EN.qmd` describes the order of the steps. The render writes the tables behind the exhibits to `paper/outputs/`, which git ignores.
7. Compare the result with the version 1 PDF and with the tables in `outputs/`. If a number differs, open an issue.

On Windows, git may check out the folder links in `paper/` (`paper/R`) as small text files; copy the folders of the same name from `code/` into `paper/` instead.

**Round 3 suppression.** The published edition carries further suppression from the third independent disclosure review (29 November 2026) that the paper source does not make by itself: cells withheld so that a small cell cannot be recovered by subtraction, groups merged, sentences reworded, and figure bars and labels removed. After every render, `paper/disclosure/round3/apply_round3.py` applies these edits to the rendered page, before the disclosure gate (`paper/_quarto.yml`). A rerun reproduces the published exhibits only through these steps. The step fails closed: if the rerun's page no longer matches the page the suppression was written for, the render stops and the page is renamed `<name>.NOT-FOR-PUBLICATION.html`. Nothing from a rerun is republished without that review: compare the page with the published version at https://arcinstitute.or.id/working-papers/31/ and update the suppression first.

## Disclosure control in the code

No count of people, claims, episodes or deaths under 10 may reach the paper, and the code enforces the rule each time
the paper is rendered, not only in this version:

- `code/R/sdc.R` is sourced by the number register: a registered count of 1 to 9 prints as "fewer than 10" in the text
  (numbers that are not counts of people, such as medians of days or numbers of checks, are listed in `SDC_KEEP`), and
  `sdc_fold()` folds the categories of a bar chart that hold fewer than 10 into a larger category;
- `paper/disclosure/gate.py` runs after every render (post-render step in `paper/_quarto.yml`). In every table it
  writes a count under 10 as `<10`, a value computed from it as `n<10`, and a further cell as `withheld` where a total
  or another printed number would reveal the hidden count by subtraction; it then stops the render with an error when a
  count under 10 is still written in the text or in a figure label. The phrases it accepts (proportions, category labels,
  definitions) are listed in `paper/disclosure/allow.json`;
- `.github/workflows/disclosure.yml` runs the same gate on every push and pull request (`gate.py --tree .`).

The gate needs Python 3 with `beautifulsoup4` (`pip install -r paper/disclosure/requirements.txt`).

## Disclosure check of the tables

Every table of the analysis was checked before it entered `outputs/`, and anything the check could not verify was left out. A table is kept only when it holds aggregates, with no row-level or person-level column; when every row that carries a number also carries the raw number of people it describes and that number is 10 or more; when every count cell is 10 or more; when no share implies a group of fewer than 10 people; and when no cell can be recovered by subtracting it from a total or from another published number of the paper or of another table.

<details><summary>Tables in outputs/ (1)</summary>

- `outputs/t00_cohort_flow.csv`

</details>

<details><summary>Tables available on request under the data owner's terms (45)</summary>

These tables were withheld because the check could not verify them; they are available on request under the data owner's terms (partnership@arcinstitute.or.id).

- `_numbers.csv`
- `t01_strata_type.csv`
- `t02_perf_year.csv`
- `t02a_perf_inp_year.csv`
- `t02b_perf_inp_island.csv`
- `t03_perf_island.csv`
- `t04_perf_prov.csv`
- `t05_perf_hclass.csv`
- `t06_perf_pathway.csv`
- `t07_perf_seg.csv`
- `t07b_perf_pbi.csv`
- `t08_cost_excess.csv`
- `t09_prev_year.csv`
- `t10_incidence.csv`
- `t11_geo_island.csv`
- `t12_geo_prov.csv`
- `t13_served_rate.csv`
- `t14_age_sex.csv`
- `t15_table1.csv`
- `t16_fktp_year.csv`
- `t17_coverage.csv`
- `t18_cbg_sev.csv`
- `t19_los_perf.csv`
- `t20_los_class.csv`
- `t21_care_setting.csv`
- `t22_ownership.csv`
- `t23_setting_split.csv`
- `t24_referral_rate.csv`
- `t25_referrer_type.csv`
- `t26_referral_geo.csv`
- `t27_mf_geo_prov.csv`
- `t28_cfr_perf.csv`
- `t29_surg_access.csv`
- `t30_cfr_year.csv`
- `t31_comorbid.csv`
- `t32_comorbid_count.csv`
- `t33_cost_year.csv`
- `t34_cost_group.csv`
- `t35_pareto.csv`
- `t36_cbg_top.csv`
- `t37_equity_segment.csv`
- `t38_equity_island.csv`
- `t39_repr_index.csv`
- `t40_ref_gate.csv`
- `t41_age_std_seg.csv`

</details>

## How to cite

ARC Research Center, Non-Communicable Diseases (2026). *Appendicitis and Perforation in Health Insurance Claims, 2015-2024* (ARC Working Paper No. 31, version 1). ARC Institute. https://arcinstitute.or.id/working-papers/31/

`CITATION.cff` holds the same reference in a form GitHub and reference managers read.

## Licences

The code in `code/` is released under the MIT licence (`LICENSE`). The paper text in `paper/` and the tables in `outputs/` are released under the Creative Commons Attribution 4.0 International licence (`LICENSE-text`). The data themselves belong to their owners and are not covered by either licence.
