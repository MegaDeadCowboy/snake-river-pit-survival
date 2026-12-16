# Raw data and how to reproduce every pull

All data come from Columbia River DART (Columbia Basin Research, University of
Washington). PIT-tag data are courtesy of the Pacific States Marine Fisheries
Commission (PTAGIS). No PTAGIS account is needed.

## 1. Per-fish detections: `dart/esu_<ESU>_<rear>_<year>_<project>.csv`

- **Query:** Columbia Basin ESU/DPS PIT Tag Observation Detail,
  https://www.cbr.washington.edu/dart/query/esu_detail
- **Endpoint:** `https://www.cbr.washington.edu/dart/cs/php/rpt/esu_detail.php`
- **Script:** `data-raw/pull_dart.R` (rerun it to reproduce every file)
- **Pulled:** 15 Dec 2026

| Parameter | Value | Meaning |
|---|---|---|
| `outputFormat` | `csv` | CSV instead of HTML |
| `esu_type` | `SR_Ch1` | Snake River spring/summer Chinook ESU |
| `rear_type` | `W` or `H` | Wild or hatchery |
| `year` | 2018, 2019 | **Detection** year (not release year) |
| `proj` | `LWG LGS LMN IHA MCN JDA BON TWX` | One dam (or the estuary trawl) per file |
| `stage` | `J` | Juvenile detections only |
| `span`, `startdate`, `enddate` | `no`, `1/1`, `12/31` | Whole calendar year |

Project codes and the detectors behind them: LWG = Lower Granite bypass and
spillway (GRJ, GRS); LGS = Little Goose (GOJ); LMN = Lower Monumental (LMJ);
IHA = Ice Harbor (ICH); MCN = McNary (MCJ); JDA = John Day (JDJ); BON =
Bonneville (B2J, BCC and others); TWX = estuary towed trawl, rkm 75.

**Format notes (checked on the first file before writing the parser):**
- One row per fish per site: the first detection at that site in the year.
- After the data, DART appends a `Notes:` block with column definitions and a
  citation. `read_dart_obs()` cuts the file there.
- `Stage` is padded (`"J "`); the reader trims it.
- `Year` is the detection year. Fish tagged the previous summer or fall
  (overwinter migrants) show up in the next year's file, which is what we want
  for migration-year cohorts.
- **There is no transport field.** A fish detected at Lower Granite and put on
  a barge looks the same as one returned to the river. See the decision log.

## 2. DART's published CJS estimates: `dart_trends_cjs_snake_spsu_chinook.csv`

- **Source:** DART Columbia Basin Annual Trends, measure "Smolt Survival (CJS)",
  https://www.cbr.washington.edu/trends/index.php?format=measure&measure=smoltsurvivals
- Each row of that page links to a chart page
  (`/cgi/trends/stchart.pl?item_id=<id>&show_status=0`) whose data table gives
  the estimate and SE by year. The `source_url` column holds that link for
  every row.
- **Filter used:** Chinook, run Spring or Summer, reaches that start or end at
  Lower Granite (Release to LGR, and LGR to LGS, LMN, MCN, JDA).
- **Coverage:** hatchery release groups only (DART publishes no wild groups on
  this page), 2000 to 2025, 46 group and reach combinations, 1,850 rows.
- Reaches are cumulative from Lower Granite (e.g. LGR to McNary), and where a
  group has several PIT-tag release files DART reports the arithmetic mean of
  their estimates.
- **Pulled:** 15 Dec 2026.

## 3. Daily transport counts: `dart/transport_daily_<first>_<last>.csv`

- **Query:** DART Transportation, Graphics & Text,
  https://www.cbr.washington.edu/dart/query/transport_graph_text
  (data courtesy of the Fish Passage Center)
- **Endpoint:** `https://www.cbr.washington.edu/dart/cs/php/rpt/mg.php`
- **Script:** the last block of `data-raw/pull_dart.R`
- **Pulled:** 16 Dec 2026

| Parameter | Value |
|---|---|
| `mgconfig` | `transport` |
| `outputFormat` | `csvSingle` (one value per row) |
| `year[]` | each year |
| `loc[]` | `LWG`, `LGS`, `LMN`, `MCN` (McNary stopped transporting after 2012) |
| `data[]` | `Transported`, `Bypassed` |
| `ftype[]` | `Chin1` (yearling Chinook) |
| `startdate`, `enddate` | `1/1`, `12/31` |

Columns: year, mm-dd, location, parameter, unit, datatype, value (fish/day,
`NA` where there's no count). The file starts with a blank line.
In 2018 and 2019 the main season started on 24 April at all three Snake
River dams, with a few earlier trips from Lower Granite.
