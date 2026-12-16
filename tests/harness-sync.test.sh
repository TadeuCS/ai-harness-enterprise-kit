#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${ROOT}/tests/lib.sh"
SYNC="${ROOT}/scripts/harness-sync.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

echo "harness-sync.sh"
it "falha com codigo 1 quando --target esta ausente" expect_status 1 bash "${SYNC}"
it "falha com codigo 1 para opcao desconhecida" expect_status 1 bash "${SYNC}" --bogus

bash "${SYNC}" --target "${TMP}/t" --source-dir "${ROOT}" >/dev/null 2>&1
it "copia os arquivos de harness esperados" bash -c "
  cd '${TMP}/t' && for f in CLAUDE.md AGENTS.md GEMINI.md opencode.json GUIDELINES.md .mcp.json \
    .claude/settings.json harnesses/grok/system-prompt.md docs/specs/_template-spec.md docs/adr/_template-adr.md; do
    [ -f \"\$f\" ] || { echo missing \$f; exit 1; }; done"
it "sincroniza o plugin enterprise-harness" bash -c "
  cd '${TMP}/t' && for f in plugins/enterprise-harness/.claude-plugin/plugin.json \
    plugins/enterprise-harness/hooks/hooks.json plugins/enterprise-harness/.mcp.json \
    plugins/enterprise-harness/skills/sdd-feature-kickoff/SKILL.md \
    plugins/enterprise-harness/skills/sast-security-audit/SKILL.md; do
    [ -f \"\$f\" ] || { echo missing \$f; exit 1; }; done"
it "deixa o script do hook do plugin executavel" test -x "${TMP}/t/plugins/enterprise-harness/hooks/block-sensitive-files.sh"
summary
