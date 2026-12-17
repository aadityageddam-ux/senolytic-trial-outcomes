# Methods and how to rerun

PUBH 3242 Health Data Visualization, final report, Fall 2026.
These scripts rebuild every number, table and figure in the report from the four input files.

## Folder layout

```
PUBH3242-00-run-all.R            runs everything in order
PUBH3242-settings.R              shared settings, colors, chart theme
PUBH3242-01-extract-outcomes.R   registry file -> one row per registered outcome
PUBH3242-02-summarize-outcomes.R hand coding -> answers to Q1, Q2, Q3
PUBH3242-03-make-figures.R       Figures 1 to 4
PUBH3242-04-make-tables.R        Tables 1 and 2, search_terms.csv, exclusions.csv, included_trials.csv, q1_counts.csv, key_numbers.csv
data/                            the four input files (below)
data/raw/                        the raw registry records the input files were rebuilt from
data/REBUILD_NOTES.md            how the input files were rebuilt on 16 December 2026 and what changed
output/                          created by the scripts
```

## Input files included in data/

| File | What it holds |
|---|---|
| `PUBH3242-trial-screening-2026-11-30.csv` | All 65 unique records from the six searches, with the Include/Exclude decision and reason |
| `PUBH3242-eligible-outcome-source-2026-11-30.json` | The saved ClinicalTrials.gov records for the 23 included trials |
| `PUBH3242-outcome-codes-2026-11-30.csv` | One row per registered outcome (183) with six Yes/No coding flags |
| `PUBH3242-trial-labels-and-treatments.csv` | Short display name and treatment group for each trial |

## How to run

1. Install R 4.3 or newer. RStudio is optional.
2. Clone or download the repository and open its root folder. All R scripts and required input files are already organized in the appropriate locations.
3. In RStudio, open `PUBH3242-00-run-all.R`, choose Session > Set Working Directory > To Source File Location, then click Source.
   From a terminal in that folder, run `Rscript PUBH3242-00-run-all.R` instead.
4. Missing packages (dplyr, tidyr, ggplot2, jsonlite, tibble, scales) install on the first run. After that, no internet connection is needed.
5. Results appear in `output/`. `key_numbers.csv` lists every number quoted in the report, and `session_info.txt` records the R and package versions.

## How the data were obtained (to re-pull from scratch)

1. On 30 November 2026 the ClinicalTrials.gov API v2 was searched (https://clinicaltrials.gov/data-api/api), endpoint `https://clinicaltrials.gov/api/v2/studies?query.term=<term>`, once for each term. The terms were `senolytic` (32 hits), `senolytics` (18), `fisetin` (38), `dasatinib AND quercetin` (22), `senolysis` (2) and `"senescent cell clearance"` (1).
2. Removing duplicates by NCT ID left 65 records.
3. Each record was screened by hand. Included records are human interventional studies with a stated senolytic purpose and a focus on aging, older adults, frailty, or an age-related condition with an explicit aging link. Acute infection studies (such as COVID-19 and sepsis) were excluded. The result was 23 trials.
4. For each included trial, the full record was saved as JSON (`/api/v2/studies/<NCT ID>`).
5. Each of the 183 registered outcomes was coded by hand into five categories plus a patient-relevant flag. The categories were piloted first, and borderline cases are noted in the coding file.

Note that the live registry changes over time. A new search will return different records and updated outcome lists, so the saved files in `data/` are what this analysis uses.

## Coding rules (used for every outcome in the outcome-codes file)

Each registered outcome entry was coded Yes or No for five categories plus a patient-relevant flag, and one entry can be Yes in more than one category.

- **Biological markers.** Lab, imaging and body measurements, including blood pressure, vascular function, lung function and disease-specific lab tests such as kidney function.
- **Physical function.** Performance tests such as walking distance, gait speed, grip strength, chair stands, frailty measures and step counts.
- **Cognition or condition-specific health.** Cognitive tests and clinical outcomes of the condition studied, such as dementia ratings or cancer survival.
- **Patient-reported outcomes.** Questionnaires completed by participants, such as quality of life, symptom and mood scales.
- **Safety or feasibility.** Adverse events, tolerability, adherence, recruitment and retention.
- Drug concentration and pharmacokinetic measures were left uncoded, because they describe the drug and not the participant.
- **Patient-relevant flag.** Yes when an entry is physical function, cognition or condition-specific health, or patient-reported.
- **Exclusion note.** NCT02874989 (Justice et al., 2019, idiopathic pulmonary fibrosis) was excluded as "no aging focus" because its record has no aging aim.

Trial-level counts are made by the scripts from the outcome-codes file. The 23 included trials, with ID, short name, group, condition, phase and status, are written to `output/included_trials.csv`.
