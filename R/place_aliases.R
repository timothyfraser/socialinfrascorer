# Place-name aliases (B5).
#
# Why this exists: a few official places are stored in the database under a
# different name than people type. Los Angeles is stored as "La", so searching
# "Los Angeles" finds nothing, while searching "La" also returns Las Vegas,
# Atlanta, Orlando and Oklahoma. So these places are matched by id, never by
# searching the stored name: the alias maps what people type to the place's
# `location_id`, and the real `place_name`, `country` and `state` come from
# this table. Official ids do not start with "USR" (user-made areas do).

si_place_aliases = data.frame(
  alias = c("los angeles", "new york", "new york city", "oklahoma city", "berkeley"),
  location_id = c(
    "000000000000020", "000000000000027", "000000000000027",
    "000000000000029", "000000000000003"
  ),
  place_name = c("Los Angeles", "New York", "New York", "Oklahoma City", "Berkeley"),
  country = "US",
  state = c("CA", "NY", "NY", "OK", "CA"),
  stringsAsFactors = FALSE
)

#' Look up an alias for search text
#'
#' @param text Text typed by the user (trimmed, any case).
#' @return A one-row data frame from `si_place_aliases`, or `NULL`.
#' @keywords internal
#' @noRd
si_match_alias = function(text) {
  key = tolower(trimws(as.character(text)))
  if (length(key) != 1 || is.na(key)) {
    return(NULL)
  }
  hit = si_place_aliases[si_place_aliases$alias == key, , drop = FALSE]
  if (nrow(hit) == 0) NULL else hit[1, , drop = FALSE]
}

#' Fetch an alias place as a search-result row
#'
#' @param client A client from `client()`.
#' @param alias One row from `si_place_aliases`.
#' @return A one-row tibble (`location_id`, `area_type`, `area_id`,
#'   `place_name`, `country`, `state`), or a zero-row tibble when the place
#'   cannot be fetched.
#' @keywords internal
#' @noRd
si_alias_row = function(client, alias) {
  data = si_perform(
    client,
    "/rest/v1/rpc/fn_bounds_by_location_id",
    body = list(p_location_id = alias$location_id),
    auth = FALSE,
    retry = TRUE
  )
  bounds = si_as_tibble(data)
  if (nrow(bounds) == 0 || !all(c("area_type", "area_id") %in% names(bounds))) {
    return(dplyr::tibble())
  }
  dplyr::tibble(
    location_id = alias$location_id,
    area_type = as.character(bounds$area_type[[1]]),
    area_id = as.character(bounds$area_id[[1]]),
    place_name = alias$place_name,
    country = alias$country,
    state = alias$state
  )
}
