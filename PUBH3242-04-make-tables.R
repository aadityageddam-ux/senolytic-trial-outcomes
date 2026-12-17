# =============================================================================
# PUBH3242-04-make-tables.R
# Step 4 of 4. Make the tables and the key numbers file.
#
# Writes (all to output/):
#   Table1_outcome_categories.csv  categories, what they measure, one example each
#   Table2_treatment_groups.csv    Q3 counts by treatment group
#   search_terms.csv               the six searches and their hit counts
#   exclusions.csv                 why records were excluded, with counts
#   included_trials.csv            the 23 trials: ID, name, group, condition, phase, status
#   q1_counts.csv                  Q1 counts and percentages at each level
#   key_numbers.csv                every number I quote in the report
#
# key_numbers.csv is my check file. Before submitting I go through the report
# and match every number to it. If the data change, rerun and it updates too.
# =============================================================================

source("PUBH3242-settings.R")

screening     <- read.csv(file_screening, colClasses = "character", fileEncoding = "UTF-8-BOM")
outcomes      <- read.csv(out("PUBH3242-registered-outcomes.csv"), fileEncoding = "UTF-8")
codes         <- read.csv(file_codes, colClasses = "character")
q1            <- read.csv(out("PUBH3242-q1-frequency.csv"))
q2            <- read.csv(out("PUBH3242-q2-overlap.csv"))
q2_crosstab   <- read.csv(out("PUBH3242-q2-crosstab.csv"))
q3            <- read.csv(out("PUBH3242-q3-treatment.csv"))
trial_matrix  <- read.csv(out("PUBH3242-trial-matrix.csv"), fileEncoding = "UTF-8")
safety        <- read.csv(out("PUBH3242-safety-counts.csv"))
screen_sum    <- read.csv(out("PUBH3242-screening-summary.csv"))
total_trials  <- nrow(trial_matrix)

x_of_n <- function(x, n) sprintf("%d of %d", x, n)

# =============================================================================
# TABLE 1. Outcome categories
# Added after presentation feedback. Shows that patient-reported is only one
# part of patient-relevant (a walking test is patient-relevant but not
# self-reported).
# =============================================================================
definitions <- tibble::tribble(
  ~category_code, ~short_name, ~definition, ~patient_relevant,
  "biological_markers", "Biological markers", "Lab or body measurements", "No",
  "physical_function", "Physical function", "What the body can do", "Yes",
  "cognition_or_condition_specific_health", "Cognition or condition health", "Thinking or disease outcomes", "Yes",
  "patient_reported_outcomes", "Patient-reported", "Participant surveys", "Yes",
  "safety_or_feasibility", "Safety or feasibility", "Side effects, recruitment", "No"
)

# One real example per category, picked by hand so each one is from a trial
# that shows up in Figure 4 (two are the outlined rows). The wording is
# shortened, but the outcome ID points to the exact registry entry.
examples <- tibble::tribble(
  ~category_code,                            ~example,                    ~example_id,
  "biological_markers",                      "Senescent cells in blood",  "NCT04733534-primary-05",
  "physical_function",                       "Six-minute walk",           "NCT06399809-primary-01",
  "cognition_or_condition_specific_health",  "Memory test (MoCA)",        "NCT05422885-primary-04",
  "patient_reported_outcomes",               "Quality of life",           "NCT07965230-secondary-03",
  "safety_or_feasibility",                   "Recruitment rate",          "NCT07270120-primary-02"
)
# Make sure each example exists and is actually coded in that category
for (i in seq_len(nrow(examples))) {
  row <- codes[codes$outcome_id == examples$example_id[i], ]
  stopifnot("Table 1 example ID not found in the codes file" = nrow(row) == 1,
            "Table 1 example is not coded in its category" = row[[examples$category_code[i]]] == "Yes")
}

