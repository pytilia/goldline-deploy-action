#!/usr/bin/env bash
# Start a deployment and, unless told not to, wait for its result.
#
# The exit status is the CLI's: 0 succeeded, 1 failed or rolled back, 124
# still going when the timeout ran out.
#
# Inputs (environment):
#   INPUT_DEPLOYMENT        path to the deployment request (JSON)
#   INPUT_SERVICE_UUID      with INPUT_VERSION, deploy that version of the service
#   INPUT_VERSION           see INPUT_SERVICE_UUID
#   INPUT_SERVICE_VERSIONS  more SERVICE_UUID=VERSION overrides, one per line
#   INPUT_WAIT              "true" (default) to wait for the result
#   INPUT_TIMEOUT           seconds to wait; the CLI's default if empty
#   INPUT_INTERVAL          seconds between checks; the CLI's default if empty
#   GOLDLINE_ORG_UUID       organisation, exported by configure.sh
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

[[ -n "${INPUT_DEPLOYMENT:-}" ]] || fail "deployment is required to deploy"
[[ -n "${GOLDLINE_ORG_UUID:-}" ]] || fail "org-uuid is required to deploy"
[[ -f "$INPUT_DEPLOYMENT" ]] || fail "deployment file not found: ${INPUT_DEPLOYMENT}"

create=(goldline deploy create "$INPUT_DEPLOYMENT")
if [[ -n "${INPUT_SERVICE_UUID:-}" && -n "${INPUT_VERSION:-}" ]]; then
  create+=(--service-version "${INPUT_SERVICE_UUID}=${INPUT_VERSION}")
fi
while IFS= read -r override; do
  # Trim surrounding whitespace; skip blank lines
  override="${override#"${override%%[![:space:]]*}"}"
  override="${override%"${override##*[![:space:]]}"}"
  if [[ -n "$override" ]]; then
    create+=(--service-version "$override")
  fi
done <<<"${INPUT_SERVICE_VERSIONS:-}"

# `deploy create` prints the deployment's UUID on stdout and nothing else
deployment_uuid="$("${create[@]}")"
[[ -n "$deployment_uuid" ]] || fail "goldline did not report a deployment UUID"
echo "deployment-uuid=${deployment_uuid}" >>"$GITHUB_OUTPUT"
echo "Started deployment ${deployment_uuid}"

if [[ "${INPUT_WAIT:-true}" != "true" ]]; then
  exit 0
fi

wait=(goldline deploy wait "$deployment_uuid")
if [[ -n "${INPUT_TIMEOUT:-}" ]]; then
  wait+=(--timeout "$INPUT_TIMEOUT")
fi
if [[ -n "${INPUT_INTERVAL:-}" ]]; then
  wait+=(--interval "$INPUT_INTERVAL")
fi
"${wait[@]}"
