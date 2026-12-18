test_that("si_perform sends method, url, headers and JSON body", {
  fake = fake_backend(body = '[{"theme":1,"type":"Park"}]')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = si_perform(fake_client(), "/rest/v1/rpc/fn_get_themes", body = list())

  req = fake$calls()[[1]]
  expect_equal(req$method, "POST")
  expect_equal(req$url, "https://example.supabase.co/rest/v1/rpc/fn_get_themes")
  expect_equal(req$body, "[]")
  expect_equal(unname(req$headers[["apikey"]]), "anon-key")
  expect_equal(unname(req$headers[["Content-Type"]]), "application/json")
  expect_equal(unname(req$headers[["Authorization"]]), "Bearer anon-key")
  expect_equal(out, data.frame(theme = 1L, type = "Park"))
})

# Changed by B2: a signed-in client sends its token on every call (reads too),
# and auth = TRUE signed out is refused before any network call.
test_that("B2: the user's token is the bearer when signed in, the publishable key when not", {
  fake = fake_backend()
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cl = fake_client(access_token = "user-jwt")

  si_perform(cl, "/a", auth = TRUE)
  si_perform(cl, "/b", auth = FALSE)
  si_perform(fake_client(), "/c", auth = FALSE)

  expect_equal(fake_bearers(fake), c("Bearer user-jwt", "Bearer user-jwt", "Bearer anon-key"))
})

test_that("B2: auth = TRUE signed out is refused with zero backend calls", {
  fake = fake_backend()
  withr::local_options(socialinfrascorer.backend = fake$fn)

  err = expect_error(si_perform(fake_client(), "/c", auth = TRUE), "sign_in", fixed = FALSE)
  expect_match(conditionMessage(err), "Accounts are free")
  expect_match(conditionMessage(err), "sign_up()", fixed = TRUE)
  expect_length(fake$calls(), 0)
  expect_error(si_require_auth(fake_client()), "Accounts are free")
})

test_that("extra headers merge over the defaults", {
  fake = fake_backend()
  withr::local_options(socialinfrascorer.backend = fake$fn)

  si_perform(
    fake_client(), "/x",
    method = "GET",
    headers = list(Accept = "application/geo+json", `content-type` = "text/plain")
  )

  h = fake$calls()[[1]]$headers
  expect_equal(unname(h[["Accept"]]), "application/geo+json")
  expect_equal(unname(h[["content-type"]]), "text/plain")
  expect_false("Content-Type" %in% names(h))
  expect_equal(unname(h[["apikey"]]), "anon-key")
})

test_that("simplify = FALSE returns a plain nested list", {
  withr::local_options(
    socialinfrascorer.backend = fake_backend(body = '{"type":"FeatureCollection","features":[{"a":1}]}')$fn
  )
  out = si_perform(fake_client(), "/x", method = "GET", simplify = FALSE)
  expect_true(is.list(out$features))
  expect_equal(out$features[[1]]$a, 1L)
})

test_that("GET with query is encoded like httr2 and has no body", {
  fake = fake_backend(body = "[]")
  withr::local_options(socialinfrascorer.backend = fake$fn)

  si_perform(
    fake_client(),
    "/rest/v1/scorecard_result",
    method = "get",
    query = list(order = "computed_at.desc,id.desc", limit = 100L, skip = NULL, id = "eq.a b")
  )

  req = fake$calls()[[1]]
  expect_equal(req$method, "GET")
  expect_null(req$body)
  expect_equal(
    req$url,
    "https://example.supabase.co/rest/v1/scorecard_result?order=computed_at.desc%2Cid.desc&limit=100&id=eq.a%20b"
  )
})

test_that("NULL fields serialise as JSON null", {
  fake = fake_backend()
  withr::local_options(socialinfrascorer.backend = fake$fn)

  si_perform(fake_client(), "/x", body = list(p_state = NULL, p_limit = 5L))

  expect_equal(fake$calls()[[1]]$body, '{"p_state":null,"p_limit":5}')
})

test_that("errors carry Supabase's message and status", {
  withr::local_options(
    socialinfrascorer.backend = fake_backend(400L, '{"code":400,"msg":"Invalid login credentials"}')$fn
  )
  err = expect_error(si_perform(fake_client(), "/auth/v1/token"), "Invalid login credentials")
  expect_s3_class(err, "si_http_error")
  expect_equal(err$status, 400L)

  withr::local_options(socialinfrascorer.backend = fake_backend(404L, '{"message":"not found"}')$fn)
  expect_error(si_perform(fake_client(), "/x"), "not found", class = "si_http_error")

  withr::local_options(socialinfrascorer.backend = fake_backend(500L, "")$fn)
  expect_error(si_perform(fake_client(), "/x"), "HTTP 500", class = "si_http_error")
})

