# GEMINI.md — Instruções para Gemini CLI / Antigravity

Este arquivo configura o comportamento dos agentes **Gemini / Antigravity** neste repositório, garantindo paridade com `CLAUDE.md`, `AGENTS.md`, `opencode.json` e `harnesses/grok/system-prompt.md`.

## Regras de Engenharia

1. **Idioma**:
   - Todo código, nomes de símbolos, testes, commits e branches devem ser escritos em **`en-US`**.
   - Toda documentação (`README.md`, `ARCHITECTURE.md`, `GUIDELINES.md`, `docs/specs/`, `docs/adr/`) deve ser escrita em **`pt-BR`**.
2. **Spec-Driven Development (SDD)**:
   - Novas funcionalidades exigem spec em `docs/specs/<feature>.md` (a partir de `docs/specs/_template-spec.md`).
   - Decisões arquiteturais exigem ADR em `docs/adr/NNNN-<titulo>.md` (a partir de `docs/adr/_template-adr.md`).
3. **Governança via MCP (`adr-governance`)**:
   - Antes de implementar, consulte `list_adrs` e valide o repositório com `validate_sdd_structure`.
4. **Segurança & SAST**:
   - É estritamente proibido ler, escrever ou vazar `.env`, `.env.*` (exceto `.env.example`), `*.pem`, `*.key`, `id_rsa` ou `secrets/*`.
   - Sempre valide alterações TypeScript com `npx tsc --noEmit` e `npm test` em `mcp-adr-governance/`.
   - Valide shell scripts com `bash -n` e o compose com `docker compose config -q`.
