#!/usr/bin/env bash
# Hand the Robot's credentials to the goldline CLI for the rest of the job,
# and log Docker in to the Goldline registry.
#
# The CLI reads GOLDLINE_* environment variables, so exporting them is all the
# configuration there is: later steps can call `goldline` directly.
#
# Inputs (environment):
#   INPUT_ROBOT_TOKEN    robot token; falls back to GOLDLINE_ROBOT_TOKEN
#   INPUT_ORG_UUID       optional organisation UUID
#   INPUT_API_URL        optional API base URL
#   INPUT_REGISTRY_HOST  optional registry host
#   INPUT_DOCKER_LOGIN   "true" (default) to run `goldline docker login`
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

# Export NAME=VALUE to this script and to the job's later steps
export_var() {
  local name="$1" value="$2"
  if [[ "$value" == *$'\n'* ]]; then
    fail "${name} must be a single line"
  fi
  export "${name}=${value}"
  echo "${name}=${value}" >>"$GITHUB_ENV"
}

token="${INPUT_ROBOT_TOKEN:-${GOLDLINE_ROBOT_TOKEN:-}}"
if [[ -z "$token" ]]; then
  fail "No robot token: set the robot-token input from a secret"
fi
# Already masked when it came from a secret; this covers any other source
echo "::add-mask::${token}"
export_var GOLDLINE_ROBOT_TOKEN "$token"

if [[ -n "${INPUT_ORG_UUID:-}" ]]; then
  export_var GOLDLINE_ORG_UUID "$INPUT_ORG_UUID"
fi
if [[ -n "${INPUT_API_URL:-}" ]]; then
  export_var GOLDLINE_API_URL "$INPUT_API_URL"
fi
if [[ -n "${INPUT_REGISTRY_HOST:-}" ]]; then
  export_var GOLDLINE_REGISTRY_PROXY_HOST "$INPUT_REGISTRY_HOST"
fi

if [[ "${INPUT_DOCKER_LOGIN:-true}" == "true" ]]; then
  goldline docker login
fi
