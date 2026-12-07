#!/usr/bin/env bash
# Tests for scripts/push-image.sh
#
# Stub bodies are single-quoted on purpose: they expand when the stub runs.
# shellcheck disable=SC2016

test_push_tags_with_repo_name_and_version() {
  stub docker
  INPUT_IMAGE=local:build INPUT_REPO_NAME=my-service INPUT_VERSION=1.2.3 \
    run_script push-image.sh
  assert_status 0
  assert_called "docker tag local:build portal.goldline.tech/my-service:1.2.3"
  assert_called "docker push portal.goldline.tech/my-service:1.2.3"
  assert_file_line "$GITHUB_OUTPUT" "image=portal.goldline.tech/my-service:1.2.3"
}

test_push_uses_the_configured_registry() {
  stub docker
  GOLDLINE_REGISTRY_PROXY_HOST=localhost:8011 \
    INPUT_IMAGE=local:build INPUT_REPO_NAME=my-service INPUT_VERSION=1.2.3 \
    run_script push-image.sh
  assert_status 0
  assert_called "docker push localhost:8011/my-service:1.2.3"
}

test_push_writes_build_metadata_with_an_underscore() {
  stub docker
  INPUT_IMAGE=local:build INPUT_REPO_NAME=my-service INPUT_VERSION=1.2.3+build.7 \
    run_script push-image.sh
  assert_status 0
  assert_called "docker push portal.goldline.tech/my-service:1.2.3_build.7"
}

test_push_requires_repo_name_and_version() {
  stub docker
  INPUT_IMAGE=local:build INPUT_VERSION=1.2.3 run_script push-image.sh
  assert_status 1
  assert_output_contains "::error::repo-name is required"

  INPUT_IMAGE=local:build INPUT_REPO_NAME=my-service run_script push-image.sh
  assert_status 1
  assert_output_contains "::error::version is required"
  assert_not_called docker
}

test_push_fails_when_the_push_fails() {
  stub docker '[[ "$1" != "push" ]] || exit 1'
  INPUT_IMAGE=local:build INPUT_REPO_NAME=my-service INPUT_VERSION=1.2.3 \
    run_script push-image.sh
  assert_status 1
  if grep -q "image=" "$GITHUB_OUTPUT"; then
    fail "image output set though the push failed"
  fi
}
