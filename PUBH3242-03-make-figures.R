# =============================================================================
# PUBH3242-03-make-figures.R
# Step 3 of 4. Make Figures 1 to 4.
#
# Reads:  the summary CSVs from step 2 (in output/)
# Writes: output/Figure1_screening.png
#         output/Figure2_q1_categories.png
#         output/Figure3_q2_mosaic.png
#         output/Figure4_q3_tiles.png
#
# Rules I kept for all four:
#   - short plain title in the image, and the explanation plus source go in
#     the caption in the report
#   - blue always = primary, orange always = secondary
#   - every number comes from the step 2 files, nothing typed in by hand, so
#     the figures can't drift from the data
#   - say "listed", since the registry shows plans, not results
# =============================================================================

source("PUBH3242-settings.R")

screening_summary <- read.csv(out("PUBH3242-screening-summary.csv"))
q1           <- read.csv(out("PUBH3242-q1-frequency.csv"))
q2_crosstab  <- read.csv(out("PUBH3242-q2-crosstab.csv"))
trial_matrix <- read.csv(out("PUBH3242-trial-matrix.csv"), fileEncoding = "UTF-8")
total_trials <- nrow(trial_matrix)
n_note <- paste0(source_note, ". n = ", total_trials, " trials")

# =============================================================================
# FIGURE 1. Flow diagram, six searches down to 23 trials
# PRISMA style, which is how systematic reviews usually show screening.
# Main path goes down the left, and whatever got removed branches off to the
# right with the reasons.
# =============================================================================
n_hits     <- screening_summary$n[screening_summary$step == "Search results"]
n_unique   <- screening_summary$n[screening_summary$step == "Unique records"]
n_included <- screening_summary$n[screening_summary$step == "Trials included"]
excluded   <- screening_summary[screening_summary$step == "Excluded", ]
n_excluded <- sum(excluded$n)
n_dupes    <- n_hits - n_unique
stopifnot(n_unique - n_excluded == n_included)  # boxes have to add up

# Drop the "Excluded: " bit (left over from an older bar chart version)
reason_text <- sub("^Excluded: ", "", excluded$label)
reason_text <- paste0(toupper(substr(reason_text, 1, 1)), substring(reason_text, 2))
reason_lines <- paste0(reason_text, " (n = ", excluded$n, ")", collapse = "\n")

# Boxes placed on a 0 to 10 grid. x/y = center of the box, w/h = size
boxes <- tibble::tribble(
  ~id,        ~x,   ~y,  ~w,  ~h,
  "hits",     2.7,  9.0, 5.0, 1.2,
  "unique",   2.7,  5.6, 5.0, 1.2,
  "included", 2.7,  1.6, 5.0, 1.2,
  "dupes",    7.9,  7.3, 3.8, 0.9,
  "excluded", 7.9,  3.6, 3.8, 3.0
)
boxes$label <- c(
  sprintf("Records found by six ClinicalTrials.gov searches\n(n = %d)", n_hits),
  sprintf("Unique records screened\n(n = %d)", n_unique),
  sprintf("Trials included in the analysis\n(n = %d)", n_included),
  sprintf("Duplicates removed (n = %d)", n_dupes),
  reason_lines  # the bold heading gets drawn separately below
)
boxes$fill <- ifelse(boxes$id == "included", NAVY, "white")
boxes$text <- ifelse(boxes$id == "included", "white", INK)
boxes$face <- ifelse(boxes$id == "included", "bold", "plain")
# Exclusion box is a list, so left-align it
boxes$hj <- ifelse(boxes$id == "excluded", 0, 0.5)
boxes$tx <- ifelse(boxes$id == "excluded", boxes$x - boxes$w / 2 + 0.45, boxes$x)
# Push the reasons down a bit to make room for the heading
boxes$ty <- ifelse(boxes$id == "excluded", boxes$y - 0.25, boxes$y)
ex <- boxes[boxes$id == "excluded", ]
excluded_heading <- data.frame(x = ex$x - ex$w / 2 + 0.25, y = ex$y + ex$h / 2 - 0.42,
                               label = sprintf("Records excluded (n = %d)", n_excluded))

