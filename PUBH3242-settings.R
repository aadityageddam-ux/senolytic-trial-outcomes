# =============================================================================
# PUBH3242-settings.R
# Beyond Biomarkers: what human senolytic trials planned to measure
# PUBH 3242 Health Data Visualization, final report, Fall 2026
#
# Shared settings, so I only have to change things in one spot:
#   1. folder and file names
#   2. column names in the input files
#   3. a few facts from the search log that aren't in the data files
#   4. labels, colors and the chart theme for the figures
# Every other script sources this file at the top.
#
# You shouldn't need to touch this unless an input file has different
# column names than the ones in part 2.
# =============================================================================

library(dplyr)    # data wrangling (filter, mutate, summarise, joins)
library(tidyr)    # reshaping (pivot_longer, pivot_wider, complete)
library(ggplot2)  # all figures

# -----------------------------------------------------------------------------
# 1. Folders and file names
# -----------------------------------------------------------------------------
# Working directory has to be the folder these scripts are in.
# Inputs are read from data/, and everything made goes to output/.
data_dir   <- "data"
output_dir <- "output"
dir.create(output_dir, showWarnings = FALSE)

# The four input files: the saved registry records plus my hand screening
# and coding. These are the data files submitted with the code.
file_screening <- file.path(data_dir, "PUBH3242-trial-screening-2026-11-30.csv")
file_snapshot  <- file.path(data_dir, "PUBH3242-eligible-outcome-source-2026-11-30.json")
file_codes     <- file.path(data_dir, "PUBH3242-outcome-codes-2026-11-30.csv")
file_labels    <- file.path(data_dir, "PUBH3242-trial-labels-and-treatments.csv")

# Shortcut for a file path inside output/
out <- function(name) file.path(output_dir, name)

# If an input file is missing, stop right away with a clear message
for (f in c(file_screening, file_snapshot, file_codes, file_labels)) {
  if (!file.exists(f)) {
    stop("Missing input file: ", f,
         "\nPut the four input files in the data/ folder and run again.",
         call. = FALSE)
  }
}

# -----------------------------------------------------------------------------
# 2. Column names in the input files
# -----------------------------------------------------------------------------
# Screening log (one row per candidate record found by the searches)
col_id       <- "nct_id"     # ClinicalTrials.gov ID, e.g. NCT04733534
col_decision <- "decision"   # "Include" or "Exclude"
# Why a record was excluded. Change this if your screening file calls the
# column something else.
col_reason   <- "exclusion_reason"

# Outcome codes file: one row per registered outcome, six Yes/No columns.
# First five are the categories. The sixth (patient_relevant) is Yes when the
# outcome is about how a person functions or feels.
category_codes <- c(
  biological_markers                     = "Biological markers",
  physical_function                      = "Physical function",
  cognition_or_condition_specific_health = "Cognition or condition-specific health",
  patient_reported_outcomes              = "Patient-reported outcomes",
  safety_or_feasibility                  = "Safety or feasibility"
)
flag_patient_relevant <- "patient_relevant"
code_columns <- c(names(category_codes), flag_patient_relevant)

# Treatment groups, in the order I use them in every table and figure
group_order <- c("Fisetin", "Dasatinib + quercetin", "Other agents or multiple regimens")

# -----------------------------------------------------------------------------
# 3. Facts from the search log
# -----------------------------------------------------------------------------
# I ran the six searches on the ClinicalTrials.gov API v2 on 30 Nov 2026.
# The screening CSV only has the 65 unique records, so the hit count for each
# search (before duplicates were removed) is typed in here from my search log.
# Only Figure 1 and search_terms.csv use these.
search_terms <- tibble::tribble(
  ~search_term,                   ~hits,
  "senolytic",                     32,
  "senolytics",                    18,
  "fisetin",                       38,
  "dasatinib AND quercetin",       22,
  "senolysis",                      2,
  "\"senescent cell clearance\"",   1
)
snapshot_date_label <- "November 30, 2026"
source_note <- paste0("Source: ClinicalTrials.gov registry, snapshot ", snapshot_date_label)

