test_that("B6: sign_in fills the session from the reply (expires_at, refresh token, email)", {
  expires_at = floor(as.numeric(Sys.time())) + 3600
  fake = fake_backend(body = paste0(
    '{"access_token":"jwt","refresh_token":"r","expires_at":', format(expires_at, scientific = FALSE),
    ',"expires_in":3600,"token_type":"bearer","user":{"email":"a@b.c"}}'
  ))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  start = fake_client()
  auth = sign_in(start, "a@b.c", "pw")

  expect_equal(fake$calls()[[1]]$url, "https://example.supabase.co/auth/v1/token?grant_type=password")
  expect_equal(fake$calls()[[1]]$body, '{"email":"a@b.c","password":"pw"}')
  expect_equal(unname(fake$calls()[[1]]$headers[["Authorization"]]), "Bearer anon-key")
  s = auth$client$session
  expect_equal(s$access_token, "jwt")
  expect_equal(s$refresh_token, "r")
  expect_equal(s$expires_at, expires_at)
  expect_equal(s$email, "a@b.c")
  expect_equal(auth$client$access_token, "jwt")
  expect_equal(auth$session$refresh_token, "r")
  # The client passed in stays signed out.
  expect_null(si_access_token(start))
})

test_that("B6: sign_in falls back to expires_in when there is no expires_at", {
  fake = fake_backend(body = '{"access_token":"jwt","refresh_token":"r","expires_in":3600}')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  auth = sign_in(fake_client(), "a@b.c", "pw")

  expect_gt(auth$client$session$expires_at, as.numeric(Sys.time()) + 3500)
})

test_that("B1: a failed sign_in reports Supabase's own message and is not retried", {
  withr::local_options(socialinfrascorer.retry_pause = 0)
  fake = fake_backend(
    400L, '{"error":"invalid_grant","error_description":"Invalid login credentials"}'
  )
  withr::local_options(socialinfrascorer.backend = fake$fn)

  expect_error(sign_in(fake_client(), "a@b.c", "bad"), "Invalid login credentials", class = "si_http_error")
  expect_length(fake$calls(), 1)

  fake = fake_backend(replies = list(fake_reply(503L, "{}"), fake_reply(200L, "{}")))
  withr::local_options(socialinfrascorer.backend = fake$fn)
  expect_error(sign_in(fake_client(), "a@b.c", "pw"), class = "si_http_error")
  expect_length(fake$calls(), 1)
})

test_that("B8: sign_up sends the display name in a top-level data field and reads the token at the top level", {
  fake = fake_backend(body = paste0(
    '{"access_token":"jwt","refresh_token":"r","expires_in":3600,"user":{"id":"u1","email":"a@b.c"}}'
  ))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  res = sign_up(fake_client(), "a@b.c", "pw", name = "Ann")

  req = fake$calls()[[1]]
  expect_equal(req$url, "https://example.supabase.co/auth/v1/signup")
  expect_equal(req$body, '{"email":"a@b.c","password":"pw","data":{"display_name":"Ann"}}')
  expect_equal(res$client$access_token, "jwt")
  expect_equal(res$client$refresh_token, "r")
  expect_equal(res$user$email, "a@b.c")
})

test_that("B8: a sign_up reply with no token returns without error and says to confirm the email", {
  fake = fake_backend(body = '{"id":"u1","email":"a@b.c","confirmation_sent_at":"2026-12-17T00:00:00Z"}')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  expect_message(
    res <- sign_up(fake_client(), "a@b.c", "pw"),
    "Check your email to confirm your account, then call sign_in()."
  )

  expect_null(si_access_token(res$client))
  expect_null(res$session)
  expect_equal(res$user$email, "a@b.c")
  expect_equal(fake$calls()[[1]]$body, '{"email":"a@b.c","password":"pw"}')
  expect_length(fake$calls(), 1)
})

test_that("B8: send_password_reset with an email works signed out", {
  fake = fake_backend(body = "{}")
  withr::local_options(socialinfrascorer.backend = fake$fn)

  send_password_reset(fake_client(), email = " a@b.c ")

  expect_length(fake$calls(), 1)
  expect_equal(fake$calls()[[1]]$url, "https://example.supabase.co/auth/v1/recover")
  expect_equal(fake$calls()[[1]]$body, '{"email":"a@b.c"}')
  expect_equal(unname(fake$calls()[[1]]$headers[["Authorization"]]), "Bearer anon-key")
})

test_that("B8: send_password_reset signed out with no email errors and names `email`", {
  fake = fake_backend(body = "{}")
  withr::local_options(socialinfrascorer.backend = fake$fn)

  expect_error(send_password_reset(fake_client()), "`email`", fixed = TRUE)
  expect_length(fake$calls(), 0)
})

test_that("B8: send_password_reset signed in with no email uses the user's own email", {
  fake = fake_backend(replies = list(fake_reply(200L, '{"email":"me@b.c"}'), fake_reply(200L, "{}")))
  withr::local_options(socialinfrascorer.backend = fake$fn)

  send_password_reset(fake_client("jwt"))

  calls = fake$calls()
  expect_length(calls, 2)
  expect_equal(calls[[1]]$url, "https://example.supabase.co/auth/v1/user")
  expect_equal(calls[[2]]$body, '{"email":"me@b.c"}')

  # With the email already in the session, no lookup is needed.
  fake = fake_backend(body = "{}")
  withr::local_options(socialinfrascorer.backend = fake$fn)
  cl = fake_client("jwt")
  assign("email", "kept@b.c", envir = cl$session)
  send_password_reset(cl)
  expect_length(fake$calls(), 1)
  expect_equal(fake$calls()[[1]]$body, '{"email":"kept@b.c"}')
})

test_that("B2: delete_account signed out is refused before any network call", {
  fake = fake_backend(body = "{}")
  withr::local_options(socialinfrascorer.backend = fake$fn)

  expect_error(delete_account(fake_client()), "sign_in")
  expect_length(fake$calls(), 0)
})

test_that("delete_account signed in sends the user's token", {
  fake = fake_backend(body = '{"status":"ok","user_id":"u1"}')
  withr::local_options(socialinfrascorer.backend = fake$fn)

  out = delete_account(fake_client("jwt"))

  expect_equal(unname(fake$calls()[[1]]$headers[["Authorization"]]), "Bearer jwt")
  expect_equal(out$status, "ok")
})
