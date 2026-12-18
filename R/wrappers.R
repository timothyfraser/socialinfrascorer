#' Create a socialinfrascorer API client
#'
#' Call \code{client()} with no arguments: it connects to the Social
#' Infrastructure Scorecard's public Supabase project. The URL and the
#' publishable (anon) key are public by design and built in, so you do not set
#' any environment variables. Reading needs no account; you need a free
#' account and \code{sign_in()} only to score a new area.
#'
#' For testing or self-hosting you can point the package elsewhere. For the
#' URL and the key, the argument wins; then the environment variables
#' \code{SI_SUPABASE_URL} and \code{SI_SUPABASE_ANON_KEY}; then the 0.2.x
#' names \code{SUPABASE_URL} and \code{SUPABASE_ANON_KEY}, but only when both
#' are set (many people have those set for other projects); then the built-in
#' public project. If either \code{SI_SUPABASE_*} variable is set, the
#' 0.2.x pair is ignored completely, so the URL and key never come from two
#' different sources.
#'
#' Reading data (locations, boundaries, scorecards, sites) needs no account.
#' Reads send your token when you are signed in, and the public key otherwise.
#' The one exception is \code{get_sites()}, which reads the open REST API at
#' \code{api_url} and sends no credentials at all.
#' Signing in keeps your session inside the client: a sign-in that is about to
#' expire is renewed automatically, and your copy of the client sees the new
#' token. Failed requests raise an R condition of class \code{si_http_error}
#' that carries the server's message and status; over a fair-use limit the
#' message says when to try again.
#'
#' @param supabase_url Supabase project URL (e.g. \code{https://project.supabase.co}).
#'   Defaults to the scorecard's public project, or to the environment
#'   variables above when they are set.
#' @param anon_key Supabase anon/publishable API key. Defaults to the
#'   scorecard's public key, or to the environment variables above when they
#'   are set. Never pass a service-role or secret key.
#' @param access_token Optional authenticated access token.
#' @param refresh_token Optional refresh token. With it the client can renew
#'   the access token itself.
#' @param api_url Base URL of the open REST API that \code{get_sites()} reads.
#'   Defaults to the scorecard's public API, or to the environment variable
#'   \code{SI_API_URL} when it is set. A trailing slash is dropped.
#'
#' @return A client object used by package functions.
#' @examples
#' cli = client()
#' @export
client = si_client

#' Sign up a new user
#'
#' Accounts are free. If the project asks you to confirm your email, the call
#' returns without error and says "Check your email to confirm your account,
#' then call sign_in()."; confirm, then call \code{sign_in()}.
#'
#' @param client A client from \code{client()}.
#' @param email User email.
#' @param password User password.
#' @param name Optional display name stored in user metadata.
#'
#' @return A list with \code{client} (signed in when no email confirmation is
#'   needed), \code{session} (\code{NULL} when confirmation is needed),
#'   \code{user}, and raw \code{data}.
#' @examples
#' \dontrun{
#' # Needs credentials: creates a free account (a confirmation email is sent).
#' res = sign_up(client(), "you@example.com", "a-long-password", name = "You")
#' }
#' @export
sign_up = function(client, email, password, name = NULL) {
  si_auth_signup(client, email, password, display_name = name)
}

#' Sign in with email and password
#'
#' The session is kept inside the returned client. When its access token has
#' under a minute left, the next request renews it through the refresh token;
#' if that fails you are asked to sign in again.
#'
#' @param client A client from \code{client()}.
#' @param email User email.
#' @param password User password.
#'
#' @return A list with authenticated \code{client}, \code{session}, and raw \code{data}.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials (create one once with sign_up()).
#' cli = sign_in(client(), "you@example.com", "a-long-password")$client
#' }
#' @export
sign_in = si_auth_signin

#' Request a password reset email
#'
#' Pass an \code{email} to use it while signed out. With no \code{email}, the
#' signed-in user's own email is used; signed out with no \code{email} is an
#' error.
#'
#' @param client A client from \code{client()}.
#' @param email Optional email address to send the reset link to.
#'
#' @return Parsed response payload from Supabase auth.
#' @examples
#' \dontrun{
#' # Needs a free account and its email address; works while signed out.
#' send_password_reset(client(), email = "you@example.com")
#' }
#' @export
send_password_reset = si_auth_reset_password

#' Delete the currently authenticated account
#'
#' This cannot be undone. The account you are signed in as is deleted for good.
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#'
#' @return A list with \code{status}, \code{user_id}, and \code{message}.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials; deleting it cannot be undone.
#' cli = sign_in(client(), "you@example.com", "a-long-password")$client
#' delete_account(cli)
#' }
#' @export
delete_account = si_auth_delete_account

#' Internal theme helper (not exported, no help page)
#'
#' Kept unexported for backwards compatibility.
#'
#' @keywords internal
#' @noRd
get_themes = si_get_themes

