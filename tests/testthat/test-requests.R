# submit_request(): GeoJSON strings, one attempt only, no theme arguments.

square = list(type = "Polygon", coordinates = list(list(c(0, 0), c(0, 1), c(1, 1), c(0, 0))))

test_that("a boundary's geometry string round-trips into submit_request()", {
  fake = reads_backend(function(req, k) {
    if (grepl("fn_bounds_by_location_id", req$url, fixed = TRUE)) {
      return(reads_reply(reads_bounds_feature()))
    }
    reads_reply('{"request":{"id":"r1"},"location_id":"USR1"}')
  })
  withr::local_options(socialinfrascorer.backend = fake$fn)

  b = get_boundary_by_location_id(fake_client("jwt"), "000000000000003")
  out = submit_request(fake_client("jwt"), b$geometry[[1]], name = "copy")

  req = fake$calls()[[2]]
  expect_equal(reads_path(req), "/rest/v1/rpc/fn_submit_request")
  sent = jsonlite::fromJSON(req$body, simplifyVector = FALSE)
  expect_equal(sent$p_geometry_geojson, jsonlite::fromJSON(reads_json(reads_polygon), simplifyVector = FALSE))
  expect_equal(sent$p_name, "copy")
  expect_equal(sent$p_country, "US")
  expect_equal(out$location_id, "USR1")
})

test_that("a list geometry is still accepted", {
  fake = reads_backend(function(req, k) reads_reply('{"request":{"id":"r1"}}'))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  submit_request(fake_client("jwt"), square)

  sent = jsonlite::fromJSON(fake$calls()[[1]]$body, simplifyVector = FALSE)
  expect_equal(sent$p_geometry_geojson$type, "Polygon")
})

test_that("no theme or grid fields are sent, and those arguments are gone", {
  fake = reads_backend(function(req, k) reads_reply('{"request":{"id":"r1"}}'))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  submit_request(fake_client("jwt"), square)

  sent = jsonlite::fromJSON(fake$calls()[[1]]$body, simplifyVector = FALSE)
  expect_false(any(c("p_theme_ids", "p_n_keywords", "p_sites_grid_sqkm") %in% names(sent)))
  expect_error(submit_request(fake_client("jwt"), square, theme_ids = 1), "unused argument")
  expect_error(submit_request(fake_client("jwt"), square, n_keywords = 3), "unused argument")
  expect_error(submit_request(fake_client("jwt"), square, sites_grid_sqkm = 2), "unused argument")
})

test_that("submit_request is sent once when the server answers 503, and the error surfaces", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = reads_backend(function(req, k) reads_reply('{"message":"upstream down"}', status = 503L))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  err = expect_error(submit_request(fake_client("jwt"), square), "upstream down", class = "si_http_error")

  expect_equal(err$status, 503L)
  expect_length(fake$calls(), 1)
})
