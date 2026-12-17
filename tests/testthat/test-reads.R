# B2 to B5, B9 and B11: reads work signed out, sites come from the open API in
# one call, shapes come back as GeoJSON, aliases are matched by id. HTTP is
# faked; nothing hits the network.

# ---- B11: sites from the open REST API -----------------------------------------

test_that("get_sites makes one GET to the open API and returns every row in order", {
  fake = reads_sites_backend(2500)
  withr::local_options(socialinfrascorer.backend = fake$fn)

  sites = get_sites(fake_client(), "L1")

  calls = fake$calls()
  expect_length(calls, 1)
  expect_equal(calls[[1]]$method, "GET")
  expect_equal(calls[[1]]$url, "https://api.example.test/base/locations/L1/sites/geojson")
  expect_equal(nrow(sites), 2500L)
  expect_equal(sites$place_id, paste0("p", 1:2500))
})

test_that("get_sites stops at limit and keeps the first rows", {
  fake = reads_sites_backend(50)
  withr::local_options(socialinfrascorer.backend = fake$fn)

  sites = get_sites(fake_client(), "L1", limit = 7)
  expect_length(fake$calls(), 1)
  expect_equal(sites$place_id, paste0("p", 1:7))

  expect_equal(nrow(get_sites(fake_client(), "L1", limit = 500)), 50L)
})

test_that("get_sites URL-encodes the location id and trims it", {
  fake = reads_sites_backend(1)
  withr::local_options(socialinfrascorer.backend = fake$fn)

  get_sites(fake_client(), " a b/c ")
  expect_equal(fake$calls()[[1]]$url, "https://api.example.test/base/locations/a%20b%2Fc/sites/geojson")
})

test_that("get_sites uses the default api_url, and SI_API_URL overrides it", {
  fake = reads_sites_backend(1)
  withr::local_options(socialinfrascorer.backend = fake$fn)

  withr::local_envvar(SI_API_URL = NA)
  get_sites(client(), "000000000000018")
  expect_equal(
    fake$calls()[[1]]$url,
    "https://socialinfrastructure.info/content/7194022a-1e64-433b-894c-f992d5ca5aca/locations/000000000000018/sites/geojson"
  )

  withr::local_envvar(SI_API_URL = "https://self-hosted.example.com/api/")
  cli = client()
  expect_equal(cli$api_url, "https://self-hosted.example.com/api")
  get_sites(cli, "L1")
  expect_equal(fake$calls()[[2]]$url, "https://self-hosted.example.com/api/locations/L1/sites/geojson")

  # An empty variable falls back to the default; the argument beats the variable.
  withr::local_envvar(SI_API_URL = "")
  expect_match(client()$api_url, "^https://socialinfrastructure\\.info/content/")
  withr::local_envvar(SI_API_URL = "https://env.example.com")
  expect_equal(client(api_url = "https://arg.example.com/")$api_url, "https://arg.example.com")
})

test_that("get_sites sends no Authorization or apikey header, even when signed in", {
  fake = reads_sites_backend(2)
  withr::local_options(socialinfrascorer.backend = fake$fn)

  get_sites(fake_client("jwt"), "L1")
  get_sites(fake_client(), "L1")

  for (req in fake$calls()) {
    names_lower = tolower(names(req$headers))
    expect_false("authorization" %in% names_lower)
    expect_false("apikey" %in% names_lower)
  }
})

test_that("get_sites retries a 503 twice and then reports the error", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = reads_backend(function(req, k) reads_reply('{"error":"Service unavailable"}', status = 503L))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  err = expect_error(get_sites(fake_client(), "L1"), class = "si_http_error")
  expect_equal(err$status, 503L)
  expect_length(fake$calls(), 3)
})

test_that("get_sites raises si_http_error with the server's message on 404 and 400", {
  fake = reads_backend(function(req, k) reads_reply('{"error":"Location not found"}', status = 404L))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  err = expect_error(get_sites(fake_client(), "nope"), "Location not found", class = "si_http_error")
  expect_equal(err$status, 404L)
  expect_length(fake$calls(), 1)

  fake400 = reads_backend(function(req, k) reads_reply('{"error":"Bad location id"}', status = 400L))
  withr::local_options(socialinfrascorer.backend = fake400$fn)
  err400 = expect_error(get_sites(fake_client(), "!"), "Bad location id", class = "si_http_error")
  expect_equal(err400$status, 400L)
})

