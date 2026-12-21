# Senolytic Clinical Trial Landscape

I used ClinicalTrials.gov to ask what human senolytic trials planned to measure. I screened 65 unique records, classified 183 registered outcomes, and wrote R scripts to reproduce the tables and figures.

Of the 23 included trials, **13 listed a biological marker as a primary outcome** and **7 listed a patient-relevant primary outcome**. That second category includes physical function, cognition, condition-specific health, and patient-reported measures. None of the trials listed a patient-reported measure as a primary outcome.

[Methods](docs/METHODS.md) · [Results table](output/key_numbers.csv) · [R analysis workflow](PUBH3242-00-run-all.R)

![Trials listing each outcome category by outcome level](output/Figure2_q1_categories.png)

## Why it matters

The choice of primary outcomes shapes what a trial is designed to tell us about changes in biology and changes in how people feel or function. This project describes registered outcome plans in a November 2026 snapshot.

## Findings

| Question | Result |
| --- | --- |
| Q1. Which outcome categories do trials list as primary? | Biomarkers lead (13 of 23). Patient-relevant outcomes trail (7 of 23). Patient-reported outcomes appear only as secondary (5 of 23). |
| Q2. How many trials list both a biomarker and a patient-relevant outcome? | 12 of 23. In 10 of those 12, at least one of the pair is primary. |
| Q3. Does this differ by treatment? | Fisetin 4 of 7 list both kinds, dasatinib + quercetin 5 of 11, other agents 3 of 5. Three dasatinib + quercetin trials list only safety or feasibility outcomes. |

Every number above is recomputed by the code and written to [`output/key_numbers.csv`](output/key_numbers.csv).

![Outcomes listed by each trial grouped by treatment](output/Figure4_q3_tiles.png)

## Data and methods in brief

- **Source.** ClinicalTrials.gov API v2, snapshot of 30 November 2026.
- **Search.** Six terms (senolytic, senolytics, fisetin, dasatinib AND quercetin, senolysis, "senescent cell clearance") returned 113 hits and 65 unique records.
- **Screening.** Human interventional studies with a stated senolytic purpose and an aging, frailty or age-related focus. 23 trials were included. Reasons for all 42 exclusions are in the screening file.
- **Coding.** All 183 registered outcomes (63 primary, 120 secondary) were hand coded into five categories plus a patient-relevant flag.

Full search, screening and coding rules are in [`docs/METHODS.md`](docs/METHODS.md).

## Reproduce it

Requires R 4.3 or newer. From the repository folder run

```
Rscript PUBH3242-00-run-all.R
```

Missing packages (dplyr, tidyr, ggplot2, jsonlite, tibble, scales) install on the first run. All figures and tables are written to `output/`.

## Repository layout

| Path | Contents |
| --- | --- |
| `PUBH3242-00-run-all.R` | Runs the whole pipeline |
| `PUBH3242-settings.R` | File names, labels, colors, chart theme |
| `PUBH3242-01` to `04` | Extract outcomes, summarize, make figures, make tables |
| `data/` | Screening log, outcome codes, trial labels, saved registry records |
| `data/raw/` | Raw API records for every screened trial plus the search hits |
| `output/` | Figures 1 to 4, tables, key numbers, R session info |

## Limitations

- These are registered plans, not results. A trial can list an outcome and never report it.
- One person screened and coded every record, so borderline calls were not double checked.
- Registry entries change. A new search will return more trials than this snapshot.
- The input files were rebuilt from the registry on 16 December 2026 after the originals were lost. Every published number matches, and the differences are documented in [`data/REBUILD_NOTES.md`](data/REBUILD_NOTES.md).

## About

Individual final project for PUBH 3242 Health Data Visualization, George Washington University, Fall 2026.
Aaditya Geddam, Health Data Science.

## License

Code is released under the [MIT License](LICENSE). Coded data, tables and figures are released under [CC BY 4.0](LICENSE-DATA.md). Registry records come from [ClinicalTrials.gov](https://clinicaltrials.gov), a service of the U.S. National Library of Medicine.