# Arrows go down the main path and right to each side box.
# The gaps make the arrows stop just short of the boxes instead of touching.
gap_v <- 0.15   # vertical gap (grid units)
gap_h <- 0.12   # horizontal gap (grid units)
arrows <- tibble::tribble(
  ~x,  ~y,                    ~xend,             ~yend,
  2.7, 9.0 - 0.6 - gap_v,     2.7,               5.6 + 0.6 + gap_v,  # hits -> unique
  2.7, 5.6 - 0.6 - gap_v,     2.7,               1.6 + 0.6 + gap_v,  # unique -> included
  2.7, 7.3,                   7.9 - 1.9 - gap_h, 7.3,                # branch -> duplicates
  2.7, 3.6,                   7.9 - 1.9 - gap_h, 3.6                 # branch -> excluded
)

fig1 <- ggplot() +
  geom_segment(data = arrows, aes(x, y, xend = xend, yend = yend),
               linewidth = 0.4, colour = INK,
               arrow = arrow(length = unit(0.08, "in"), type = "closed")) +
  geom_rect(data = boxes, aes(xmin = x - w / 2, xmax = x + w / 2,
                              ymin = y - h / 2, ymax = y + h / 2, fill = I(fill)),
            colour = INK, linewidth = 0.4) +
  geom_text(data = excluded_heading, aes(x, y, label = label), hjust = 0,
            family = FAM, size = 3.5, fontface = "bold", colour = INK) +
  geom_text(data = boxes, aes(tx, ty, label = label, colour = I(text),
                              fontface = face, hjust = hj),
            family = FAM, size = 3.5, lineheight = 1.1) +
  scale_x_continuous(limits = c(0, 10), expand = c(0, 0)) +
  scale_y_continuous(limits = c(0.8, 9.8), expand = c(0, 0)) +
  labs(title = "Selection of senolytic trials from ClinicalTrials.gov") +
  theme_void(base_family = FAM) +
  theme(plot.title = element_text(face = "bold", size = 13, colour = INK,
                                  hjust = 0.5, margin = margin(b = 8)),
        plot.margin = margin(8, 8, 8, 8))
save_fig(fig1, "Figure1_screening.png", height = 3.9)

# =============================================================================
# FIGURE 2 (Q1). Trials listing each category, primary vs secondary
# Side-by-side bars so you can compare primary and secondary in each
# category. I didn't stack them because a trial can be at both levels, so a
# stack would look like a total that doesn't exist. Each bar has its count on
# top so nobody has to read it off the axis.
# =============================================================================
fig2_data <- q1 %>%
  mutate(
    # Line breaks so the labels fit under each pair of bars
    category = recode(category,
      "Biological markers" = "Biological\nmarkers",
      "Physical function"  = "Physical\nfunction",
      "Cognition or condition-specific health" = "Cognition or\ncondition health",
      "Patient-reported outcomes" = "Patient-\nreported",
      "Safety or feasibility" = "Safety or\nfeasibility"),
    category = factor(category, levels = unique(category)),
    outcome_type = factor(outcome_type, levels = c("Primary", "Secondary"))
  )
dodge <- position_dodge(width = 0.78)

fig2 <- ggplot(fig2_data, aes(category, trials, fill = outcome_type)) +
  geom_col(position = dodge, width = 0.72) +
  geom_text(aes(label = trials), position = dodge, vjust = -0.45,
            family = FAM, size = 3.6, colour = INK) +
  scale_fill_manual(values = c(Primary = PRIMARY, Secondary = SECOND),
                    labels = c(Primary = "Primary outcome", Secondary = "Secondary outcome")) +
  scale_y_continuous(limits = c(0, 20), breaks = seq(0, 20, 5),
                     expand = expansion(mult = c(0, 0.02))) +
  # Just a short title. The counting rule and source are in the caption.
  labs(title = "Trials listing each outcome category by outcome level",
       x = "Outcome category", y = "Number of trials") +
  theme_report() +
  theme(axis.ticks.x = element_blank(),            # no tick marks needed under the labels
        axis.title.x = element_text(margin = margin(t = 6)))
save_fig(fig2, "Figure2_q1_categories.png", height = 3.4)

