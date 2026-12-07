#!/usr/bin/env bash
# Register a service version and upload its manifest.
#
# The manifest file stays as it is in the repository: the version and commit
# of this build are filled in on upload.
#
# Inputs (environment):
#   INPUT_MANIFEST      path to the service manifest (JSON)
#   INPUT_SERVICE_UUID  UUID of the service
#   INPUT_VERSION       the version being released (SemVer)
#   INPUT_GIT_SHA       commit the image was built from
#   GOLDLINE_ORG_UUID   organisation, exported by configure.sh
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

[[ -n "${INPUT_MANIFEST:-}" ]] || fail "manifest is required to register a version"
[[ -n "${INPUT_SERVICE_UUID:-}" ]] || fail "service-uuid is required to register a version"
[[ -n "${INPUT_VERSION:-}" ]] || fail "version is required to register a version"
[[ -n "${GOLDLINE_ORG_UUID:-}" ]] || fail "org-uuid is required to register a version"
[[ -f "$INPUT_MANIFEST" ]] || fail "manifest file not found: ${INPUT_MANIFEST}"

# --exists-ok: re-running a workflow must not fail on a version it registered
goldline service version create "$INPUT_SERVICE_UUID" "$INPUT_VERSION" --exists-ok

upload=(goldline service manifest upload "$INPUT_MANIFEST" --service-version "$INPUT_VERSION")
if [[ -n "${INPUT_GIT_SHA:-}" ]]; then
  upload+=(--git-sha "$INPUT_GIT_SHA")
fi
"${upload[@]}"
