#!/usr/bin/env bash
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${ROOT}/tests/lib.sh"
P="${ROOT}/plugins/enterprise-harness"
valid_json() { node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"))' "$1"; }
json_has() { node -e 'const j=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")); process.exit(eval("j."+process.argv[2])?0:1)' "$1" "$2"; }

echo "plugin enterprise-harness"
it "plugin.json e JSON valido" valid_json "${P}/.claude-plugin/plugin.json"
it "plugin.json tem name, version 1.0.0 e author" bash -c "
  node -e 'const j=require(process.argv[1]); process.exit(j.name===\"enterprise-harness\"&&j.version===\"1.0.0\"&&j.author&&j.author.name===\"TadeuCS\"?0:1)' '${P}/.claude-plugin/plugin.json'"
it "hooks.json e JSON valido" valid_json "${P}/hooks/hooks.json"
it "hooks.json define PreToolUse e PostToolUse" bash -c "
  node -e 'const h=require(process.argv[1]).hooks; process.exit(h.PreToolUse&&h.PostToolUse?0:1)' '${P}/hooks/hooks.json'"
it "hooks.json usa CLAUDE_PLUGIN_ROOT" grep -q 'CLAUDE_PLUGIN_ROOT' "${P}/hooks/hooks.json"
it ".mcp.json do plugin e JSON valido com adr-governance" bash -c "
  node -e 'const j=require(process.argv[1]); process.exit(j.mcpServers[\"adr-governance\"]?0:1)' '${P}/.mcp.json'"
it "skill sdd-feature-kickoff existe com frontmatter name" grep -q '^name: sdd-feature-kickoff' "${P}/skills/sdd-feature-kickoff/SKILL.md"
it "skill sast-security-audit existe com frontmatter name" grep -q '^name: sast-security-audit' "${P}/skills/sast-security-audit/SKILL.md"
it "nao ha skills duplicadas em .claude/skills" test ! -e "${ROOT}/.claude/skills"
summary
