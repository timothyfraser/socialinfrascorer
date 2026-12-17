README workflows

The package supports the following operations. Exported functions are named
below; reads need no account, scoring requests need a free account.

### User read-only workflow (no account)

- `search_locations()`: search a place by name.
- `get_boundary_by_location_id()`, `get_boundary_by_area_id()`, `get_boundary_by_place_name()`: a boundary as a GeoJSON string.
- `get_sites()`: the social infrastructure sites of a place, the same ones the grade counts, read from the open REST API in one request (no account). Columns: `place_id`, `name`, `type`, `sources`, `longitude`, `latitude`.
- `get_scorecard()`: scorecard results for a location_id.

### User request workflow (free account)

- `submit_request()`: place a request for a new polygon that is not yet supported. The polygon must be a valid Polygon or MultiPolygon in crs 4326 (a GeoJSON string such as a boundary's `geometry` column works), within the area-size limit.
- The server then:
   - uploads the polygon to bounds and gives it a location entry;
   - logs the request in `public.requests` with `grid`, `sites` and `scorecard` flags (all start FALSE), `status` and `update_time`;
   - builds a population grid of 1 square kilometer cells and caches it in `public.neighborhood_grid_cache`;
   - loads the polygon's places from Overture Maps (open data), which sets `sites` to TRUE;
   - calculates density, diversity and dispersion, inserts the row into `public.scorecard_result`, sets `scorecard` to TRUE, and sets `status` to 'success'.
- This takes a few minutes. Poll with `get_request_status()`.

### Account management

- `sign_up()`: accounts are free; a confirmation email is sent.
- `sign_in()`: returns a signed-in client.
- `send_password_reset()`: works signed out when you pass an email.
- `delete_account()`: cannot be undone.
- `get_requests()`: request history, only your own rows.
- `get_usage()`: request and query totals in a date range.
- `get_remaining_queries()`: what is left of your fair-use allowance, read through the `fn_fair_use_status` RPC (`-1` = unlimited, returned as `NA`). The platform is free; fair-use limits exist so it stays fair for everyone, and they are assigned server-side.

### Errors

Failures are R conditions of class `si_http_error`, carrying the server's message and status. Over a fair-use limit the message says when to try again.

## Testing note

- `get_usage()`, `get_remaining_queries()` and `get_requests()` are Supabase-native reads that need a signed-in client.
- They do not require `SCORECARD_API_URL`.
