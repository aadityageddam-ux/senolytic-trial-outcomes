# =============================================================================
# PUBH3242-00-run-all.R
# Beyond Biomarkers: what human senolytic trials planned to measure
# This is the only file you need to run. It calls the other four in order.
#
# To run it:
#   1. Keep all the .R files together in one folder.
#   2. Put the four input files in a data/ folder next to them (see README).
#   3. In RStudio, do Session > Set Working Directory > To Source File Location,
#      then source this file. Or from a terminal: Rscript PUBH3242-00-run-all.R
#   Everything it makes (tables, figures, key numbers) ends up in output/.
#   No internet needed, unless a package has to be installed first.
# =============================================================================

# Installs any package you don't have yet. Skips this if they're all there.
needed  <- c("dplyr", "tidyr", "ggplot2", "jsonlite", "tibble", "scales")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing) > 0) install.packages(missing)

source("PUBH3242-01-extract-outcomes.R",  encoding = "UTF-8")  # registry file -> outcome table
source("PUBH3242-02-summarize-outcomes.R", encoding = "UTF-8") # codes -> Q1, Q2, Q3 answers
source("PUBH3242-03-make-figures.R",      encoding = "UTF-8")  # Figures 1 to 4
source("PUBH3242-04-make-tables.R",       encoding = "UTF-8")  # Tables 1 and 2, search and trial lists, key numbers

# Saves the R and package versions I used, in case someone gets different results
writeLines(capture.output(sessionInfo()), file.path("output", "session_info.txt"))
message("Done. Open the output/ folder to see the figures and tables.")
