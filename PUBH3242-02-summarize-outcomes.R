# =============================================================================
# PUBH3242-02-summarize-outcomes.R
# Step 2 of 4. Match my hand coding to the outcomes and answer Q1, Q2 and Q3.
#
# Reads:
#   output/PUBH3242-registered-outcomes.csv     (from step 1)
#   data/PUBH3242-outcome-codes-2026-11-30.csv  (one row per outcome, six Yes/No flags)
#   data/PUBH3242-trial-labels-and-treatments.csv (short name and treatment group)
#   data/PUBH3242-trial-screening-2026-11-30.csv (for screening counts)
#
# Writes (all to output/):
#   PUBH3242-screening-summary.csv   counts behind Figure 1
#   PUBH3242-q1-frequency.csv        Q1, trials per category and level (Figure 2)
#   PUBH3242-q2-overlap.csv          Q2, trials listing both kinds
#   PUBH3242-q2-crosstab.csv         Q2, the four boxes of the mosaic (Figure 3)
#   PUBH3242-trial-matrix.csv        one row per trial, P / S / P+S / - per category
#   PUBH3242-q3-treatment.csv        Q3, counts by treatment group (Table 2)
#   PUBH3242-safety-counts.csv       the safety numbers used in the text
#
# Counting rule, used everywhere below:
#   I count TRIALS, not outcome entries. If a trial lists walking speed at
#   four visits, it still only counts once for physical function. That same
#   trial can also count once for biological markers, and once at each level
#   (primary and secondary), which is why the category counts don't add up
#   to 23. Percentages are out of all 23 trials unless I say otherwise.
# =============================================================================

source("PUBH3242-settings.R")

# --- Read inputs -------------------------------------------------------------
screening <- read.csv(file_screening, colClasses = "character", fileEncoding = "UTF-8-BOM")
outcomes  <- read.csv(out("PUBH3242-registered-outcomes.csv"), fileEncoding = "UTF-8")
codes     <- read.csv(file_codes, colClasses = "character")
labels    <- read.csv(file_labels, fileEncoding = "UTF-8")

eligible_ids <- screening[[col_id]][screening[[col_decision]] == "Include"]
total_trials <- length(eligible_ids)   # 23

# --- Checks on the coding table ---------------------------------------------
stopifnot(
  "Every outcome should have exactly one row of codes" =
    setequal(outcomes$outcome_id, codes$outcome_id) && !anyDuplicated(codes$outcome_id),
  "Every code should be Yes or No" =
    all(vapply(codes[code_columns], function(x) all(x %in% c("Yes", "No")), logical(1))),
  "The labels file should cover the same 23 trials" =
    setequal(labels$nct_id, eligible_ids),
  "Every trial should be in one of the three treatment groups" =
    all(labels$treatment_group %in% group_order)
)

# Attach the codes to the outcomes and switch Yes/No to TRUE/FALSE
coded <- outcomes %>%
  inner_join(codes, by = "outcome_id", relationship = "one-to-one") %>%
  mutate(across(all_of(code_columns), ~ .x == "Yes"))

# =============================================================================
# SCREENING (Figure 1)
# =============================================================================
excluded <- screening[screening[[col_decision]] == "Exclude", ]
if (!col_reason %in% names(screening)) {
  stop("The screening file has no column called '", col_reason,
       "'. Change col_reason in PUBH3242-settings.R.", call. = FALSE)
}
reason_counts <- excluded %>%
  count(reason = .data[[col_reason]], name = "n", sort = TRUE) %>%
  mutate(label = ifelse(reason %in% names(reason_labels),
                        reason_labels[reason], paste("Excluded:", reason)))

screening_summary <- bind_rows(
  tibble::tibble(step = "Search results",  label = "Search results",  n = sum(search_terms$hits)),
  tibble::tibble(step = "Unique records",  label = "Unique records",  n = nrow(screening)),
  tibble::tibble(step = "Trials included", label = "Trials included", n = total_trials),
  reason_counts %>% transmute(step = "Excluded", label, n)
)
stopifnot("Included + excluded should equal the unique records" =
            total_trials + sum(reason_counts$n) == nrow(screening))
