#!/usr/bin/env bash
set -euo pipefail

# Packages the approved AI Harness bundle and MCP Server, then publishes to Sonatype Nexus.
# Usage: NEXUS_URL=http://localhost:8081 NEXUS_USER=admin NEXUS_PASSWORD=changeme ./scripts/publish-nexus.sh [version]

VERSION="${1:-1.0.0}"
NEXUS_URL="${NEXUS_URL:-http://localhost:8081}"
NEXUS_REPO_RAW="${NEXUS_REPO_RAW:-harness-releases}"
NEXUS_USER="${NEXUS_USER:-}"
NEXUS_PASSWORD="${NEXUS_PASSWORD:-}"
DRY_RUN="${DRY_RUN:-false}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
DIST_DIR="${REPO_ROOT}/dist"
ARCHIVE_NAME="ai-harness-enterprise-kit-${VERSION}.tar.gz"
ARCHIVE_PATH="${DIST_DIR}/${ARCHIVE_NAME}"

if [[ "${SKIP_BUILD:-false}" != "true" ]]; then
  echo "[publish-nexus] Building mcp-adr-governance..."
  cd "${REPO_ROOT}/mcp-adr-governance"
  npm ci
  npm run typecheck
  npm test
  npm run build
fi

echo "[publish-nexus] Packaging harness bundle (${ARCHIVE_NAME})..."
mkdir -p "${DIST_DIR}"
tar -czf "${ARCHIVE_PATH}" \
  -C "${REPO_ROOT}" \
  CLAUDE.md \
  AGENTS.md \
  GEMINI.md \
  opencode.json \
  GUIDELINES.md \
  .mcp.json \
  .claude \
  plugins \
  harnesses \
  docs/specs/_template-spec.md \
  docs/adr/_template-adr.md \
  mcp-adr-governance/package.json \
  mcp-adr-governance/dist

if [[ "${DRY_RUN}" == "true" ]]; then
  echo "[publish-nexus] DRY_RUN=true; skipping upload to ${NEXUS_URL}. Archive created at ${ARCHIVE_PATH}."
  exit 0
fi

if [[ -z "${NEXUS_USER}" || -z "${NEXUS_PASSWORD}" ]]; then
  echo "[publish-nexus] ERROR: NEXUS_USER and NEXUS_PASSWORD are required when DRY_RUN=false." >&2
  exit 1
fi

TARGET_URL="${NEXUS_URL%/}/repository/${NEXUS_REPO_RAW}/ai-harness-enterprise-kit/${VERSION}/${ARCHIVE_NAME}"
echo "[publish-nexus] Uploading ${ARCHIVE_NAME} to ${TARGET_URL}..."

curl -fsS -u "${NEXUS_USER}:${NEXUS_PASSWORD}" \
  --upload-file "${ARCHIVE_PATH}" \
  "${TARGET_URL}"

echo "[publish-nexus] Successfully published version ${VERSION} to Sonatype Nexus."
