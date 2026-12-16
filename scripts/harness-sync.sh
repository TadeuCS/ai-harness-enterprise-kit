#!/usr/bin/env bash
set -euo pipefail

# Synchronizes the approved enterprise AI Harness into a target project repository.
# Supports pulling from Sonatype Nexus (remote) or from a local kit checkout (--source-dir).
# Usage: ./scripts/harness-sync.sh --target /path/to/project [--version 1.0.0] [--source-dir /path/to/kit]

VERSION="1.0.0"
TARGET_DIR=""
SOURCE_DIR=""
NEXUS_URL="${NEXUS_URL:-http://localhost:8081}"
NEXUS_REPO_RAW="${NEXUS_REPO_RAW:-harness-releases}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      TARGET_DIR="$2"
      shift 2
      ;;
    --version)
      VERSION="$2"
      shift 2
      ;;
    --source-dir)
      SOURCE_DIR="$2"
      shift 2
      ;;
    --nexus-url)
      NEXUS_URL="$2"
      shift 2
      ;;
    *)
      echo "[harness-sync] Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -z "${TARGET_DIR}" ]]; then
  echo "[harness-sync] ERROR: --target <directory> is required." >&2
  exit 1
fi

mkdir -p "${TARGET_DIR}"
TARGET_ABS="$(cd "${TARGET_DIR}" && pwd)"

if [[ -n "${SOURCE_DIR}" ]]; then
  SOURCE_ABS="$(cd "${SOURCE_DIR}" && pwd)"
  echo "[harness-sync] Syncing harness from local source '${SOURCE_ABS}' -> '${TARGET_ABS}'..."
  cp -f "${SOURCE_ABS}/CLAUDE.md" "${TARGET_ABS}/"
  cp -f "${SOURCE_ABS}/AGENTS.md" "${TARGET_ABS}/"
  cp -f "${SOURCE_ABS}/GEMINI.md" "${TARGET_ABS}/"
  cp -f "${SOURCE_ABS}/opencode.json" "${TARGET_ABS}/"
  cp -f "${SOURCE_ABS}/GUIDELINES.md" "${TARGET_ABS}/"
  cp -f "${SOURCE_ABS}/.mcp.json" "${TARGET_ABS}/"
  mkdir -p "${TARGET_ABS}/.claude" "${TARGET_ABS}/harnesses" "${TARGET_ABS}/docs/specs" "${TARGET_ABS}/docs/adr"
  cp -R "${SOURCE_ABS}/.claude/." "${TARGET_ABS}/.claude/"
  mkdir -p "${TARGET_ABS}/plugins"
  cp -R "${SOURCE_ABS}/plugins/." "${TARGET_ABS}/plugins/"
  cp -R "${SOURCE_ABS}/harnesses/." "${TARGET_ABS}/harnesses/"
  cp -f "${SOURCE_ABS}/docs/specs/_template-spec.md" "${TARGET_ABS}/docs/specs/"
  cp -f "${SOURCE_ABS}/docs/adr/_template-adr.md" "${TARGET_ABS}/docs/adr/"
else
  TMP_ARCHIVE="$(mktemp /tmp/ai-harness-XXXXXX.tar.gz)"
  trap 'rm -f "${TMP_ARCHIVE}"' EXIT
  DOWNLOAD_URL="${NEXUS_URL%/}/repository/${NEXUS_REPO_RAW}/ai-harness-enterprise-kit/${VERSION}/ai-harness-enterprise-kit-${VERSION}.tar.gz"
  echo "[harness-sync] Downloading approved harness v${VERSION} from ${DOWNLOAD_URL}..."
  curl -fsSL "${DOWNLOAD_URL}" -o "${TMP_ARCHIVE}"
  tar -xzf "${TMP_ARCHIVE}" -C "${TARGET_ABS}"
fi

chmod +x "${TARGET_ABS}/plugins/enterprise-harness/hooks/block-sensitive-files.sh" || true
echo "[harness-sync] Harness v${VERSION} synchronized successfully into ${TARGET_ABS}."