write.csv(screening_summary, out("PUBH3242-screening-summary.csv"), row.names = FALSE)

# =============================================================================
# Q1. How many trials listed each category, as primary and as secondary?
# =============================================================================
q1 <- coded %>%
  pivot_longer(all_of(names(category_codes)), names_to = "category_code", values_to = "listed") %>%
  filter(listed) %>%
  distinct(nct_id, outcome_type, category_code) %>%          # <- this is what makes it one count per trial
  count(outcome_type, category_code, name = "trials") %>%
  complete(outcome_type = c("Primary", "Secondary"),           # keep the zeros (no trial had a primary PRO)
           category_code = names(category_codes), fill = list(trials = 0L)) %>%
  mutate(category = unname(category_codes[category_code]),
         total    = total_trials,
         percent  = round(100 * trials / total_trials, 1)) %>%
  arrange(match(category_code, names(category_codes)), outcome_type)

# Same thing but at EITHER level (18 for biological markers)
q1_any <- coded %>%
  pivot_longer(all_of(names(category_codes)), names_to = "category_code", values_to = "listed") %>%
  filter(listed) %>%
  distinct(nct_id, category_code) %>%
  count(category_code, name = "trials_any_level")

q1 <- q1 %>% left_join(q1_any, by = "category_code") %>%
  mutate(trials_any_level = coalesce(trials_any_level, 0L))   # 0 instead of NA for empty categories
write.csv(q1, out("PUBH3242-q1-frequency.csv"), row.names = FALSE)

# =============================================================================
# Q2. How many trials listed a biological marker AND a separate
#     patient-relevant outcome? In how many was at least one of the pair primary?
# =============================================================================
# The pair has to be two DIFFERENT outcome entries in the same trial.
# One entry that got coded both ways doesn't count as a pair on its own.
bio <- coded %>% filter(biological_markers) %>%
  select(nct_id, bio_id = outcome_id, bio_type = outcome_type)
pr  <- coded %>% filter(.data[[flag_patient_relevant]]) %>%
  select(nct_id, pr_id = outcome_id, pr_type = outcome_type)

pairs <- inner_join(bio, pr, by = "nct_id", relationship = "many-to-many") %>%
  filter(bio_id != pr_id)
primary_pairs <- pairs %>% filter(bio_type == "Primary" | pr_type == "Primary")

both_n    <- n_distinct(pairs$nct_id)           # expected 12
primary_n <- n_distinct(primary_pairs$nct_id)   # expected 10 (out of the 12)

q2 <- tibble::tibble(
  rule        = c("Listed both kinds", "Both kinds, at least one primary"),
  trials      = c(both_n, primary_n),
  denominator = c(total_trials, both_n),
  percent     = round(100 * trials / denominator, 1)
)
write.csv(q2, out("PUBH3242-q2-overlap.csv"), row.names = FALSE)

# One row per trial with yes/no flags, used again for Q3 and the figures
trial_flags <- tibble::tibble(nct_id = eligible_ids) %>%
  mutate(
    any_bio           = nct_id %in% bio$nct_id,
    any_pr            = nct_id %in% pr$nct_id,
    both_kinds        = nct_id %in% pairs$nct_id,
    both_with_primary = nct_id %in% primary_pairs$nct_id
  )

# The four boxes in the Figure 3 mosaic
q2_crosstab <- trial_flags %>%
  mutate(box = case_when(
    both_kinds         ~ "Both kinds",
    any_bio & !any_pr  ~ "Biomarker only",
    !any_bio & any_pr  ~ "Patient-relevant only",
    !any_bio & !any_pr ~ "Neither",
    TRUE               ~ "Both flags, same entry only"  # shouldn't happen, checked right below
  )) %>%
  count(any_bio, any_pr, box, name = "trials")
