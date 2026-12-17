#' Create a socialinfrascorer API client
#'
#' Call \code{client()} with no arguments: it connects to the Social
#' Infrastructure Scorecard's public Supabase project. The URL and the
#' publishable (anon) key are public by design and built in, so you do not set
#' any environment variables. Row level security protects the data; you still
#' need \code{sign_in()} for anything that is not public.
#'
#' For testing or self-hosting you can point the package elsewhere. For the
#' URL and the key, the argument wins; then the environment variables
#' \code{SI_SUPABASE_URL} and \code{SI_SUPABASE_ANON_KEY}; then the 0.2.x
#' names \code{SUPABASE_URL} and \code{SUPABASE_ANON_KEY}, but only when both
#' are set (many people have those set for other projects); then the built-in
#' public project.
#'
#' @param supabase_url Supabase project URL (e.g. \code{https://project.supabase.co}).
#'   Defaults to the scorecard's public project, or to the environment
#'   variables above when they are set.
#' @param anon_key Supabase anon/publishable API key. Defaults to the
#'   scorecard's public key, or to the environment variables above when they
#'   are set. Never pass a service-role or secret key.
#' @param access_token Optional authenticated access token.
#' @param refresh_token Optional refresh token.
#'
#' @return A client object used by package functions.
#' @examples
#' cli = client()
#' @export
client = si_client

#' Sign up a new user
#'
#' @param client A client from \code{client()}.
#' @param email User email.
#' @param password User password.
#' @param name Optional display name stored in user metadata.
#'
#' @return A list with \code{client}, \code{session}, \code{user}, and raw \code{data}.
#' @export
sign_up = function(client, email, password, name = NULL) {
  si_auth_signup(client, email, password, display_name = name)
}

#' Sign in with email and password
#'
#' @param client A client from \code{client()}.
#' @param email User email.
#' @param password User password.
#'
#' @return A list with authenticated \code{client}, \code{session}, and raw \code{data}.
#' @export
sign_in = si_auth_signin

#' Request a password reset email
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#'
#' @return Parsed response payload from Supabase auth.
#' @export
send_password_reset = si_auth_reset_password

#' Delete the currently authenticated account
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#'
#' @return A list with \code{status}, \code{user_id}, and \code{message}.
#' @export
delete_account = si_auth_delete_account

#' List theme categories (internal)
#'
#' Theme categories from the earlier keyword-based site ingestion. Sites now
#' come from Overture Maps (open data); this helper is kept, unexported, for
#' backwards compatibility. Call it as
#' \code{socialinfrascorer:::get_themes(client)}.
#'
#' @param client A client from \code{client()}. No sign-in needed.
#'
#' @return A tibble with theme IDs and types.
#' @keywords internal
get_themes = si_get_themes

#' List keywords for given theme IDs (internal)
#'
#' Search terms from the earlier keyword-based site ingestion, kept
#' unexported for backwards compatibility. Sites now come from Overture Maps.
#'
#' @param client A client from \code{client()}.
#' @param theme_ids Integer vector or comma-separated string of theme IDs. Pass \code{NULL} for all.
#'
#' @return A tibble with theme, type, and term columns.
#' @keywords internal
get_theme_keywords = si_get_theme_keywords

#' Search for locations by place name
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param query Place name to search.
#' @param country Optional country filter.
#' @param state Optional state/region filter.
#' @param limit Maximum rows to return (default 5).
#'
#' @return A tibble of matching location rows.
#' @export
search_locations = function(client, query, country = NULL, state = NULL, limit = 5L) {
  si_get_polygon_lookup_by_place_name(client, place_name = query, country = country, state = state, limit = limit)
}

#' Get boundary by OpenStreetMap ID
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param osm_id Numeric OSM identifier.
#'
#' @return A tibble with boundary geometry.
#' @export
get_boundary_by_osm_id = si_get_polygon_by_osm_id

#' Get boundary by location ID
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param location_id Location identifier.
#'
#' @return A tibble with boundary geometry.
#' @export
get_boundary_by_location_id = si_get_polygon_by_location_id

#' Get boundary by area ID
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param area_id UUID area identifier.
#'
#' @return A tibble with boundary geometry.
#' @export
get_boundary_by_area_id = si_get_polygon_by_area_id

#' Get boundary by place name
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param query Place name to resolve.
#' @param country Optional country filter.
#' @param state Optional state/region filter.
#'
#' @return A tibble with boundary geometry.
#' @export
get_boundary_by_place_name = function(client, query, country = NULL, state = NULL) {
  si_get_polygon_by_place_name(client, place_name = query, country = country, state = state)
}

#' Get scorecard results for a location
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param osm_id Optional OSM ID.
#' @param location_id Optional location ID.
#' @param limit Maximum rows (default 100).
#' @param offset Pagination offset.
#'
#' @return A tibble of scorecard results.
#' @export
get_scorecard = si_get_scorecard_results

#' Get social-infrastructure sites for a location
#'
#' A call returns at most 1,000 rows.
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param location_id Location identifier.
#' @param limit Maximum rows (default 1000, also the most a call returns).
#'
#' @return A tibble with one row per site, including \code{name}, \code{type},
#'   \code{source_id} and \code{source_confidence}. \code{source_confidence} is
#'   Overture's 0 to 1 confidence that the place exists (Overture places are
#'   kept only above 0.90); Google Places sites have none.
#' @export
get_sites = si_get_sites_by_location_id

#' Submit a scorecard request for a new area
#'
#' Sites for the new area are drawn from Overture Maps (open data) and
#' scored server-side. Poll \code{get_request_status()} until it finishes.
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param geometry GeoJSON geometry (Polygon or MultiPolygon, CRS 4326).
#' @param name Optional short identifier.
#' @param display_name Optional user-facing label.
#' @param place_name Optional place name metadata.
#' @param country Country code (default \code{"US"}).
#' @param state Optional state/region.
#' @param theme_ids Optional integer vector or CSV string of theme IDs;
#'   \code{NULL} uses the server default.
#' @param ... Retired arguments from the keyword-search era
#'   (\code{sites_grid_sqkm}, \code{n_keywords}) are accepted and ignored
#'   with a warning.
#'
#' @return A list with \code{request}, \code{location_id}, and related fields.
#' @export
submit_request = si_submit_request

#' Get status of a submitted request
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param request_id Request UUID.
#'
#' @return A tibble with one row.
#' @export
get_request_status = si_get_request_status

#' Get request history for the current user
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param limit Maximum rows (default 100).
#' @param offset Pagination offset.
#'
#' @return A tibble of request rows.
#' @export
get_requests = si_get_requests

#' Get current subscription profile
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#'
#' @return A tibble with profile row.
#' @export
get_subscription = si_get_subscription

#' Get usage summary for a date range
#'
#' @param client A client from \code{client()} authenticated with \code{sign_in()}.
#' @param start_date Optional start date (YYYY-MM-DD).
#' @param end_date Optional end date (YYYY-MM-DD).
#'
#' @return A tibble with usage metrics.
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
#' @export
get_remaining_queries = si_get_remaining_queries
