# `socialinfrascorer`
<h3><b>Map Social Infrastructure in Your Neighborhood</b></h3>

---

<!-- badges: start -->
<!-- badges: end -->

<img src="man/figures/logo.png" align="right" height="300" alt="socialinfrascorer logo" class="si-home-logo" />

**`socialinfrascorer`** lets you use the [Social Infrastructure Scorecard](https://socialinfrastructure.info/) from R.
View social infrastructure sites (parks, community spaces, places of worship, and more),
request scorecards for new areas, and download results for analysis.

> Looking for Python? See the companion package
> [`socialinfrascorepy`](https://github.com/timothyfraser/socialinfrascorepy).

## Installation

```r
# Install from GitHub
remotes::install_github("timothyfraser/socialinfrascorer")
```

## Quick start

```r
library(socialinfrascorer)

# 1. Create a client (no setup, no account needed to read)
cli = client()

# 2. Find a place, then read its scorecard and sites
search_locations(cli, "Ithaca")
scores = get_scorecard(cli, "000000000000018")
sites = get_sites(cli, "000000000000018")

# 3. Look up its boundary (geometry is a GeoJSON string)
poly = get_boundary_by_location_id(cli, "000000000000018")
```

Scoring a new area needs a free account. Create it once with `sign_up()`
(it sends a confirmation email), then:

```r
authed = sign_in(client(), "you@example.com", "your-password")$client
submit_request(authed, poly$geometry[[1]], name = "my-copy")
get_remaining_queries(authed)   # what is left of your fair-use allowance
```

See `vignette("get-started")` for a more detailed walkthrough.

## Example query and output

```r
# Example: retrieve a boundary by place name (no account needed)
boundary = get_boundary_by_place_name(cli, query = "Ithaca", state = "NY")
```

The result is a tibble with `location_id`, `area_type`, `area_id`,
`bounds_id`, `name`, `display_name` and `geometry`.

## Example Site Types

<div class="si-gallery" aria-label="Example social infrastructure site types">
  <figure>
    <img src="https://images.unsplash.com/photo-1570205498164-9beb7461ed17?q=80&w=1978&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Tree-lined urban area"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1570205498164-9beb7461ed17" />
    <figcaption><a href="https://unsplash.com/photos/basketball-court-JdztKZQ-Prs">Sports Courts</a></figcaption>
  </figure>

  <figure>
    <img src="https://images.unsplash.com/photo-1716582873749-f4fb77fe9957?q=80&w=2340&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Community-centered public environment"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1716582873749-f4fb77fe9957" />
    <figcaption><a href="https://unsplash.com/photos/a-group-of-people-sitting-on-top-of-a-park-bench-oTepYAkRp_c">Park</a></figcaption>
  </figure>

  <figure>
    <img src="https://images.unsplash.com/photo-1764173039117-e1ef87b26ec4?q=80&w=1470&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Neighborhood activity space"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1716654716581-3c92ba53de10" />
    <figcaption><a href="https://unsplash.com/photos/two-women-looking-at-a-book-in-library-xlG0HM4RG6I">Library</a></figcaption>
  </figure>

  <figure>
    <img src="https://images.unsplash.com/photo-1716654716581-3c92ba53de10?q=80&w=1478&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Neighborhood activity space"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1716654716581-3c92ba53de10" />
    <figcaption><a href="https://unsplash.com/photos/a-couple-of-people-that-are-looking-at-a-laptop-KBPP21-bg3o">Community Center</a></figcaption>
  </figure>

  <figure>
    <img src="https://images.unsplash.com/photo-1649451898726-1ed602692cec?q=80&w=1470&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
        alt="Place of Worship" 
        title = "Photo from Unsplash: https://images.unsplash.com/photo-1649451898726-1ed602692cec"/>
    <figcaption><a href="https://unsplash.com/photos/a-couple-of-little-girls-standing-next-to-each-other-zCdwnXypWnY">Place of Worship</a></figcaption>
  </figure>

  <figure>
    <img src="https://images.unsplash.com/photo-1485182708500-e8f1f318ba72?q=80&w=2410&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Public gathering location"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1485182708500-e8f1f318ba72" />
    <figcaption><a href="https://unsplash.com/photos/people-eating-inside-of-cafeteria-during-daytime-6bKpHAun4d8">Cafe</a></figcaption>
  </figure>


  <figure>
    <img src="https://images.unsplash.com/photo-1524247108137-732e0f642303?q=80&w=2071&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Public Gardening"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1524247108137-732e0f642303" />
    <figcaption><a href="https://unsplash.com/photos/three-people-planting-flowers-qo6_mo9dsYg">Gardens</a></figcaption>
  </figure>

  <figure>
    <img src="https://images.unsplash.com/photo-1568971316801-980eea553e6e?q=80&w=2070&auto=format&fit=crop&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxwaG90by1wYWdlfHx8fGVufDB8fHx8fA%3D%3D"
         alt="Public Fountain"
         title="Photo from Unsplash: https://images.unsplash.com/photo-1568971316801-980eea553e6e" />
    <figcaption><a href="https://unsplash.com/photos/mens-black-and-white-crew-neck-t-shirt-JwGUm8yQLUA">Fountains</a></figcaption>
  </figure>



</div>

## Key capabilities

| Area | Functions |
|------|-----------|
| **Read (no account)** | `search_locations()`, `get_boundary_by_location_id()`, `get_boundary_by_area_id()`, `get_boundary_by_place_name()`, `get_scorecard()`, `get_sites()` |
| **Auth** | `sign_up()`, `sign_in()`, `send_password_reset()`, `delete_account()` (cannot be undone) |
| **Requests (free account)** | `submit_request()`, `get_request_status()`, `get_requests()` |
| **Fair use (free account)** | `get_usage()`, `get_remaining_queries()` |

---

## Connection

No setup is needed: `client()` connects to the public scorecard project. The
variables below only override the defaults (the argument wins, then the
`SI_` variables, then the 0.2.x names when both are set, then the default).

| Variable | Required | Purpose |
|----------|----------|---------|
| `SI_SUPABASE_URL` | No | Overrides the default Supabase project URL |
| `SI_SUPABASE_ANON_KEY` | No | Overrides the default public publishable key |
| `SUPABASE_URL` + `SUPABASE_ANON_KEY` | No | 0.2.x names; used only when both are set |
| `SI_API_URL` | No | Overrides the open REST API address that `get_sites()` reads |

`get_sites()` reads the open REST API and returns each real-world site once, the same sites the grade counts.
Sites for new requests come from [Overture Maps](https://overturemaps.org/) (open data).

---

## Methodology

The querying strategy behind Mapping Social Infrastructure is based on
the methodology described in:

> Fraser, T., Cherdchaiyapong, N., Tekle, W., Thomas, E., Zayas, J., Page-Tan, C., & Aldrich, D. P. (2022). Trust but verify: Validating new measures for mapping social infrastructure in cities. Urban Climate, 46, 101287.
> <https://doi.org/10.1016/j.uclim.2022.101287>

The scorecard design strategy behind the Social Infrastructure Scorecard is based on the methods described in:

> Fraser, T., Chen, S. Y., Yin, C., Zhang, X., & Aldrich, D. P. (2026). Urban Anchors: Measuring a social infrastructure scorecard of density, diversity, and dispersion in US cities. Procedia Computer Science, 288, 170–179.
> <https://doi.org/10.1016/j.procs.2026.08.196>


The scorecard measures three dimensions of social infrastructure in a
neighborhood: **density** (how many facilities exist), **diversity** (the
variety of facility types), and **dispersion** (how evenly facilities are
spread across the area). These are combined into a composite letter-grade
score.

---

## Credits

**`socialinfrascorer`** is developed by
**Tim Fraser** and **Nabira Ahmad**.

> For questions, please contact package maintainer **Tim Fraser** at <tmf77@cornell.edu>.

---

## License

`socialinfrascorer` is free software under the
[GNU General Public License, version 3](https://cran.r-project.org/web/licenses/GPL-3)
(GPL-3). The full text is in `LICENSE.md` in the source repository.
