# Small hand-made detections so we know exactly what build_ch() should do.

make_obs <- function() {
  # Three fish. tibble::tribble() writes a table row by row (handy for tests).
  tibble::tribble(
    ~tag_id, ~project, ~obs_time,                       ~stage, ~length_mm, ~release_site, ~sp_rrt,
    # Fish A: LWG on a free day, then LGS, then BON.
    "A",     "LWG",    as.POSIXct("2019-04-10 08:00"),  "J",    90,         "X",           "11W",
    "A",     "LGS",    as.POSIXct("2019-04-13 08:00"),  "J",    90,         "X",           "11W",
    "A",     "BON",    as.POSIXct("2019-04-20 08:00"),  "J",    90,         "X",           "11W",
    # Fish B: LWG on a free day, then LGS on a transport day (barged?),
    # then a trawl detection that must be dropped after removal.
    "B",     "LWG",    as.POSIXct("2019-04-20 08:00"),  "J",    95,         "X",           "11W",
    "B",     "LGS",    as.POSIXct("2019-04-25 08:00"),  "J",    95,         "X",           "11W",
    "B",     "TWX",    as.POSIXct("2019-05-02 08:00"),  "J",    95,         "X",           "11W",
    # Fish C: LWG on a transport day: not part of the release group.
    "C",     "LWG",    as.POSIXct("2019-04-25 08:00"),  "J",    88,         "X",           "11W"
  )
}

tdays <- tibble::tibble(
  project = c("LWG", "LGS"),
  date = as.Date(c("2019-04-25", "2019-04-25"))
)

test_that("capture histories follow site order", {
  ch <- build_ch(make_obs())
  a <- ch[ch$tag_id == "A", ]
  expect_equal(a$ch, "1100010")   # LWG LGS LMN MCN JDA BON TWX
  expect_equal(nrow(ch), 3)        # no transport info: everyone released
})

test_that("transport days exclude releases and censor downstream", {
  ch <- build_ch(make_obs(), tdays = tdays)
  expect_false("C" %in% ch$tag_id)           # detected at LWG on a barge day
  b <- ch[ch$tag_id == "B", ]
  expect_equal(b$removed, 2L)                # removed at occasion 2 (LGS)
  expect_equal(b$ch, "1100000")              # trawl detection dropped
  expect_equal(ch$removed[ch$tag_id == "A"], 0L)
})
