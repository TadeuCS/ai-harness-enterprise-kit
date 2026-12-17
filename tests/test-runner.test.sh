#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${ROOT}/tests/lib.sh"

SANDBOX="$(mktemp -d)"
trap 'rm -rf "${SANDBOX}"' EXIT
mkdir -p "${SANDBOX}/scripts" "${SANDBOX}/tests"
cp "${ROOT}/scripts/test.sh" "${SANDBOX}/scripts/test.sh"
# Suíte simulada que sai com rc 1 sem imprimir a contagem final.
printf '#!/usr/bin/env bash\necho "abortou"\nexit 1\n' >"${SANDBOX}/tests/early-exit.test.sh"
RUN_OUT="$(bash "${SANDBOX}/scripts/test.sh" 2>&1)"
RUN_RC=$?

echo "scripts/test.sh"
it "suíte que sai com rc 1 faz o runner sair com erro" test "${RUN_RC}" -ne 0
it "suíte que sai sem contagem entra no TOTAL como falha" grep -q '^TOTAL: 0 passed, 1 failed$' <<<"${RUN_OUT}"
it "runner imprime TESTS FAILED" grep -q '^TESTS FAILED$' <<<"${RUN_OUT}"
summary
