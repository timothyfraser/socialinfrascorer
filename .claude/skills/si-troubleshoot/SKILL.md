---
name: si-troubleshoot
description: Use when a call returns 401 or 429, a request waits too long, or a limit is hit; also to read remaining fair use.
---

# si-troubleshoot: errors, waits and limits

**Use it when** a call failed with 401 or 429, `get_request_status()` stays pending, a submit was refused, or the user asks how much they can still request.
**Not for** a first install ([`si-get-started`](../si-get-started/SKILL.md)).

## The web block

- Ask for help or a higher tier: [Community page](https://socialinfrastructure.info/#/community), or [package issues](https://github.com/timothyfraser/socialinfrascorer/issues).
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).
- Live limits: [API explorer](https://socialinfrastructure.info/api-docs/), route `/meta`.

## Diagnose in this order

1. **401.** The sign-in is wrong or has expired. Sign in again with [`si-get-started`](../si-get-started/SKILL.md) and use the `client` element of the result. Do not guess the password.
2. **429.** You are over a limit. Wait the `Retry-After` seconds from the response, then retry once. If it fails again, stop and report it.
3. **See what is left.** Fair use is free and rolling by the hour and the day. Arguments: `?get_remaining_queries`.

```r
get_remaining_queries(authed)
```

4. **See what was used and the account profile.** Arguments: `?get_usage`, `?get_subscription`.

```r
get_usage(authed, start_date = "2026-01-01")
get_subscription(authed)
```

5. **State a limit only from the live `GET /meta`.** Read `request_limits`, including `request_limits.fair_use`. A value of -1 means unlimited. Never type a number from memory. Route help: [`si-rest-api`](../si-rest-api/SKILL.md).
6. **A request that waits too long.** Check it no faster than once every 30 seconds with `get_request_status()`. Check `get_requests()` for it. If it has not changed after a long wait, report the request id on a package issue.
7. **A higher tier** is granted on request. Say "ask", through the Community page above. Give no numbers.

## Do not

Retry a 429 in a loop; poll faster than every 30 seconds; quote a limit you did not just read from `GET /meta`.
