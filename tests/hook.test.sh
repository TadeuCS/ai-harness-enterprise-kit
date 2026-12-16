#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${ROOT}/tests/lib.sh"
HOOK="${ROOT}/plugins/enterprise-harness/hooks/block-sensitive-files.sh"

# run_hook <file_path>: feeds a PreToolUse payload to the hook.
run_hook() { printf '{"tool_input":{"file_path":"%s"}}' "$1" | bash "${HOOK}"; }
hook_status() { expect_status "$1" run_hook "$2"; }

echo "block-sensitive-files.sh"
it "bloqueia .env (exit 2)" hook_status 2 "/repo/.env"
it "bloqueia .env.production (exit 2)" hook_status 2 "/repo/.env.production"
it "bloqueia *.pem (exit 2)" hook_status 2 "/repo/certs/server.pem"
it "bloqueia secrets/ (exit 2)" hook_status 2 "/repo/secrets/token.txt"
it "libera .env.example (exit 0)" hook_status 0 "/repo/.env.example"
it "libera src/a.ts (exit 0)" hook_status 0 "/repo/src/a.ts"
it "libera payload vazio (exit 0)" expect_status 0 bash -c "echo '' | bash '${HOOK}'"
summary
