#!/usr/bin/env bash
set -uo pipefail
# Runs every shell test under tests/. Usage: bash scripts/test.sh
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RC=0
CRASHED=0
OUT="$(mktemp)"
trap 'rm -f "${OUT}"' EXIT
for t in "${ROOT}"/tests/*.test.sh; do
  # A suite that exits non-zero without printing its own count still counts as a failure.
  SUITE_OUT="$(mktemp)"
  bash "${t}" | tee "${SUITE_OUT}"
  if [[ "${PIPESTATUS[0]}" -ne 0 ]]; then
    RC=1
    grep -qE '^ +[0-9]+ passed, [0-9]+ failed$' "${SUITE_OUT}" || CRASHED=$((CRASHED + 1))
  fi
  cat "${SUITE_OUT}" >>"${OUT}"
  rm -f "${SUITE_OUT}"
done
# Each test file ends with "  N passed, M failed" (see tests/lib.sh summary).
TOTAL_PASSED="$(awk '/^ +[0-9]+ passed, [0-9]+ failed$/ {p += $1; f += $3} END {print p + 0}' "${OUT}")"
TOTAL_FAILED="$(awk '/^ +[0-9]+ passed, [0-9]+ failed$/ {f += $3} END {print f + 0}' "${OUT}")"
TOTAL_FAILED=$((TOTAL_FAILED + CRASHED))
echo "TOTAL: ${TOTAL_PASSED} passed, ${TOTAL_FAILED} failed"
[[ "${RC}" -eq 0 ]] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit "${RC}"
