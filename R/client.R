# Public by design: the URL and the publishable (anon) key are already shipped
# in the scorecard web bundle, and row level security protects the data. The
# environment variables below only override them (testing, self-hosting).
# Released versions carry this key, so never rotate it without a release first.
si_public_url = "https://annuvayiqynyksnzkpoy.supabase.co"
si_public_key = "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb"
# The open, read-only REST API (no key). Also public by design.
si_public_api_url = "https://socialinfrastructure.info/content/7194022a-1e64-433b-894c-f992d5ca5aca"

# Read an environment variable; NULL when unset or blank.
#' @keywords internal
#' @noRd
si_env = function(name) {
  value = trimws(Sys.getenv(name, unset = ""))
  if (nzchar(value)) value else NULL
}

# The 0.2.x names, used only when BOTH are set. People often have
# SUPABASE_URL / SUPABASE_ANON_KEY set for other projects, and pairing one
# project's URL with another project's key fails confusingly.
#' @keywords internal
#' @noRd
si_legacy_env = function() {
  url = si_env("SUPABASE_URL")
  key = si_env("SUPABASE_ANON_KEY")
  if (is.null(url) || is.null(key)) {
    return(NULL)
  }
  list(url = url, key = key)
}

# TRUE when either SI_SUPABASE_* variable is set. Then the legacy pair is
# ignored completely, so settings never come from two sources (B10).
#' @keywords internal
#' @noRd
si_si_env_set = function() {
  !is.null(si_env("SI_SUPABASE_URL")) || !is.null(si_env("SI_SUPABASE_ANON_KEY"))
}

# Settings order (B10): the argument, then SI_SUPABASE_URL /
# SI_SUPABASE_ANON_KEY, then (only if neither is set) the legacy pair when
# both are set, then the built-in public project.
#' @keywords internal
#' @noRd
si_default_url = function() {
  value = si_env("SI_SUPABASE_URL")
  if (!is.null(value)) return(value)
  if (si_si_env_set()) return(si_public_url)
  legacy = si_legacy_env()
  if (!is.null(legacy)) return(legacy$url)
  si_public_url
}

# The open REST API (used by get_sites only). SI_API_URL, when set, overrides
# the default; the 0.2.x legacy names do not apply to it.
#' @keywords internal
#' @noRd
si_default_api_url = function() {
  si_env("SI_API_URL") %||% si_public_api_url
}

#' @keywords internal
#' @noRd
si_default_key = function() {
  value = si_env("SI_SUPABASE_ANON_KEY")
  if (!is.null(value)) return(value)
  if (si_si_env_set()) return(si_public_key)
  legacy = si_legacy_env()
  if (!is.null(legacy)) return(legacy$key)
  si_public_key
}

#' Create a socialinfrascorer API client
#'
#' @param supabase_url Supabase project URL (e.g. \code{https://project.supabase.co}).
#'   Defaults to the scorecard's public project.
#' @param anon_key Supabase anon/publishable API key. Defaults to the
#'   scorecard's public key.
#' @param access_token Optional authenticated access token.
#' @param refresh_token Optional refresh token.
#' @param api_url Base URL of the open REST API (used by `get_sites()`).
#'
#' @return A client object used by package functions.
#' @keywords internal
#' @noRd
si_client = function(supabase_url = si_default_url(),
                     anon_key = si_default_key(),
                     access_token = NULL,
                     refresh_token = NULL,
                     api_url = si_default_api_url()) {
  # 0.2.x code may pass NULL explicitly; treat it as "use the default".
  if (is.null(supabase_url)) supabase_url = si_default_url()
  if (is.null(anon_key)) anon_key = si_default_key()
  if (is.null(api_url)) api_url = si_default_api_url()
  if (!is.character(api_url) || length(api_url) != 1 || is.na(api_url) || nchar(trimws(api_url)) == 0) {
    stop("`api_url` must be a non-empty string.")
  }
  if (!is.character(supabase_url) || length(supabase_url) != 1 || nchar(trimws(supabase_url)) == 0) {
    stop("`supabase_url` must be a non-empty string.")
  }
  if (!is.character(anon_key) || length(anon_key) != 1 || nchar(trimws(anon_key)) == 0) {
    stop("`anon_key` must be a non-empty string.")
  }

  # The session lives in an environment inside the client (B6), so a token
  # renewed during a call is seen by the caller's copy of the client.
  session = new.env(parent = emptyenv())
  if (!is.null(access_token)) session$access_token = as.character(access_token)
  if (!is.null(refresh_token)) session$refresh_token = as.character(refresh_token)

  obj = list(
    supabase_url = sub("/+$", "", trimws(supabase_url)),
    anon_key = trimws(anon_key),
    api_url = sub("/+$", "", trimws(api_url)),
    session = session
  )

  class(obj) = c("si_client", "list")
  obj
}

