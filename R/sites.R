#' The sites FeatureCollection as a tibble
#'
#' @param data The reply of `si_perform_public(..., simplify = FALSE)`.
#' @return A tibble with `place_id`, `name`, `type`, `sources` (character) and
#'   `longitude`, `latitude` (double, from the Point; `NA` when the geometry is
#'   missing or not a Point). One row per feature, in the order served.
#' @keywords internal
#' @noRd
si_sites_tibble = function(data) {
  features = si_geo_features(data)
  # One text value, or NA when the property is missing or null.
  text = function(props, name) {
    v = props[[name]]
    if (is.null(v) || length(v) == 0 || is.na(v[[1]])) NA_character_ else as.character(v[[1]])
  }
  # Longitude and latitude of a Point; NA for anything else.
  coord = function(f, i) {
    g = f$geometry
    ok = is.list(g) && identical(g$type, "Point") && length(g$coordinates) >= 2
    if (ok) as.numeric(g$coordinates[[i]]) else NA_real_
  }
  dplyr::tibble(
    place_id = vapply(features, function(f) text(f$properties, "place_id"), character(1)),
    name = vapply(features, function(f) text(f$properties, "name"), character(1)),
    type = vapply(features, function(f) text(f$properties, "type"), character(1)),
    sources = vapply(features, function(f) text(f$properties, "sources"), character(1)),
    longitude = vapply(features, function(f) coord(f, 1L), numeric(1)),
    latitude = vapply(features, function(f) coord(f, 2L), numeric(1))
  )
}

#' Get the sites of a location from the open REST API
#'
#' One GET to `<api_url>/locations/<location_id>/sites/geojson`. The API has
#' already merged sources, so each real-world site is one row. No credentials
#' are sent.
#'
#' @param client A client from `client()`.
#' @param location_id Text location identifier from `public.location.location_id`.
#' @param limit Maximum rows to return (default `Inf`, every site).
#'
#' @return A tibble of sites.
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

  url = paste0(
    client$api_url, "/locations/",
    utils::URLencode(trimws(location_id), reserved = TRUE),
    "/sites/geojson"
  )
  data = si_perform_public(url, retry = TRUE, simplify = FALSE)
  sites = si_sites_tibble(data)

  if (is.finite(limit) && nrow(sites) > limit) {
    sites = sites[seq_len(floor(limit)), ]
  }
  sites
}