# =============================================================================
# FIGURE 3 (Q2). Mosaic plot, biomarker vs patient-relevant
# Column WIDTH = trials that did or didn't list a biological marker.
# Box HEIGHT = how many of those also listed a patient-relevant outcome.
# So each box's area matches its number of trials, and you see all four
# groups at once. A Venn diagram has nowhere to put the "neither" trials.
# =============================================================================
box_label <- c("Both kinds" = "both kinds", "Biomarker only" = "biomarker only",
               "Patient-relevant only" = "patient-\nrelevant\nonly", "Neither" = "neither")
gap <- 0.2  # little white gap between the columns (in trials)
n_bio_yes <- sum(q2_crosstab$trials[q2_crosstab$any_bio])
n_bio_no  <- total_trials - n_bio_yes

fig3_data <- q2_crosstab %>%
  mutate(
    col_total = ifelse(any_bio, n_bio_yes, n_bio_no),
    xmin = ifelse(any_bio, 0, n_bio_yes + gap),
    xmax = ifelse(any_bio, n_bio_yes, total_trials + gap),
    # patient-relevant boxes on top, the rest underneath
    ymin = ifelse(any_pr, 1 - trials / col_total + 0.01, 0),
    ymax = ifelse(any_pr, 1, trials / col_total - 0.01),
    # one-line label if the box is wide, stacked if it's narrow
    label = ifelse(any_bio, paste(trials, sub("\n", " ", box_label[box])),
                   paste(trials, box_label[box], sep = "\n")),
    big   = box == "Both kinds"
  )

fig3 <- ggplot(fig3_data) +
  # Colors come from FIG3_FILLS in settings. Labels are on the boxes, so no legend.
  geom_rect(aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax,
                fill = I(FIG3_FILLS[box]))) +
  geom_text(aes((xmin + xmax) / 2, (ymin + ymax) / 2, label = label,
                size = ifelse(big, 4.8, ifelse(any_bio, 3.9, 3.3)),
                fontface = ifelse(big, "bold", "plain"),
                colour = I(FIG3_TEXT[box])),
            family = FAM, lineheight = 0.9) +
  scale_size_identity() +
  scale_x_continuous(breaks = c(n_bio_yes / 2, n_bio_yes + gap + n_bio_no / 2),
                     labels = c(sprintf("Yes (%d trials)", n_bio_yes), sprintf("No (%d trials)", n_bio_no)),
                     expand = c(0, 0)) +
  scale_y_continuous(labels = scales::percent, expand = c(0, 0)) +
  # Just a short title. How to read it and the source are in the caption.
  labs(title = "Trials listing biological markers and patient-relevant outcomes",
       x = "Listed a biological marker", y = "Share of trials in the column") +
  theme_report() +
  theme(axis.title.x = element_text(margin = margin(t = 6)))
save_fig(fig3, "Figure3_q2_mosaic.png", height = 3.6)

# =============================================================================
# FIGURE 4 (Q3). One row of tiles per trial, grouped by treatment
# One row per trial so you can see which trials are behind each group count.
# Tile color = level (primary, secondary, both). The navy dot marks trials
# that listed both kinds, so you don't have to rely on color alone.
# Two panels side by side so all 23 fit in about half a page: fisetin and
# other agents on the left, D+Q on the right.
# =============================================================================
# Same layout as the tile chart in my slides: flat two-line column headers,
# wide tiles, group headers in caps. Report wording (primary/secondary) and Times.
tile_cols <- c(biological_markers    = "Biomarker",
               patient_relevant      = "Patient-\nrelevant",
               safety_or_feasibility = "Safety",
               both                  = "Both\nkinds")
level_lab <- c("P" = "Primary", "S" = "Secondary", "P+S" = "Both levels", "-" = "Not listed")
xlv       <- unname(tile_cols)

# Group headers like "Fisetin (4 of 7 listed both)"
group_head <- trial_matrix %>%
  group_by(treatment_group) %>%
  summarise(both = sum(both_kinds), n = n(), .groups = "drop") %>%
  # shorter name so the label column doesn't eat all the space
  mutate(short = recode(treatment_group, "Other agents or multiple regimens" = "Other agents"),
         head  = sprintf("%s  (%d of %d listed both)", toupper(short), both, n))

# Rows for one panel: the group header, then its trials
build_rows <- function(groups) {
  bind_rows(lapply(groups, function(g) bind_rows(
    tibble::tibble(short_name = group_head$head[group_head$treatment_group == g], header = TRUE),
    trial_matrix %>% filter(treatment_group == g) %>% mutate(header = FALSE)
  )))
}

