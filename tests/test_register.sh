#!/usr/bin/env bash
# Tests for scripts/register.sh
#
# Stub bodies are single-quoted on purpose: they expand when the stub runs.
# shellcheck disable=SC2016

SERVICE=11111111-1111-1111-1111-111111111111

manifest() {
  echo '{}' >"$SANDBOX/manifest.json"
  echo "$SANDBOX/manifest.json"
}

test_register_creates_the_version_then_uploads_the_manifest() {
  stub goldline
  file="$(manifest)"
  GOLDLINE_ORG_UUID=org INPUT_MANIFEST="$file" INPUT_SERVICE_UUID="$SERVICE" \
    INPUT_VERSION=1.2.3 INPUT_GIT_SHA=abc123 run_script register.sh
  assert_status 0
  assert_called "goldline service version create $SERVICE 1.2.3 --exists-ok"
  assert_called "goldline service manifest upload $file --service-version 1.2.3 --git-sha abc123"
  [[ "$(head -n1 "$CALLS")" == *"version create"* ]] || fail "version must be created first"
}

test_register_leaves_out_git_sha_when_not_given() {
  stub goldline
  file="$(manifest)"
  GOLDLINE_ORG_UUID=org INPUT_MANIFEST="$file" INPUT_SERVICE_UUID="$SERVICE" \
    INPUT_VERSION=1.2.3 run_script register.sh
  assert_status 0
  assert_called "goldline service manifest upload $file --service-version 1.2.3"
}

test_register_does_not_upload_when_the_version_fails() {
  stub goldline '[[ "$2" != "version" ]] || exit 1'
  file="$(manifest)"
  GOLDLINE_ORG_UUID=org INPUT_MANIFEST="$file" INPUT_SERVICE_UUID="$SERVICE" \
    INPUT_VERSION=1.2.3 run_script register.sh
  assert_status 1
  if grep -q "manifest upload" "$CALLS"; then
    fail "manifest uploaded though the version was not created"
  fi
}

test_register_requires_its_inputs() {
  stub goldline
  file="$(manifest)"
  GOLDLINE_ORG_UUID=org INPUT_MANIFEST="$file" INPUT_VERSION=1.2.3 \
    run_script register.sh
  assert_status 1
  assert_output_contains "::error::service-uuid is required"

  GOLDLINE_ORG_UUID=org INPUT_MANIFEST="$file" INPUT_SERVICE_UUID="$SERVICE" \
    run_script register.sh
  assert_status 1
  assert_output_contains "::error::version is required"

  INPUT_MANIFEST="$file" INPUT_SERVICE_UUID="$SERVICE" INPUT_VERSION=1.2.3 \
    run_script register.sh
  assert_status 1
  assert_output_contains "::error::org-uuid is required"
  assert_not_called goldline
}

test_register_fails_on_a_missing_manifest_file() {
  stub goldline
  GOLDLINE_ORG_UUID=org INPUT_MANIFEST="$SANDBOX/nope.json" \
    INPUT_SERVICE_UUID="$SERVICE" INPUT_VERSION=1.2.3 run_script register.sh
  assert_status 1
  assert_output_contains "::error::manifest file not found"
  assert_not_called goldline
}