test_that("get_sites validates its arguments before any call", {
  fake = reads_sites_backend(10)
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(get_sites(fake_client(), ""), "location_id")
  expect_error(get_sites(fake_client(), "L1", limit = 0), "limit")
  expect_length(fake$calls(), 0)
})

# ---- B4: GeoJSON -------------------------------------------------------------

test_that("get_sites returns exactly six columns, in order, with their types", {
  fake = reads_sites_backend(3)
  withr::local_options(socialinfrascorer.backend = fake$fn)

  sites = get_sites(fake_client(), "L1")

  expect_s3_class(sites, "tbl_df")
  expect_equal(names(sites), c("place_id", "name", "type", "sources", "longitude", "latitude"))
  expect_equal(
    vapply(sites, function(col) class(col)[[1]], ""),
    c(place_id = "character", name = "character", type = "character",
      sources = "character", longitude = "numeric", latitude = "numeric")
  )
  expect_equal(sites$name, paste0("site ", 1:3))
  expect_equal(sites$sources, c("overture", "google_places+overture", "google_places"))
  expect_equal(sites$type, c("Place of Worship", "Park", "Place of Worship"))
  expect_equal(sites$longitude, -122 + (1:3) / 1e5)
  expect_equal(sites$latitude, rep(37.5, 3))
})

test_that("a missing or non-Point geometry gives NA coordinates, not an error", {
  body = list(
    type = "FeatureCollection",
    features = list(
      list(type = "Feature", geometry = NULL, properties = list(place_id = "a", name = "A", type = "Park", sources = "overture")),
      list(type = "Feature", geometry = list(type = "Polygon", coordinates = list()), properties = list(place_id = "b", name = "B", type = "Park", sources = "overture")),
      list(type = "Feature", geometry = list(type = "Point", coordinates = list(-76.5, 42.4)), properties = list(place_id = "c", name = NULL, type = "Park", sources = "overture"))
    )
  )
  fake = reads_backend(function(req, k) reads_reply(body))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  sites = get_sites(fake_client(), "L1")

  expect_equal(sites$place_id, c("a", "b", "c"))
  expect_equal(sites$longitude, c(NA, NA, -76.5))
  expect_equal(sites$latitude, c(NA, NA, 42.4))
  expect_true(is.na(sites$name[[3]]))
})

test_that("zero features give a zero-row tibble with the six columns and types", {
  fake = reads_backend(function(req, k) reads_reply(list(type = "FeatureCollection", features = list(), n_features = 0)))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  sites = get_sites(fake_client(), "L1")
  expect_equal(nrow(sites), 0L)
  expect_equal(names(sites), c("place_id", "name", "type", "sources", "longitude", "latitude"))
  expect_equal(
    vapply(sites, function(col) class(col)[[1]], ""),
    c(place_id = "character", name = "character", type = "character",
      sources = "character", longitude = "numeric", latitude = "numeric")
  )

  bounds = get_boundary_by_location_id(fake_client(), "nope")
  expect_equal(nrow(bounds), 0L)
  expect_true("geometry" %in% names(bounds))
})

