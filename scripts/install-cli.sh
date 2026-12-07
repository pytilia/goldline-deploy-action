#!/usr/bin/env bash
# Install the goldline CLI from its release wheel, unless a suitable one is
# already on the PATH (a second use of the action in the same job, say).
#
# Inputs (environment):
#   INPUT_CLI_VERSION  "latest" (default) or an exact version such as 0.3.1
#   GITHUB_TOKEN       optional; raises the API rate limit when resolving latest
set -euo pipefail

# The CLI's wheels are attached to releases of the Homebrew tap
RELEASES_REPO="pytilia/homebrew-tap"
TAG_PREFIX="goldline-cli-v"
# Matches the Homebrew formula's python dependency; uv fetches it if missing
PYTHON_VERSION="3.15"

requested="${INPUT_CLI_VERSION:-latest}"

fail() {
  echo "::error::$1"
  exit 1
}

if command -v goldline >/dev/null 2>&1; then
  current="$(goldline --version 2>/dev/null || true)"
  if [[ "$requested" == "latest" || "$requested" == "$current" ]]; then
    echo "goldline ${current} is already installed"
    exit 0
  fi
fi

latest_version() {
  local auth=()
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    auth=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
  fi
  # Releases come newest first. The tap may hold other tools, so pick by tag.
  # ${auth[@]+...} keeps an empty array from tripping `set -u` on bash 3.2.
  curl -fsSL ${auth[@]+"${auth[@]}"} \
    -H "Accept: application/vnd.github+json" \
    "https://api.github.com/repos/${RELEASES_REPO}/releases?per_page=100" |
    jq -r --arg prefix "$TAG_PREFIX" '
      [.[] | select((.draft or .prerelease) | not) | .tag_name
           | select(startswith($prefix)) | ltrimstr($prefix)] | first // empty'
}

if [[ "$requested" == "latest" ]]; then
  version="$(latest_version)" || fail "Could not look up the latest goldline CLI release"
  [[ -n "$version" ]] || fail "No goldline CLI release found in ${RELEASES_REPO}"
else
  version="$requested"
fi

if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  fail "cli-version must be \"latest\" or a version such as 0.3.1, got \"${version}\""
fi

wheel="goldline_cli-${version}-py3-none-any.whl"
url="https://github.com/${RELEASES_REPO}/releases/download/${TAG_PREFIX}${version}/${wheel}"

echo "Installing goldline ${version}"
uv tool install --force --python "$PYTHON_VERSION" "$url"

bin_dir="$(uv tool dir --bin)"
echo "$bin_dir" >>"$GITHUB_PATH"
"${bin_dir}/goldline" --version
