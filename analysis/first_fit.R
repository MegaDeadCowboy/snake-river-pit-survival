# first_fit.R
# First CJS fit: 2018 wild Snake River spring/summer Chinook, released
# (detected) at Lower Granite. Run from the project root:
#   Rscript analysis/first_fit.R
#
# Until the package skeleton exists, we source() the function files directly.

for (f in list.files("R", full.names = TRUE)) source(f)

obs <- read_dart_year("data-raw/dart", year = 2018, rear = "W")

# Barging: release only fish that passed Lower Granite before the transport
# season, and censor fish detected at a dam while it was transporting.
tdays <- transport_days(
  read_dart_transport("data-raw/dart/transport_daily_2018_2019.csv")
)
ch  <- build_ch(obs, tdays = tdays) # one row per fish, `ch` like "1010000"
est <- fit_cjs(ch, default_sites) # tidy Phi (per reach) and p (per site)

print(est)
print(cumulative_survival(est, from = "LWG", to = "BON"))
