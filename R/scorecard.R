#' Get scorecard results for a location
#'
#' Reads `fn_scorecard_result_by_location_id`. This call must not send the
#' GeoJSON `Accept` header: the function returns no geometry and answers 400.
#'
#' @param client A client from `client()`.
#' @param location_id Location identifier.
#' @param limit Maximum rows to return (hard capped to 100).
#' @param offset Pagination offset.
#'
#' @return A tibble of scorecard_result rows.
#' @keywords internal
#' @noRd
si_get_scorecard_results = function(client,
                                    location_id,
                                    limit = 100L,
                                    offset = 0L) {
  if (missing(location_id) || !is.character(location_id) || length(location_id) != 1 ||
      is.na(location_id) || nchar(trimws(location_id)) == 0) {
    stop("`location_id` must be a non-empty string.")
  }

  limit = si_clamp_limit(limit, max_limit = 100L)
  offset = as.integer(offset)
  if (is.na(offset) || offset < 0L) {
    stop("`offset` must be a non-negative integer.")
  }

  data = si_perform(
    client,
    "/rest/v1/rpc/fn_scorecard_result_by_location_id",
    body = list(
      p_location_id = trimws(location_id),
      p_limit = limit,
      p_offset = offset
    ),
    auth = FALSE,
    retry = TRUE
  )
  si_as_tibble(data)
}