test_that("boundaries come back with geometry as a GeoJSON string", {
  fake = reads_backend(function(req, k) reads_reply(reads_bounds_feature()))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  b = get_boundary_by_location_id(fake_client(), "000000000000003")

  req = fake$calls()[[1]]
  expect_equal(reads_path(req), "/rest/v1/rpc/fn_bounds_by_location_id")
  expect_equal(unname(req$headers[["Accept"]]), "application/geo+json")
  expect_equal(nrow(b), 1L)
  expect_type(b$geometry, "character")
  expect_equal(
    jsonlite::fromJSON(b$geometry, simplifyVector = FALSE),
    jsonlite::fromJSON(reads_json(reads_polygon), simplifyVector = FALSE)
  )
  expect_equal(b$name, "berkeley")
  expect_true(is.na(b$display_name))
  expect_equal(b$location_id, "000000000000003")

  b2 = get_boundary_by_area_id(fake_client(), "11111111-1111-4111-8111-111111111111")
  expect_equal(nrow(b2), 1L)
  expect_equal(reads_path(fake$calls()[[2]]), "/rest/v1/rpc/fn_bounds_by_area_id")

  b3 = get_boundary_by_place_name(fake_client(), "Albany")
  expect_equal(reads_path(fake$calls()[[3]]), "/rest/v1/rpc/fn_bounds_by_place_name")
  expect_equal(nrow(b3), 1L)
})

test_that("get_scorecard does not send the GeoJSON header", {
  fake = reads_backend(function(req, k) reads_reply('[{"location_id":"x","score":1}]'))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = get_scorecard(fake_client(), "x")

  req = fake$calls()[[1]]
  expect_equal(reads_path(req), "/rest/v1/rpc/fn_scorecard_result_by_location_id")
  accept = if ("Accept" %in% names(req$headers)) req$headers[["Accept"]] else ""
  expect_false(grepl("geo+json", accept, fixed = TRUE))
  expect_equal(nrow(out), 1L)
  expect_error(get_scorecard(fake_client()), "location_id")
})

# ---- B5: aliases -------------------------------------------------------------

la_bounds_row = '[{"location_id":"000000000000020","area_type":"location","area_id":"22222222-2222-4222-8222-222222222222","bounds_id":"b","name":"la","display_name":null,"osm_id":1,"geometry":"0106"}]'

alias_handler = function(search_body) {
  function(req, k) {
    if (grepl("fn_bounds_by_location_id", req$url, fixed = TRUE)) {
      return(reads_reply(la_bounds_row))
    }
    reads_reply(search_body)
  }
}

test_that("Los Angeles is found by id even when the normal search finds nothing", {
  for (text in c("Los Angeles", "los angeles", "  LOS ANGELES ")) {
    fake = reads_backend(alias_handler("[]"))
    withr::local_options(socialinfrascorer.backend = fake$fn)

    out = search_locations(fake_client(), text)

    expect_equal(nrow(out), 1L, info = text)
    expect_equal(out$location_id, "000000000000020")
    expect_equal(out$place_name, "Los Angeles")
    expect_equal(out$country, "US")
    expect_equal(out$state, "CA")
    expect_equal(out$area_id, "22222222-2222-4222-8222-222222222222")
    bounds_call = Filter(function(r) grepl("fn_bounds_by_location_id", r$url, fixed = TRUE), fake$calls())
    expect_length(bounds_call, 1)
    expect_equal(bounds_call[[1]]$body, '{"p_location_id":"000000000000020"}')
  }
})

test_that("an alias row replaces the same id in the normal search, one row only", {
  normal = '[{"location_id":"000000000000020","area_type":"location","area_id":"22222222-2222-4222-8222-222222222222","place_name":"La","country":"US","state":"CA"}]'
  fake = reads_backend(alias_handler(normal))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = search_locations(fake_client(), "Los Angeles")

  expect_equal(nrow(out), 1L)
  expect_equal(out$place_name, "Los Angeles")
})

test_that("official places come before USR areas, and limit is respected", {
  normal = '[{"location_id":"USR1","area_type":"location","area_id":"a","place_name":"Los Angeles Hills","country":"US","state":"CA"},{"location_id":"USR2","area_type":"location","area_id":"b","place_name":"Los Angeles Park","country":"US","state":"CA"}]'
  fake = reads_backend(alias_handler(normal))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = search_locations(fake_client(), "Los Angeles")
  expect_equal(out$location_id, c("000000000000020", "USR1", "USR2"))

  out1 = search_locations(fake_client(), "Los Angeles", limit = 1)
  expect_equal(out1$location_id, "000000000000020")
})

