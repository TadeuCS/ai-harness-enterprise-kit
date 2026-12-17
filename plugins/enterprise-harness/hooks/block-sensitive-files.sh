#!/usr/bin/env bash
set -euo pipefail

# Claude Code PreToolUse hook: blocks access to sensitive files (.env, private keys, secrets).
# Reads JSON payload from stdin and exits with code 2 to block execution if a sensitive path is targeted.

INPUT="$(cat || true)"

TARGET_PATH="$(printf '%s' "${INPUT}" | node -e '
  const fs = require("fs");
  const raw = fs.readFileSync(0, "utf8").trim();
  if (!raw) process.exit(0);
  try {
    const data = JSON.parse(raw);
    const p = data?.tool_input?.file_path || data?.tool_input?.path || "";
    process.stdout.write(String(p));
  } catch {
    process.exit(0);
  }
')"

if [[ -z "${TARGET_PATH}" ]]; then
  exit 0
fi

BASENAME="$(basename "${TARGET_PATH}")"

case "${BASENAME}" in
  .env|.env.local|.env.production|.env.staging|id_rsa|id_ed25519)
    echo "BLOCKED by block-sensitive-files.sh: access to sensitive file '${TARGET_PATH}' is forbidden." >&2
    exit 2
    ;;
esac

if [[ "${BASENAME}" == .env.* && "${BASENAME}" != ".env.example" ]]; then
  echo "BLOCKED by block-sensitive-files.sh: access to environment file '${TARGET_PATH}' is forbidden." >&2
  exit 2
fi

case "${TARGET_PATH}" in
  *.pem|*.key|*.p12|*.pfx|*/secrets/*|secrets/*)
    echo "BLOCKED by block-sensitive-files.sh: access to key/secret path '${TARGET_PATH}' is forbidden." >&2
    exit 2
    ;;
esac

exit 0
