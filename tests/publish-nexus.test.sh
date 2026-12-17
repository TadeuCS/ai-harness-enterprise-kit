#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${ROOT}/tests/lib.sh"

echo "publish-nexus.sh"
if [[ ! -d "${ROOT}/mcp-adr-governance/dist" ]]; then
  echo "  FAIL - mcp-adr-governance/dist ausente (rode npm run build antes)"; exit 1
fi
ARCHIVE="${ROOT}/dist/ai-harness-enterprise-kit-9.9.9.tar.gz"
rm -f "${ARCHIVE}"
DRY_RUN=true SKIP_BUILD=true bash "${ROOT}/scripts/publish-nexus.sh" 9.9.9 >/dev/null 2>&1
it "dry-run gera o tarball" test -f "${ARCHIVE}"
it "tarball inclui o plugin" bash -c "tar -tzf '${ARCHIVE}' | grep -q 'plugins/enterprise-harness/.claude-plugin/plugin.json'"
it "tarball inclui o script do hook do plugin" bash -c "tar -tzf '${ARCHIVE}' | grep -q 'plugins/enterprise-harness/hooks/block-sensitive-files.sh'"
rm -f "${ARCHIVE}"
summary
