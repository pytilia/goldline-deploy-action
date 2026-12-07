#!/usr/bin/env bash
# Run every test_* function in tests/test_*.sh, each in its own sandbox.
# Usage: tests/run.sh
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"
# shellcheck source=tests/lib.sh
source ./lib.sh

passed=0
failed=0
for file in test_*.sh; do
  echo "$file"
  # shellcheck source=/dev/null
  source "./$file"
  for name in $(declare -F | awk '{print $3}' | grep '^test_'); do
    if (
      set -e
      sandbox
      "$name"
    ); then
      echo "  ok   $name"
      passed=$((passed + 1))
    else
      echo "  FAIL $name"
      failed=$((failed + 1))
    fi
    unset -f "$name"
  done
done

echo "$passed passed, $failed failed"
[[ "$failed" -eq 0 ]]
