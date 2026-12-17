#' Sign up a new Supabase user
#'
#' Sends the display name in a top-level `data` field and reads the token at
#' the top level of the reply. When the project asks users to confirm their
#' email, the reply holds no token: the function then returns without error
#' and tells the user to confirm and call `sign_in()`.
#'
#' @param client A client from \code{client()}.
#' @param email User email.
#' @param password User password.
#' @param display_name Optional display name stored in user metadata.
#'
#' @return A list with \code{client}, \code{session}, \code{user}, and
#'   raw \code{data}.
#' @keywords internal
#' @noRd
si_auth_signup = function(client, email, password, display_name = NULL) {
  payload = list(
    email = as.character(email),
    password = as.character(password)
  )

  if (!is.null(display_name) && nchar(trimws(display_name)) > 0) {
    payload$data = list(display_name = as.character(display_name))
  }

  # A fresh session: sign-up never sends or renews an old token, never retries.
  data = si_perform(si_with_session(client), "/auth/v1/signup", body = payload)

  user = data$user %||% (if (!is.null(data$id)) data else NULL)

  if (is.null(data$access_token)) {
    message("Check your email to confirm your account, then call sign_in().")
    return(list(client = client, session = NULL, user = user, data = data))
  }

  new_client = si_with_session(client)
  si_store_session(.subset2(new_client, "session"), data)

  list(
    client = new_client,
    session = si_session_list(data),
    user = user,
    data = data
  )
}

# The session fields handed back to the caller.
#' @keywords internal
#' @noRd
si_session_list = function(data) {
  list(
    access_token = data$access_token %||% NULL,
    refresh_token = data$refresh_token %||% NULL,
    expires_in = data$expires_in %||% NULL,
    expires_at = data$expires_at %||% NULL,
    token_type = data$token_type %||% NULL
  )
}

#' Sign in to Supabase with email/password
#'
#' @param client A client from \code{client()}.
#' @param email User email.
#' @param password User password.
#'
#' @return A list with authenticated \code{client}, \code{session}, and
#'   raw \code{data}.
#' @keywords internal
#' @noRd
si_auth_signin = function(client, email, password) {
  # A fresh session, so an old token is neither sent nor renewed here.
  new_client = si_with_session(client)
  data = si_perform(
    new_client,
    "/auth/v1/token",
    query = list(grant_type = "password"),
    body = list(
      email = as.character(email),
      password = as.character(password)
    )
  )

  if (is.null(data$access_token)) {
    stop("Sign-in succeeded but the reply held no access token.", call. = FALSE)
  }
  si_store_session(.subset2(new_client, "session"), data)

  list(
    client = new_client,
    session = si_session_list(data),
    data = data
  )
}

#' Request a password reset email
#'
#' With an `email` it works signed out. With no `email` it uses the signed-in
#' user's email.
#'
#' @param client A client from \code{client()}.
#' @param email Optional email address to send the reset link to.
#'
#' @return Parsed response payload from Supabase auth.
#' @keywords internal
#' @noRd
si_auth_reset_password = function(client, email = NULL) {
  if (!is.null(email)) {
    email = trimws(as.character(email))
  }
  if (is.null(email) || length(email) != 1 || is.na(email) || !nzchar(email)) {
    email = NULL
  }

  if (is.null(email)) {
    if (is.null(si_access_token(client))) {
      stop(
        "You are not signed in, so there is no account email to use. ",
        "Give the `email` argument: send_password_reset(client(), email = \"you@example.com\").",
        call. = FALSE
      )
    }
    email = .subset2(client, "session")$email
    if (is.null(email)) {
      # Fetch the authenticated user's email from Supabase Auth.
      user = si_perform(client, "/auth/v1/user", method = "GET", auth = TRUE)
      email = user$email %||% NULL
    }
    if (is.null(email) || !is.character(email) || nchar(trimws(email)) == 0) {
      stop("Could not resolve authenticated user email for password reset.", call. = FALSE)
    }
    email = trimws(email)
  }

  si_perform(client, "/auth/v1/recover", body = list(email = email))
}

#' Delete the currently authenticated account
#'
#' Calls the \code{fn_delete_account} Supabase RPC which initiates
#' account deletion via the Auth Admin API server-side.
#' No private API URL is required.
#'
#' @param client A client from \code{client()} authenticated with
#'   \code{sign_in()}.
#'
#' @return A list with \code{status}, \code{user_id}, and \code{message}.
#' @keywords internal
#' @noRd
si_auth_delete_account = function(client) {
  si_require_auth(client)

  data = si_perform(client, "/rest/v1/rpc/fn_delete_account", body = list(), auth = TRUE)

  if (is.character(data) && length(data) == 1) {
    data = jsonlite::fromJSON(data, simplifyVector = FALSE)
  }
  data
}
