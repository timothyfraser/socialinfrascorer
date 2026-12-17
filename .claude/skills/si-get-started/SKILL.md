---
name: si-get-started
description: Use to install socialinfrascorer, make a client, create an account, sign in, reset a password or delete the account.
---

# si-get-started: install, client, account

**Use it when** the user has not installed the package, has no client yet, or needs sign up, sign in, a password reset or account deletion.
**Not for** finding a place ([`si-find-place`](../si-find-place/SKILL.md)) or errors ([`si-troubleshoot`](../si-troubleshoot/SKILL.md)).

## The web block

- Map, no install needed: [scorecard map](https://socialinfrastructure.info/#/map).
- Package docs: [packages page](https://socialinfrastructure.info/#/packages).
- Repository and issues: [socialinfrascorer](https://github.com/timothyfraser/socialinfrascorer).

## Steps

1. **Install** from the public repository. Read the current line in `README.md`, Installation.

```r
remotes::install_github("timothyfraser/socialinfrascorer")
```

2. **Make one client.** No setup is needed: with no arguments it connects to the public scorecard project. The environment variables `SUPABASE_URL` and `SUPABASE_ANON_KEY` only override the defaults. Arguments: `?client`.

```r
library(socialinfrascorer)
cli = client()
```

   Reading (`search_locations()`, boundaries, `get_scorecard()`, `get_sites()`) needs no account: try it now, e.g. `search_locations(cli, "Ithaca")`. Accounts are free and only needed to score a new area.

3. **Create an account once**, with `sign_up()`; it sends a confirmation email. Read the password from an environment variable, never type it into code. Arguments: `?sign_up`.

```r
sign_up(cli, "you@example.com", Sys.getenv("SI_PASSWORD"), name = "Your Name")
```

4. **Sign in.** The result is a list; its `client` element is the signed-in client. Use that client for every later call. Arguments: `?sign_in`.

```r
auth = sign_in(cli, "you@example.com", Sys.getenv("SI_PASSWORD"))
authed = auth$client
```

5. **Reset a password** with `send_password_reset()`; it works signed out when you pass the email. Arguments: `?send_password_reset`.

```r
send_password_reset(cli, "you@example.com")
```

6. **Delete the account** only when the user asks for it in so many words. It cannot be undone. Arguments: `?delete_account`.

```r
delete_account(authed)
```

## Do not

Put a password, key or token in code or a file; call `sign_up()` again for an existing account; run `delete_account()` without an explicit request.
