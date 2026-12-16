#!/usr/bin/env bash
set -uo pipefail
# Runs every shell test under tests/. Usage: bash scripts/test.sh
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RC=0
for t in "${ROOT}"/tests/*.test.sh; do
  bash "${t}" || RC=1
done
[[ "${RC}" -eq 0 ]] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit "${RC}"
