# Claude Code — Instruções Corporativas do Projeto

Você está operando no repositório `ai-harness-enterprise-kit`. Siga rigorosamente as regras abaixo em todas as tarefas.

## Regras Obrigatórias

1. **Idioma**:
   - Código, testes, variáveis, commits e branches em **`en-US`**.
   - Documentação (`README.md`, `ARCHITECTURE.md`, `GUIDELINES.md`, `docs/specs/`, `docs/adr/`) em **`pt-BR`**.
2. **Spec-Driven Development (SDD)**:
   - Antes de implementar qualquer feature, crie ou atualize a spec em `docs/specs/<feature>.md` usando `docs/specs/_template-spec.md`.
   - Registre decisões arquiteturais em `docs/adr/NNNN-<titulo>.md` usando `docs/adr/_template-adr.md`.
   - Utilize a skill `sdd-feature-kickoff` ao iniciar novas features.
3. **TDD & Qualidade**:
   - Escreva lógica de domínio em funções puras e testáveis antes da camada de transporte.
   - Sempre execute `npm test` e `npx tsc --noEmit` em `mcp-adr-governance/` após alterações TypeScript.
4. **Segurança & SAST**:
   - Nunca leia, edite ou exponha `.env`, `.env.*`, `*.pem`, `*.key`, `id_rsa` ou arquivos em `secrets/`.
   - O hook `plugins/enterprise-harness/hooks/block-sensitive-files.sh` bloqueia automaticamente violações em `PreToolUse`.
   - Antes de concluir entregas de segurança ou infra, execute o checklist da skill `sast-security-audit` (as skills só existem via plugin: inicie com `claude --plugin-dir plugins/enterprise-harness` ou instale o plugin `enterprise-harness`).
5. **Governança via MCP**:
   - Use o MCP server `adr-governance` (`.mcp.json`) para listar ADRs (`list_adrs`) e validar estrutura SDD (`validate_sdd_structure`).