test_that("B1: the message comes from message, then msg, then error_description, then error", {
  fail_with = function(body, status = 400L) {
    withr::local_options(socialinfrascorer.backend = fake_backend(status, body)$fn)
    tryCatch(si_perform(fake_client(), "/x"), si_http_error = function(e) e)
  }

  expect_equal(
    fail_with('{"message":"m","msg":"x","error_description":"y","error":"z"}')$message, "m"
  )
  expect_equal(fail_with('{"msg":"x","error_description":"y","error":"z"}')$message, "x")
  expect_equal(fail_with('{"error_description":"Invalid login credentials","error":"invalid_grant"}')$message,
               "Invalid login credentials")
  expect_equal(fail_with('{"error":"z"}')$message, "z")

  # A message wins over everything else: no raw JSON is shown.
  e = fail_with('{"code":"22023","details":null,"hint":null,"message":"geometry column is missing"}')
  expect_equal(e$message, "geometry column is missing")
  expect_false(grepl("{", e$message, fixed = TRUE))

  # No message: the status and a short line, not the JSON.
  e = fail_with('{"code":"X","details":"d"}', status = 418L)
  expect_match(e$message, "HTTP 418")
  expect_false(grepl("{", e$message, fixed = TRUE))
  expect_equal(e$status, 418L)
})

test_that("B1: a retry_at hint adds a local-time sentence and a POSIXct field", {
  withr::local_timezone("America/New_York")
  body = paste0(
    '{"code":"PT429","details":null,"hint":"limit reached; retry_at=2026-12-17T19:05:00Z",',
    '"message":"Fair-use limit reached"}'
  )
  withr::local_options(socialinfrascorer.backend = fake_backend(429L, body)$fn)

  e = tryCatch(si_perform(fake_client(), "/x"), si_http_error = function(e) e)

  expect_equal(e$status, 429L)
  expect_s3_class(e$retry_at, "POSIXct")
  expect_equal(as.numeric(e$retry_at), as.numeric(as.POSIXct("2026-12-17 19:05:00", tz = "UTC")))
  expect_match(e$message, "^Fair-use limit reached\\.")
  expect_match(e$message, "Try again after 2026-12-17 14:05")
})

test_that("empty or non-JSON success bodies give an empty data frame", {
  withr::local_options(socialinfrascorer.backend = fake_backend(204L, "")$fn)
  expect_equal(si_perform(fake_client(), "/x"), data.frame())
})

test_that("si_backend picks custom, explicit, webR and httr2 in that order", {
  withr::local_options(socialinfrascorer.backend = function(req) NULL)
  expect_equal(si_backend(), "custom")

  withr::local_options(socialinfrascorer.backend = "webr")
  expect_equal(si_backend(), "webr")

  withr::local_options(socialinfrascorer.backend = "curl")
  expect_error(si_backend(), "must be")

  withr::local_options(socialinfrascorer.backend = "httr2")
  expect_equal(si_backend(), "httr2")

  # Desktop R (not webR) defaults to httr2, which is in Imports.
  withr::local_options(socialinfrascorer.backend = NULL)
  skip_if(identical(R.version$os, "emscripten"))
  expect_equal(si_backend(), "httr2")
})

test_that("the webR backend runs a synchronous XHR through eval_js", {
  req = si_build_request(fake_client("jwt"), "/rest/v1/rpc/fn_x", body = list(a = 1), auth = TRUE)
  js = si_xhr_js(req)
  expect_match(js, "x.open(\"POST\", \"https://example.supabase.co/rest/v1/rpc/fn_x\", false)", fixed = TRUE)
  expect_match(js, "\"Authorization\":\"Bearer jwt\"", fixed = TRUE)
  expect_match(js, "x.send(\"{\\\"a\\\":1}\")", fixed = TRUE)

  get_js = si_xhr_js(si_build_request(fake_client(), "/x", method = "GET"))
  expect_match(get_js, "x.send(null)", fixed = TRUE)
})