test_that("official normal results also sort before USR rows", {
  normal = '[{"location_id":"USR9","area_type":"location","area_id":"a","place_name":"Berkeley Lab","country":"US","state":"CA"},{"location_id":"000000000000099","area_type":"location","area_id":"b","place_name":"Berkeley Heights","country":"US","state":"NJ"}]'
  fake = reads_backend(alias_handler(normal))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = search_locations(fake_client(), "berkeley")
  expect_equal(out$location_id[[1]], "000000000000003")
  expect_equal(out$location_id[[2]], "000000000000099")
  expect_equal(out$location_id[[3]], "USR9")
})

test_that("text that is not an alias makes only the normal search", {
  fake = reads_backend(function(req, k) reads_reply("[]"))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = search_locations(fake_client(), "Atlantis")

  expect_equal(nrow(out), 0L)
  expect_length(fake$calls(), 1)
})

test_that("get_boundary_by_place_name resolves an alias by id", {
  fake = reads_backend(function(req, k) reads_reply(reads_bounds_feature("000000000000020")))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  b = get_boundary_by_place_name(fake_client(), "Los Angeles")

  expect_length(fake$calls(), 1)
  expect_equal(reads_path(fake$calls()[[1]]), "/rest/v1/rpc/fn_bounds_by_location_id")
  expect_equal(fake$calls()[[1]]$body, '{"p_location_id":"000000000000020"}')
  expect_equal(nrow(b), 1L)
})

test_that("the alias table matches the live facts", {
  expect_equal(si_match_alias("New York City")$location_id, "000000000000027")
  expect_equal(si_match_alias("new york")$location_id, "000000000000027")
  expect_equal(si_match_alias("Oklahoma City")$state, "OK")
  expect_equal(si_match_alias("berkeley")$location_id, "000000000000003")
  expect_null(si_match_alias("la"))
})

# ---- B2: no sign-in for reads, sign-in required elsewhere ---------------------

test_that("reads make their call with no sign-in", {
  fake = reads_backend(function(req, k) {
    if (grepl("/sites/geojson", req$url, fixed = TRUE)) {
      return(reads_reply(reads_site_features(1:2)))
    }
    if (grepl("fn_bounds", req$url, fixed = TRUE)) {
      return(reads_reply(reads_bounds_feature()))
    }
    reads_reply("[]")
  })
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cli = fake_client()
  uuid = "11111111-1111-4111-8111-111111111111"

  expect_no_error(search_locations(cli, "Atlantis"))
  expect_no_error(get_boundary_by_place_name(cli, "Albany"))
  expect_no_error(get_boundary_by_location_id(cli, "L1"))
  expect_no_error(get_boundary_by_area_id(cli, uuid))
  expect_no_error(get_scorecard(cli, "L1"))
  expect_no_error(get_sites(cli, "L1"))
  expect_length(fake$calls(), 6)
})

test_that("signed-in-only functions refuse with zero calls", {
  fake = reads_backend(function(req, k) reads_reply("[]"))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cli = fake_client()
  geom = list(type = "Polygon", coordinates = list(list(c(0, 0), c(0, 1), c(1, 1), c(0, 0))))

  expect_error(submit_request(cli, geom), "sign_in")
  expect_error(get_request_status(cli, "abc"), "sign_in")
  expect_error(get_requests(cli), "sign_in")
  expect_error(get_usage(cli), "sign_in")
  expect_error(get_remaining_queries(cli), "sign_in")
  expect_length(fake$calls(), 0)
})

# ---- B9: removed names -------------------------------------------------------

test_that("removed functions and arguments are gone", {
  ns = asNamespace("socialinfrascorer")
  exports = getNamespaceExports("socialinfrascorer")
  for (nm in c("get_subscription", "get_boundary_by_osm_id", "get_themes", "get_theme_keywords")) {
    expect_false(nm %in% exports, info = nm)
  }
  expect_false(exists("get_subscription", envir = ns, inherits = FALSE))
  expect_false(exists("get_boundary_by_osm_id", envir = ns, inherits = FALSE))
  expect_false("osm_id" %in% names(formals(get_scorecard)))
  expect_false(any(c("theme_ids", "n_keywords", "sites_grid_sqkm", "...") %in% names(formals(submit_request))))
})
