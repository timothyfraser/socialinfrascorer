# socialinfrascorer: notes for any AI agent

This file is for every agent that works with this repository or helps a user of the R package `socialinfrascorer`.
Start with the router skill, [`socialinfrascorer`](.claude/skills/socialinfrascorer/SKILL.md). It reads the request and names the one skill to open.

## What the scorecard is

The Social Infrastructure Scorecard grades places from A to E. The grade comes from the density, diversity and dispersion of four kinds of sites: parks, places of worship, social businesses and community spaces.
It is free and public. Accounts exist for attribution and fair use, not to hold anything back.

## Do you need the package?

Go down this list and stop at the first line that fits.

1. You only want to look at a scored place: use the website map, <https://socialinfrastructure.info/#/map>. No install.
2. You want published scores, cities or sites in code, with no account: use the open REST API. No package, no key. Skill: [`si-rest-api`](.claude/skills/si-rest-api/SKILL.md). Explorer: <https://socialinfrastructure.info/api-docs/>.
3. You want to read places, boundaries, scorecards or sites in R: use this package. No account needed.
4. You want to score a new area: use this package with a free account.
5. Something failed: skill [`si-troubleshoot`](.claude/skills/si-troubleshoot/SKILL.md).

`get_sites()` reads the open REST API above (one request, no account, no key, no credentials sent). Everything else in the package uses Supabase Auth and PostgREST.

## The repository

| Path | What is there |
|---|---|
| `R/` | The package code. `R/wrappers.R` holds the exported names and their roxygen docs. |
| `man/` | One help page per exported function (`?name`). |
| `vignettes/` | `get-started.Rmd` (first walk-through), `workflows.Rmd`, `client-api.Rmd`, `dashboard.Rmd`. |
| `inst/CITATION` | How to cite (`citation("socialinfrascorer")`). `CITATION.cff` is the same for GitHub. |
| `tests/` | `testthat/` unit tests; `test_agent_files.sh` checks these agent files. |
| `.claude/skills/` | The router and six task skills. |
| `.claude/links.csv` | Every web address the agent files use. |

## Tasks and the skill for each

| You want to | You call | Skill |
|---|---|---|
| Install, make a client, sign up, sign in, reset a password, delete the account (cannot be undone) | `client()`, `sign_up()`, `sign_in()`, `send_password_reset()`, `delete_account()` | [`si-get-started`](.claude/skills/si-get-started/SKILL.md) |
| Find a place and its boundary | `search_locations()`, `get_boundary_by_place_name()`, `get_boundary_by_location_id()`, `get_boundary_by_area_id()` | [`si-find-place`](.claude/skills/si-find-place/SKILL.md) |
| Score a place or a drawn area and wait for it | `submit_request()`, `get_request_status()`, `get_requests()` | [`si-score-area`](.claude/skills/si-score-area/SKILL.md) |
| Read a finished scorecard and its sites | `get_scorecard()`, `get_sites()` | [`si-get-results`](.claude/skills/si-get-results/SKILL.md) |
| Read public data over HTTP | none; HTTP only | [`si-rest-api`](.claude/skills/si-rest-api/SKILL.md) |
| Fix a 401 or 429, a long wait, or read remaining fair use | `get_remaining_queries()`, `get_usage()` | [`si-troubleshoot`](.claude/skills/si-troubleshoot/SKILL.md) |

## Rules

1. Never invent a function, argument, route or limit. If the help page or the live API does not say it, say you do not know.
2. Limits (drawn-area size, requests per hour or day, requests at once, queue length) are never typed from memory. Read them from the live `GET /meta` at the time you answer, under `request_limits`.
3. Make one `client()`. Reads need no account. Use `sign_in()` only before a call that needs one (`submit_request()`, `get_request_status()`, `get_requests()`, `get_usage()`, `get_remaining_queries()`, `delete_account()`). `sign_in()` returns a list; its `client` element is the signed-in client.
4. After `submit_request()`, wait at least 30 seconds between `get_request_status()` calls. Use `Sys.sleep(30)`.
5. On an HTTP 429, wait the `Retry-After` seconds, then retry once. Do not loop.
6. Never put a password, key or token in code or in a file. Read them from environment variables.
7. `client()` needs no setup. `SUPABASE_URL` and `SUPABASE_ANON_KEY` (and `SI_API_URL` for `get_sites()`) only override the defaults.
8. Read a function's arguments from its help page (`?name`), not from memory or from this file.
9. The Python package, [`socialinfrascorepy`](https://github.com/timothyfraser/socialinfrascorepy), has the same function names.
10. Fair use is rolling hourly and daily limits. Read them from `GET /meta`, or your own from `get_remaining_queries()`.

## Where each fact lives

Link to the one home; do not copy the fact.

| Fact | Its one home |
|---|---|
| A function's arguments and return | `man/<name>.Rd` (`?name`) |
| Install line | `README.md`, Installation |
| A first full walk-through | `vignettes/get-started.Rmd` |
| Longer workflows | `vignettes/workflows.Rmd` |
| Drawn-area and fair-use limits | live `GET /meta` (`request_limits`) |
| Public REST routes | the API explorer, <https://socialinfrastructure.info/api-docs/> |
| Which skill does what | `.claude/skills/socialinfrascorer/SKILL.md` |
| Web addresses | `.claude/links.csv` |
| How to cite | `inst/CITATION` (`citation("socialinfrascorer")`) and `CITATION.cff` |