test_that("B6: a token with 30 s left is renewed once and the caller's client holds the new one", {
  fake = fake_backend(replies = list(
    fake_reply(200L, '{"access_token":"new-jwt","refresh_token":"new-r","expires_in":3600,"user":{"email":"a@b.c"}}'),
    fake_reply(200L, "[]")
  ))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cl = fake_client("old-jwt", refresh_token = "old-r", expires_at = as.numeric(Sys.time()) + 30)

  si_perform(cl, "/rest/v1/x", method = "GET")

  calls = fake$calls()
  expect_length(calls, 2)
  expect_equal(calls[[1]]$url, "https://example.supabase.co/auth/v1/token?grant_type=refresh_token")
  expect_equal(calls[[1]]$body, '{"refresh_token":"old-r"}')
  expect_equal(calls[[1]]$method, "POST")
  expect_equal(unname(calls[[2]]$headers[["Authorization"]]), "Bearer new-jwt")
  # The caller's own copy of the client sees the renewed session.
  expect_equal(cl$access_token, "new-jwt")
  expect_equal(cl$refresh_token, "new-r")
  expect_gt(cl$session$expires_at, as.numeric(Sys.time()) + 3000)
  expect_equal(cl$session$email, "a@b.c")

  # Plenty of time left now: no second renewal.
  si_perform(cl, "/rest/v1/x", method = "GET")
  expect_length(fake$calls(), 3)
})

test_that("B6: a token with plenty of time left is not renewed", {
  fake = fake_backend()
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cl = fake_client("jwt", refresh_token = "r", expires_at = as.numeric(Sys.time()) + 600)
  si_perform(cl, "/x", method = "GET")
  expect_length(fake$calls(), 1)
})

test_that("B6: a failed renewal says to sign in again", {
  fake = fake_backend(replies = list(
    fake_reply(400L, '{"error":"invalid_grant","error_description":"Refresh Token Not Found"}')
  ))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cl = fake_client("old-jwt", refresh_token = "old-r", expires_at = as.numeric(Sys.time()) + 5)

  err = expect_error(si_perform(cl, "/x", method = "GET"), "sign_in", class = "si_http_error")
  expect_length(fake$calls(), 1)
  expect_equal(cl$access_token, "old-jwt")
})

test_that("B7: retry = TRUE retries a 503 once, then returns the 200", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = fake_backend(replies = list(fake_reply(503L, "{}"), fake_reply(200L, "[]")))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = si_perform(fake_client(), "/x", method = "GET", retry = TRUE)

  expect_length(fake$calls(), 2)
  expect_length(out, 0)
})

test_that("B7: three 503s make three calls, then the error", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = fake_backend(503L, '{"message":"upstream down"}')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  err = expect_error(
    si_perform(fake_client(), "/x", method = "GET", retry = TRUE),
    "upstream down", class = "si_http_error"
  )
  expect_equal(err$status, 503L)
  expect_length(fake$calls(), 3)
})

test_that("B7: retry = FALSE makes one call, and 429 is never retried", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = fake_backend(503L, "{}")
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(si_perform(fake_client(), "/x", retry = FALSE), class = "si_http_error")
  expect_length(fake$calls(), 1)

  fake = fake_backend(429L, '{"message":"slow down"}')
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(si_perform(fake_client(), "/x", method = "GET", retry = TRUE), "slow down")
  expect_length(fake$calls(), 1)

  fake = fake_backend(500L, "{}")
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(si_perform(fake_client(), "/x", method = "GET", retry = TRUE), class = "si_http_error")
  expect_length(fake$calls(), 1)
})

test_that("B7: a connection failure is retried on reads, a time-out is not", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = fake_backend(replies = list(fake_connection_error(), fake_reply(200L, "[]")))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  si_perform(fake_client(), "/x", method = "GET", retry = TRUE)
  expect_length(fake$calls(), 2)

  fake = fake_backend(replies = list(fake_connection_error()))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(si_perform(fake_client(), "/x", method = "GET", retry = TRUE), class = "si_connection_error")
  expect_length(fake$calls(), 3)

  fake = fake_backend(replies = list(fake_timeout_error(), fake_reply(200L, "[]")))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(si_perform(fake_client(), "/x", method = "GET", retry = TRUE), class = "si_timeout_error")
  expect_length(fake$calls(), 1)

  fake = fake_backend(replies = list(fake_connection_error(), fake_reply(200L, "[]")))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(si_perform(fake_client(), "/x", retry = FALSE), class = "si_connection_error")
  expect_length(fake$calls(), 1)
})

test_that("B12: si_url_host keeps only scheme and host for connection messages", {
  expect_equal(si_url_host("https://example.supabase.co/rest/v1/x?y=1"), "https://example.supabase.co")
  expect_equal(si_url_host("http://localhost:8000/health"), "http://localhost:8000")
  expect_equal(si_url_host("https://example.org"), "https://example.org")
})

test_that("the webR backend fails clearly outside webR", {
  skip_if(nzchar(system.file(package = "webr")))
  expect_error(si_backend_webr(list()), "only works inside webR")
})
