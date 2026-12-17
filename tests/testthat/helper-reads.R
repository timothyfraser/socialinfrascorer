# Fakes for the read tests (T-381b). Nothing here touches the network.
# A backend is a function(req) returning list(status =, body =); set it with
# options(socialinfrascorer.backend = ). `reads_backend()` records every
# request and lets a handler answer by URL or by call number.

reads_backend = function(handler) {
  calls = list()
  fn = function(req) {
    calls[[length(calls) + 1L]] <<- req
    handler(req, length(calls))
  }
  list(fn = fn, calls = function() calls)
}

reads_json = function(x) {
  as.character(jsonlite::toJSON(x, auto_unbox = TRUE, digits = NA, null = "null"))
}

reads_reply = function(x, status = 200L) {
  list(status = status, body = if (is.character(x) && length(x) == 1) x else reads_json(x))
}

# Value of one query-string parameter of a recorded request (NULL if absent).
reads_param = function(req, name) {
  query = sub("^[^?]*\\??", "", req$url)
  if (!nzchar(query)) {
    return(NULL)
  }
  pairs = strsplit(strsplit(query, "&", fixed = TRUE)[[1]], "=", fixed = TRUE)
  for (p in pairs) {
    if (identical(p[[1]], name)) {
      return(utils::URLdecode(paste(p[-1], collapse = "=")))
    }
  }
  NULL
}

reads_path = function(req) sub("\\?.*$", "", sub("^https://example\\.supabase\\.co", "", req$url))

# A FeatureCollection of Point sites with ids start..end.
reads_site_features = function(ids, location_id = "L1") {
  list(
    type = "FeatureCollection",
    features = lapply(ids, function(i) {
      list(
        type = "Feature",
        geometry = list(type = "Point", coordinates = list(-122 + i / 1e5, 37.5)),
        properties = list(id = i, location_id = location_id, name = paste0("site ", i), source_confidence = NULL)
      )
    })
  )
}

# A fake `sites` endpoint holding `n` sites; answers by `offset` and `limit`.
reads_sites_backend = function(n) {
  reads_backend(function(req, k) {
    offset = as.integer(reads_param(req, "offset"))
    limit = as.integer(reads_param(req, "limit"))
    ids = seq_len(n)
    ids = ids[ids > offset][seq_len(min(limit, max(0L, n - offset)))]
    reads_reply(reads_site_features(ids))
  })
}

reads_polygon = list(
  type = "MultiPolygon",
  coordinates = list(list(list(
    c(-122.3, 37.8), c(-122.3, 37.9), c(-122.2, 37.9), c(-122.3, 37.8)
  )))
)

reads_bounds_feature = function(location_id = "000000000000003", area_id = "11111111-1111-4111-8111-111111111111") {
  list(
    type = "FeatureCollection",
    features = list(list(
      type = "Feature",
      geometry = reads_polygon,
      properties = list(
        location_id = location_id, area_type = "location", area_id = area_id,
        bounds_id = "b1", name = "berkeley", display_name = NULL, osm_id = 123
      )
    ))
  )
}
