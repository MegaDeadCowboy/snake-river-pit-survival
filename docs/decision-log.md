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

## OPEN: How to handle transported fish
**Evidence.** First fit, 2018 wild fish: survival from Lower Granite to Little
Goose comes out at 0.70, and 55% of fish detected at Lower Granite are never
seen again. For hatchery groups, our LGR to McNary estimates are 0.2 to 0.4
below DART's (z of -2.3 to -5.0). Fish barged from Lower Granite disappear
from the in-river detections, so CJS counts them as dead.
**Problem.** The ESU detail export has no transport flag.
**Options.** See the thread.
