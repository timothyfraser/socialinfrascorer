---
name: si-find-place
description: Use to find a place by name, OpenStreetMap id, location id or area id and get its boundary.
---

# si-find-place: find a place and its boundary

**Use it when** the user names a place, or holds an OpenStreetMap id, a location id or an area id, and needs the place's boundary or its `location_id`.
**Not for** scoring ([`si-score-area`](../si-score-area/SKILL.md)) or reading sites ([`si-get-results`](../si-get-results/SKILL.md)).

## The web block

- Map, to see the place first: [scorecard map](https://socialinfrastructure.info/#/map).
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).
- Public cities and locations over HTTP: [API explorer](https://socialinfrastructure.info/api-docs/).

## Steps

All calls need a signed-in client, `authed`, from [`si-get-started`](../si-get-started/SKILL.md): `authed = sign_in(client(), email, password)$client`.

1. **Search by name** when you are not sure which place is meant. Read the candidates and ask the user if several fit. Arguments: `?search_locations`.

```r
candidates = search_locations(authed, query = "Ithaca", state = "NY")
```

2. **Get a boundary by place name** when one place is clear. Arguments: `?get_boundary_by_place_name`.

```r
boundary = get_boundary_by_place_name(authed, query = "Ithaca", state = "NY")
```

3. **Get a boundary by OpenStreetMap id** when the user has one. Arguments: `?get_boundary_by_osm_id`.

```r
boundary = get_boundary_by_osm_id(authed, osm_id = 5128581)
```

4. **Get a boundary by location id**, the id the scorecard uses. Arguments: `?get_boundary_by_location_id`.

```r
boundary = get_boundary_by_location_id(authed, location_id = "your-location-id")
```

5. **Get a boundary by area id**, the UUID of a drawn area. Arguments: `?get_boundary_by_area_id`.

```r
boundary = get_boundary_by_area_id(authed, area_id = "your-area-uuid")
```

6. Keep the `location_id` from the result. Scorecards and sites are read with it.

## Do not

Pick one of several matching places without telling the user; guess an id; assume a column name that the result does not show.
