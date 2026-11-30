# Writes arc_report.css: the ARC flagship look for R Markdown html_document reports (toc_float layout).
# The ARC logo is inlined as a data URI so the knitted HTML stays self-contained.
# Usage: python3 build_css.py   (run after editing the CSS body below)
import base64, pathlib
here = pathlib.Path(__file__).resolve().parent
logo = "data:image/png;base64," + base64.b64encode((here / "arc-logo.png").read_bytes()).decode()
css = r"""/* ARC report style for R Markdown (flagship look). Titles Georgia, body Arial, square corners,
   colour carried by full bands, uniform borders or dots, never a one-sided border.
   Centre colour: set the four variables below from the work code (same mapping as the decks):
     navy   HSS NCD CRS   --theme #1E3A5F  --theme-dk #12263F  --tint #7FA8C9
     maroon HFN MNC       --theme #6E1A34  --theme-dk #3A0C1C  --tint #C4899C
     teal   INF GSC       --theme #1F5E6B  --theme-dk #0C3038  --tint #7FB6BF
     ochre  AGE MNT       --theme #8F6418  --theme-dk #4E360C  --tint #D9B26A
   Built from arc-brain/templates/arc-rmd/build_css.py. */
:root{--theme:#1E3A5F;--theme-dk:#12263F;--tint:#7FA8C9;--accent:#E5C07B;
      --ink:#1D2B36;--ink2:#173955;--muted:#6b7280;--rule:#d9dde5;--box:#bfccd4;--paper-bg:#e9edf1;--band:#eef3f5}

/* page: grey desk, white paper column */
body{background:var(--paper-bg);color:var(--ink);font:14px/1.55 Arial,Helvetica,sans-serif}
.main-container{max-width:1280px;margin:18px auto 40px}
.toc-content,.main-container>.section,body:not(:has(#TOC)) .main-container{background:#fff;padding:0 48px 36px!important}
.main-container *,#TOC,#TOC *{border-radius:0!important}
a{color:var(--theme)}a:hover{color:var(--theme-dk)}
p,li{overflow-wrap:break-word}

/* cover: logo strip on white, then a dark band with kicker, title, subtitle and date */
#header{position:relative;display:flex;flex-direction:column;margin:0 -48px 30px;padding:0 48px 26px;
        background:var(--theme-dk);color:#fff}
#header::before{content:"";order:-2;display:block;height:72px;margin:0 -48px 26px;
        background:#fff url(@LOGO@) no-repeat 48px center/auto 40px}
#header .btn-group{position:absolute;right:48px;top:20px}
#header h4.author{order:-1;margin:0 0 10px;font:700 11px/1.4 Arial;letter-spacing:1px;text-transform:uppercase;color:var(--accent)}
#header h1.title{margin:0;font:700 34px/1.15 Georgia,serif;color:#fff;text-wrap:balance}
#header h3.subtitle{margin:12px 0 0;font:400 17px/1.4 Georgia,serif;color:#dfe7ef}
#header h4.date{margin:16px 0 0;font:12px/1.4 Arial;color:#b9c6d4}

/* headings: each top section opens like a flagship page, a full-width rule then a Georgia title */
h1,h2,h3,h4,h5{color:var(--ink)}
.toc-content h1,.main-container>.section>h1{font:400 28px/1.15 Georgia,serif;margin:52px 0 14px;padding-top:18px;border-top:3px solid var(--theme-dk)}
h1 .header-section-number,h2 .header-section-number{color:var(--theme)}
h2{font:400 21px/1.25 Georgia,serif;margin:30px 0 10px}
h3{font:700 15px/1.3 Arial;color:var(--ink2);margin:22px 0 8px}
h4{font:700 13.5px/1.3 Arial;color:var(--ink2);margin:18px 0 6px}
h5{font:700 12.5px/1.3 Arial;color:var(--ink2)}

/* boxes */
.domain-box{background:var(--theme-dk);color:#fff;padding:10px 16px;margin:24px 0 0;font:700 13px/1.5 Arial;letter-spacing:.2px}
.domain-box b,.domain-box strong{color:var(--accent)}
.domain-sub{border:1px solid var(--box);border-top:0;background:#fff;padding:11px 16px;margin:0 0 20px;font:13px/1.6 Arial;color:var(--ink)}
.domain-sub b,.domain-sub strong{color:var(--theme)}
.ktr-box{background:#e8eef5;border:1px solid #c9d6e3;padding:12px 16px;margin:8px 0 20px;font:13.5px/1.6 Arial;color:var(--ink)}
.ktr-box b,.ktr-box strong{color:var(--theme-dk)}
.warn-box{background:#faf6ec;border:1px solid #e2d3ae;padding:11px 16px;margin:8px 0 20px;font:13px/1.6 Arial;color:var(--ink)}
.warn-box b,.warn-box strong{color:#7a5a12}
.sens-box,.data-box,.def-box{border:1px solid var(--box);background:transparent;padding:11px 16px;margin:8px 0 20px;font:12.5px/1.6 Arial;color:var(--ink2)}
.sens-box b,.data-box b,.def-box b{color:var(--ink2)}
.def-title{font:700 13px/1.3 Arial;color:var(--theme);margin:0 0 6px;padding-bottom:5px;border-bottom:1px solid var(--rule)}
blockquote{border:1px solid var(--box)!important;background:#f5f7f8;padding:10px 16px;margin:12px 0;color:var(--ink);font-size:14px}
.hl-box{background:var(--theme-dk);color:#fff;padding:14px 18px;margin:12px 0 22px;font:13.5px/1.6 Arial}
.hl-box b,.hl-box strong{color:var(--accent)}
.hl-box .big,.big-num{font:400 26px/1.1 Georgia,serif;color:#fff}

/* tables: caption-like title on the left, dark header row, light zebra */
table{font-size:12.5px}
.table{font-size:12.5px}
.table>thead>tr>th{background:var(--ink);color:#fff;border:0;text-align:left;vertical-align:bottom}
.table>tbody>tr:nth-child(even){background:#f7f8fa}
.table>tbody>tr>td{border-top:1px solid #e3e6eb}
.gt_table{font-family:Arial,Helvetica,sans-serif!important}
.gt_heading,.gt_title,.gt_subtitle{background:#fff!important;text-align:left!important}
.gt_title{font:700 13px/1.35 Arial!important;color:var(--ink2)!important;padding:6px 0 2px!important}
.gt_subtitle{font:12px/1.35 Arial!important;color:var(--muted)!important;padding:0 0 6px!important}
.gt_col_heading,.gt_column_spanner{background:var(--ink)!important;color:#fff!important;font-weight:700!important;vertical-align:bottom!important}
.gt_sourcenote,.gt_footnote{font:11px/1.4 Arial!important;color:#354e60!important;background:#f5f7f8!important}
.caption,figcaption,p.caption{font:12px/1.45 Arial;color:var(--muted);text-align:left}

/* tabs: a full-width underline marks the active tab */
.nav-tabs,.nav-pills{border-bottom:1px solid var(--rule);margin:10px 0 18px}
.nav-tabs>li>a,.nav-pills>li>a{border:0!important;background:transparent!important;color:#4b5563;font:700 12.5px/1.3 Arial;padding:8px 12px;margin:0}
.nav-tabs>li>a:hover,.nav-pills>li>a:hover{color:var(--theme-dk)}
.nav-tabs>li.active>a,.nav-tabs>li.active>a:hover,.nav-tabs>li.active>a:focus,
.nav-pills>li.active>a,.nav-pills>li.active>a:hover,.nav-pills>li.active>a:focus{color:var(--theme-dk)!important;box-shadow:inset 0 -2px 0 var(--theme-dk)}

/* contents panel */
#TOC{background:#fff;border:1px solid var(--rule);font:12.5px/1.4 Arial;margin-top:0}
#TOC .list-group-item{border-color:#eef0f3;color:var(--ink);padding:7px 12px}
#TOC .list-group-item.active,#TOC .list-group-item.active:hover,#TOC .list-group-item.active:focus{background:var(--theme-dk);border-color:var(--theme-dk);color:#fff}
.tocify-subheader .list-group-item{padding-left:22px;font-size:12px}

/* code */
pre,code{font-size:12px}pre{background:#f6f7f9;border:1px solid var(--rule)}
.btn-default{font:12px Arial;border-color:var(--box);color:var(--ink2);background:#fff}
#header .btn-default{background:#fff}

/* closing rail with the ARC logo */
.toc-content::after,body:not(:has(#TOC)) .main-container::after{content:"";display:block;height:46px;margin-top:40px;border-top:1px solid var(--rule);
        background:url(@LOGO@) no-repeat left 14px/auto 22px}

@media (max-width:767px){.toc-content{padding:0 16px 24px}#header{margin:0 -16px 24px;padding:0 16px 22px}
  #header::before{margin:0 -16px 20px;background-position:16px center}#header .btn-group{right:16px}
  #header h1.title{font-size:26px}.toc-content h1{font-size:23px}}
@media print{body{background:#fff}#TOC,.tocify,.btn-group,.code-folding-btn{display:none!important}
  .toc-content{width:100%!important;padding:0}html,body,body *{-webkit-print-color-adjust:exact!important;print-color-adjust:exact!important}}
"""
(here / "arc_report.css").write_text(css.replace("@LOGO@", logo))
print("wrote", here / "arc_report.css", len(css), "chars + logo")

