# The one HTTP choke point.
#
# Every exported function reaches Supabase through `si_perform()`. It builds
# a backend-neutral request (method, url, headers, JSON body), hands it to a
# backend, and parses the reply. A backend is a function that takes that
# request list and returns `list(status = <int>, body = <chr>)`:
#
# * "httr2" (default on desktop R) performs it with httr2, which is in
#   Imports, so a normal install always has it.
# * "webr"  (inside webR, or when `options(socialinfrascorer.backend = "webr")`)
#   performs it with a synchronous XMLHttpRequest through `webr::eval_js()`.
#   webR runs R in a Web Worker, where synchronous XHR is allowed, and
#   Supabase answers CORS for any origin, so the browser does not use
#   httr2/libcurl. The open REST API (`get_sites()`) is served from the same
#   origin as the website, so it needs no CORS either.
# * a function set in `options(socialinfrascorer.backend = )` is used as is
#   (tests inject a fake backend this way).
#
# A backend signals a failed connection with a condition of class
# `si_connection_error` (retried on reads) and a time-out with
# `si_timeout_error` (never retried). Both also inherit `si_http_error`.

#' Perform one Supabase request
#'
#' The bearer token is always the user's access token when the client holds
#' one (renewed first when under 60 s are left), otherwise the publishable key.
#'
#' @param client A client from `client()`.
#' @param path Path below the Supabase URL, e.g. `"/rest/v1/rpc/fn_fair_use_status"`.
#' @param method HTTP method.
#' @param body Optional R object sent as a JSON body.
#' @param query Optional named list of query parameters.
#' @param auth `TRUE` when the call needs a signed-in user: signed out, it
#'   fails before any network call.
#' @param headers Optional named list of extra headers, merged over the
#'   defaults.
#' @param retry `TRUE` for reads: retry at most twice on a connection failure
#'   or HTTP 502, 503 or 504 (never on 429).
#' @param simplify `TRUE` for jsonlite's simplified result, `FALSE` for a plain
#'   nested list (needed for GeoJSON).
#'
#' @return The parsed JSON reply, or an empty data frame when the reply has no
#'   JSON body.
#' @keywords internal
#' @noRd
si_perform = function(client,
                      path,
                      method = "POST",
                      body = NULL,
                      query = NULL,
                      auth = FALSE,
                      headers = NULL,
                      retry = FALSE,
                      simplify = TRUE) {
  if (isTRUE(auth)) {
    si_require_auth(client)
  }
  si_maybe_renew(client)
  req = si_build_request(
    client = client,
    path = path,
    method = method,
    body = body,
    query = query,
    auth = auth,
    headers = headers
  )
  resp = si_send(req, retry = retry)
  si_parse_body(status = resp$status, body_text = resp$body, simplify = simplify)
}

#' GET an absolute URL with no credentials (the open REST API)
#'
#' Same backend, 60 s timeout, retry and error handling as `si_perform()`, but
#' no `apikey` or `Authorization` header, even when the client is signed in: the
#' API is public, and a user token must not leave the Supabase project.
#'
#' @param url Absolute URL, without a query string.
#' @param query Optional named list of query parameters.
#' @param retry `TRUE` for reads (see `si_send()`).
#' @param simplify `TRUE` for jsonlite's simplified result, `FALSE` for a plain
#'   nested list (needed for GeoJSON).
#' @keywords internal
#' @noRd
si_perform_public = function(url, query = NULL, retry = TRUE, simplify = FALSE) {
  query_string = si_format_query(query)
  if (nzchar(query_string)) {
    url = paste0(url, "?", query_string)
  }
  req = list(
    method = "GET",
    url = url,
    headers = c(Accept = "application/json"),
    body = NULL
  )
  resp = si_send(req, retry = retry)
  si_parse_body(status = resp$status, body_text = resp$body, simplify = simplify)
}

#' Send a request to the backend, retrying reads (B7)
#'
#' Retries at most twice, only when `retry = TRUE`, on a connection failure or
#' status 502, 503, 504. Never on 429 or any other status, never on a time-out.
#'
#' @keywords internal
#' @noRd
si_send = function(req, retry = FALSE) {
  backend = si_backend_fn()
  max_tries = if (isTRUE(retry)) 3L else 1L
  pause = getOption("socialinfrascorer.retry_pause", 1)
  for (i in seq_len(max_tries)) {
    last = i == max_tries
    resp = tryCatch(backend(req), si_connection_error = function(e) e)
    if (inherits(resp, "si_connection_error")) {
      if (last) stop(resp)
    } else if (!(as.integer(resp$status) %in% c(502L, 503L, 504L)) || last) {
      return(resp)
    }
    if (is.numeric(pause) && pause > 0) Sys.sleep(pause)
  }
}

#' Signal a classed `si_http_error`
#'
#' @param class Extra leading classes, e.g. `"si_connection_error"`.
#' @keywords internal
#' @noRd
si_signal_error = function(message, status = 0L, class = NULL, body = "", retry_at = NULL) {
  stop(structure(
    class = c(class, "si_http_error", "error", "condition"),
    list(
      message = message,
      call = NULL,
      status = as.integer(status),
      body = body,
      retry_at = retry_at
    )
  ))
}

