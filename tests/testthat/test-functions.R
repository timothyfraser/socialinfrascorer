test_that("functions that need a session point to sign_in()", {
  expect_error(get_requests(fake_client()), "sign_in(", fixed = TRUE)
})

test_that("sign_in posts credentials to the token endpoint and keeps the token", {
  fake = fake_backend(body = '{"access_token":"jwt","refresh_token":"r","expires_in":3600,"token_type":"bearer"}')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  auth = sign_in(fake_client(), "a@b.c", "pw")

  req = fake$calls()[[1]]
  expect_equal(req$url, "https://example.supabase.co/auth/v1/token?grant_type=password")
  expect_equal(req$body, '{"email":"a@b.c","password":"pw"}')
  expect_equal(auth$client$access_token, "jwt")
})

test_that("get_sites reads the open REST API without the user's token", {
  fake = fake_backend(body = paste0(
    '{"type":"FeatureCollection","features":[{"type":"Feature",',
    '"geometry":{"type":"Point","coordinates":[-122.5,37.5]},',
    '"properties":{"place_id":"p1","name":"A","type":"Park","source":"overture","sources":"overture"}}],',
    '"metadata":{},"n_features":1}'
  ))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  sites = get_sites(fake_client("jwt"), " loc-1 ", limit = 5000)

  req = fake$calls()[[1]]
  expect_equal(req$url, "https://api.example.test/base/locations/loc-1/sites/geojson")
  expect_false("Authorization" %in% names(req$headers))
  expect_s3_class(sites, "tbl_df")
  expect_equal(sites$sources, "overture")
  expect_equal(sites$longitude, -122.5)
  expect_equal(sites$latitude, 37.5)
})

test_that("get_request_status is a GET with PostgREST filters", {
  fake = fake_backend(body = '[{"id":"abc","status":"success"}]')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  get_request_status(fake_client("jwt"), "abc")

  req = fake$calls()[[1]]
  expect_equal(req$method, "GET")
  expect_equal(req$url, "https://example.supabase.co/rest/v1/requests?id=eq.abc&select=%2A&limit=1")
})

test_that("submit_request no longer takes the retired arguments", {
  fake = fake_backend(body = '{"request":{"id":"r1"}}')
  withr::local_options(socialinfrascorer.backend = fake$fn)
  geom = list(type = "Polygon", coordinates = list(list(c(0, 0), c(0, 1), c(1, 1), c(0, 0))))

  expect_error(submit_request(fake_client("jwt"), geom, sites_grid_sqkm = 2), "unused argument")
  expect_error(submit_request(fake_client("jwt"), geom, bogus = 1), "unused argument")
  expect_length(fake$calls(), 0)

  expect_no_warning(submit_request(fake_client("jwt"), geom, name = "x"))
  body = jsonlite::fromJSON(fake$calls()[[1]]$body, simplifyVector = FALSE)
  expect_equal(body$p_country, "US")
  expect_false(any(c("p_theme_ids", "p_sites_grid_sqkm", "p_n_keywords") %in% names(body)))
})

test_that("the theme helpers are internal", {
  exports = getNamespaceExports("socialinfrascorer")
  expect_false(any(c("get_themes", "get_theme_keywords") %in% exports))
  expect_true(is.function(get_themes))
})
