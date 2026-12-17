#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${ROOT}/tests/lib.sh"
WF="${ROOT}/.github/workflows/ci.yml"
README="${ROOT}/README.md"
VITEST_CFG="${ROOT}/mcp-adr-governance/vitest.config.ts"

# Counts "it" declarations: shell (it "...") and vitest (it("...")).
count_shell_tests() { grep -hc '^it ' "${ROOT}"/tests/*.test.sh | awk '{s += $1} END {print s}'; }
count_vitest_tests() { grep -hcE '^\s*it\(' "${ROOT}"/mcp-adr-governance/tests/*.test.ts | awk '{s += $1} END {print s}'; }
all_uses_pinned() { ! grep -E '^\s+(- )?uses:' "${WF}" | grep -vE '@[0-9a-f]{40}( |$)'; }

echo "workflow de CI (ci.yml)"
it "workflow ci.yml existe" test -f "${WF}"
it "todas as actions estão pinadas por SHA completo" all_uses_pinned
it "permissions mínimas: contents read" grep -qE '^permissions:\s*$' "${WF}"
it "nenhum job pede permissão de escrita" bash -c "! grep -qE '(write|write-all)' '${WF}'"
it "checkout usa persist-credentials false" grep -q 'persist-credentials: false' "${WF}"
it "concurrency cancela execuções antigas" grep -q 'cancel-in-progress: true' "${WF}"
it "job de lint roda bash -n e shellcheck" bash -c "grep -q 'bash -n' '${WF}' && grep -q 'shellcheck' '${WF}'"
it "job de lint roda typecheck do MCP server" grep -q 'npm run typecheck' "${WF}"
it "job shell-tests roda scripts/test.sh e publica o resumo" bash -c "grep -q 'scripts/test.sh' '${WF}' && grep -q 'GITHUB_STEP_SUMMARY' '${WF}'"
it "job shell-tests builda o MCP server antes de scripts/test.sh" bash -c "
  b=\"\$(grep -n 'npm run build' '${WF}' | head -1 | cut -d: -f1)\";
  t=\"\$(grep -n 'bash scripts/test.sh' '${WF}' | head -1 | cut -d: -f1)\";
  [[ -n \"\$b\" && -n \"\$t\" && \"\$b\" -lt \"\$t\" ]]"
it "job vitest roda com cobertura" grep -q 'vitest run --coverage' "${WF}"
it "relatórios sobem como artifact mesmo com falha" grep -q 'if: always()' "${WF}"
it "workflow não usa segredos" bash -c "! grep -q 'secrets\\.' '${WF}'"
it "vitest.config.ts impõe limiar de 90% em linhas" grep -qE 'lines: 90' "${VITEST_CFG}"

echo "badges estáticos do README"
it "badge de cobertura é >= 90% e verde" bash -c "
  v=\"\$(grep -oE 'img.shields.io/badge/coverage-[0-9.]+%25-[a-z]+' '${README}' | head -1)\";
  pct=\"\$(sed -E 's#.*coverage-([0-9.]+)%25.*#\\1#' <<<\"\$v\")\";
  [[ \"\$v\" == *brightgreen ]] && awk -v p=\"\$pct\" 'BEGIN {exit !(p >= 90)}'"
it "badge de testes shell coincide com o número de testes declarados" bash -c "
  grep -q \"img.shields.io/badge/shell%20tests-$(count_shell_tests)%20passing\" '${README}'"
it "badge de testes vitest coincide com o número de testes declarados" bash -c "
  grep -q \"img.shields.io/badge/vitest-$(count_vitest_tests)%20passing\" '${README}'"
it "README explica que os badges são estáticos e que shell não tem % de cobertura" bash -c "
  grep -q 'badges estáticos' '${README}' && grep -qi 'shell.*sem percentual de cobertura' '${README}'"
summary
