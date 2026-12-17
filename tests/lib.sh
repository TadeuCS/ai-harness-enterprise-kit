#!/usr/bin/env bash
# Minimal pure-shell test helpers (no external dependencies).
PASS=0
FAIL=0

# it "<description>" <command...>: runs the command; passes when it exits 0.
it() {
  local description="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    PASS=$((PASS + 1))
    echo "  ok   - ${description}"
  else
    FAIL=$((FAIL + 1))
    echo "  FAIL - ${description}"
  fi
}

# status_of <command...>: prints the exit code of the command.
status_of() {
  local code=0
  "$@" >/dev/null 2>&1 || code=$?
  echo "${code}"
}

expect_status() { [[ "$(status_of "${@:2}")" == "$1" ]]; }

summary() {
  echo "  ${PASS} passed, ${FAIL} failed"
  [[ "${FAIL}" -eq 0 ]]
}
