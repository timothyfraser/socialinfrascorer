---
name: si-get-results
description: Use to read a finished scorecard (grade A to E, density, diversity, dispersion) and its sites by type.
---

# si-get-results: read a scorecard and its sites

**Use it when** a place or area is already scored and the user wants its grade, its three dimensions, or its sites.
**Not for** starting a new score ([`si-score-area`](../si-score-area/SKILL.md)) or public data with no account ([`si-rest-api`](../si-rest-api/SKILL.md)).

## The web block

- See the same result on the map: [scorecard map](https://socialinfrastructure.info/#/map).
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).
- How to cite: [the paper](https://doi.org/10.1016/j.procs.2026.08.196), or `citation("socialinfrascorer")`.

## Steps

All calls need a signed-in client, `authed`, from [`si-get-started`](../si-get-started/SKILL.md): `authed = sign_in(client(), email, password)$client`.

1. **Get the scorecard** by `location_id` or `osm_id`. It holds the grade (A to E) and the density, diversity and dispersion results. Read the columns the result actually has; do not assume names. Arguments: `?get_scorecard`.

```r
scores = get_scorecard(authed, location_id = result$location_id)
print(scores)
```

2. **Get the sites.** One row per site, with `name`, `type`, `source_id` and `source_confidence`. A call returns at most 1,000 rows. Arguments: `?get_sites`.

```r
sites = get_sites(authed, location_id = result$location_id)
head(sites)
```

3. **Count sites by type** with base R or dplyr on the `type` column.

```r
table(sites$type)
```

4. **Say what `source_confidence` means** if it matters. It is Overture's 0 to 1 confidence that the place exists. Overture places are kept above 0.90. Google Places sites have none, so it is empty for them.

5. **Cite** the scorecard when the user publishes: `citation("socialinfrascorer")`.

## Do not

Assume the sites table is complete when it has 1,000 rows (that is the cap); invent a grade or column; fill an empty `source_confidence` with a number.