# ---- Quarto (qmd, html format) overlay, used with the existing theme [default, arc-report.scss] ----
qcss = r"""/* ARC report style for Quarto html (flagship look), layered after the theme.
   Centre colour: same four variables and mapping as arc_report.css. Built from build_css.py. */
:root{--theme:#1E3A5F;--theme-dk:#12263F;--tint:#7FA8C9;--accent:#E5C07B;
      --ink:#1D2B36;--ink2:#173955;--muted:#6b7280;--rule:#d9dde5;--box:#bfccd4;--paper-bg:#e9edf1}
body{background:var(--paper-bg);color:var(--ink);font-family:Arial,Helvetica,sans-serif}
main.content{background:#fff;padding:0 44px 36px!important;margin-top:18px;margin-bottom:40px}
/* house type size (PI 14 Oct 2026): body 11 pt, tables 9 pt; chart text stays 12 pt */
main.content p,main.content li,main.content dd,main.content dt{font-size:11pt;line-height:1.6}
main.content :is(.domain-box,.domain-sub,.data-box,.def-box,.ktr-box,.warn-box,.sens-box,.hl-box,.peta-pilar,.big-num,table,figcaption,.quarto-float-caption,.callout) :is(p,li){font-size:inherit;line-height:inherit}
main.content *,#TOC,#TOC *{border-radius:0!important}
a{color:var(--theme)}

/* cover: logo strip, then a dark band; author and date become the kicker line */
#title-block-header{display:flex;flex-direction:column;margin:0 -44px 30px!important;padding:0 44px 26px;background:var(--theme-dk);color:#fff}
#title-block-header::before{content:"";order:-2;display:block;height:72px;margin:0 -44px 26px;
        background:#fff url(@LOGO@) no-repeat 44px center/auto 40px}
#title-block-header .quarto-title-meta{order:-1;display:flex;flex-wrap:wrap;gap:4px 18px;margin:0 0 10px;padding:0}
#title-block-header .quarto-title-meta-heading{display:none}
#title-block-header .quarto-title-meta-contents,#title-block-header .quarto-title-meta-contents p{margin:0;font:700 9pt/1.4 Arial;letter-spacing:1px;text-transform:uppercase;color:var(--accent)}
#title-block-header h1.title{margin:0;font:700 26pt/1.15 Georgia,serif;color:#fff;text-wrap:balance;border:0}
#title-block-header .code-tools-button{color:#fff!important;border:1px solid rgba(255,255,255,.55)!important;background:transparent!important;font:700 9pt/1.3 Arial}
#title-block-header .subtitle{margin:12px 0 0;font:400 13pt/1.4 Georgia,serif;color:#dfe7ef}

/* headings */
main.content h1:not(.title){font:400 21pt/1.15 Georgia,serif;color:var(--ink);margin:52px 0 14px;padding:18px 0 0;border:0;border-top:3px solid var(--theme-dk)}
main.content h2{font:400 16pt/1.25 Georgia,serif;color:var(--ink);margin:30px 0 10px;border:0}
main.content h3{font:700 12.5pt/1.3 Arial;color:var(--ink2);margin:24px 0 8px}
main.content h4{font:700 11pt/1.3 Arial;color:var(--ink2)}
.header-section-number{color:var(--theme)}

/* boxes: uniform border, square, label chip kept */
.data-box,.def-box,.ktr-box,.warn-box,.peta-pilar{border:1px solid var(--box)!important;background:#fff!important;padding:11px 16px!important;font-size:10.5pt!important;line-height:1.55!important;color:var(--ink)}
.ktr-box{background:#e8eef5!important;border-color:#c9d6e3!important}
.warn-box{background:#faf6ec!important;border-color:#e2d3ae!important}
.data-box::before,.def-box::before,.ktr-box::before,.warn-box::before{border-radius:0!important;letter-spacing:1px}
.data-box::before{background:var(--theme)!important}.def-box::before{background:var(--ink2)!important}
.ktr-box::before{background:var(--theme-dk)!important}.warn-box::before{background:#7a5a12!important}
.data-box b,.def-box b,.ktr-box b{color:var(--theme-dk)}.warn-box b{color:#7a5a12}
.unit,.peta-pilar a.pill{border-radius:0!important;background:#eef3f5!important;border-color:var(--box)!important;color:var(--ink2)!important}
.peta-pilar a.pill:hover{background:var(--theme-dk)!important;color:#fff!important}
.peta-pilar .hd{color:var(--ink)}
.big-num{border:1px solid var(--box)!important;padding:12px 14px!important}
.big-num .v{font:400 26px/1.08 Georgia,serif!important;color:var(--theme-dk)}
.big-num.decline .v{color:#8f3b17}.big-num.grey .v{color:var(--muted)}
.big-num .l{font:9.5pt/1.4 Arial!important;color:var(--ink)!important}

/* tables: dark header row, light zebra, caption on the left */
main.content table{font-size:9pt}
main.content table :is(td,th){font-size:9pt}   /* on the cells too: gt and gtsummary tables carry their own size (NCD-D-04, 15 Oct) */
main.content table thead th{background:var(--ink)!important;color:#fff!important;text-align:left;vertical-align:bottom;border:0!important;font-weight:700}
main.content .table-striped{--bs-table-striped-bg:#f7f8fa}
main.content table td{border-bottom:1px solid #e3e6eb}
/* every table scrolls in its own box (PI 14 Oct 2026): wider than the column -> sideways, taller than 70% of
   the screen -> down inside the box, the header row stays in view. Small tables look as before. */
main.content :is(div,figure):has(> table){max-height:70vh;overflow:auto}
main.content section > table{display:block;max-height:70vh;overflow:auto}
main.content table thead th{position:sticky;top:0;z-index:2}
caption,.quarto-float-caption,figcaption{font:9.5pt/1.45 Arial;color:var(--muted);text-align:left}
.tblnote{font:8.5pt/1.45 Arial;color:#354e60}

/* contents panel: a white boxed list like the R Markdown floating contents (heart-failure look) */
nav#TOC{background:#fff;border:1px solid var(--rule);padding:0!important;margin-top:18px;font:10pt/1.4 Arial}
nav#TOC #toc-title{font:700 8.5pt/1.4 Arial;letter-spacing:1px;text-transform:uppercase;color:var(--muted);margin:0;padding:9px 12px;border-bottom:1px solid #eef0f3}
nav#TOC ul{padding-left:0!important;margin:0!important;border-left:0!important}
nav#TOC li{list-style:none}
nav#TOC .nav-link{display:block;padding:7px 12px!important;margin:0!important;border:0!important;border-bottom:1px solid #eef0f3!important;color:var(--ink)!important;font:10pt/1.4 Arial}
nav#TOC ul ul .nav-link{padding-left:24px!important;font-size:9.5pt}
nav#TOC ul ul ul .nav-link{padding-left:36px!important}
nav#TOC .nav-link:hover{background:#f3f5f8}
nav#TOC .nav-link.active{background:var(--theme-dk)!important;color:#fff!important;font-weight:400}
nav#TOC .nav-link.active .header-section-number{color:#fff}

/* section banners and boxes carried over from the R Markdown look */
.domain-box{background:var(--theme-dk);color:#fff;padding:10px 16px;margin:24px 0 0;font:700 10.5pt/1.5 Arial;letter-spacing:.2px}
.domain-box p{margin:0}.domain-box b,.domain-box strong{color:var(--accent)}
.domain-sub{border:1px solid var(--box);border-top:0;background:#fff;padding:11px 16px;margin:0 0 20px;font:10.5pt/1.55 Arial;color:var(--ink)}
.domain-sub p{margin:0}.domain-sub b,.domain-sub strong{color:var(--theme)}
.sens-box{border:1px solid var(--box);padding:12px 18px;margin:8px 0 20px;font:10pt/1.55 Arial;color:var(--ink2)}
.hl-box{background:var(--theme-dk);color:#fff;padding:14px 18px;margin:12px 0 22px;font:11pt/1.55 Arial}
.hl-box b,.hl-box strong{color:var(--accent)}

/* tabs: a full-width underline marks the active tab, no boxed panel */
.panel-tabset .nav-tabs{border-bottom:1px solid var(--rule)!important;margin:10px 0 18px}
.panel-tabset .nav-tabs .nav-link{border:0!important;background:transparent!important;color:#4b5563!important;font:700 10pt/1.3 Arial;padding:8px 12px;margin:0}
.panel-tabset .nav-tabs .nav-link:hover{color:var(--theme-dk)!important}
.panel-tabset .nav-tabs .nav-link.active{color:var(--theme-dk)!important;box-shadow:inset 0 -2px 0 var(--theme-dk)}
.panel-tabset>.tab-content{border:0!important;padding:0!important}

/* table titles bold above the table, as in the heart-failure report */
main.content table caption,main.content .quarto-float-caption-top{font:700 10pt/1.35 Arial!important;color:var(--ink2)!important;caption-side:top;text-align:left;padding:6px 0}

main.content svg,main.content img{max-width:100%;height:auto}
main.content blockquote,.blockquote{border:1px solid var(--box)!important;background:#f5f7f8;padding:10px 16px;margin:12px 0;color:var(--ink)}
.callout,div.callout,.callout.callout-style-default,.callout.callout-style-simple{border:1px solid var(--box)!important;border-radius:0!important}
pre,code{font-size:9pt}div.sourceCode{border:1px solid var(--rule)}

/* closing rail with the ARC logo */
main.content::after{content:"";display:block;height:46px;margin-top:40px;border-top:1px solid var(--rule);background:url(@LOGO@) no-repeat left 14px/auto 22px}
@media (max-width:767px){main.content{padding:0 16px 24px!important}#title-block-header{margin:0 -16px 24px!important;padding:0 16px 22px}
  #title-block-header::before{margin:0 -16px 20px;background-position:16px center}#title-block-header h1.title{font-size:26px}}
@media print{body{background:#fff}nav#TOC,#quarto-sidebar,#quarto-margin-sidebar{display:none!important}
  main.content :is(div,figure):has(> table),main.content section > table{max-height:none!important;overflow:visible!important}}
"""
(here / "arc_report_quarto.css").write_text(qcss.replace("@LOGO@", logo))
print("wrote", here / "arc_report_quarto.css")
