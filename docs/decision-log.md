# Decision log

## 2026-12-15: Use DART's ESU observation-detail query, not the tag-file tool
**Context.** The plan named DART's "Tag Files for CJS & Travel Time" query.
It turned out to be a front end: it lists tag files, then runs DART's own
CJS and emails the results. It does not serve per-fish capture histories.
**Decision.** Build capture histories from the "Columbia Basin ESU/DPS PIT Tag
Observation Detail" query, which returns every fish's first detection at a
dam as CSV, with no email or account needed.
**Consequence.** The reader is `read_dart_obs()` rather than the planned
`read_dart_tagfile()`. The release group is fish detected at Lower Granite
(a "virtual release"), which matches the LGR to Bonneville question.

## 2026-12-15: Validation target is DART's Annual Trends CJS table
**Context.** DART's "PIT Tag Survival & Travel Time" site (pitsurv) only
covers 1993 to 2009.
**Decision.** Validate against DART's Annual Trends "Smolt Survival (CJS)"
estimates, which run 2000 to 2025 with SEs.
**Consequence.** These are hatchery release groups only, and reaches end at
John Day (LGR to JDA at most), so validation is per hatchery group and
reach, not wild LGR to BON.

## 2026-12-16: Handle barged fish by date
**Context.** Fish barged from a collector dam never show up downstream, so a
CJS model counts them as dead. The first 2018 wild fit gave 0.70 survival
from Lower Granite to Little Goose, and 55% of fish detected at Lower Granite
were never seen again. DART's per-fish export has no transport flag.
**Options considered.** (1) Use only fish that passed before barging, from
DART's daily transport counts. (2) DART's emailed CJS tool, which needs a
manual round trip each year. (3) Look for per-fish transport records, which
likely needs a PTAGIS account.
**Decision (Carver, option 1).**
- Release group: fish detected at Lower Granite on a day that is neither in
  its transport season nor a day with an early transport trip.
- Season = from the first day on which the next 7 days transported more fish
  than were bypassed, to the last day with any transport. Within the season,
  a day with zero transported still counts, because fish are held for the
  next barge. In 2019, fish detected at Lower Granite on such days in May
  were re-detected downstream about as rarely as fish on barge days (about
  25%, versus about 70% in early April).
- Downstream: a fish detected at Little Goose or Lower Monumental (or McNary
  before 2013) on one of that dam's transport days is censored there. In
  `marked` this means fixing its detection probability to 0 after that
  occasion, which gives the loss-on-capture likelihood. Fixing Phi to 0
  crashes `marked` 1.2.8.
**Result.** Lower Granite to Little Goose survival is 0.955 (SE 0.019) in
2018 and 0.927 (SE 0.030) in 2019. Lower Granite to Bonneville is 0.46
(SE 0.22) in 2018 and 0.56 (SE 0.12) in 2019.
**Costs.** The release group shrinks to early migrants: 3,943 of 11,838 wild
fish in 2018, almost all detected in March and April. The results describe
early-season in-river survival, not the whole run. This goes in the
report's limitations section.

## OPEN: The validation target barely overlaps the new release group
DART's published CJS groups are hatchery releases, and most hatchery fish
reach Lower Granite after barging starts. Only 3 groups in 2018–2019 have
at least 100 pre-barging fish: SAWT 2018 (z = -1.1), IMNAHW 2019 (z = +2.0)
and KNOXB 2019 (z = -0.6), with SEs of 0.06 to 0.29. A better benchmark for
wild Lower Granite to Bonneville survival is still needed.

## OPEN: The last reaches are weakly identified
Bonneville and estuary-trawl detection probabilities are low (about 0.1 to
0.2), so JDA to BON survival has a large SE or sits at the 1.0 boundary.
BON to TWX can't be separated from TWX detection (the usual last-reach
problem). Options: pool years, or pool the PD7 estuary array with TWX the
way DART's "Estuary" group does.
