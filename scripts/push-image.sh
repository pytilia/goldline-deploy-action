#!/usr/bin/env bash
# Push a locally built image to the Goldline registry.
#
# Goldline finds a version's image by the service's repo name and the version
# alone, so the image is tagged <registry>/<repo name>:<version> whatever it
# was called locally.
#
# Inputs (environment):
#   INPUT_IMAGE      local image to push, e.g. my-service:build
#   INPUT_REPO_NAME  the service's repo name in Goldline
#   INPUT_VERSION    the version being released (SemVer)
#   GOLDLINE_REGISTRY_PROXY_HOST  registry host, if not production's
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

[[ -n "${INPUT_IMAGE:-}" ]] || fail "image is required to push an image"
[[ -n "${INPUT_REPO_NAME:-}" ]] || fail "repo-name is required to push an image"
[[ -n "${INPUT_VERSION:-}" ]] || fail "version is required to push an image"

registry="${GOLDLINE_REGISTRY_PROXY_HOST:-portal.goldline.tech}"
# Docker tags cannot hold the "+" of SemVer build metadata; Goldline reads "_"
tag="${INPUT_VERSION//+/_}"
target="${registry}/${INPUT_REPO_NAME}:${tag}"

docker tag "$INPUT_IMAGE" "$target"
docker push "$target"

echo "image=${target}" >>"$GITHUB_OUTPUT"
