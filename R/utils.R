#' @keywords internal
`%||%` = function(lhs, rhs) {
  if (is.null(lhs)) rhs else lhs
}

# An ISO 8601 time (UTC "Z", an offset, or none = UTC) as POSIXct; NULL when
# it cannot be read.
#' @keywords internal
#' @noRd
si_parse_utc = function(x) {
  x = trimws(as.character(x))
  offset = 0
  if (grepl("T.*[+-][0-9]{2}:?[0-9]{2}$", x)) {
    m = regmatches(x, regexec("([+-])([0-9]{2}):?([0-9]{2})$", x))[[1]]
    offset = (if (m[2] == "-") -1 else 1) * (as.numeric(m[3]) * 3600 + as.numeric(m[4]) * 60)
    x = sub("[+-][0-9]{2}:?[0-9]{2}$", "", x)
  }
  x = sub("Z$", "", x)
  x = sub("\\.[0-9]+$", "", x)
  x = sub("T", " ", x, fixed = TRUE)
  out = as.POSIXct(x, tz = "UTC", format = "%Y-%m-%d %H:%M:%S")
  if (is.na(out)) out = as.POSIXct(x, tz = "UTC", format = "%Y-%m-%d %H:%M")
  if (is.na(out)) {
    return(NULL)
  }
  out - offset
}

# A POSIXct in the user's own time zone, e.g. "2026-12-17 14:05 EST".
#' @keywords internal
#' @noRd
si_format_local = function(x) {
  attr(x, "tzone") = ""
  format(x, "%Y-%m-%d %H:%M %Z")
}

#' @keywords internal
si_clamp_limit =function(limit, max_limit = 1000L) {
  lim = as.integer(limit)
  max_lim = as.integer(max_limit)
  if (is.na(max_lim) || max_lim < 1L) {
    stop("`max_limit` must be a positive integer.")
  }
  if (is.na(lim) || lim < 1L) {
    lim = 1L
  }
  min(lim, max_lim)
}

#' @keywords internal
si_as_tibble = function(data) {
  if (is.null(data)) return(dplyr::tibble())

  if (is.data.frame(data)) {
    return(dplyr::as_tibble(data))
  }

  if (is.list(data) && length(data) == 0) {
    return(dplyr::tibble())
  }

  if (is.list(data)) {
    all_named_scalars = all(vapply(
      data,
      function(x) length(x) <= 1 && !is.list(x),
      logical(1)
    ))
    if (all_named_scalars && !is.null(names(data))) {
      return(dplyr::as_tibble(data))
    }

    maybe_df = tryCatch(
      as.data.frame(data, stringsAsFactors = FALSE),
      error = function(e) NULL
    )
    if (!is.null(maybe_df)) return(dplyr::as_tibble(maybe_df))
  }

  dplyr::tibble(value = data)
}

#' Accept retired arguments with a warning; reject anything else
#'
#' @keywords internal
#' @noRd
si_retired_args = function(..., .retired) {
  dots = list(...)
  if (length(dots) == 0) {
    return(invisible(NULL))
  }
  dot_names = names(dots) %||% rep("", length(dots))
  unknown = dot_names[!dot_names %in% .retired]
  if (length(unknown) > 0) {
    shown = ifelse(nzchar(unknown), paste0("`", unknown, "`"), "an unnamed argument")
    stop("Unused argument(s): ", paste(shown, collapse = ", "), ".", call. = FALSE)
  }
  warning(
    paste0(
      paste0("`", dot_names, "`", collapse = ", "),
      " is ignored: sites now come from Overture Maps (open data), ",
      "so there is no keyword query grid to configure."
    ),
    call. = FALSE
  )
  invisible(NULL)
}