# Shorter labels for the exclusion reasons in Figure 1. The left side has to
# match the exclusion_reason text exactly. Anything not listed keeps its
# original wording.
reason_labels <- c(
  "No explicit senolytic purpose" = "Excluded: no senolytic purpose",
  "No aging focus"                = "Excluded: no aging focus",
  "Acute infection"               = "Excluded: acute infection",
  "Observational study"           = "Excluded: not a trial"
)

# The two trials outlined in Figure 4 (the caption explains why).
# Uses the short names from the labels file.
highlight_trials <- c("Childhood cancer survivors", "Progressive multiple sclerosis")


# -----------------------------------------------------------------------------
# 4. Colors and chart theme
# -----------------------------------------------------------------------------
# Same colors as my presentation, on white for print
INK     <- "#000000"  # all text black, like a journal figure
GREY    <- "#000000"  # old name, kept so older code still works (it's black now)
NAVY    <- "#173D67"  # dark navy, used for the dot in Fig 4 and the big box in Fig 3
PRIMARY <- "#2F6FB7"  # primary outcomes (blue)
SECOND  <- "#C66A16"  # secondary outcomes (orange), only ever means secondary
BOTHLVL <- "#55636F"  # listed at both levels
NONE    <- "#E6E3DD"  # not listed
BAR     <- "#C9CED6"  # plain grey bars

# Figure 3 box colors (I picked these). Navy for the main result (both
# kinds), lighter blues for the others, warm grey for neither.
FIG3_FILLS <- c("Both kinds"            = "#173D67",
                "Patient-relevant only" = "#2F6FB7",
                "Biomarker only"        = "#A9C1E0",
                "Neither"               = "#E6E3DD")
# White text on the two dark boxes so you can still read it
FIG3_TEXT  <- c("Both kinds" = "white", "Patient-relevant only" = "white",
                "Biomarker only" = "black", "Neither" = "black")

# Figures use Times so they match the report text. Windows and Mac have
# Times New Roman. Linux usually has Liberation Serif, which is basically the
# same size. If none of these exist it just falls back to R's serif font.
pick_font <- function(candidates) {
  if (!requireNamespace("systemfonts", quietly = TRUE)) return("serif")
  have <- systemfonts::system_fonts()$family
  hit  <- candidates[candidates %in% have]
  if (length(hit)) hit[1] else "serif"
}
FAM <- pick_font(c("Times New Roman", "Times", "Liberation Serif"))

# Letter page with 1 inch margins leaves 6.5 in of width
fig_width <- 6.5
fig_dpi   <- 300

# One theme for all the figures so they look like a set. Journal style:
# Times, black text, black axis lines, no gridlines, short bold title on top.
# The explanation and the source go in the Figure N. caption in the report,
# not in the image itself.
theme_report <- function(base = 11) {
  theme_classic(base_family = FAM, base_size = base) +
    theme(
      plot.title    = element_text(face = "bold", size = base + 2, colour = INK,
                                   hjust = 0.5, margin = margin(b = 6)),
      plot.title.position = "plot",
      legend.position = "top", legend.justification = "center", legend.title = element_blank(),
      legend.text  = element_text(colour = INK, size = base - 1),
      legend.key.size = unit(0.16, "in"),
      legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(4, "pt"),
      axis.text    = element_text(colour = INK, size = base - 1),
      axis.title   = element_text(colour = INK, size = base),
      axis.line    = element_line(colour = INK, linewidth = 0.4),
      axis.ticks   = element_line(colour = INK, linewidth = 0.4),
      plot.background  = element_rect(fill = "white", colour = NA),
      plot.margin = margin(8, 12, 6, 8)
    )
}

# Saves a figure to output/ at the size it prints in the report
save_fig <- function(plot, name, height, width = fig_width) {
  ggsave(out(name), plot, width = width, height = height, dpi = fig_dpi, bg = "white")
  message("Saved ", out(name))
}
