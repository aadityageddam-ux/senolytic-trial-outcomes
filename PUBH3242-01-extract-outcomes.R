# =============================================================================
# PUBH3242-01-extract-outcomes.R
# Step 1 of 4. Get every registered outcome out of the saved registry file.
#
# Reads:
#   data/PUBH3242-trial-screening-2026-11-30.csv
#       the 65 records from my searches, each marked Include or Exclude
#   data/PUBH3242-eligible-outcome-source-2026-11-30.json
#       the saved ClinicalTrials.gov records for the 23 included trials.
#       Saved on 30 Nov 2026 so the numbers don't change when the live
#       registry does.
#
# Writes:
#   output/PUBH3242-registered-outcomes.csv
#       one row per registered outcome (183 rows), with the title,
#       description and time frame copied word for word from the registry
#
# Why: the registry stores outcomes as nested lists, which are annoying to
# work with. This flattens them into a normal table and gives each outcome an
# ID, so my hand coding can be matched back to it in step 2.
# =============================================================================

source("PUBH3242-settings.R")

# --- Read the inputs ---------------------------------------------------------
# colClasses = "character" so R doesn't try to turn IDs into numbers.
# UTF-8-BOM deals with the hidden character Excel sticks at the start of CSVs.
screening <- read.csv(file_screening, colClasses = "character",
                      fileEncoding = "UTF-8-BOM", na.strings = NULL)
snapshot  <- jsonlite::read_json(file_snapshot)

# --- Sanity checks before doing anything ------------------------------------
# These stop the script if something's off, so I don't end up with wrong
# numbers later without noticing.
stopifnot(
  "Each trial ID should appear once in the screening log" =
    !anyDuplicated(screening[[col_id]]),
  "Every screening decision should be Include or Exclude" =
    all(screening[[col_decision]] %in% c("Include", "Exclude"))
)

eligible <- screening[screening[[col_decision]] == "Include", ]

stopifnot(
  "The registry file should hold exactly the included trials" =
    setequal(eligible[[col_id]], names(snapshot$studies))
)

# --- Turn one list of outcomes into rows ------------------------------------
# Takes one trial's primary (or secondary) outcome list and gives back one row
# per outcome, in the same order as the registry.
# Repeats are kept on purpose. A trial that lists walking speed at four visits
# keeps all four rows here, and step 2 counts that trial once.
extract_group <- function(nct_id, title, outcome_type, registered_outcomes) {
  if (length(registered_outcomes) == 0L) return(NULL)  # some trials have no secondary outcomes

  # Grabs one field from every outcome, "" if it's blank
  field <- function(name) {
    vapply(registered_outcomes, function(o) if (is.null(o[[name]])) "" else o[[name]],
           character(1), USE.NAMES = FALSE)
  }

  n <- seq_along(registered_outcomes)
  data.frame(
    # ID = trial + level + position, like NCT04733534-primary-03
    outcome_id          = sprintf("%s-%s-%02d", nct_id, tolower(outcome_type), n),
    nct_id              = nct_id,
    study_title         = title,
    outcome_type        = outcome_type,   # "Primary" or "Secondary"
    outcome_number      = n,
    outcome_title       = field("measure"),
    outcome_description = field("description"),
    time_frame          = field("timeFrame")
  )
}

# --- Loop over the 23 trials ------------------------------------------------
trial_rows <- lapply(eligible[[col_id]], function(nct_id) {
  study <- snapshot$studies[[nct_id]]
  id    <- study$identificationModule
  stopifnot(identical(id$nctId, nct_id))  # make sure I got the right record

  registered <- study$outcomesModule
  rbind(
    extract_group(nct_id, id$briefTitle, "Primary",   registered$primaryOutcomes),
    extract_group(nct_id, id$briefTitle, "Secondary", registered$secondaryOutcomes)
  )
})
outcomes <- do.call(rbind, trial_rows)

# --- Final checks and save ---------------------------------------------------
stopifnot(
  "No outcomes were found" = nrow(outcomes) > 0L,
  "Outcome IDs should be unique" = !anyDuplicated(outcomes$outcome_id),
  "Every outcome should have a title" = all(nzchar(outcomes$outcome_title))
)

write.csv(outcomes, out("PUBH3242-registered-outcomes.csv"),
          row.names = FALSE, fileEncoding = "UTF-8")

# Quick check in the console. Should say 63 primary, 120 secondary, 23 trials.
print(table(outcomes$outcome_type))
cat(length(unique(outcomes$nct_id)), "trials with registered outcomes\n")
