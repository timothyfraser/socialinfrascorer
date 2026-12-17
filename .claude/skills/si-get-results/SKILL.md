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

These reads need no account. Use `cli = client()`; for a place you scored yourself, `result$location_id` comes from [`si-score-area`](../si-score-area/SKILL.md).

1. **Get the scorecard** by `location_id` (required). It holds the grade (A to E) and the density, diversity and dispersion results. Read the columns the result actually has; do not assume names. Arguments: `?get_scorecard`.

```r
scores = get_scorecard(cli, location_id = "000000000000018")
print(scores)
```

2. **Get the sites.** One row per real-world site, the same sites the grade counts, with `place_id`, `name`, `type`, `sources`, `longitude` and `latitude`. It returns every site of the place in one request; pass `limit` for a sample. Arguments: `?get_sites`.

```r
sites = get_sites(cli, location_id = "000000000000018")
head(sites)
```

3. **Count sites by type** with base R or dplyr on the `type` column.

```r
table(sites$type)
```

4. **Say what `sources` means** if it matters. It is `google_places`, `overture` or `google_places+overture`: the provider of the site, or both when the two are the same place (listed once).

5. **Cite** the scorecard when the user publishes: `citation("socialinfrascorer")`.

## Do not

Pass a small `limit` and then treat the table as complete; invent a grade or column; fill an empty `sources` or coordinate.
