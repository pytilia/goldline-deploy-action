#!/usr/bin/env bash
# Tests for scripts/configure.sh
#
# Stub bodies are single-quoted on purpose: they expand when the stub runs.
# shellcheck disable=SC2016

test_configure_exports_the_token_and_logs_in() {
  stub goldline
  INPUT_ROBOT_TOKEN=goldline_abc_secret run_script configure.sh
  assert_status 0
  assert_file_line "$GITHUB_ENV" "GOLDLINE_ROBOT_TOKEN=goldline_abc_secret"
  assert_output_contains "::add-mask::goldline_abc_secret"
  assert_called "goldline docker login"
}

test_configure_login_sees_the_credentials() {
  stub goldline 'echo "token=$GOLDLINE_ROBOT_TOKEN host=$GOLDLINE_REGISTRY_PROXY_HOST"'
  INPUT_ROBOT_TOKEN=goldline_abc_secret INPUT_REGISTRY_HOST=registry.example \
    run_script configure.sh
  assert_status 0
  assert_output_contains "token=goldline_abc_secret host=registry.example"
}

test_configure_exports_optional_settings_only_when_given() {
  stub goldline
  INPUT_ROBOT_TOKEN=t INPUT_ORG_UUID=org-1 INPUT_API_URL=https://api.example \
    run_script configure.sh
  assert_status 0
  assert_file_line "$GITHUB_ENV" "GOLDLINE_ORG_UUID=org-1"
  assert_file_line "$GITHUB_ENV" "GOLDLINE_API_URL=https://api.example"
  if grep -q GOLDLINE_REGISTRY_PROXY_HOST "$GITHUB_ENV"; then
    fail "registry host exported though not given"
  fi
}

test_configure_can_skip_docker_login() {
  stub goldline
  INPUT_ROBOT_TOKEN=t INPUT_DOCKER_LOGIN=false run_script configure.sh
  assert_status 0
  assert_not_called goldline
}

test_configure_reuses_a_token_from_an_earlier_step() {
  stub goldline
  GOLDLINE_ROBOT_TOKEN=from-env run_script configure.sh
  assert_status 0
  assert_file_line "$GITHUB_ENV" "GOLDLINE_ROBOT_TOKEN=from-env"
}

test_configure_fails_without_a_token() {
  stub goldline
  run_script configure.sh
  assert_status 1
  assert_not_called goldline
  assert_output_contains "::error::No robot token"
}

test_configure_fails_when_login_fails() {
  stub goldline 'exit 1'
  INPUT_ROBOT_TOKEN=t run_script configure.sh
  assert_status 1
}