#' Internal theme keyword helper (not exported, no help page)
#'
#' Kept unexported for backwards compatibility.
#'
#' @keywords internal
#' @noRd
get_theme_keywords = si_get_theme_keywords

#' Search for locations by place name
#'
#' No sign-in needed. A few official places are stored under a different name
#' than people type (Los Angeles is stored as "La"); searching their usual
#' name (for example "Los Angeles", "New York", "Oklahoma City", "Berkeley")
#' still finds them, listed first with their real name.
#'
#' @param client A client from \code{client()}.
#' @param query Place name to search.
#' @param country Optional country filter.
#' @param state Optional state/region filter.
#' @param limit Maximum rows to return (default 5, at most 5).
#'
#' @return A tibble of matching places with columns \code{location_id},
#'   \code{area_type}, \code{area_id}, \code{place_name}, \code{country} and
#'   \code{state}. Official places (ids not starting with \code{USR}) come
#'   before areas people added.
#' @examplesIf curl::has_internet()
#' try(search_locations(client(), "Ithaca"))
#' @export
search_locations = function(client, query, country = NULL, state = NULL, limit = 5L) {
  si_get_polygon_lookup_by_place_name(client, place_name = query, country = country, state = state, limit = limit)
}

#' Get boundary by location ID
#'
#' No sign-in needed.
#'
#' @param client A client from \code{client()}.
#' @param location_id Location identifier.
#'
#' @return A tibble with one row per boundary and columns \code{location_id},
#'   \code{area_type}, \code{area_id}, \code{bounds_id}, \code{name},
#'   \code{display_name} and \code{geometry}. \code{geometry}
#'   is the boundary as a GeoJSON string (a Polygon or MultiPolygon, CRS
#'   4326); \code{submit_request()} accepts it as is. No rows when the id is
#'   unknown.
#' @examplesIf curl::has_internet()
#' try(get_boundary_by_location_id(client(), "000000000000018"))
#' @export
get_boundary_by_location_id = si_get_polygon_by_location_id

#' Get boundary by area ID
#'
#' No sign-in needed.
#'
#' @param client A client from \code{client()}.
#' @param area_id UUID area identifier.
#'
#' @return A tibble with the same columns as
#'   \code{get_boundary_by_location_id()}; \code{geometry} is a GeoJSON string.
#' @examplesIf curl::has_internet()
#' cli = client()
#' found = try(search_locations(cli, "Ithaca"))
#' if (!inherits(found, "try-error") && nrow(found) > 0) {
#'   try(get_boundary_by_area_id(cli, found$area_id[[1]]))
#' }
#' @export
get_boundary_by_area_id = si_get_polygon_by_area_id

#' Get boundary by place name
#'
#' No sign-in needed. The usual names of a few official places (for example
#' "Los Angeles") are matched by id, as in \code{search_locations()}.
#'
#' @param client A client from \code{client()}.
#' @param query Place name to resolve.
#' @param country Optional country filter.
#' @param state Optional state/region filter.
#'
#' @return A tibble with the same columns as
#'   \code{get_boundary_by_location_id()}; \code{geometry} is a GeoJSON string.
#' @examplesIf curl::has_internet()
#' try(get_boundary_by_place_name(client(), "Los Angeles"))
#' @export
get_boundary_by_place_name = function(client, query, country = NULL, state = NULL) {
  si_get_polygon_by_place_name(client, place_name = query, country = country, state = state)
}

#' Get scorecard results for a location
#'
#' No sign-in needed.
#'
#' @param client A client from \code{client()}.
#' @param location_id Location identifier (a required, single string).
#' @param limit Maximum rows (default 100, at most 100).
#' @param offset Pagination offset.
#'
#' @return A tibble of scorecard results, one row per scoring run, newest
#'   first (\code{computed_at}). The first row is the current grade.
#' @examplesIf curl::has_internet()
#' try(get_scorecard(client(), "000000000000018", limit = 5))
#' @export
get_scorecard = si_get_scorecard_results

#' Get social-infrastructure sites for a location
#'
#' No account and no sign-in needed. The sites come from the open REST API
#' (one request to \code{/locations/<location_id>/sites/geojson}), not from the
#' Supabase project, and no credentials are sent. The API has already merged
#' the sources, so these are the same sites the grade counts. A large city has
#' many thousands of sites, so pass \code{limit} to take just a sample.
#'
#' @param client A client from \code{client()}.
#' @param location_id Location identifier.
#' @param limit Maximum rows (default \code{Inf}, every site). A finite
#'   \code{limit} keeps the first rows in the order served.
#'
#' @return A tibble with one row per real-world site, the same sites the
#'   scorecard's grade counts: a Google Places place and an Overture place that
#'   are the same site appear once. Columns, in this order: \code{place_id},
#'   \code{name}, \code{type}, \code{sources} (\code{"google_places"},
#'   \code{"overture"} or \code{"google_places+overture"}, naming the provider
#'   or both), \code{longitude} and \code{latitude} (WGS 84, from the site's
#'   point; \code{NA} when the point is missing). There is no \code{geometry}
#'   column. Zero rows (same columns) when the location has no sites. An
#'   unknown location raises an \code{si_http_error} with status 404.
#' @examplesIf curl::has_internet()
#' sites = try(get_sites(client(), "000000000000018", limit = 50))
#' if (!inherits(sites, "try-error")) table(sites$type)
#' @export
get_sites = si_get_sites

