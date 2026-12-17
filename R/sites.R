#' One page of sites from a GeoJSON FeatureCollection
#'
#' @param data The reply of `si_perform(..., simplify = FALSE)`.
#' @return A tibble: each feature's properties plus `longitude` and
#'   `latitude` from its Point.
#' @keywords internal
#' @noRd
si_sites_tibble = function(data) {
  features = si_geo_features(data)
  if (length(features) == 0) {
    return(dplyr::tibble(
      id = character(),
      location_id = character(),
      longitude = numeric(),
      latitude = numeric()
    ))
  }
  rows = lapply(features, function(f) {
    out = si_props_row(f$properties %||% list())
    coords = f$geometry$coordinates
    out$longitude = if (length(coords) >= 2) as.numeric(coords[[1]]) else NA_real_
    out$latitude = if (length(coords) >= 2) as.numeric(coords[[2]]) else NA_real_
    out
  })
  dplyr::bind_rows(rows)
}

#' Get all sites of a location, page by page
#'
#' Reads `GET /rest/v1/sites` in pages of at most 1,000 rows, ordered by
#' `id`, until a page comes back short or `limit` rows are in hand.
#'
#' @param client A client from `client()`.
#' @param location_id Text location identifier from `public.location.location_id`.
#' @param limit Maximum rows to return (default `Inf`, every site).
#'
#' @return A tibble of sites rows.
#' @keywords internal
#' @noRd
si_get_sites = function(client, location_id, limit = Inf) {
  if (!is.character(location_id) || length(location_id) != 1 || is.na(location_id) ||
      nchar(trimws(location_id)) == 0) {
    stop("`location_id` must be a non-empty string.")
  }
  if (!is.numeric(limit) || length(limit) != 1 || is.na(limit) || limit < 1) {
    stop("`limit` must be a single number of at least 1 (use `Inf` for every site).")
  }

  page_size = 1000L
  left = floor(limit)
  offset = 0
  pages = list()

  repeat {
    asked = as.integer(min(page_size, left))
    data = si_perform(
      client,
      "/rest/v1/sites",
      method = "GET",
      query = list(
        location_id = paste0("eq.", trimws(location_id)),
        order = "id",
        limit = asked,
        offset = offset
      ),
      auth = FALSE,
      headers = list(Accept = "application/geo+json"),
      retry = TRUE,
      simplify = FALSE
    )
    page = si_sites_tibble(data)
    pages[[length(pages) + 1L]] = page

    left = left - asked
    offset = offset + asked
    if (nrow(page) < asked || left <= 0) {
      break
    }
    Sys.sleep(getOption("socialinfrascorer.page_pause", 0.1))
  }

  dplyr::bind_rows(pages)
}
