## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release (the note is "New submission").
* win-builder also lists "et" and "al" (from "Fraser et al. (2026)") as possibly
  misspelled words in DESCRIPTION; they are spelled correctly.

## Test environments

* Local: Windows 11, R 4.5.2, `R CMD check --as-cran` with the PDF manual, on
  a tarball built from a clean `git archive` (2026-12-18): 1 note (New
  submission).
* win-builder, R-release (R 4.6.2) and R-devel (2026-12-17 r91109), both
  2026-12-18: 0 errors, 0 warnings, 1 note each. The note holds "New
  submission", the spelling above, and a time-out reaching www.gnu.org from
  README.md. Since then 'GeoJSON' is quoted, and the README link points at
  https://cran.r-project.org/web/licenses/GPL-3.
* GitHub Actions (`.github/workflows/R-CMD-check.yaml`, `--as-cran`): macOS,
  Windows and Ubuntu with R release, plus Ubuntu with R devel and oldrel-1;
  all OK (2026-12-18).

## Internet resources

The package reads a public web service, <https://socialinfrastructure.info/>.

* Examples that read it need no account. They run only when
  `curl::has_internet()` is `TRUE` and wrap each call in `try()`, so if the
  service is down, slow or has changed they print an informative error
  ("Could not reach <host>: <cause>. The service may be down; try again
  later.") and continue.
* We checked this by running `R CMD check --as-cran` with the service
  addresses pointed at an unreachable host: the examples step was OK, with 0
  errors.
* Tests use a fake backend and never touch the network. Vignette code is not
  evaluated.

Examples that need a free account are in `\dontrun{}` because they need the
user's own credentials. These cover signing up or in, scoring a new area,
reading request history and fair-use limits, and deleting the account.
