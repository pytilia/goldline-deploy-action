#!/usr/bin/env bash
# Helpers for the script tests. Each test runs in a sandbox whose PATH holds
# stub commands that record how they were called, so nothing real is touched.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Start a fresh sandbox: SANDBOX, CALLS and the GITHUB_* files
sandbox() {
  SANDBOX="$(mktemp -d)"
  mkdir "$SANDBOX/bin"
  export SANDBOX
  export CALLS="$SANDBOX/calls"
  export GITHUB_ENV="$SANDBOX/github_env"
  export GITHUB_PATH="$SANDBOX/github_path"
  export GITHUB_OUTPUT="$SANDBOX/github_output"
  : >"$CALLS"
  : >"$GITHUB_ENV"
  : >"$GITHUB_PATH"
  : >"$GITHUB_OUTPUT"
}

# stub NAME [BODY]: a command that records "NAME ARGS" and then runs BODY
stub() {
  local path="$SANDBOX/bin/$1"
  {
    echo '#!/usr/bin/env bash'
    echo "echo \"$1 \$*\" >>\"\$CALLS\""
    echo "${2:-}"
  } >"$path"
  chmod +x "$path"
}

# run_script NAME: run scripts/NAME seeing only the stubs and the system
# tools; sets OUTPUT (stdout and stderr) and STATUS
run_script() {
  set +e
  OUTPUT="$(PATH="$SANDBOX/bin:/usr/bin:/bin" bash "$ROOT/scripts/$1" 2>&1)"
  STATUS=$?
  set -e
}

fail() {
  echo "    $1"
  if [[ -n "${OUTPUT:-}" ]]; then
    echo "    --- output ---"
    echo "    ${OUTPUT//$'\n'/$'\n'    }"
  fi
  exit 1
}

assert_status() {
  [[ "$STATUS" == "$1" ]] || fail "expected exit status $1, got $STATUS"
}

# assert_called LINE: some stub was called exactly as LINE ("NAME ARGS")
assert_called() {
  grep -Fxq -- "$1" "$CALLS" || fail "expected call: $1
    calls were:
$(sed 's/^/      /' "$CALLS")"
}

# assert_not_called NAME: no call to the stub NAME at all
assert_not_called() {
  if grep -q -- "^$1 " "$CALLS"; then
    fail "unexpected call to $1: $(grep -- "^$1 " "$CALLS")"
  fi
}

# assert_file_line FILE LINE: FILE holds exactly LINE on some line
assert_file_line() {
  grep -Fxq -- "$2" "$1" || fail "expected \"$2\" in $(basename "$1"), which has:
$(sed 's/^/      /' "$1")"
}

assert_output_contains() {
  [[ "$OUTPUT" == *"$1"* ]] || fail "expected output to contain: $1"
}
