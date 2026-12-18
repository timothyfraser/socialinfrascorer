---
name: si-rest-api
description: Use to read public scores, cities and sites over HTTP with no package and no key.
---

# si-rest-api: the open REST API

**Use it when** the user wants published scores, cities or sites in code, with no account, no key and no package, or needs the live limits from `GET /meta`.
**Not for** scoring a new area ([`si-score-area`](../si-score-area/SKILL.md)). Account, request and internal routes are not public.

## The web block

- API explorer, every route with its parameters: [open REST API](https://socialinfrastructure.info/api-docs/).
- Map: [scorecard map](https://socialinfrastructure.info/#/map).
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).

## The routes

Every route is a `GET`. There are 28. The base URL is `base` in the examples below; copy it from the example, not from memory.

| Group | Routes |
|---|---|
| Service | `/`, `/health`, `/meta` |
| Cities and sites | `/sites/stats`, `/cities`, `/cities/{id_or_name}`, `/cities/{id_or_name}/meta`, `/cities/{id_or_name}/sites`, `/cities/{id_or_name}/sites/geojson`, `/cities/{id_or_name}/grid/geojson`, `/cities/{id_or_name}/grid/infra/geojson`, `/cities/{id_or_name}/summary`, `/locations`, `/locations/{location_id}/sites/geojson`, `/locations/suggest`, `/locations/ranks`, `/locations/resolve/{id_or_name}` |
| Scorecards | `/scorecard`, `/scorecard/cities`, `/scorecard/rankings`, `/scorecard/compare`, `/scorecard/random`, `/scorecard/{id_or_name}`, `/scorecard/{id_or_name}/breakdown`, `/benchmarks` |
| Access | `/access/summary`, `/access/{location_id}`, `/access/{location_id}/surface` |

Parameters for each route are in the explorer. Name no other route.

## Four examples

These use only `jsonlite`; no package from this repository is needed.

1. **A place's grade:** `/scorecard/{id_or_name}`. `{id_or_name}` is a city id in lower case (`seattle`, `boston`, `nyc`, `la`); `Seattle` returns 404. List the ids with `/scorecard/cities`.

```r
base = "https://socialinfrastructure.info/content/7194022a-1e64-433b-894c-f992d5ca5aca"
seattle = jsonlite::fromJSON(paste0(base, "/scorecard/seattle"))
```

2. **Site counts by type:** `/scorecard/{id_or_name}/breakdown`. One small answer: `scorecard` plus `counts_by_type` (`type`, `count`). Use this for totals.

```r
counts = jsonlite::fromJSON(paste0(base, "/scorecard/seattle/breakdown"))$counts_by_type
```

3. **Every site in a city:** `/cities/{id_or_name}/sites` returns `sites` (each with `id`, `name`, `type`, `geometry`) and `count`. It has no row cap, so a large city runs to several megabytes. Pass `type` to narrow it: one of `Park`, `Place of Worship`, `Social Business`, `Community Space` (spelled exactly so).

```r
parks = jsonlite::fromJSON(paste0(base, "/cities/seattle/sites?type=", utils::URLencode("Park")))
```

   The same sites by location id, as GeoJSON (what `get_sites()` reads): `/locations/{location_id}/sites/geojson`. Each feature is a Point with `place_id`, `name`, `type`, `source` and `sources`. Unknown id: 404 with an `error` field.

4. **The live limits:** `/meta`. Read `request_limits` for drawn-area size, vertex cap and fair use. Do this whenever you state a limit.

```r
meta = jsonlite::fromJSON(paste0(base, "/meta"))
meta$request_limits
```

## Over a limit

On HTTP 429, wait the `Retry-After` seconds, then retry once. See [`si-troubleshoot`](../si-troubleshoot/SKILL.md).

## Do not

Send a key or a password; name a route that is not in the table; type a limit from memory.