#' Submit a scorecard request for a new area
#'
#' Sites for the new area are drawn from Overture Maps (open data) and
#' scored server-side. Poll \code{get_request_status()} until it finishes.
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param geometry GeoJSON geometry (Polygon or MultiPolygon, CRS 4326), as a
#'   list or as a GeoJSON string such as the \code{geometry} column of
#'   \code{get_boundary_by_location_id()}.
#' @param name Optional short identifier.
#' @param display_name Optional user-facing label.
#' @param place_name Optional place name metadata.
#' @param country Country code (default \code{"US"}).
#' @param state Optional state/region.
#'
#' @return A list with \code{request}, \code{location_id}, and related fields.
#'   The call is sent once and never retried, so a server error reaches you
#'   as an error instead of a second request.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials.
#' cli = sign_in(client(), "me@example.org", Sys.getenv("SI_PASSWORD"))$client
#' shape = get_boundary_by_location_id(cli, "000000000000018")$geometry[[1]]
#' submit_request(cli, shape, name = "my-copy")
#' }
#' @export
submit_request = si_submit_request

#' Get status of a submitted request
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param request_id Request UUID.
#'
#' @return A tibble with one row (empty when the request is not yours or does
#'   not exist), including \code{id} and \code{status}.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials.
#' cli = sign_in(client(), "me@example.org", Sys.getenv("SI_PASSWORD"))$client
#' get_request_status(cli, "00000000-0000-4000-8000-000000000000")
#' }
#' @export
get_request_status = si_get_request_status

#' Get request history for the current user
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param limit Maximum rows (default 100).
#' @param offset Pagination offset.
#'
#' @return A tibble of request rows, newest first.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials.
#' cli = sign_in(client(), "me@example.org", Sys.getenv("SI_PASSWORD"))$client
#' get_requests(cli, limit = 10)
#' }
#' @export
get_requests = si_get_requests

#' Get usage summary for a date range
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param start_date Optional start date (YYYY-MM-DD).
#' @param end_date Optional end date (YYYY-MM-DD).
#'
#' @return A tibble with usage metrics.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials.
#' cli = sign_in(client(), "me@example.org", Sys.getenv("SI_PASSWORD"))$client
#' get_usage(cli, start_date = "2026-12-01")
#' }
#' @export
get_usage = si_get_usage

#' Get remaining fair-use allowance
#'
#' The Social Infrastructure Scorecard is free. To keep it fair for everyone,
#' each account has rolling fair-use limits on new scorecard requests: requests
#' per hour and per day, requested area per hour and per day, and requests
#' running at once. This function returns your current limits; the public API's
#' \code{GET /meta} (\code{request_limits$fair_use}) lists the free-tier values
#' for everyone. The hourly and daily windows are rolling, so capacity frees up as
#' older requests age out (see \code{hour_resets_at} and \code{day_resets_at}).
#'
#' This calls the \code{fn_fair_use_status} database function for the
#' signed-in user. Where the server reports a limit of \code{-1} (unlimited),
#' the limit and the matching \code{remaining_*} column are \code{NA}.
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#'
#' @return A one-row tibble with columns:
#' \describe{
#'   \item{tier, display_name}{Fair-use tier id and its display name.}
#'   \item{per_day, day_requests, remaining_today}{Daily request limit,
#'     requests used in the last 24 hours, and requests left (never below 0).}
#'   \item{per_hour, hour_requests, remaining_this_hour}{Hourly request limit,
#'     requests used in the last hour, and requests left (never below 0).}
#'   \item{km2_per_day, day_km2}{Daily area limit and area requested in the
#'     last 24 hours (square kilometers).}
#'   \item{km2_per_hour, hour_km2}{Hourly area limit and area requested in the
#'     last hour (square kilometers).}
#'   \item{concurrent, running}{Maximum requests running at once and how many
#'     are running now.}
#'   \item{waiting_limit, waiting}{Maximum requests waiting in the queue and
#'     how many are waiting now.}
#'   \item{hour_resets_at, day_resets_at}{When the hourly and daily windows
#'     next free up capacity (POSIXct, UTC), or \code{NA}.}
#' }
#' A limit of \code{NA} means unlimited.
#' @examples
#' \dontrun{
#' # Needs a free account and its credentials.
#' cli = sign_in(client(), "me@example.org", Sys.getenv("SI_PASSWORD"))$client
#' get_remaining_queries(cli)
#' }
#' @export
get_remaining_queries = si_get_remaining_queries
