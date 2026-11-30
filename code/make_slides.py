#!/usr/bin/env python3
"""NCD-T-03. Appendicitis and appendiceal perforation in JKN Indonesia, 2015 to 2024.

Consulting deck built to the `arc-presentation-deck` standard. Every number is read
from `outputs/` or from the rendered report's own executive summary; nothing is
recomputed and nothing is invented.

THE ARGUMENT (worked out from the report, not handed over):

  The report frames the perforation ratio as a marker of delayed access to surgery.
  That framing is right, but the analysis shows the indicator as commonly computed
  cannot carry it: 95.6 per cent of perforation-coded claims sit in outpatient care,
  where a ruptured appendix cannot be managed. The claim-level ratio and the
  clinically valid inpatient ratio have moved in OPPOSITE directions since 2017.
  Restricted to admissions the indicator behaves: below one per cent, stable, and
  moving only in the pandemic. The access failure that IS measurable is upstream of
  rupture, in whether a patient reaches hospital care at all, and it does not follow
  distance.

Run:
    python3 make_slides.py Appendix_Perforation_JKN_Slides.html
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path.home() / "arc-brain/skills/arc-presentation-deck/assets"))

import matplotlib                                    # noqa: E402
matplotlib.use("Agg")
import matplotlib.pyplot as plt                      # noqa: E402
import numpy as np                                   # noqa: E402

from arc_deck import (                               # noqa: E402
    Deck, Outputs, apply_matplotlib_defaults, svg, barlabels, hbarlabels,
    zero_base, zero_base_x, f1, f2, thou, rp, HALF, FULL,
    NAVY, GOLD, RUST, GREEN, SLATE, GREY, LIGHT,
    register_scan, print_register_scan,
)

apply_matplotlib_defaults()

HERE = Path(__file__).resolve().parent
O = Outputs(HERE / "outputs")

# =============================================================================
# Numbers. Every one traced to a table in outputs/ or to the report's own
# executive summary (values computed in the document from the aggregate bundle
# and not written to a CSV). Nothing below is recomputed from microdata.
# =============================================================================
FLOW = O.T("t00_cohort_flow.csv")
TYPE = O.T("t01_strata_type.csv")
PY = O.T("t02_perf_year.csv")             # claim-level ratio (report: context only)
PIY = O.T("t02a_perf_inp_year.csv")       # inpatient ratio (report: primary KPI)
HCLASS = O.T("t05_perf_hclass.csv")
COST_X = O.T("t08_cost_excess.csv")
PREV = O.T("t09_prev_year.csv")
ISL = O.T("t11_geo_island.csv")
SRATE = O.T("t13_served_rate.csv")
AGESEX = O.T("t14_age_sex.csv")
COVER = O.T("t17_coverage.csv")
CBGSEV = O.T("t18_cbg_sev.csv")
LOS = O.T("t19_los_perf.csv")
REFRATE = O.T("t24_referral_rate.csv")
REFTYPE = O.T("t25_referrer_type.csv")
REFGEO = O.T("t26_referral_geo.csv")
CFR = O.T("t28_cfr_perf.csv")
SURG = O.T("t29_surg_access.csv")
CFRY = O.T("t30_cfr_year.csv")
CMB = O.T("t32_comorbid_count.csv")
PBI = O.T("t07b_perf_pbi.csv")
REPR = O.T("t39_repr_index.csv")

# --- scalars from the tables -------------------------------------------------
COHORT_RAW = int(FLOW.iloc[4, 1])                     # 21,577 patients in sample
SERVED_WT = float(TYPE["weighted"].sum())             # 1,807,485 weighted patients
INP_PERF_N = int(PIY["perf"].sum())                   # 139 inpatient perforations
INP_TOT_N = int(PIY["tot"].sum())                     # 15,021 inpatient episodes
CLM_PERF_N = int(PY["perf"].sum())                    # 3,161 claim-level events
CLM_TOT_N = int(PY["tot"].sum())                      # 41,203 claims
INP_2024 = float(PIY.loc[PIY.yr == 2024, "perf_pct"].iloc[0])   # 0.81
INP_2021 = float(PIY.loc[PIY.yr == 2021, "perf_pct"].iloc[0])   # 1.81
INP_2017 = float(PIY.loc[PIY.yr == 2017, "perf_pct"].iloc[0])   # 1.30
CLM_2024 = float(PY.loc[PY.yr == 2024, "perf_pct"].iloc[0])     # 11.3
CLM_2017 = float(PY.loc[PY.yr == 2017, "perf_pct"].iloc[0])     # 4.6

# --- scalars stated in the report's executive summary ------------------------
# (computed in the document from the aggregate bundle; not exported to a CSV)
INP_POOLED = 0.93        # pooled 2015 to 2024 inpatient perforation ratio, %
OUT_SHARE = 63.5         # % of the appendicitis claim universe that is outpatient
OUT_PERF_SHARE = 95.6    # % of perforation-coded claims that are outpatient
SERVED_PER100K_2024 = 103.6
CI_INP, CI_PERF = -0.005, -0.006   # Concentration Index, ARC locked method

PERF_COST = float(COST_X.loc[COST_X.perf_lab == "Perforation", "mean_cost"].iloc[0])
NOCX_COST = float(COST_X.loc[COST_X.perf_lab == "No complication", "mean_cost"].iloc[0])
COST_RATIO = 2.3         # as printed in the report
PERF_LOS = float(LOS.loc[LOS.perf_lab.str.startswith("Perforation"), "mean_los"].iloc[0])
NOCX_LOS = float(LOS.loc[LOS.perf_lab == "No complication", "mean_los"].iloc[0])

SR = SRATE[SRATE.prov_name != "Unknown"].copy()
SR_HI = SR.nlargest(10, "rate_per100k")
SR_LO = SR.nsmallest(10, "rate_per100k")
BEST, WORST = float(SR.rate_per100k.max()), float(SR.rate_per100k.min())
SPREAD = 3.9             # best over worst, as the report prints it
JAVA = SR[SR.island == "Java"].sort_values("rate_per100k")
ISL_REPR = REPR[REPR["char"] == "Pulau"].sort_values("repr")

SOURCE = ("Source: BPJS Kesehatan JKN claims, one per cent household sample, "
          "2015 to 2024.")
WT = "Weighted to the national JKN membership."
UNWT = ("A ratio computed on in-sample claim counts, which uniform weighting does "
        "not change.")


# =============================================================================
# Figures. Drawn at slide scale. No matplotlib titles anywhere: the slide header
# carries the claim, which also avoids the tight_layout title-clipping trap.
# =============================================================================
def fig_two_measures():
    """The whole of argument 1 in one chart: the two ratios diverge after 2017."""
    fig, ax = plt.subplots(figsize=FULL)
    ax.axvspan(2014.6, 2016.5, color=LIGHT, alpha=0.55, zorder=0)
    ax.annotate("Hospital claims\nthinly covered\nbefore 2017", (2015.55, 9.6),
                ha="center", va="center", fontsize=14, color=SLATE, zorder=5)
    ax.plot(PY.yr, PY.perf_pct, marker="o", lw=2.6, color=GOLD, markersize=7,
            zorder=3)
    ax.plot(PIY.yr, PIY.perf_pct, marker="o", lw=2.6, color=RUST, markersize=7,
            zorder=4)
    for x, v in zip(PY.yr, PY.perf_pct):
        ax.annotate(f1(v), (x, v), xytext=(0, 12), textcoords="offset points",
                    ha="center", fontsize=14, color="#7A6224")
    for x, v in zip(PIY.yr, PIY.perf_pct):
        ax.annotate(f2(v), (x, v), xytext=(0, -18), textcoords="offset points",
                    ha="center", fontsize=14, color=RUST)
    ax.annotate("Counting every claim", (2024, float(PY.perf_pct.iloc[-1])),
                xytext=(-6, 26), textcoords="offset points", ha="right",
                fontsize=15, color="#7A6224", fontweight="bold")
    ax.annotate("Counting admissions only",
                (2024, float(PIY.perf_pct.iloc[-1])), xytext=(-6, 30),
                textcoords="offset points", ha="right", fontsize=15, color=RUST,
                fontweight="bold")
    ax.set_xticks(list(PY.yr))
    ax.set_xlim(2014.6, 2024.5)
    ax.set_ylim(-1.6, 14.2)
    ax.set_ylabel("Perforation ratio (%)")
    ax.set_xlabel("Year")
    fig.tight_layout()
    return svg(fig)


def fig_where_perf():
    """Where perforation-coded claims actually sit, against the claim universe."""
    fig, ax = plt.subplots(figsize=HALF)
    groups = ["All appendicitis\nclaims", "Perforation coded\nclaims"]
    outp = [OUT_SHARE, OUT_PERF_SHARE]
    inp = [100 - OUT_SHARE, 100 - OUT_PERF_SHARE]
    x = np.arange(2)
    b1 = ax.bar(x - 0.19, outp, 0.36, color=GOLD)
    b2 = ax.bar(x + 0.19, inp, 0.36, color=NAVY)
    barlabels(ax, b1, outp, f1)
    barlabels(ax, b2, inp, f1)
    ax.annotate("Outpatient", (x[0] - 0.19, outp[0]), xytext=(0, 34),
                textcoords="offset points", ha="center", fontsize=15,
                color="#7A6224", fontweight="bold")
    ax.annotate("Admitted", (x[0] + 0.19, inp[0]), xytext=(0, 34),
                textcoords="offset points", ha="center", fontsize=15,
                color=NAVY, fontweight="bold")
    ax.set_xticks(x)
    ax.set_xticklabels(groups)
    ax.set_ylim(0, 122)
    ax.set_ylabel("Per cent of claims")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_perf_counts():
    """The same point as a count: the clinically real events are a small subset."""
    fig, ax = plt.subplots(figsize=HALF)
    labs = ["Coded anywhere\nin hospital claims", "Occurring in an\nadmission"]
    vals = [CLM_PERF_N, INP_PERF_N]
    bars = ax.bar(labs, vals, color=[GOLD, RUST], width=0.56)
    zero_base(ax, vals, pad=0.26)
    barlabels(ax, bars, vals, thou)
    ax.set_ylabel("Perforation coded claims")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_inpatient_kpi():
    """The clean indicator. Pandemic shaded, since that is its only real movement."""
    fig, ax = plt.subplots(figsize=FULL)
    ax.axvspan(2019.5, 2021.5, color=GOLD, alpha=0.16, zorder=0)
    # kept low inside the band: the 2021 value label occupies the top of it
    ax.annotate("Pandemic", (2020.5, 0.26), ha="center", va="center",
                fontsize=15, color="#7A6224", fontweight="bold", zorder=5)
    ax.plot(PIY.yr, PIY.perf_pct, marker="o", lw=2.8, color=RUST, markersize=8,
            zorder=4)
    ax.axhline(INP_POOLED, color=SLATE, lw=1.6, ls=(0, (5, 4)), zorder=2)
    ax.annotate(f"Ten year average {f2(INP_POOLED)}", (2015.0, INP_POOLED),
                xytext=(0, 10), textcoords="offset points", ha="left",
                fontsize=14, color=SLATE)
    for x, v in zip(PIY.yr, PIY.perf_pct):
        ax.annotate(f2(v), (x, v), xytext=(0, 14), textcoords="offset points",
                    ha="center", fontsize=14, color=RUST)
    ax.set_xticks(list(PIY.yr))
    ax.set_xlim(2014.6, 2024.4)
    ax.set_ylim(0, 2.35)
    ax.set_ylabel("Perforation ratio in admissions (%)")
    ax.set_xlabel("Year")
    fig.tight_layout()
    return svg(fig)


def fig_cfr_year():
    """Case fatality corroborates the pandemic signal."""
    d = CFRY
    fig, ax = plt.subplots(figsize=HALF)
    bars = ax.bar(d.yr.astype(str), d.cfr, color=[
        RUST if y == 2021 else SLATE for y in d.yr], width=0.66)
    zero_base(ax, d.cfr, pad=0.24)
    barlabels(ax, bars, d.cfr, f2)
    ax.set_ylabel("Deaths in hospital, per 100 admissions")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_admit_share():
    """Admission share dips in the same years."""
    d = SURG
    fig, ax = plt.subplots(figsize=HALF)
    ax.plot(d.yr, d.pct_inp, marker="o", lw=2.6, color=NAVY, markersize=7)
    lo = d.loc[d.pct_inp.idxmin()]
    ax.annotate(f"{f1(lo.pct_inp)} in {int(lo.yr)}", (lo.yr, lo.pct_inp),
                xytext=(0, -26), textcoords="offset points", ha="center",
                fontsize=14, color=RUST, fontweight="bold")
    for x, v in zip(d.yr, d.pct_inp):
        if int(x) in (2015, 2024):
            ax.annotate(f1(v), (x, v), xytext=(0, 14),
                        textcoords="offset points", ha="center", fontsize=14,
                        color=NAVY)
    ax.set_xticks([2015, 2018, 2021, 2024])
    ax.set_ylim(0, 100)
    ax.set_ylabel("Per cent of served patients admitted")
    ax.set_xlabel("Year")
    fig.tight_layout()
    return svg(fig)


def _prov_bars(d, colour_map, xlab):
    fig, ax = plt.subplots(figsize=HALF)
    d = d.sort_values("rate_per100k")
    cols = [colour_map(r) for r in d.island]
    bars = ax.barh(d.prov_name, d.rate_per100k, color=cols, height=0.68)
    zero_base_x(ax, d.rate_per100k, pad=0.30)
    hbarlabels(ax, bars, d.rate_per100k, thou)
    ax.set_xlabel(xlab)
    ax.tick_params(axis="y", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_lowest():
    return _prov_bars(SR_LO, lambda i: NAVY if i == "Java" else RUST,
                      "Patients served per 100,000 members")


def fig_highest():
    return _prov_bars(SR_HI, lambda i: NAVY if i == "Java" else GREEN,
                      "Patients served per 100,000 members")


def fig_island_repr():
    """Representation against population share. 1.00 is parity."""
    d = ISL_REPR
    fig, ax = plt.subplots(figsize=HALF)
    cols = [RUST if v < 0.75 else SLATE for v in d.repr]
    bars = ax.barh(d.level, d.repr, color=cols, height=0.66)
    ax.axvline(1.0, color=NAVY, lw=1.8, ls=(0, (5, 4)))
    ax.annotate("Parity with\npopulation share", (1.0, -0.44), xytext=(8, 0),
                textcoords="offset points", ha="left", va="bottom", fontsize=14,
                color=NAVY)
    zero_base_x(ax, d.repr, pad=0.34)
    for b, v in zip(bars, d.repr):
        ax.text(b.get_width() - ax.get_xlim()[1] * 0.018,
                b.get_y() + b.get_height() / 2, f2(v), va="center", ha="right",
                fontsize=14, color="#FFFFFF", zorder=6)
    ax.set_xlabel("Share of patients divided by share of members")
    ax.tick_params(axis="y", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_java_spread():
    """The within-Java spread, which distance cannot explain."""
    d = JAVA
    fig, ax = plt.subplots(figsize=HALF)
    bars = ax.barh(d.prov_name, d.rate_per100k, color=NAVY, height=0.66)
    zero_base_x(ax, d.rate_per100k, pad=0.30)
    hbarlabels(ax, bars, d.rate_per100k, thou)
    ax.set_xlabel("Patients served per 100,000 members")
    ax.tick_params(axis="y", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_cost():
    d = COST_X.sort_values("mean_cost")
    fig, ax = plt.subplots(figsize=HALF)
    vals = (d.mean_cost / 1e6).tolist()
    bars = ax.bar(["No complication", "Perforation"], vals,
                  color=[SLATE, RUST], width=0.56)
    zero_base(ax, vals, pad=0.24)
    barlabels(ax, bars, vals, f1)
    ax.set_ylabel("Mean paid amount (Rp million)")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_los():
    fig, ax = plt.subplots(figsize=HALF)
    vals = [NOCX_LOS, PERF_LOS]
    bars = ax.bar(["No complication", "Perforation"], vals,
                  color=[SLATE, RUST], width=0.56)
    zero_base(ax, vals, pad=0.24)
    barlabels(ax, bars, vals, f1)
    ax.set_ylabel("Mean nights in hospital")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


# ---- appendix figures -------------------------------------------------------
def fig_flow():
    d = FLOW
    labs = [str(v) for v in d.iloc[:, 0]]
    vals = [float(v) for v in d.iloc[:, 1]]
    wrap = ["Members in the\nhousehold sample",
            "With any hospital\nclaim, 2015 to 2024",
            "Appendicitis coded in\nhospital care",
            "Appendicitis coded in\nprimary care",
            "Patients studied\n(either setting)"]
    fig, ax = plt.subplots(figsize=FULL)
    bars = ax.bar(wrap, vals, color=[LIGHT, SLATE, NAVY, GOLD, RUST], width=0.6)
    ax.set_yscale("log")
    ax.set_ylim(3e3, 1.1e7)
    for b, v in zip(bars, vals):
        ax.text(b.get_x() + b.get_width() / 2, v * 1.25, thou(v), ha="center",
                va="bottom", fontsize=14, color="#1F2937")
    ax.set_ylabel("People in the sample (log scale)")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_type_mix():
    d = TYPE.sort_values("pct_w", ascending=True)
    short = {"Acute appendicitis (K35)": "Acute (K35)",
             "Unspecified appendicitis (K37)": "Unspecified (K37)",
             "Other appendicitis (K36)": "Other (K36)"}
    fig, ax = plt.subplots(figsize=HALF)
    bars = ax.barh([short[g] for g in d.grp], d.pct_w,
                   color=[GOLD, SLATE, NAVY], height=0.6)
    zero_base_x(ax, d.pct_w, pad=0.26)
    hbarlabels(ax, bars, d.pct_w, f1)
    ax.set_xlabel("Per cent of patients, weighted")
    ax.tick_params(axis="y", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_age_sex():
    # The age band labels in the source table use an en dash, which ARC house
    # rules ban outright. Relabel here in the builder, never in the built HTML.
    AGE_LABELS = {"<15": "Under 15", "15–24": "15 to 24",
                  "25–44": "25 to 44", "45–59": "45 to 59",
                  "≥60": "60 and over"}
    d = AGESEX.copy()
    d["band"] = d.age_kat.map(AGE_LABELS)
    if d.band.isna().any():
        raise SystemExit(f"unmapped age band: {sorted(set(d.age_kat))}")
    order = [AGE_LABELS[k] for k in ["<15", "15–24", "25–44",
                                     "45–59", "≥60"]
             if AGE_LABELS[k] in set(d.band)]
    fig, ax = plt.subplots(figsize=HALF)
    for sex, col, sign in (("Male", NAVY, -1), ("Female", GOLD, 1)):
        sub = d[d.sex_lab == sex].set_index("band").reindex(order)
        ax.barh(order, sign * sub.n.values / 1000, color=col, height=0.62)
    ax.axvline(0, color="#FFFFFF", lw=1.2)
    ax.annotate("Male", (-330, 4.32), fontsize=15, color=NAVY,
                fontweight="bold", ha="center")
    ax.annotate("Female", (330, 4.32), fontsize=15, color="#7A6224",
                fontweight="bold", ha="center")
    ax.set_xlim(-470, 470)
    ax.set_ylim(-0.6, 4.9)
    ax.set_xticks([-400, -200, 0, 200, 400])
    ax.set_xticklabels(["400", "200", "0", "200", "400"])
    ax.set_xlabel("Patients served, thousands (weighted)")
    ax.tick_params(axis="y", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_comorbid():
    d = CMB.copy()
    d["lab"] = d.n_komorbid.map({"0": "None", "1": "One", "2": "Two",
                                 "3+": "Three or more"})
    fig, ax = plt.subplots(figsize=HALF)
    bars = ax.bar(d.lab, d.pct, color=[SLATE, NAVY, GOLD, RUST], width=0.6)
    zero_base(ax, d.pct, pad=0.22)
    barlabels(ax, bars, d.pct, f1)
    ax.set_ylabel("Per cent of patients")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_pbi():
    d = PBI.copy()
    d["lab"] = d.pbi.map({"PBI (Subsidised)": "Subsidised\nmembers",
                          "Non-PBI": "Contributing\nmembers"})
    fig, ax = plt.subplots(figsize=HALF)
    bars = ax.bar(d.lab, d.perf_pct, color=[SLATE, SLATE], width=0.5)
    zero_base(ax, d.perf_pct, pad=0.30)
    barlabels(ax, bars, d.perf_pct, f1)
    ax.set_ylabel("Perforation coded claims (%)")
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


def fig_referral():
    d = REFRATE
    fig, ax = plt.subplots(figsize=HALF)
    ax.plot(d.yr, d.pct_via_fktp, marker="o", lw=2.6, color=NAVY, markersize=7)
    for x, v in zip(d.yr, d.pct_via_fktp):
        # 2017 sits on the steep rise, so its label goes left of the marker
        # rather than above it, where the line would cross it
        if int(x) == 2017:
            ax.annotate(f1(v), (x, v), xytext=(-10, 10),
                        textcoords="offset points", ha="right", fontsize=14,
                        color=NAVY)
        elif int(x) in (2021, 2024):
            ax.annotate(f1(v), (x, v), xytext=(0, 14),
                        textcoords="offset points", ha="center", fontsize=14,
                        color=NAVY)
    ax.set_xticks([2015, 2018, 2021, 2024])
    ax.set_ylim(0, 60)
    ax.set_ylabel("Per cent arriving with a referral")
    ax.set_xlabel("Year")
    fig.tight_layout()
    return svg(fig)


def fig_growth():
    d = PREV
    fig, ax = plt.subplots(figsize=HALF)
    bars = ax.bar(d.yr.astype(str), d.wt_pts / 1000, color=NAVY, width=0.66)
    zero_base(ax, d.wt_pts / 1000, pad=0.22)
    for b, v, r in zip(bars, d.wt_pts / 1000, d.raw_pts):
        if int(r) in (int(d.raw_pts.iloc[0]), int(d.raw_pts.iloc[-1])):
            ax.text(b.get_x() + b.get_width() / 2, v + 14, thou(v), ha="center",
                    va="bottom", fontsize=14, color="#1F2937")
    ax.set_ylabel("Patients served, thousands (weighted)")
    ax.set_xticks(range(len(d)))
    ax.set_xticklabels([str(y) if i % 2 == 0 else ""
                        for i, y in enumerate(d.yr)])
    ax.tick_params(axis="x", length=0)
    fig.tight_layout()
    return svg(fig)


# =============================================================================
# The deck
# =============================================================================
deck = Deck(title="NCD-T-03. Appendicitis and appendiceal perforation in JKN "
                  "Indonesia, 2015 to 2024",
            out_path=HERE / "Appendix_Perforation_JKN_Slides.html")
slide, F, card = deck.slide, deck.F, deck.card

# ---- 1. Title ---------------------------------------------------------------
slide("", "", layout="title", cls="title",
      body=('<div class="tcode">NCD-T-03</div>'
            '<h1>Appendicitis and appendiceal perforation in Indonesia, 2015 to '
            '2024</h1>'
            '<div class="tsub">Whether a ruptured appendix can be used to measure '
            'access to emergency surgery, and where the access gap actually '
            'sits.</div>'
            '<div class="trule"></div>'
            f'<div class="tmeta">Non Communicable Disease Centre &nbsp;·&nbsp; '
            f'{thou(COHORT_RAW)} patients in the household sample, '
            f'{thou(SERVED_WT)} served nationally</div>'))

# ---- 2. THE ANSWER ----------------------------------------------------------
slide("The answer",
      "The perforation indicator cannot be published as it stands, and the access "
      "failure it was built to find sits upstream of rupture",
      layout="answer",
      body=('<div class="lede">A perforated appendix is the classic sign that '
            'surgery came too late, so it is the right thing to measure. But the '
            'ratio in common use counts every appendicitis claim, and '
            f'{f1(OUT_PERF_SHARE)} per cent of the claims that carry a perforation '
            'code are outpatient visits, where a ruptured appendix cannot be '
            'treated. That ratio has risen since 2017 while the clinically valid '
            'one, computed on admissions, has fallen. Corrected, perforation runs '
            f'at {f2(INP_POOLED)} per cent of admissions and moved only when the '
            'pandemic delayed care. The failure worth acting on is earlier in the '
            'pathway: reaching hospital care for appendicitis at all is almost four '
            'times more likely in the best served province than the worst, and the '
            'gap does not follow distance.</div>'
            '<div class="cards c3">'
            + card("Argument 1", RUST,
                   "The indicator in common use is not measuring perforation",
                   f"{f1(OUT_PERF_SHARE)} per cent of perforation coded claims are "
                   "outpatient visits. Counting every claim, the ratio rose from "
                   f"{f1(CLM_2017)} to {f1(CLM_2024)} per cent since 2017; counting "
                   f"admissions it fell from {f2(INP_2017)} to {f2(INP_2024)}. Two "
                   "answers, opposite directions.")
            + card("Argument 2", NAVY,
                   "Counted on admissions the indicator behaves, and the pandemic "
                   "proves it works",
                   f"It sits at {f2(INP_POOLED)} per cent across the decade and "
                   f"reached {f2(INP_2021)} per cent in 2021, when deaths in "
                   "hospital and the share of patients admitted moved with it. A "
                   "real access shock was visible.")
            + card("Argument 3", GOLD,
                   "The measurable access gap is in who reaches hospital at all",
                   f"Provinces range from {thou(BEST)} to {thou(WORST)} patients "
                   "served per 100,000 members. Maluku and Papua are served at "
                   f"{f2(float(ISL_REPR.repr.iloc[0]))} times their population "
                   "share, yet East Java sits near the bottom too, so distance is "
                   "not the whole story.")
            + '</div>'),
      src="t02_perf_year.csv, t02a_perf_inp_year.csv, t13_served_rate.csv, "
          "t39_repr_index.csv, report executive summary",
      foot=f"{SOURCE} Claims describe care that was delivered, not how much illness "
           "exists in the population.")

# ---- Argument 1 -------------------------------------------------------------
A1 = "1. The indicator is not measuring perforation"

slide(A1,
      "The headline ratio and the clinical one have moved in opposite directions "
      "since 2017",
      figs=[F(fig_two_measures(),
              "Unit of analysis: one appendicitis claim for the upper line, one "
              "inpatient episode for the lower line. Hospital claims are thinly "
              f"covered before 2017, so the first two years are unreliable. {UNWT}")],
      layout="full",
      src="t02_perf_year.csv, t02a_perf_inp_year.csv",
      foot="Whichever line is quoted decides whether Indonesia reports emergency "
           "surgical access as deteriorating or improving, so the choice of "
           "denominator is a policy decision, not a technical one.")

slide(A1,
      "Nineteen of every twenty perforation coded claims sit in outpatient care, "
      "where a ruptured appendix cannot be managed",
      figs=[F(fig_where_perf(),
              "Unit of analysis: one appendicitis claim. Outpatient and admitted "
              f"shares sum to 100 within each group. {UNWT}"),
            F(fig_perf_counts(),
              "Unit of analysis: one appendicitis claim carrying a perforation or "
              "peritonitis code, counted in the sample rather than projected.")],
      src="t02_perf_year.csv, t02a_perf_inp_year.csv, report executive summary",
      foot="A perforated appendix is treated by admission and an operation, so a "
           "perforation code on a clinic visit is a record of a diagnosis being "
           "carried forward, not of a rupture being treated that day.")

# ---- Argument 2 -------------------------------------------------------------
A2 = "2. Counted on admissions, the indicator behaves"

slide(A2,
      f"Restricted to admissions, perforation runs below one per cent and its only "
      f"real movement is the pandemic",
      figs=[F(fig_inpatient_kpi(),
              "Unit of analysis: one inpatient episode for appendicitis. The "
              "dashed line is the pooled ten year ratio. Hospital claims are thinly "
              f"covered before 2017. {UNWT}")],
      layout="full",
      src="t02a_perf_inp_year.csv, report executive summary",
      foot=f"A ratio near {f2(INP_POOLED)} per cent that doubles in a year of "
           "suppressed care seeking and then returns is the behaviour of a working "
           "access indicator, which is the strongest argument for adopting this "
           "denominator rather than the other one.")

slide(A2,
      "Two independent measures moved in the same years, which is what a genuine "
      "access shock looks like",
      figs=[F(fig_cfr_year(),
              "Unit of analysis: one inpatient episode for appendicitis. Deaths "
              "recorded during the admission. Years before 2017 are omitted because "
              "hospital claims are thinly covered."),
            F(fig_admit_share(),
              "Unit of analysis: one patient served in the year. The share who "
              "reached an admission rather than being seen only as an outpatient.")],
      src="t30_cfr_year.csv, t29_surg_access.csv",
      foot="Deaths in hospital more than doubled in 2021 and the share of patients "
           "reaching an admission fell to its lowest point in 2020, so the "
           "perforation signal in those years is corroborated rather than isolated.")

# ---- Argument 3 -------------------------------------------------------------
A3 = "3. The measurable gap is in reaching hospital at all"

slide(A3,
      "Reaching hospital care for appendicitis is almost four times more likely in "
      "the best served province than in the worst",
      figs=[F(fig_lowest(),
              "Unit of analysis: patients served per 100,000 provincial JKN "
              f"members. Ten lowest provinces. Java shown in dark blue. {WT}"),
            F(fig_highest(),
              "Unit of analysis: patients served per 100,000 provincial JKN "
              f"members. Ten highest provinces. Java shown in dark blue. {WT}")],
      src="t13_served_rate.csv",
      foot="Because the denominator is the whole provincial membership rather than "
           "the patients already treated, this ratio describes access to the "
           "service rather than how common the disease is.")

slide(A3,
      "Distance does not explain the gap: Kalimantan holds both the best and the "
      "worst served provinces, and East Java sits near the bottom",
      figs=[F(fig_island_repr(),
              "Unit of analysis: share of patients served divided by share of JKN "
              f"members, by island group. A value of 1.00 is parity. {WT}"),
            F(fig_java_spread(),
              "Unit of analysis: patients served per 100,000 provincial JKN "
              f"members, Java only. {WT}")],
      src="t39_repr_index.csv, t13_served_rate.csv",
      foot="Maluku and Papua are genuinely under served, but the spread inside Java "
           "is almost as wide as the spread between islands, so building surgical "
           "capacity in remote provinces would address only part of the gap.")

slide(A3,
      "When an appendix does rupture it costs 2.3 times as much and holds a bed "
      "almost two nights longer",
      figs=[F(fig_cost(),
              "Unit of analysis: one inpatient episode for appendicitis. Mean "
              "verified paid amount, not adjusted for inflation."),
            F(fig_los(),
              "Unit of analysis: one inpatient episode with a recorded stay. "
              "Perforation cases number 49, so the difference is indicative rather "
              "than precise.")],
      src="t08_cost_excess.csv, t19_los_perf.csv",
      foot=f"At {rp(PERF_COST)} against {rp(NOCX_COST)} per admission, every "
           "prevented rupture returns roughly the cost of a second routine "
           "operation, which is the budget argument for acting on access.")

# ---- What follows -----------------------------------------------------------
slide("What follows",
      "Correct the indicator before it is published, and monitor the access gap "
      "that can already be measured",
      layout="cards",
      body=('<div class="cards c2">'
            + card("Do first", RUST,
                   "Define the perforation ratio on admissions, not on all claims",
                   "The two denominators give opposite trends. Publishing the "
                   "claim level figure as a quality indicator would tell provinces "
                   "that emergency surgical access is collapsing when the clinical "
                   "measure says it held.")
            + card("Do first", NAVY,
                   "Record the full diagnosis code on the primary diagnosis field",
                   "Perforation can only be read from the secondary diagnosis "
                   "because the primary diagnosis is held at three characters, so "
                   "the ratio depends on how completely a second code is entered "
                   "and is a lower bound wherever coding is thin.")
            + card("Then", GOLD,
                   "Use patients served per 100,000 members as the access measure "
                   "that works today",
                   f"It is available now, it separates the best province "
                   f"({thou(BEST)}) from the worst ({thou(WORST)}) by a factor of "
                   f"{f1(SPREAD)}, and unlike the perforation ratio it is not "
                   "sensitive to secondary diagnosis coding.")
            + card("Then", GREEN,
                   "Ask why dense provinces serve so few before funding remote "
                   "capacity",
                   "East Java and Central Java are among the most hospital dense "
                   "provinces and sit near the bottom of the served rate, so the "
                   "explanation is unlikely to be surgical capacity alone and "
                   "should be established before money is committed.")
            + '</div>'),
      src="t02a_perf_inp_year.csv, t13_served_rate.csv",
      foot=f"{SOURCE} A companion analysis of surgical workforce and theatre "
           "capacity would test whether the low served provinces lack supply or "
           "lack referral.")

# ---- APPENDIX ---------------------------------------------------------------
slide("", "Appendix", layout="divider", cls="divider",
      body=('<div class="rule"></div>'
            '<div class="dvsub">How the patients were identified, what perforation '
            'is read from and why it is a lower bound, the differences that did not '
            'appear, and the table behind every figure.</div>'))

slide("Appendix",
      f"The study covers {thou(COHORT_RAW)} patients drawn from a one per cent "
      "household sample of members",
      figs=[F(fig_flow(),
              "Unit of analysis: one person in the sample. Counts are in sample, "
              "not projected. The two middle bars overlap because a patient may "
              "appear in both settings, so they do not sum to the final bar.")],
      layout="full",
      src="t00_cohort_flow.csv",
      foot="Appendicitis is identified from acute (K35), other (K36) and "
           "unspecified (K37) appendicitis codes in the admission, primary or "
           "secondary diagnosis. No patient fell outside these three groups, so no "
           "unclassified category was needed.")

slide("Appendix",
      "Perforation is read from the secondary diagnosis, so every ratio here is a "
      "lower bound",
      figs=[F(fig_type_mix(),
              "Unit of analysis: one patient, classified once by the most specific "
              f"appendicitis code recorded. {WT}"),
            F(fig_referral(),
              "Unit of analysis: one hospital claim. The share arriving with a "
              "referral from primary care rather than directly.")],
      src="t01_strata_type.csv, t24_referral_rate.csv",
      foot="Perforation is flagged by generalised peritonitis (K35.2), localised "
           "peritonitis or abscess (K35.3), or peritonitis (K65) in the secondary "
           "diagnosis, because the primary diagnosis is recorded only to three "
           "characters. It is an administrative marker, not a confirmed operative "
           "finding, and incomplete second codes push the ratio down. The referral "
           "share shows the same sensitivity to recording: it is near zero until "
           "2018 and then settles near 40 per cent, a discontinuity that follows "
           "when hospital claims became well covered.")

slide("Appendix",
      "Socio economic differences in perforation are absent in these data, and the "
      "entry pathway comparison cannot be made at all",
      figs=[F(fig_pbi(),
              "Unit of analysis: one appendicitis claim. Subsidised members are "
              "those whose contributions are paid by government."),
            F(fig_growth(),
              "Unit of analysis: one patient served in the year, projected to the "
              f"national membership. {WT}")],
      src="t07b_perf_pbi.csv, t09_prev_year.csv, report Concentration Index table",
      foot=f"Perforation is identical between subsidised and contributing members, "
           f"and the concentration index is {CI_PERF:.3f} for perforation and "
           f"{CI_INP:.3f} for admission, both effectively zero. Comparing perforation "
           "by entry pathway is not possible: only 179 admissions arrived through a "
           "primary care referral, carrying no perforation events.")

slide("Appendix",
      "Served patients are young, more often female, and rarely carry another "
      "condition",
      figs=[F(fig_age_sex(),
              "Unit of analysis: one patient served across 2015 to 2024, projected "
              f"to the national membership. {WT}"),
            F(fig_comorbid(),
              "Unit of analysis: one patient. Count of the eight co-occurring "
              "conditions examined, recorded on any claim for that patient.")],
      src="t14_age_sex.csv, t32_comorbid_count.csv, t39_repr_index.csv",
      foot="People aged 15 to 24 appear at 1.59 times their share of membership and "
           "those aged 60 and over at 0.44 times, which matches the known age "
           f"pattern of appendicitis. {f1(float(CMB[CMB.n_komorbid == '0'].pct.iloc[0]))} "
           "per cent of patients carry none of the eight conditions examined.")

# ---- generated mapping ------------------------------------------------------
deck.mapping_slide(
    kicker="Appendix",
    foot="The companion report carries each of these tables in full, alongside the "
         "definitions and the complete limitations.")


if __name__ == "__main__":
    dest = Path(sys.argv[1]) if len(sys.argv) > 1 else deck.out_path
    deck.write(dest)
    print()
    print_register_scan(register_scan(dest, verbose=True))