rows <- bind_rows(build_rows(group_order[c(1, 3)]) %>% mutate(panel = "A"),
                  build_rows(group_order[2])       %>% mutate(panel = "B")) %>%
  group_by(panel) %>% mutate(pos = row_number()) %>% ungroup() %>%
  mutate(key = paste0(panel, sprintf("%02d", pos)))
# Add blank rows to the shorter panel so both panels line up
pad <- max(table(rows$panel)) - table(rows$panel)
for (p in names(pad)[pad > 0]) {
  rows <- bind_rows(rows, tibble::tibble(short_name = "", header = FALSE, panel = p,
                                         key = paste0(p, "z", seq_len(pad[[p]]))))
}
lv <- rev(rows$key)

# Bold group headers, plain trial names. ggplot can't bold just some axis
# labels without another package, so this uses plotmath bold(). deparse()
# handles names with apostrophes like "Alzheimer's".
row_label <- function(keys) {
  r <- rows[match(keys, rows$key), ]
  txt <- ifelse(r$header, sprintf("bold(%s)", vapply(r$short_name, deparse, "")),
                vapply(r$short_name, deparse, ""))
  parse(text = txt)
}

trials <- rows %>% filter(!header, !is.na(nct_id))
long <- trials %>%
  pivot_longer(c(biological_markers, patient_relevant, safety_or_feasibility),
               names_to = "col", values_to = "mark") %>%
  mutate(col  = factor(tile_cols[col], levels = xlv),
         fill = factor(level_lab[mark], levels = level_lab))
dots <- trials %>% filter(both_kinds)
hl   <- trials %>% filter(short_name %in% highlight_trials)

fig4 <- ggplot() +
  geom_blank(data = rows, aes(x = factor(xlv[1], levels = xlv), y = factor(key, levels = lv))) +
  # Box around the two rows the caption talks about
  geom_tile(data = hl, aes(x = 2.5, y = factor(key, levels = lv)), width = 4.4, height = 1,
            fill = NA, colour = NAVY, linewidth = 0.6) +
  geom_tile(data = long, aes(col, factor(key, levels = lv), fill = fill),
            width = 0.86, height = 0.72) +
  # mapping shape just so the dot shows up in the legend
  geom_point(data = dots, aes(factor(xlv[4], levels = xlv), factor(key, levels = lv),
                              shape = "Listed both kinds"),
             size = 2.4, colour = NAVY) +
  scale_shape_manual(values = c("Listed both kinds" = 16)) +
  guides(fill = guide_legend(order = 1), shape = guide_legend(order = 2)) +
  facet_wrap(~panel, scales = "free_y", nrow = 1) +
  # extra room above the first group header so it doesn't crowd the column labels
  scale_y_discrete(labels = row_label, expand = expansion(add = c(0.6, 0.8))) +
  scale_x_discrete(limits = xlv, position = "top") +
  scale_fill_manual(values = setNames(c(PRIMARY, SECOND, BOTHLVL, NONE), level_lab), drop = FALSE) +
  labs(title = "Outcomes listed by each trial grouped by treatment", x = NULL, y = NULL) +
  theme_report(base = 11) +
  theme(
    axis.line = element_blank(), axis.ticks = element_blank(),
    axis.text.y = element_text(hjust = 0, size = 10.5),
    axis.text.x.top = element_text(size = 9, lineheight = 0.9, vjust = 0, margin = margin(b = 4)),
    strip.text = element_blank(), panel.spacing = unit(30, "pt"),
    # more breathing room between title, legend and column headers
    plot.title = element_text(face = "bold", size = 13, colour = INK, hjust = 0.5, margin = margin(b = 10)),
    legend.key.size = unit(11, "pt"), legend.box.spacing = unit(12, "pt"),
    # nudge the legend left so it sits centered under the title
    legend.justification = c(0.1, 0.5),
    legend.spacing.x = unit(4, "pt"), legend.text = element_text(size = 10, margin = margin(r = 10))
  )
# center the title and legend over the whole image, not just the tile area
fig4 <- fig4 + theme(plot.title.position = "plot")
save_fig(fig4, "Figure4_q3_tiles.png", height = 5.3, width = 11)
