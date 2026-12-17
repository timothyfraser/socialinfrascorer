# Tests for get_remaining_queries() against the fn_fair_use_status RPC.
# HTTP goes through the fake backend in helper-fake-backend.R
# (options(socialinfrascorer.backend = )); nothing hits the network.

fake_url = "https://example.supabase.co"

authed_client = function() {
  si_client(fake_url, anon_key = "anon-key", access_token = "user-token")
}

# Answer every request with a literal JSON string; returns the fake backend
# so a test can read the requests it recorded.
local_json_backend = function(json, status = 200L, .env = parent.frame()) {
  fake = fake_backend(status, json)
  withr::local_options(socialinfrascorer.backend = fake$fn, .local_envir = .env)
  fake
}

free_tier_json = '{
  "tier": "free",
  "display_name": "Free",
  "limits": {"concurrent": 3, "per_hour": 30, "per_day": 200,
             "km2_per_hour": 15000, "km2_per_day": 50000, "waiting": 10},
  "usage": {"running": 1, "waiting": 2, "hour_requests": 4,
            "hour_km2": 120.5, "day_requests": 37, "day_km2": 980.25},
  "resets": {"hour_at": "2026-10-11T15:30:00+00:00",
             "day_at": "2026-10-12T09:00:00.123456+00:00"}
}'

unlimited_json = '{
  "tier": "developer",
  "display_name": "Developer",
  "limits": {"concurrent": -1, "per_hour": -1, "per_day": -1,
             "km2_per_hour": -1, "km2_per_day": -1, "waiting": -1},
  "usage": {"running": 0, "waiting": 0, "hour_requests": 12,
            "hour_km2": 0, "day_requests": 450, "day_km2": 0},
  "resets": {"hour_at": null, "day_at": null}
}'

test_that("calls fn_fair_use_status with an empty JSON object body", {
  fake = local_json_backend(free_tier_json)

  get_remaining_queries(authed_client())

  calls = fake$calls()
  expect_length(calls, 1)
  expect_equal(calls[[1]]$method, "POST")
  expect_equal(calls[[1]]$url, paste0(fake_url, "/rest/v1/rpc/fn_fair_use_status"))
  expect_equal(calls[[1]]$body, "{}")
  expect_equal(unname(calls[[1]]$headers[["Authorization"]]), "Bearer user-token")
})

test_that("flattens the free-tier response and computes remaining counts", {
  local_json_backend(free_tier_json)

  out = get_remaining_queries(authed_client())

  expect_s3_class(out, "tbl_df")
  expect_equal(nrow(out), 1L)
  expect_named(out, c(
    "tier", "display_name",
    "per_day", "day_requests", "remaining_today",
    "per_hour", "hour_requests", "remaining_this_hour",
    "km2_per_day", "day_km2", "km2_per_hour", "hour_km2",
    "concurrent", "running", "waiting_limit", "waiting",
    "hour_resets_at", "day_resets_at"
  ))

  expect_equal(out$tier, "free")
  expect_equal(out$display_name, "Free")
  expect_equal(out$per_day, 200)
  expect_equal(out$day_requests, 37)
  expect_equal(out$remaining_today, 163)
  expect_equal(out$per_hour, 30)
  expect_equal(out$hour_requests, 4)
  expect_equal(out$remaining_this_hour, 26)
  expect_equal(out$km2_per_day, 50000)
  expect_equal(out$day_km2, 980.25)
  expect_equal(out$km2_per_hour, 15000)
  expect_equal(out$hour_km2, 120.5)
  expect_equal(out$concurrent, 3)
  expect_equal(out$running, 1)
  expect_equal(out$waiting_limit, 10)
  expect_equal(out$waiting, 2)

  expect_s3_class(out$hour_resets_at, "POSIXct")
  expect_equal(
    out$hour_resets_at,
    as.POSIXct("2026-10-11 15:30:00", tz = "UTC")
  )
  expect_equal(
    as.numeric(out$day_resets_at),
    as.numeric(as.POSIXct("2026-10-12 09:00:00", tz = "UTC")) + 0.123456,
    tolerance = 1e-6
  )
})

test_that("unlimited limits (-1) become NA, and so do their remaining counts", {
  local_json_backend(unlimited_json)

  out = get_remaining_queries(authed_client())

  expect_equal(out$tier, "developer")
  for (col in c("per_day", "per_hour", "km2_per_day", "km2_per_hour",
                "concurrent", "waiting_limit", "remaining_today",
                "remaining_this_hour")) {
    expect_true(is.na(out[[col]]), info = col)
  }
  # Usage is still reported for unlimited accounts.
  expect_equal(out$day_requests, 450)
  expect_equal(out$hour_requests, 12)
  # Null reset times come back as NA POSIXct.
  expect_s3_class(out$hour_resets_at, "POSIXct")
  expect_true(is.na(out$hour_resets_at))
  expect_true(is.na(out$day_resets_at))
})

test_that("remaining counts never go below zero", {
  over_json = sub('"day_requests": 37', '"day_requests": 250', free_tier_json)
  over_json = sub('"hour_requests": 4', '"hour_requests": 31', over_json)
  local_json_backend(over_json)

  out = get_remaining_queries(authed_client())

  expect_equal(out$remaining_today, 0)
  expect_equal(out$remaining_this_hour, 0)
})

test_that("requires a signed-in client", {
  anon = si_client(fake_url, anon_key = "anon-key")
  expect_error(get_remaining_queries(anon), "sign_in")
})

test_that("server errors are surfaced", {
  local_json_backend('{"message": "JWT expired"}', status = 401L)
  err = expect_error(
    get_remaining_queries(authed_client()),
    "JWT expired",
    class = "si_http_error"
  )
  expect_equal(err$status, 401L)
})

test_that("timestamps with non-UTC offsets are converted to UTC", {
  expect_equal(
    si_parse_timestamp("2026-10-11T11:30:00-04:00"),
    as.POSIXct("2026-10-11 15:30:00", tz = "UTC")
  )
  expect_equal(
    si_parse_timestamp("2026-10-11T15:30:00Z"),
    as.POSIXct("2026-10-11 15:30:00", tz = "UTC")
  )
  expect_true(is.na(si_parse_timestamp(NULL)))
  expect_true(is.na(si_parse_timestamp("not a time")))
})

test_that("subscription functions have been removed", {
  ns = asNamespace("socialinfrascorer")
  for (nm in c("si_change_subscription", "change_subscription", "si_get_subscription", "get_subscription")) {
    expect_false(exists(nm, envir = ns, inherits = FALSE), info = nm)
  }
})
