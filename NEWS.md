# socialinfrascorer (development version)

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
* `submit_request()` no longer documents `sites_grid_sqkm` or `n_keywords`.
  Both are still accepted by name and ignored with a warning; pass the
  remaining arguments by name, since `n_keywords` was the third positional
  argument.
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
