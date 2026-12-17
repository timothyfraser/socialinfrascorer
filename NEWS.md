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

* Initial release.