# `client$access_token` and `client$refresh_token` read the live session, so
# 0.2.x code that reads them keeps working after a renewal.
#' @export
`$.si_client` = function(x, name) {
  if (name %in% c("access_token", "refresh_token")) {
    return(si_session_value(x, name))
  }
  .subset2(x, name)
}

#' @keywords internal
#' @noRd
si_session_value = function(client, name) {
  value = .subset2(client, "session")[[name]]
  if (is.null(value) || length(value) == 0 || (is.character(value) && !nzchar(value[[1]]))) {
    return(NULL)
  }
  value
}

# The user's access token, or NULL when signed out.
#' @keywords internal
#' @noRd
si_access_token = function(client) {
  si_session_value(client, "access_token")
}

#' @keywords internal
#' @noRd
si_require_auth = function(client) {
  if (is.null(si_access_token(client))) {
    stop(
      "This needs a signed-in account. Accounts are free: call sign_up() once, ",
      "then sign_in(client(), email, password).",
      call. = FALSE
    )
  }
}

# Store a token reply (sign-in, sign-up or renewal) in the session.
#' @keywords internal
#' @noRd
si_store_session = function(session, data) {
  session$access_token = as.character(data$access_token)
  if (!is.null(data$refresh_token)) {
    session$refresh_token = as.character(data$refresh_token)
  }
  session$expires_at = if (!is.null(data$expires_at) && is.numeric(data$expires_at)) {
    as.numeric(data$expires_at)
  } else if (!is.null(data$expires_in) && is.numeric(data$expires_in)) {
    as.numeric(Sys.time()) + as.numeric(data$expires_in)
  } else {
    NULL
  }
  email = data$user$email
  if (is.character(email) && length(email) == 1 && nzchar(email)) {
    session$email = email
  }
  invisible(session)
}

# A new client for the same project with its own fresh session (signed out
# unless tokens are given).
#' @keywords internal
#' @noRd
si_with_session = function(client, access_token = NULL, refresh_token = NULL) {
  si_client(
    supabase_url = client$supabase_url,
    anon_key = client$anon_key,
    access_token = access_token,
    refresh_token = refresh_token,
    api_url = client$api_url
  )
}

# Renew the access token when under 60 s are left (B6). The new tokens go into
# the client's session environment.
#' @keywords internal
#' @noRd
si_maybe_renew = function(client) {
  session = .subset2(client, "session")
  token = si_access_token(client)
  expires_at = session$expires_at
  if (is.null(token) || is.null(expires_at) || !is.numeric(expires_at)) {
    return(invisible(FALSE))
  }
  if (expires_at - as.numeric(Sys.time()) >= 60) {
    return(invisible(FALSE))
  }
  refresh = si_session_value(client, "refresh_token")
  expired_msg = "Your sign-in has expired and could not be renewed. Call sign_in() again."
  if (is.null(refresh)) {
    si_signal_error(expired_msg, status = 401L)
  }
  req = list(
    method = "POST",
    url = paste0(client$supabase_url, "/auth/v1/token?grant_type=refresh_token"),
    headers = c(
      apikey = client$anon_key,
      `Content-Type` = "application/json",
      Authorization = paste("Bearer", client$anon_key)
    ),
    body = si_to_json(list(refresh_token = refresh))
  )
  data = tryCatch(
    {
      resp = si_send(req, retry = FALSE)
      si_parse_body(resp$status, resp$body)
    },
    si_http_error = function(e) {
      if (inherits(e, c("si_connection_error", "si_timeout_error"))) stop(e)
      si_signal_error(expired_msg, status = e$status %||% 401L, body = e$body %||% "")
    }
  )
  if (is.null(data$access_token)) {
    si_signal_error(expired_msg, status = 401L)
  }
  si_store_session(session, data)
  invisible(TRUE)
}
