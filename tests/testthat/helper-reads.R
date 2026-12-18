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

# The body of GET <api_url>/locations/<id>/sites/geojson: a FeatureCollection
# of Point sites 1..n (RFC 7946), with the API's metadata and n_features.
reads_site_features = function(ids) {
  list(
    type = "FeatureCollection",
    features = lapply(ids, function(i) {
      list(
        type = "Feature",
        geometry = list(type = "Point", coordinates = list(-122 + i / 1e5, 37.5)),
        properties = list(
          place_id = paste0("p", i),
          name = paste0("site ", i),
          type = c("Park", "Place of Worship")[[i %% 2 + 1]],
          source = "google_places",
          sources = c("google_places", "overture", "google_places+overture")[[i %% 3 + 1]]
        )
      )
    }),
    metadata = list(location_id = "L1"),
    n_features = length(ids)
  )
}

# A fake sites route holding `n` sites; answers every call with all of them.
reads_sites_backend = function(n) {
  reads_backend(function(req, k) reads_reply(reads_site_features(seq_len(n))))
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