#' Which HTTP backend is in use
#'
#' @return `"httr2"`, `"webr"`, or `"custom"` (a function set in
#'   `options(socialinfrascorer.backend = )`).
#' @keywords internal
#' @noRd
si_backend = function() {
  opt = getOption("socialinfrascorer.backend")
  if (is.function(opt)) {
    return("custom")
  }
  if (!is.null(opt)) {
    if (!is.character(opt) || length(opt) != 1 || !opt %in% c("httr2", "webr")) {
      stop(
        "`options(socialinfrascorer.backend = )` must be \"httr2\", \"webr\", or a function.",
        call. = FALSE
      )
    }
    return(opt)
  }
  if (identical(R.version$os, "emscripten")) {
    return("webr")
  }
  "httr2"
}

#' @keywords internal
#' @noRd
si_backend_fn = function() {
  switch(
    si_backend(),
    custom = getOption("socialinfrascorer.backend"),
    httr2 = si_backend_httr2,
    webr = si_backend_webr
  )
}

#' Build a backend-neutral request
#'
#' @return A list with `method`, `url`, `headers` (named character) and
#'   `body` (a JSON string, or `NULL`).
#' @keywords internal
#' @noRd
si_build_request = function(client,
                            path,
                            method = "POST",
                            body = NULL,
                            query = NULL,
                            auth = FALSE,
                            headers = NULL) {
  method = toupper(method)
  url = paste0(client$supabase_url, path)
  query_string = si_format_query(query)
  if (nzchar(query_string)) {
    url = paste0(url, "?", query_string)
  }

  list(
    method = method,
    url = url,
    headers = si_common_headers(client, extra = headers),
    body = if (is.null(body)) NULL else si_to_json(body)
  )
}

# Defaults, then `extra` merged over them (header names compare ignoring case).
#' @keywords internal
#' @noRd
si_common_headers = function(client, extra = NULL) {
  token = si_access_token(client) %||% client$anon_key
  out = c(
    apikey = client$anon_key,
    `Content-Type` = "application/json",
    Authorization = paste("Bearer", token)
  )
  if (length(extra) > 0) {
    extra = unlist(extra)
    for (nm in names(extra)) {
      out = out[tolower(names(out)) != tolower(nm)]
      out[[nm]] = as.character(extra[[nm]])
    }
  }
  out
}

# Same serialisation httr2::req_body_json() uses, so requests are unchanged.
#' @keywords internal
#' @noRd
si_to_json = function(body) {
  as.character(jsonlite::toJSON(body, auto_unbox = TRUE, digits = 22, null = "null"))
}

# Same encoding httr2::req_url_query() uses (RFC 3986 escaping, no
# scientific notation), without needing curl.
#' @keywords internal
#' @noRd
si_format_query = function(query) {
  if (is.null(query)) {
    return("")
  }
  query = query[!vapply(query, is.null, logical(1))]
  if (length(query) == 0) {
    return("")
  }
  values = vapply(
    query,
    function(x) {
      if (!is.character(x)) {
        x = format(x, scientific = FALSE, trim = TRUE, justify = "none")
      }
      utils::URLencode(as.character(x), reserved = TRUE)
    },
    character(1)
  )
  paste0(names(query), "=", values, collapse = "&")
}

# The first non-empty text among the server's message fields (B1).
#' @keywords internal
#' @noRd
si_error_text = function(parsed) {
  if (!is.list(parsed)) {
    return(NULL)
  }
  for (field in c("message", "msg", "error_description", "error")) {
    value = parsed[[field]]
    if (is.character(value) && length(value) >= 1 && nzchar(trimws(value[[1]]))) {
      return(trimws(value[[1]]))
    }
  }
  NULL
}

# `retry_at=<ISO UTC time>` inside a PostgREST `hint`, as POSIXct (or NULL).
#' @keywords internal
#' @noRd
si_retry_at = function(parsed) {
  hint = if (is.list(parsed)) parsed$hint else NULL
  if (!is.character(hint) || length(hint) < 1) {
    return(NULL)
  }
  hit = regmatches(hint[[1]], regexpr("retry_at=[0-9T:. +-]+Z?", hint[[1]]))
  if (length(hit) == 0) {
    return(NULL)
  }
  si_parse_utc(sub("^retry_at=", "", hit))
}

