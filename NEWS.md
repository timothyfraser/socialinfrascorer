# socialinfrascorer 0.3.0

* First CRAN release.
* Reading needs no account: `search_locations()`, the three
  `get_boundary_by_*()` functions, `get_scorecard()` and `get_sites()` work
  signed out. Scoring a new area still needs a free account.
* The license is now GPL-3. It was the Socialinfrascorer Source-Available
  License v1.0.
* Errors: one `si_http_error` condition with the server's own message and
  status. Over a fair-use limit, it says when to try again.
* Sites match the grade: `get_sites()` now reads the open REST API in one
  request (no account, no credentials sent) and returns each real-world site
  once, the same sites the grade counts. Columns are `place_id`, `name`,
  `type`, `sources`, `longitude` and `latitude`; `id`, `location_id`,
  `source_id` and `source_confidence` are gone. `limit` defaults to `Inf`.
  `client()` gains `api_url`, and `SI_API_URL` overrides its default.
* Usable shapes: `get_sites()` returns `longitude` and `latitude`; the
  boundary functions return `geometry` as a GeoJSON string that
  `submit_request()` accepts as is.
* Place search: "Los Angeles", "New York", "Oklahoma City" and "Berkeley"
  are found. Official places come first.
* Renewed sign-ins: a sign-in about to expire is renewed and saved inside the
  client.
* Time limits and retries: 60 seconds per request. Reads retry at most twice
  on a connection failure or a 502, 503 or 504. Nothing else is retried.
* Accounts: `sign_up()` tells you when to confirm your email.
  `send_password_reset()` takes an `email` and works signed out.
* Settings: `SI_SUPABASE_URL` and `SI_SUPABASE_ANON_KEY` override the built-in
  project. The 0.2.x names count only when both are set.
* Removed `get_boundary_by_osm_id()` and the `osm_id` argument of
  `get_scorecard()`.
* Removed `get_subscription()`; use `get_remaining_queries()`.
* `get_themes()` and `get_theme_keywords()` are no longer exported.
* `submit_request()` no longer takes `theme_ids`, `n_keywords` or
  `sites_grid_sqkm`.
* Removed the "Dashboard (Coming Soon)" vignette. The dashboard is live at
  <https://socialinfrastructure.info/>.
* Examples that read the live service no longer stop with an error when it
  cannot be reached. They print the error and continue.

## Details

* Errors: every HTTP failure is one `si_http_error` condition with
  `status` and `message` fields. The message is read from `message`, then
  `msg`, then `error_description`, then `error`, and raw JSON is never shown
  when a message exists. When the server says when to come back
  (`retry_at`), the message ends "Try again after <your local time>." and the
  condition has a `retry_at` field (POSIXct).
* Reads without an account: the request layer sends your access token
  when you are signed in and the built-in publishable key when you are not.
  Calls that need an account (`auth = TRUE` internally) are refused before any
  network call, with a message that says accounts are free and names
  `sign_up()` and `sign_in()`.
* Renewed sign-ins: the session (access token, refresh token, expiry,
  email) now lives in an environment inside the client, so a token renewed
  during a call is seen by your copy of the client. When a token has under 60
  seconds left, the next request renews it through the refresh token; if that
  fails you get an `si_http_error` asking you to call `sign_in()` again.
  `client$access_token` and `client$refresh_token` still read the live values.
* Time limits and retries: each request times out after 60 seconds.
  Reads retry at most twice, after `getOption("socialinfrascorer.retry_pause", 1)`
  seconds, on a connection failure or HTTP 502, 503 or 504. Nothing else is
  retried: not a 429, not a time-out, not sign-in, sign-up, renewal or
  `submit_request()`.
* Accounts: `sign_up()` sends the display name in a top-level `data`
  field and reads the token at the top level of the reply; when the reply has
  no token it returns without error and says "Check your email to confirm
  your account, then call sign_in()." `send_password_reset()` gains an `email`
  argument and works signed out; with no `email` it uses the signed-in user's
  email, and signed out it errors, naming `email`.
* Settings: if either `SI_SUPABASE_URL` or `SI_SUPABASE_ANON_KEY` is
  set, the 0.2.x `SUPABASE_URL` / `SUPABASE_ANON_KEY` pair is ignored
  completely, so the URL and the key never come from two sources.

* Settings: for the URL and the key, the argument wins; then the
  `SI_SUPABASE_URL` and `SI_SUPABASE_ANON_KEY` environment variables; then the
  0.2.x names `SUPABASE_URL` and `SUPABASE_ANON_KEY`, but only when both are
  set (many people have those set for other projects, and pairing one
  project's URL with another's key fails confusingly); then the built-in
  public project and its publishable key. `client()` still needs no setup.
* Every request now goes through one internal HTTP choke point. Desktop R uses
  httr2 (still in Imports, so a normal install works), and inside webR the
  package switches to a browser backend that sends a synchronous
  `XMLHttpRequest` through `webr::eval_js()`. Choose one explicitly with
  `options(socialinfrascorer.backend = "httr2")` or `"webr"`.
