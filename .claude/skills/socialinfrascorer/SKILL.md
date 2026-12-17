---
name: socialinfrascorer
description: Use for any request about social infrastructure scores, sites or grades from R; it decides between the website, the open REST API or the package, then hands off to one skill.
---

# socialinfrascorer: the router

**Use it when** a request mentions the Social Infrastructure Scorecard, a place's grade (A to E), its sites (parks, places of worship, social businesses, community spaces), or the R package `socialinfrascorer`.
**Not for** other languages. Python has its own package: [socialinfrascorepy](https://github.com/timothyfraser/socialinfrascorepy).

## The web block

- Map: [scorecard map](https://socialinfrastructure.info/#/map).
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).
- API explorer: [open REST API](https://socialinfrastructure.info/api-docs/).

## Decide, in this order

1. The user only wants to look at a scored place: send them to the map. No code.
2. The user wants published scores, cities or sites in code and has no account: open [`si-rest-api`](../si-rest-api/SKILL.md).
3. The user wants to read places, boundaries, scorecards or sites in R: use the package; reads need no account. Scoring a new area needs a free account. Pick the skill from the table.
4. Anything returned an error or a wait looks wrong: open [`si-troubleshoot`](../si-troubleshoot/SKILL.md).

## Package: need to skill

| The user needs to | Open |
|---|---|
| Install, make a client, sign up, sign in, reset a password, delete the account | [`si-get-started`](../si-get-started/SKILL.md) |
| Find a place by name, location id or area id, and get its boundary | [`si-find-place`](../si-find-place/SKILL.md) |
| Request a scorecard for a place or a drawn area, wait until it finishes | [`si-score-area`](../si-score-area/SKILL.md) |
| Read a finished scorecard and its sites by type | [`si-get-results`](../si-get-results/SKILL.md) |

## Rules

See [CLAUDE.md](../../../CLAUDE.md#rules). The short version: never invent a function, argument, route or limit, and read limits from the live `GET /meta`.
