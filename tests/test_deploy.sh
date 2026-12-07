#!/usr/bin/env bash
# Tests for scripts/deploy.sh

SERVICE=11111111-1111-1111-1111-111111111111
OTHER=22222222-2222-2222-2222-222222222222
DEPLOYMENT=99999999-9999-9999-9999-999999999999

request() {
  echo '{}' >"$SANDBOX/deploy.json"
  echo "$SANDBOX/deploy.json"
}

# A goldline whose `deploy create` prints a UUID and whose `deploy wait`
# exits with WAIT_STATUS (default 0)
stub_goldline() {
  stub goldline "
if [[ \"\$1 \$2\" == \"deploy create\" ]]; then
  echo $DEPLOYMENT
elif [[ \"\$1 \$2\" == \"deploy wait\" ]]; then
  exit \"\${WAIT_STATUS:-0}\"
fi"
}

test_deploy_creates_then_waits() {
  stub_goldline
  file="$(request)"
  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" run_script deploy.sh
  assert_status 0
  assert_called "goldline deploy create $file"
  assert_called "goldline deploy wait $DEPLOYMENT"
  assert_file_line "$GITHUB_OUTPUT" "deployment-uuid=$DEPLOYMENT"
}

test_deploy_overrides_the_released_service_version() {
  stub_goldline
  file="$(request)"
  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" INPUT_SERVICE_UUID="$SERVICE" \
    INPUT_VERSION=1.2.3 run_script deploy.sh
  assert_status 0
  assert_called "goldline deploy create $file --service-version $SERVICE=1.2.3"
}

test_deploy_accepts_more_overrides_one_per_line() {
  stub_goldline
  file="$(request)"
  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" INPUT_SERVICE_UUID="$SERVICE" \
    INPUT_VERSION=1.2.3 INPUT_SERVICE_VERSIONS="
      $OTHER=4.5.6

    " run_script deploy.sh
  assert_status 0
  assert_called "goldline deploy create $file --service-version $SERVICE=1.2.3 --service-version $OTHER=4.5.6"
}

test_deploy_passes_timeout_and_interval() {
  stub_goldline
  file="$(request)"
  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" INPUT_TIMEOUT=1800 INPUT_INTERVAL=10 \
    run_script deploy.sh
  assert_status 0
  assert_called "goldline deploy wait $DEPLOYMENT --timeout 1800 --interval 10"
}

test_deploy_can_skip_the_wait() {
  stub_goldline
  file="$(request)"
  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" INPUT_WAIT=false run_script deploy.sh
  assert_status 0
  assert_file_line "$GITHUB_OUTPUT" "deployment-uuid=$DEPLOYMENT"
  if grep -q "deploy wait" "$CALLS"; then
    fail "waited though wait was false"
  fi
}

test_deploy_reports_a_failed_deployment() {
  stub_goldline
  file="$(request)"
  WAIT_STATUS=1 GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" run_script deploy.sh
  assert_status 1
  # The UUID is still reported, so a later step can link to the deployment
  assert_file_line "$GITHUB_OUTPUT" "deployment-uuid=$DEPLOYMENT"
}

test_deploy_keeps_the_timeout_status() {
  stub_goldline
  file="$(request)"
  WAIT_STATUS=124 GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" run_script deploy.sh
  assert_status 124
}

test_deploy_fails_when_create_fails() {
  stub goldline 'exit 1'
  file="$(request)"
  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$file" run_script deploy.sh
  assert_status 1
  if grep -q "deploy wait" "$CALLS"; then
    fail "waited though no deployment was created"
  fi
}

test_deploy_requires_its_inputs() {
  stub_goldline
  file="$(request)"
  INPUT_DEPLOYMENT="$file" run_script deploy.sh
  assert_status 1
  assert_output_contains "::error::org-uuid is required"

  GOLDLINE_ORG_UUID=org INPUT_DEPLOYMENT="$SANDBOX/nope.json" run_script deploy.sh
  assert_status 1
  assert_output_contains "::error::deployment file not found"
  assert_not_called goldline
}