# Final table, with the column names used in the report
table1 <- definitions %>%
  left_join(examples, by = "category_code") %>%
  left_join(q1 %>% distinct(category_code, trials_any_level), by = "category_code") %>%
  transmute(
    # star = patient-relevant (explained in the table note)
    Category           = ifelse(patient_relevant == "Yes", paste0(short_name, "*"), short_name),
    `What it measures` = definition,
    Example            = example,          # exact registry entry is example_id above
    `Trials (of 23)`   = trials_any_level  # trials listing it at either level
  )
write.csv(table1, out("Table1_outcome_categories.csv"), row.names = FALSE, fileEncoding = "UTF-8")

# =============================================================================
# TABLE 2. Q3 by treatment group, as raw counts with group size in the row label
# =============================================================================
# Trials that listed ONLY safety or feasibility, at any level, per group.
# This is the "3 D+Q trials" point from my presentation feedback.
safety_by_trial <- read.csv(out("PUBH3242-safety-by-trial.csv"))
safety_only <- safety_by_trial %>%
  group_by(treatment_group) %>%
  summarise(safety_only = sum(safety_any & !other_any), .groups = "drop")

# One row per group plus an All row, so the table ties back to the 12 of 23
# in Figure 3.
q3_all <- q3 %>%
  left_join(safety_only, by = "treatment_group") %>%
  mutate(safety_only = coalesce(safety_only, 0L)) %>%
  arrange(match(treatment_group, group_order))
q3_all <- bind_rows(q3_all, q3_all %>%
  summarise(treatment_group = "All trials", across(where(is.numeric), sum)))
stopifnot("Table 2 total row should cover all 23 trials" =
            q3_all$trials[q3_all$treatment_group == "All trials"] == total_trials)

# Short group names so the table fits (D+Q = dasatinib plus quercetin)
short_group <- setNames(c("Fisetin", "D+Q", "Other", "All"),
                        c(group_order, "All trials"))
stopifnot("every group needs a short label" = all(q3_all$treatment_group %in% names(short_group)))
table2 <- q3_all %>%
  transmute(
    # Plain counts. Group size goes in the row label, e.g. "Fisetin (7)",
    # instead of writing "x of n" in every cell
    Group               = sprintf("%s (%d)", short_group[treatment_group], trials),
    Biomarker           = biological,
    `Patient-relevant`  = patient_relevant,
    Both                = both_kinds,
    `Both, one primary` = both_with_primary,
    `Safety only`       = safety_only
  )
write.csv(table2, out("Table2_treatment_groups.csv"), row.names = FALSE)

# =============================================================================
# Extra files submitted with the code (search terms, exclusions, trial list)
# =============================================================================
write.csv(search_terms, out("search_terms.csv"), row.names = FALSE)
write.csv(screen_sum %>% filter(step == "Excluded") %>% select(reason = label, records = n),
          out("exclusions.csv"), row.names = FALSE)

# List of the 23 included trials. Adds condition, phase and status from the
# screening log if those columns are there.
extra_cols <- intersect(c("conditions", "phases", "status", "study_url"), names(screening))
included_list <- trial_matrix %>%
  select(nct_id, short_name, treatment_group) %>%
  left_join(screening %>% select(nct_id = all_of(col_id), all_of(extra_cols)), by = "nct_id")
write.csv(included_list, out("included_trials.csv"), row.names = FALSE, fileEncoding = "UTF-8")

write.csv(q1 %>% select(category, outcome_type, trials, total, percent),
          out("q1_counts.csv"), row.names = FALSE)

# =============================================================================
# KEY NUMBERS. Every number quoted in the report, all in one place
# =============================================================================
q1_get <- function(code, level) q1$trials[q1$category_code == code & q1$outcome_type == level]
q1_any <- function(code) unique(q1$trials_any_level[q1$category_code == code])
box    <- function(name) sum(q2_crosstab$trials[q2_crosstab$box == name])
grp    <- function(g, col) q3[[col]][q3$treatment_group == g]

