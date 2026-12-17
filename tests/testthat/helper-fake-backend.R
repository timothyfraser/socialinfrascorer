# A fake HTTP backend: records every request and answers with a canned reply.
#
# `replies` (optional) answers by call number: a list whose i-th element is
# either list(status =, body =) or a condition (e.g. fake_connection_error()),
# which the backend then signals. The last element repeats.
fake_backend = function(status = 200L, body = "[]", replies = NULL) {
  calls = list()
  fn = function(req) {
    calls[[length(calls) + 1]] <<- req
    if (is.null(replies)) {
      return(list(status = status, body = body))
    }
    reply = replies[[min(length(calls), length(replies))]]
    if (inherits(reply, "condition")) {
      stop(reply)
    }
    reply
  }
  list(fn = fn, calls = function() calls)
}

fake_reply = function(status = 200L, body = "[]") list(status = status, body = body)

fake_connection_error = function() {
  structure(
    class = c("si_connection_error", "si_http_error", "error", "condition"),
    list(message = "Could not reach the server", call = NULL, status = 0L)
  )
}

fake_timeout_error = function() {
  structure(
    class = c("si_timeout_error", "si_http_error", "error", "condition"),
    list(message = "The request timed out", call = NULL, status = 0L)
  )
}

# `expires_at` (epoch seconds) and `refresh_token` fill the client's session.
fake_client = function(access_token = NULL, refresh_token = NULL, expires_at = NULL) {
  cl = client(
    supabase_url = "https://example.supabase.co/",
    anon_key = "anon-key",
    access_token = access_token,
    refresh_token = refresh_token,
    api_url = "https://api.example.test/base/"
  )
  if (!is.null(expires_at)) {
    assign("expires_at", expires_at, envir = cl$session)
  }
  cl
}

# The Authorization header of each recorded call.
fake_bearers = function(fake) {
  vapply(fake$calls(), function(r) unname(r$headers[["Authorization"]]), character(1))
}
