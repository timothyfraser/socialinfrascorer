---
name: si-score-area
description: Use to request a scorecard for a place or a drawn area, pick themes, and wait until it finishes.
---

# si-score-area: request a scorecard and wait

**Use it when** the user wants a new place or a drawn area scored, wants to choose themes, or wants to check on a request.
**Not for** reading a finished scorecard ([`si-get-results`](../si-get-results/SKILL.md)) or a 429 ([`si-troubleshoot`](../si-troubleshoot/SKILL.md)).

## The web block

- The map can also draw and score an area: [scorecard map](https://socialinfrastructure.info/#/map). Anyone can draw there, but "Score this area" needs a sign-in too.
- With too many requests already waiting, the next submit is refused with a message saying so; wait for some to finish.
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).
- Limits are public, live and not in this file: see step 1.

## Steps

All calls need a signed-in client, `authed`, from [`si-get-started`](../si-get-started/SKILL.md): `authed = sign_in(client(), email, password)$client`.

1. **Read the limits first.** Largest and smallest drawn area, vertex cap, and fair use are in the live `GET /meta` under `request_limits`. Fetch them when you answer; never type them from memory. See [`si-rest-api`](../si-rest-api/SKILL.md) for how to call it.
2. **Pick themes.** List them, then read the keywords of the ones you want. Arguments: `?get_themes`, `?get_theme_keywords`.

```r
themes = get_themes(authed)
keywords = get_theme_keywords(authed, theme_ids = c(1, 3, 4))
```

3. **Submit.** `geometry` is a GeoJSON Polygon or MultiPolygon in CRS 4326. Arguments: `?submit_request`.

```r
geom = list(
  type = "Polygon",
  coordinates = list(list(
    c(-122.32, 47.60), c(-122.30, 47.60), c(-122.30, 47.62),
    c(-122.32, 47.62), c(-122.32, 47.60)
  ))
)
result = submit_request(authed, geometry = geom, theme_ids = c(1, 3, 4))
```

4. **Wait.** Check no faster than once every 30 seconds. The status moves from `pending` to `processing`, then ends as `success` or `failed`. Stop on either end state; on `failed`, print the whole status row to the user and do not resubmit the same area unchanged. Arguments: `?get_request_status`.

```r
Sys.sleep(30)
status = get_request_status(authed, result$request$id)
status$status[1]
```

5. **List past requests** to find one again. Arguments: `?get_requests`.

```r
mine = get_requests(authed)
```

6. When the status is `success`, read the result with `result$location_id` in [`si-get-results`](../si-get-results/SKILL.md).

## Do not

Poll faster than every 30 seconds; submit a shape outside the limits from step 1; resubmit while a request is still running; retry a 429 in a loop.