key_numbers <- tibble::tribble(
  ~section, ~statement, ~value, ~out_of,
  "Data", "Search hits before removing duplicates", sum(search_terms$hits), NA,
  "Data", "Unique records screened", nrow(screening), NA,
  "Data", "Trials included", total_trials, nrow(screening),
  "Data", "Records excluded", nrow(screening) - total_trials, nrow(screening),
  "Data", "Registered outcome entries", nrow(outcomes), NA,
  "Data", "Primary outcome entries", sum(outcomes$outcome_type == "Primary"), nrow(outcomes),
  "Data", "Secondary outcome entries", sum(outcomes$outcome_type == "Secondary"), nrow(outcomes),
  "Data", "Trials listing primary outcomes only", total_trials - n_distinct(outcomes$nct_id[outcomes$outcome_type == "Secondary"]), total_trials,
  "Q1", "Trials listing a biological marker as primary", q1_get("biological_markers", "Primary"), total_trials,
  "Q1", "Trials listing a biological marker as secondary", q1_get("biological_markers", "Secondary"), total_trials,
  "Q1", "Trials listing a biological marker at either level", q1_any("biological_markers"), total_trials,
  "Q1", "Trials listing physical function as primary", q1_get("physical_function", "Primary"), total_trials,
  "Q1", "Trials listing physical function as secondary", q1_get("physical_function", "Secondary"), total_trials,
  "Q1", "Trials listing cognition or condition-specific health as primary", q1_get("cognition_or_condition_specific_health", "Primary"), total_trials,
  "Q1", "Trials listing cognition or condition-specific health as secondary", q1_get("cognition_or_condition_specific_health", "Secondary"), total_trials,
  "Q1", "Trials listing any patient-relevant outcome as primary", sum(startsWith(trial_matrix$patient_relevant, "P")), total_trials,
  "Q1", "Trials listing a patient-reported outcome as primary", q1_get("patient_reported_outcomes", "Primary"), total_trials,
  "Q1", "Trials listing a patient-reported outcome as secondary", q1_get("patient_reported_outcomes", "Secondary"), total_trials,
  "Q1", "Trials listing safety or feasibility as a primary outcome", safety$safety_listed_primary, total_trials,
  "Q1", "Trials whose only primary outcomes were safety or feasibility", safety$safety_only_primary, total_trials,
  "Q2", "Trials listing both kinds", q2$trials[1], total_trials,
  "Q2", "Of those, trials with at least one primary in the pair", q2$trials[2], q2$trials[1],
  "Q2", "Biomarker only", box("Biomarker only"), total_trials,
  "Q2", "Patient-relevant only", box("Patient-relevant only"), total_trials,
  "Q2", "Neither", box("Neither"), total_trials,
  "Q3", "Fisetin trials listing both kinds", grp("Fisetin", "both_kinds"), grp("Fisetin", "trials"),
  "Q3", "Dasatinib + quercetin trials listing both kinds", grp("Dasatinib + quercetin", "both_kinds"), grp("Dasatinib + quercetin", "trials"),
  "Q3", "Other agents trials listing both kinds", grp("Other agents or multiple regimens", "both_kinds"), grp("Other agents or multiple regimens", "trials"),
  "Q3", "Fisetin trials listing both kinds with a primary in the pair", grp("Fisetin", "both_with_primary"), grp("Fisetin", "trials"),
  "Q3", "Dasatinib + quercetin trials listing both kinds with a primary in the pair", grp("Dasatinib + quercetin", "both_with_primary"), grp("Dasatinib + quercetin", "trials"),
  "Q3", "Other agents trials listing both kinds with a primary in the pair", grp("Other agents or multiple regimens", "both_with_primary"), grp("Other agents or multiple regimens", "trials"),
  "Q3", "Dasatinib + quercetin trials listing only safety outcomes", safety$safety_only_any_level_dq, grp("Dasatinib + quercetin", "trials")
) %>%
  mutate(as_text = ifelse(is.na(out_of), as.character(value), x_of_n(value, out_of)))

write.csv(key_numbers, out("key_numbers.csv"), row.names = FALSE)
print(key_numbers %>% select(section, statement, as_text), n = Inf, width = Inf)
