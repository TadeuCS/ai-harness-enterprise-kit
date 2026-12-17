# AGENTS.md — Instruções para Codex CLI

Este arquivo define o contrato de execução para o **OpenAI Codex CLI** no repositório `ai-harness-enterprise-kit`, mantendo paridade total com `CLAUDE.md`, `GEMINI.md` e `opencode.json`.

## Convenções de Idioma

- **Código, identificadores, testes, commits e branches**: `en-US`.
- **Documentação (`README.md`, `ARCHITECTURE.md`, `GUIDELINES.md`, `docs/`)**: `pt-BR`.

## Fluxo Obrigatório (SDD + TDD + SAST)

1. **Antes de codar**:
   - Leia `GUIDELINES.md` e consulte os ADRs em `docs/adr/`.
   - Para novas features, crie a especificação em `docs/specs/<feature>.md` usando `docs/specs/_template-spec.md`.
2. **Implementação e Testes**:
   - Separe regras puras e testáveis da camada de I/O/transporte.
   - Em `mcp-adr-governance/`, rode obrigatoriamente `npx tsc --noEmit` e `npm test`.
3. **Segurança e Proibições**:
   - Nunca leia, modifique ou imprima `.env`, `.env.*` (exceto `.env.example`), `*.pem`, `*.key`, `id_rsa` ou `secrets/`.
   - Nunca insira tokens ou senhas reais; use apenas placeholders.
4. **Validação Final**:
   - Scripts bash: `bash -n scripts/*.sh plugins/enterprise-harness/hooks/*.sh`.
   - Docker Compose: `docker compose config -q`.
   - SAST: `docker compose --profile sast run --rm semgrep` (quando Docker disponível).
