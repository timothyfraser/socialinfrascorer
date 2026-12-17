# Public by design: the URL and the publishable (anon) key are already shipped
# in the scorecard web bundle, and row level security protects the data. The
# environment variables below only override them (testing, self-hosting).
# Released versions carry this key, so never rotate it without a release first.
si_public_url = "https://annuvayiqynyksnzkpoy.supabase.co"
si_public_key = "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb"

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

# Settings order (B10): the argument, then SI_SUPABASE_URL /
# SI_SUPABASE_ANON_KEY, then the legacy pair when both are set, then the
# built-in public project.
#' @keywords internal
#' @noRd
si_default_url = function() {
  value = si_env("SI_SUPABASE_URL")
  if (!is.null(value)) return(value)
  legacy = si_legacy_env()
  if (!is.null(legacy)) return(legacy$url)
  si_public_url
}

#' @keywords internal
#' @noRd
si_default_key = function() {
  value = si_env("SI_SUPABASE_ANON_KEY")
  if (!is.null(value)) return(value)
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
#'
#' @return A client object used by package functions.
#' @keywords internal
#' @noRd
si_client = function(supabase_url = si_default_url(),
                     anon_key = si_default_key(),
                     access_token = NULL,
                     refresh_token = NULL) {
  # 0.2.x code may pass NULL explicitly; treat it as "use the default".
  if (is.null(supabase_url)) supabase_url = si_default_url()
  if (is.null(anon_key)) anon_key = si_default_key()
  if (!is.character(supabase_url) || length(supabase_url) != 1 || nchar(trimws(supabase_url)) == 0) {
    stop("`supabase_url` must be a non-empty string.")
  }
  if (!is.character(anon_key) || length(anon_key) != 1 || nchar(trimws(anon_key)) == 0) {
    stop("`anon_key` must be a non-empty string.")
  }

  obj = list(
    supabase_url = sub("/+$", "", trimws(supabase_url)),
    anon_key = trimws(anon_key),
    access_token = if (is.null(access_token)) NULL else as.character(access_token),
    refresh_token = if (is.null(refresh_token)) NULL else as.character(refresh_token)
  )

  class(obj) = c("si_client", "list")
  obj
}

#' @keywords internal
si_require_auth = function(client) {
  if (is.null(client$access_token) || nchar(client$access_token) == 0) {
    stop(
      "This function requires an authenticated user. Call `sign_in()` first.",
      call. = FALSE
    )
  }
}

#' @keywords internal
si_with_session = function(client, access_token = NULL, refresh_token = NULL) {
  si_client(
    supabase_url = client$supabase_url,
    anon_key = client$anon_key,
    access_token = access_token,
    refresh_token = refresh_token
  )
}
