# Clear every setting the client reads, so the machine's own environment
# (people often have SUPABASE_* set for other projects) cannot leak in.
local_clean_env = function(..., .env = parent.frame()) {
  withr::local_envvar(
    SI_SUPABASE_URL = NA,
    SI_SUPABASE_ANON_KEY = NA,
    SUPABASE_URL = NA,
    SUPABASE_ANON_KEY = NA,
    SI_API_URL = NA,
    .local_envir = .env
  )
  withr::local_envvar(..., .local_envir = .env)
}

test_that("client() with no arguments uses the built-in public defaults", {
  local_clean_env()
  cl = client()
  expect_equal(cl$supabase_url, "https://annuvayiqynyksnzkpoy.supabase.co")
  expect_equal(cl$anon_key, "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb")
  expect_null(cl$access_token)
  expect_s3_class(cl, "si_client")
})

test_that("SI_SUPABASE_* environment variables override the defaults", {
  local_clean_env(
    SI_SUPABASE_URL = "https://self-hosted.example.com/",
    SI_SUPABASE_ANON_KEY = "env-key"
  )
  cl = client()
  expect_equal(cl$supabase_url, "https://self-hosted.example.com")
  expect_equal(cl$anon_key, "env-key")
})

test_that("empty environment variables fall back to the defaults", {
  local_clean_env(SI_SUPABASE_URL = "", SI_SUPABASE_ANON_KEY = "")
  expect_equal(client()$supabase_url, "https://annuvayiqynyksnzkpoy.supabase.co")
})

test_that("explicit arguments beat the environment, and positional calls still work", {
  local_clean_env(SI_SUPABASE_URL = "https://env.example.com", SI_SUPABASE_ANON_KEY = "env-key")
  cl = client("https://arg.example.com", "arg-key")
  expect_equal(cl$supabase_url, "https://arg.example.com")
  expect_equal(cl$anon_key, "arg-key")
})

test_that("explicit NULL arguments fall back like no arguments (0.2.x calls)", {
  local_clean_env()
  cl = client(supabase_url = NULL, anon_key = NULL)
  expect_equal(cl$supabase_url, "https://annuvayiqynyksnzkpoy.supabase.co")
  expect_equal(cl$anon_key, "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb")
})

test_that("SI_SUPABASE_* wins over the legacy SUPABASE_* pair", {
  local_clean_env(
    SI_SUPABASE_URL = "https://si.example.com",
    SI_SUPABASE_ANON_KEY = "si-key",
    SUPABASE_URL = "https://legacy.example.com",
    SUPABASE_ANON_KEY = "legacy-key"
  )
  cl = client()
  expect_equal(cl$supabase_url, "https://si.example.com")
  expect_equal(cl$anon_key, "si-key")
})

test_that("B10: if either SI_SUPABASE_* variable is set, the legacy pair is ignored completely", {
  public_url = "https://annuvayiqynyksnzkpoy.supabase.co"
  public_key = "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb"
  legacy = list(SUPABASE_URL = "https://legacy.example.com", SUPABASE_ANON_KEY = "legacy-key")

  # Only the URL is set: the key is the built-in one, never the legacy key.
  do.call(local_clean_env, c(list(SI_SUPABASE_URL = "https://si.example.com"), legacy))
  cl = client()
  expect_equal(cl$supabase_url, "https://si.example.com")
  expect_equal(cl$anon_key, public_key)

  # Only the key is set: the URL is the built-in one, never the legacy URL.
  do.call(local_clean_env, c(list(SI_SUPABASE_ANON_KEY = "si-key"), legacy))
  cl = client()
  expect_equal(cl$supabase_url, public_url)
  expect_equal(cl$anon_key, "si-key")
})

test_that("api_url defaults to the open API, SI_API_URL overrides, slashes are trimmed", {
  local_clean_env()
  expect_equal(
    client()$api_url,
    "https://socialinfrastructure.info/content/7194022a-1e64-433b-894c-f992d5ca5aca"
  )
  expect_equal(client(api_url = "https://a.example.com//")$api_url, "https://a.example.com")
  expect_error(client(api_url = ""), "api_url")

  local_clean_env(SI_API_URL = "https://env.example.com/x/")
  expect_equal(client()$api_url, "https://env.example.com/x")
  # A signed-in copy keeps the same API address.
  expect_equal(si_with_session(client())$api_url, "https://env.example.com/x")
})

test_that("the session lives in an environment and access_token reads it live", {
  local_clean_env()
  cl = client(access_token = "t", refresh_token = "r")
  expect_true(is.environment(cl$session))
  expect_equal(cl$access_token, "t")
  expect_equal(si_access_token(cl), "t")
  assign("access_token", "t2", envir = cl$session)
  expect_equal(cl$access_token, "t2")
  expect_null(si_access_token(client()))
})

test_that("one legacy variable alone is ignored", {
  local_clean_env(SUPABASE_URL = "https://other-project.example.com")
  cl = client()
  expect_equal(cl$supabase_url, "https://annuvayiqynyksnzkpoy.supabase.co")
  expect_equal(cl$anon_key, "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb")

  local_clean_env(SUPABASE_ANON_KEY = "other-project-key")
  cl = client()
  expect_equal(cl$supabase_url, "https://annuvayiqynyksnzkpoy.supabase.co")
  expect_equal(cl$anon_key, "sb_publishable_SS0DtvFh990Zcj-6q7t4nw_VRdCF_Vb")
})

test_that("both legacy variables together are used", {
  local_clean_env(
    SUPABASE_URL = "https://legacy.example.com/",
    SUPABASE_ANON_KEY = "legacy-key"
  )
  cl = client()
  expect_equal(cl$supabase_url, "https://legacy.example.com")
  expect_equal(cl$anon_key, "legacy-key")
})