if (any(q2_crosstab$box == "Both flags, same entry only")) {
  warning("A trial has a biomarker and a patient-relevant flag only on the same entry. ",
          "Check Figure 3 by hand.")
}
write.csv(q2_crosstab, out("PUBH3242-q2-crosstab.csv"), row.names = FALSE)

# =============================================================================
# Trial matrix. For each trial and category: P (primary only), S (secondary
# only), P+S (both levels) or - (not listed). Figure 4 is drawn from this.
# =============================================================================
matrix_cols <- c(names(category_codes), flag_patient_relevant)
cells <- coded %>%
  pivot_longer(all_of(matrix_cols), names_to = "category", values_to = "listed") %>%
  filter(listed) %>%
  group_by(nct_id, category) %>%
  summarise(p = any(outcome_type == "Primary"), s = any(outcome_type == "Secondary"),
            .groups = "drop") %>%
  mutate(mark = case_when(p & s ~ "P+S", p ~ "P", TRUE ~ "S")) %>%
  select(nct_id, category, mark) %>%
  complete(nct_id = eligible_ids, category = matrix_cols, fill = list(mark = "-"))

trial_matrix <- labels %>%
  select(nct_id, short_name, treatment_group) %>%
  inner_join(pivot_wider(cells, names_from = category, values_from = mark), by = "nct_id") %>%
  inner_join(trial_flags, by = "nct_id") %>%
  arrange(match(treatment_group, group_order))
write.csv(trial_matrix, out("PUBH3242-trial-matrix.csv"), row.names = FALSE, fileEncoding = "UTF-8")

# =============================================================================
# Q3. Did listing each kind differ by treatment group? (Table 2)
# =============================================================================
# Kept as counts, not percentages, because the groups are tiny (5 to 11).
# In a group of 5, one trial is already 20 percentage points.
q3 <- trial_matrix %>%
  group_by(treatment_group) %>%
  summarise(
    trials            = n(),
    biological        = sum(any_bio),
    patient_relevant  = sum(any_pr),
    both_kinds        = sum(both_kinds),
    both_with_primary = sum(both_with_primary),
    .groups = "drop"
  ) %>%
  arrange(match(treatment_group, group_order))
stopifnot(sum(q3$trials) == total_trials, sum(q3$both_kinds) == both_n)
write.csv(q3, out("PUBH3242-q3-treatment.csv"), row.names = FALSE)

# =============================================================================
# Safety numbers for the text (presentation feedback point 4)
# =============================================================================
# My presentation mixed these up, so each one is counted on its own:
#   a) trials with safety or feasibility as a primary outcome
#   b) trials where safety or feasibility was the ONLY primary outcome
#   c) trials that listed nothing but safety or feasibility at any level
other_cats <- setdiff(names(category_codes), "safety_or_feasibility")
by_trial <- coded %>%
  group_by(nct_id) %>%
  summarise(
    safety_primary = any(safety_or_feasibility & outcome_type == "Primary"),
    other_primary  = any(if_any(all_of(other_cats)) & outcome_type == "Primary"),
    safety_any     = any(safety_or_feasibility),
    other_any      = any(if_any(all_of(other_cats))),
    .groups = "drop"
  ) %>%
  left_join(labels %>% select(nct_id, short_name, treatment_group), by = "nct_id")

safety_counts <- by_trial %>%
  summarise(
    safety_listed_primary   = sum(safety_primary),
    safety_only_primary     = sum(safety_primary & !other_primary),
    safety_only_any_level   = sum(safety_any & !other_any),
    safety_only_any_level_dq = sum(safety_any & !other_any &
                                     treatment_group == "Dasatinib + quercetin")
  )
write.csv(safety_counts, out("PUBH3242-safety-counts.csv"), row.names = FALSE)
write.csv(by_trial, out("PUBH3242-safety-by-trial.csv"), row.names = FALSE)

# --- Console summary ---------------------------------------------------------
print(q1, n = Inf, width = Inf)
print(q2)
print(q3, width = Inf)
print(safety_counts)