* HTTP errors now report Supabase's own message (for example "Invalid login
  credentials") as an `si_http_error` condition, instead of httr2's generic
  "HTTP 400 Bad Request".
* Sites come from Overture Maps (open data); the documentation no longer
  describes keyword search.
* The authentication error now tells you to call `sign_in()` (it named a
  function that does not exist).
* `get_themes()` and `get_theme_keywords()` are no longer exported. They remain
  available as `socialinfrascorer:::get_themes()` and
  `socialinfrascorer:::get_theme_keywords()`.
* `get_sites()` now pages: it reads `GET /rest/v1/sites` 1,000 rows at a time
  (ordered by `id`, with a 0.1 s pause between pages) until it has every site
  or `limit` rows, and `limit` now defaults to `Inf`. It no longer calls
  `fn_get_sites_by_location_id`, so the old 1,000-row cap is gone.
* `get_sites()` returns `longitude` and `latitude` columns (from each site's
  point) and no `geometry` column. The boundary functions
  (`get_boundary_by_location_id()`, `get_boundary_by_area_id()`,
  `get_boundary_by_place_name()`) return `geometry` as a GeoJSON string
  instead of hex WKB, which `submit_request(geometry = )` accepts as is.
  `get_scorecard()` is unchanged on the wire (it returns no shape).
* `search_locations()` and `get_boundary_by_place_name()` now find the usual
  names of four official places stored under another name: Los Angeles
  (stored as "La"), New York (also "New York City"), Oklahoma City and
  Berkeley. They are matched by id, listed first with their real name, and
  official places (ids not starting `USR`) come before areas people added.
* Removed `get_boundary_by_osm_id()` (use `get_boundary_by_location_id()` or
  `get_boundary_by_place_name()`) and the `osm_id` argument of
  `get_scorecard()` (pass `location_id`, now required).
* Removed `get_subscription()`; fair-use limits and usage are in
  `get_remaining_queries()` and `get_usage()`.
* `submit_request()` no longer takes `theme_ids`, `n_keywords` or
  `sites_grid_sqkm` (passing one is an error) and no longer sends theme IDs;
  the server chooses the defaults. Sites come from Overture Maps, so there is
  nothing to configure. It is never retried, so a 503 is sent once and
  reported.
* Reads that need no account (`search_locations()`, the three
  `get_boundary_by_*()` functions, `get_scorecard()`, `get_sites()`) no
  longer check for a sign-in; `submit_request()`, `get_request_status()`,
  `get_requests()`, `get_usage()` and `get_remaining_queries()` still do.
  The reads are retried up to twice on a connection failure or a 502, 503 or
  504.
* Tests use a fake HTTP backend (`options(socialinfrascorer.backend = )`) and
  never reach the network.

# socialinfrascorer 0.2.2

* `DESCRIPTION` now gives the licence as `file LICENSE`, the Socialinfrascorer
  Source-Available License v1.0 in `LICENSE`. It no longer says MIT.

# socialinfrascorer 0.2.1

* `client()` needs no setup. `supabase_url` and `anon_key` are optional. Each
  uses the argument if given, else the `SUPABASE_URL` / `SUPABASE_ANON_KEY`
  environment variable, else the public scorecard project and its publishable
  key (the key the website ships; row-level security guards the data).
* Added agent files: `CLAUDE.md`, `AGENTS.md`, seven skills under
  `.claude/skills/`, and a drift test, `tests/test_agent_files.sh`.
* The install line is now `remotes::install_github("timothyfraser/socialinfrascorer")`
  everywhere; `DESCRIPTION` URL and BugReports point to the public repository.
* `inst/CITATION` cites the published paper (Procedia Computer Science 288,
  doi 10.1016/j.procs.2026.08.196); added `CITATION.cff`.
* `get_sites()` documentation names the returned columns (`name`, `type`,
  `source_id`, `source_confidence`) and the 1,000-row cap per call.

# socialinfrascorer 0.2.0

## Breaking changes

* `get_remaining_queries()` now reports the platform's fair-use limits instead
  of a monthly quota. It calls the `fn_fair_use_status` RPC (replacing
  `fn_get_user_remaining_queries`) and returns a one-row tibble with `tier`,
  `display_name`, request limits and usage per day and per hour
  (`remaining_today`, `remaining_this_hour`), area limits and usage in square
  kilometers, running and waiting counts, and when the hourly and daily windows
  reset (`hour_resets_at`, `day_resets_at`, POSIXct UTC). Free-tier limits are
  200 requests per day, 30 per hour, 50,000 sq km per day, 15,000 sq km per
  hour, and 3 running at once. A server limit of `-1` (unlimited) is returned
  as `NA`.
* Removed the internal `si_change_subscription()`. Tiers are assigned
  server-side and cannot be changed from the client.

## Other changes

* Added a testthat suite with mocked HTTP responses (`httr2 >= 1.0.0`).
* Documentation and vignettes no longer describe monthly quotas.

# socialinfrascorer 0.1.0

* Initial release: Supabase Auth and PostgREST client (sign-up/sign-in,
  polygon lookup, request submission, scorecard and sites, account and usage).
