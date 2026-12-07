#!/usr/bin/env bash
# Tests for scripts/install-cli.sh
#
# Stub bodies are single-quoted on purpose: they expand when the stub runs.
# shellcheck disable=SC2016

# A `uv` whose tool install drops a goldline stub into the tool bin directory
stub_uv() {
  mkdir "$SANDBOX/tools"
  stub uv '
if [[ "$1 $2" == "tool dir" ]]; then
  echo "$SANDBOX/tools"
else
  printf "#!/usr/bin/env bash\necho installed\n" >"$SANDBOX/tools/goldline"
  chmod +x "$SANDBOX/tools/goldline"
fi'
}

# A `curl` that answers the releases lookup, newest release first
stub_releases() {
  stub curl 'cat <<JSON
[
  {"tag_name": "other-tool-v9.9.9", "draft": false, "prerelease": false},
  {"tag_name": "goldline-cli-v0.4.0", "draft": false, "prerelease": true},
  {"tag_name": "goldline-cli-v0.3.1", "draft": false, "prerelease": false},
  {"tag_name": "goldline-cli-v0.3.0", "draft": false, "prerelease": false}
]
JSON'
}

wheel_url() {
  echo "https://github.com/pytilia/homebrew-tap/releases/download/goldline-cli-v$1/goldline_cli-$1-py3-none-any.whl"
}

test_install_latest_picks_newest_cli_release() {
  stub_uv
  stub_releases
  run_script install-cli.sh
  assert_status 0
  assert_called "uv tool install --force --python 3.15 $(wheel_url 0.3.1)"
  assert_file_line "$GITHUB_PATH" "$SANDBOX/tools"
}

test_install_exact_version_needs_no_lookup() {
  stub_uv
  stub_releases
  INPUT_CLI_VERSION=0.3.0 run_script install-cli.sh
  assert_status 0
  assert_not_called curl
  assert_called "uv tool install --force --python 3.15 $(wheel_url 0.3.0)"
}

test_install_sends_token_when_given() {
  stub_uv
  stub_releases
  GITHUB_TOKEN=abc run_script install-cli.sh
  assert_status 0
  grep -q -- "-H Authorization: Bearer abc" "$CALLS" || fail "token not sent"
}

test_install_skips_when_already_installed() {
  stub_uv
  stub goldline 'echo 0.3.0'
  run_script install-cli.sh
  assert_status 0
  assert_not_called uv
  assert_output_contains "already installed"
}

test_install_replaces_a_different_version() {
  stub_uv
  stub goldline 'echo 0.3.0'
  INPUT_CLI_VERSION=0.3.1 run_script install-cli.sh
  assert_status 0
  assert_called "uv tool install --force --python 3.15 $(wheel_url 0.3.1)"
}

test_install_rejects_a_malformed_version() {
  stub_uv
  INPUT_CLI_VERSION="0.3.1; rm -rf /" run_script install-cli.sh
  assert_status 1
  assert_not_called uv
  assert_output_contains "::error::cli-version must be"
}

test_install_fails_when_no_release_is_found() {
  stub_uv
  stub curl 'echo "[]"'
  run_script install-cli.sh
  assert_status 1
  assert_not_called uv
  assert_output_contains "::error::No goldline CLI release found"
}