#' Parse a Supabase reply, raising its error message on HTTP >= 400
#'
#' @keywords internal
#' @noRd
si_parse_body = function(status, body_text, simplify = TRUE) {
  status = as.integer(status)
  if (is.null(body_text) || length(body_text) == 0 || is.na(body_text)) {
    body_text = ""
  }

  if (is.na(status) || status >= 400 || status == 0L) {
    parsed_err = tryCatch(
      jsonlite::fromJSON(body_text, simplifyVector = FALSE),
      error = function(e) NULL
    )
    err_msg = si_error_text(parsed_err)
    if (is.null(err_msg)) {
      plain = trimws(body_text)
      # A short plain-text reply is worth showing; JSON and HTML are not.
      err_msg = if (nzchar(plain) && nchar(plain) <= 200 && !grepl("^[[{<]", plain)) {
        plain
      } else if (is.na(status) || status == 0L) {
        "No answer from the server."
      } else {
        paste0("HTTP ", status, ": the server sent no error message.")
      }
    }
    retry_at = si_retry_at(parsed_err)
    if (!is.null(retry_at)) {
      err_msg = paste0(
        sub("\\.?\\s*$", ".", err_msg),
        " Try again after ", si_format_local(retry_at), "."
      )
    }
    si_signal_error(
      err_msg,
      status = if (is.na(status)) 0L else status,
      body = body_text,
      retry_at = retry_at
    )
  }

  if (!nzchar(body_text)) {
    return(if (isTRUE(simplify)) data.frame() else list())
  }
  parsed = tryCatch(
    jsonlite::fromJSON(body_text, simplifyVector = isTRUE(simplify)),
    error = function(e) NULL
  )
  if (is.null(parsed)) {
    return(if (isTRUE(simplify)) data.frame() else list())
  }
  parsed
}

#' Scheme and host of a URL, for error messages
#'
#' @keywords internal
#' @noRd
si_url_host = function(url) {
  sub("^(https?://[^/?#]+).*$", "\\1", as.character(url)[[1]])
}

#' httr2 backend
#'
#' 60 s per request. A failed connection signals `si_connection_error`, a
#' time-out `si_timeout_error`.
#'
#' @keywords internal
#' @noRd
si_backend_httr2 = function(req) {
  r = httr2::request(req$url)
  r = httr2::req_method(r, req$method)
  r = do.call(httr2::req_headers, c(list(r), as.list(req$headers)))
  if (!is.null(req$body)) {
    r = httr2::req_body_raw(r, req$body, type = "application/json")
  }
  r = httr2::req_timeout(r, 60)
  # Let si_parse_body() turn HTTP errors into Supabase's own message.
  r = httr2::req_error(r, is_error = function(resp) FALSE)
  resp = tryCatch(
    httr2::req_perform(r),
    error = function(e) {
      parent_classes = if (is.null(e$parent)) character() else class(e$parent)
      text = paste(conditionMessage(e), if (is.null(e$parent)) "" else conditionMessage(e$parent))
      if (any(grepl("timedout|timeout", parent_classes, ignore.case = TRUE)) ||
          grepl("time(d)? ?out|timeout", text, ignore.case = TRUE)) {
        si_signal_error(
          "The request timed out after 60 seconds. Try again later.",
          class = "si_timeout_error"
        )
      }
      if (inherits(e, "httr2_failure") || !is.null(e$parent)) {
        si_signal_error(
          paste0(
            "Could not reach ", si_url_host(req$url), ": ",
            sub("[.[:space:]]+$", "", gsub("\\s*\n\\s*", " ", conditionMessage(if (is.null(e$parent)) e else e$parent))),
            ". The service may be down; try again later."
          ),
          class = "si_connection_error"
        )
      }
      stop(e)
    }
  )
  body = if (httr2::resp_has_body(resp)) {
    tryCatch(httr2::resp_body_string(resp), error = function(e) "")
  } else {
    ""
  }
  list(status = httr2::resp_status(resp), body = body)
}

#' webR backend: synchronous XHR through webr::eval_js()
#'
#' @keywords internal
#' @noRd
si_backend_webr = function(req) {
  eval_js = tryCatch(
    getExportedValue("webr", "eval_js"),
    error = function(e) NULL
  )
  if (is.null(eval_js)) {
    stop(
      "The \"webr\" backend only works inside webR (it needs `webr::eval_js()`).",
      call. = FALSE
    )
  }
  out = eval_js(si_xhr_js(req))
  res = jsonlite::fromJSON(as.character(out), simplifyVector = TRUE)
  if (!is.null(res$error)) {
    si_signal_error(
      paste0(
        "Could not reach ", si_url_host(req$url), ": ",
        sub("[.[:space:]]+$", "", gsub("\\s*\n\\s*", " ", as.character(res$error))),
        ". The service may be down; try again later."
      ),
      class = "si_connection_error"
    )
  }
  list(status = as.integer(res$status), body = as.character(res$body %||% ""))
}

#' JavaScript for one synchronous XMLHttpRequest
#'
#' @keywords internal
#' @noRd
si_xhr_js = function(req) {
  js_string = function(x) as.character(jsonlite::toJSON(x, auto_unbox = TRUE))
  headers = if (length(req$headers)) as.list(req$headers) else structure(list(), names = character())
  paste0(
    "(function(){",
    "try {",
    "var x = new XMLHttpRequest();",
    "x.open(", js_string(req$method), ", ", js_string(req$url), ", false);",
    "var h = ", js_string(headers), ";",
    "for (var k in h) { x.setRequestHeader(k, h[k]); }",
    "x.send(", if (is.null(req$body)) "null" else js_string(req$body), ");",
    "return JSON.stringify({status: x.status, body: x.responseText});",
    "} catch (e) { return JSON.stringify({status: 0, error: String(e)}); }",
    "})()"
  )
}
