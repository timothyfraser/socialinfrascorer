#' One GeoJSON feature's properties as a one-row tibble
#'
#' @param props A named list (the feature's `properties`).
#' @return A one-row tibble; NULL becomes NA, nested values become list cells.
#' @keywords internal
#' @noRd
si_props_row = function(props) {
  props = lapply(props, function(v) {
    if (is.null(v)) {
      NA
    } else if (is.list(v) || length(v) != 1) {
      list(v)
    } else {
      v
    }
  })
  dplyr::as_tibble(props)
}

#' A GeoJSON geometry as a JSON string
#'
#' @param g A geometry parsed with `simplifyVector = FALSE`, or `NULL`.
#' @return A length-1 character (`NA` when there is no geometry).
#' @keywords internal
#' @noRd
si_geometry_string = function(g) {
  if (is.null(g)) {
    return(NA_character_)
  }
  as.character(jsonlite::toJSON(g, auto_unbox = TRUE, digits = NA))
}

#' The features of a parsed FeatureCollection
#'
#' @param data The reply of `si_perform(..., simplify = FALSE)`.
#' @return A list of features (possibly empty).
#' @keywords internal
#' @noRd
si_geo_features = function(data) {
  if (is.list(data) && !is.data.frame(data) && is.list(data$features)) {
    return(data$features)
  }
  list()
}

#' FeatureCollection to a tibble of boundaries
#'
#' One row per feature: its `properties` plus `geometry`, the feature's
#' geometry as a GeoJSON string.
#'
#' @keywords internal
#' @noRd
si_boundaries_tibble = function(data) {
  features = si_geo_features(data)
  if (length(features) == 0) {
    return(dplyr::tibble(
      location_id = character(),
      area_type = character(),
      area_id = character(),
      bounds_id = character(),
      name = character(),
      display_name = character(),
      osm_id = numeric(),
      geometry = character()
    ))
  }
  rows = lapply(features, function(f) {
    out = si_props_row(f$properties %||% list())
    out$geometry = si_geometry_string(f$geometry)
    out
  })
  dplyr::bind_rows(rows)
}

#' Get one bounds polygon by location ID (via secure RPC)
#'
#' @param client A client from `client()`.
#' @param location_id Text location identifier from `public.location.location_id`.
#'
#' @return A tibble with up to one row.
#' @keywords internal
#' @noRd
si_get_polygon_by_location_id = function(client, location_id) {
  if (!is.character(location_id) || length(location_id) != 1 || is.na(location_id) ||
      nchar(trimws(location_id)) == 0) {
    stop("`location_id` must be a non-empty string.")
  }

  data = si_perform(
    client,
    "/rest/v1/rpc/fn_bounds_by_location_id",
    body = list(p_location_id = trimws(location_id)),
    auth = FALSE,
    headers = list(Accept = "application/geo+json"),
    retry = TRUE,
    simplify = FALSE
  )
  si_boundaries_tibble(data)
}

#' Get one bounds polygon by area ID (via secure RPC)
#'
#' @param client A client from `client()`.
#' @param area_id UUID area identifier from `public.location.area_id`.
#'
#' @return A tibble with up to one row.
#' @keywords internal
#' @noRd
si_get_polygon_by_area_id = function(client, area_id) {
  area_id = trimws(as.character(area_id))
  if (length(area_id) != 1 || is.na(area_id) || nchar(area_id) == 0) {
    stop("`area_id` must be a non-empty UUID string.")
  }

  uuid_pattern = "^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$"
  if (!grepl(uuid_pattern, area_id)) {
    stop("`area_id` must be a valid UUID string.")
  }

  data = si_perform(
    client,
    "/rest/v1/rpc/fn_bounds_by_area_id",
    body = list(p_area_id = area_id),
    auth = FALSE,
    headers = list(Accept = "application/geo+json"),
    retry = TRUE,
    simplify = FALSE
  )
  si_boundaries_tibble(data)
}

#' Trim an optional text filter; NULL when empty
#' @keywords internal
#' @noRd
si_opt_text = function(x) {
  if (is.null(x)) {
    return(NULL)
  }
  x = trimws(as.character(x))
  if (length(x) != 1 || is.na(x) || nchar(x) == 0) {
    return(NULL)
  }
  x
}

#' Lookup location rows by place name (via secure RPC)
#'
#' Runs the normal search and, when the text is a known alias (see
#' `place_aliases.R`), adds that place by id. Official places (ids not
#' starting with `USR`) come first.
#'
#' @param client A client from `client()`.
#' @param place_name Required place text to search in `public.location.place_name`.
#' @param country Optional country filter.
#' @param state Optional state/province filter.
#' @param limit Maximum rows to return. Hard capped at 5.
#'
#' @return A tibble of up to 5 matching location rows.
#' @keywords internal
#' @noRd
si_get_polygon_lookup_by_place_name = function(client,
                                               place_name,
                                               country = NULL,
                                               state = NULL,
                                               limit = 5L) {
  place_name = trimws(as.character(place_name))
  if (length(place_name) != 1 || is.na(place_name) || nchar(place_name) == 0) {
    stop("`place_name` must be a non-empty string.")
  }

  country = si_opt_text(country)
  state = si_opt_text(state)
  limit = si_clamp_limit(limit, max_limit = 5L)

  data = si_perform(
    client,
    "/rest/v1/rpc/fn_location_lookup_by_place_name",
    body = list(
      p_place_name = place_name,
      p_country = country,
      p_state = state,
      p_limit = limit
    ),
    auth = FALSE,
    retry = TRUE
  )
  found = si_as_tibble(data)

  alias = si_match_alias(place_name)
  if (is.null(alias)) {
    return(found)
  }
  alias_row = si_alias_row(client, alias)
  if (nrow(alias_row) == 0) {
    return(found)
  }

  if (nrow(found) > 0 && "location_id" %in% names(found)) {
    found = found[found$location_id != alias_row$location_id, , drop = FALSE]
  }
  out = if (nrow(found) > 0) dplyr::bind_rows(alias_row, found) else alias_row
  official = !startsWith(as.character(out$location_id), "USR")
  out = out[order(!official), , drop = FALSE]
  utils::head(out, limit)
}

#' Get one bounds polygon by place name (via secure RPC)
#'
#' A known alias (see `place_aliases.R`) is resolved by id.
#'
#' @param client A client from `client()`.
#' @param place_name Required place text to search in `public.location.place_name`.
#' @param country Optional country filter.
#' @param state Optional state/province filter.
#'
#' @return A tibble with up to one row.
#' @keywords internal
#' @noRd
si_get_polygon_by_place_name = function(client,
                                        place_name,
                                        country = NULL,
                                        state = NULL) {
  place_name = trimws(as.character(place_name))
  if (length(place_name) != 1 || is.na(place_name) || nchar(place_name) == 0) {
    stop("`place_name` must be a non-empty string.")
  }

  alias = si_match_alias(place_name)
  if (!is.null(alias)) {
    return(si_get_polygon_by_location_id(client, alias$location_id))
  }

  country = si_opt_text(country)
  state = si_opt_text(state)

  data = si_perform(
    client,
    "/rest/v1/rpc/fn_bounds_by_place_name",
    body = list(
      p_place_name = place_name,
      p_country = country,
      p_state = state
    ),
    auth = FALSE,
    headers = list(Accept = "application/geo+json"),
    retry = TRUE,
    simplify = FALSE
  )
  si_boundaries_tibble(data)
}
