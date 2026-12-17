# How these four input files were rebuilt (2026-12-16)

The original input files from the Nov 30 analysis could not be recovered. These four were rebuilt from ClinicalTrials.gov (API v2), pulled on 2026-12-16.

## What was done
1. Re-ran the six searches (senolytic, senolytics, fisetin, dasatinib AND quercetin, senolysis, "senescent cell clearance"). Results saved in raw/api_hits.json.
2. That gave 114 hits and 66 unique records. One record, NCT07991282 (fisetin, sleep), was first posted on 2026-12-14, after the snapshot date. Dropping it gives 113 hits and 65 records, exactly matching the Nov 30 log.
3. Matched the 23 included trials to the slide labels by their registered outcomes. Together they hold exactly 183 entries, 63 primary and 120 secondary, with 6 listing primary outcomes only, matching the original numbers.
4. Coded all 183 outcomes against the handoff rules. Patient-relevant = physical function, cognition or condition-specific health, or patient-reported. Drug-level and pharmacokinetic outcomes were left uncoded.
5. Rebuilt the screening log with an exclusion reason for each of the 42 excluded records.

## Check against verified numbers
All 23 rows of the slide tile chart match (biomarker, patient-relevant, and safety columns). Every key number matches: Q1 (13/15, 7/10, 1/7, 0/5, 7/4, and 18 at either level), Q2 (12 of 23, 10 of 12, with the two Alzheimer's trials as the exceptions), the mosaic (12/6/2/3), Q3 by group, and safety (7, 4, 3).

## What is reconstructed and not original
- **Exclusion reasons for individual records.** The totals (19/15/4/4) match the log. Three assignments are judgment calls and are marked in the rebuild_note column: NCT07918261, NCT02874989, and NCT04785300. The original log may have filed these differently.
- **Outcome codes for individual entries.** Trial-level results match the slides exactly. A few borderline entries could be coded differently without changing any count. Examples are SF-36 physical function, which was coded patient-reported, and VO2 peak, which was coded physical function.
- **Registry text** is the current version, not the Nov 30 version. The outcome lists are the same size and give the same results, but the wording may have been edited since then.

## Running
On Windows, R 4.2 or newer reads UTF-8 by default. On Linux or Mac, run with a UTF-8 locale.
