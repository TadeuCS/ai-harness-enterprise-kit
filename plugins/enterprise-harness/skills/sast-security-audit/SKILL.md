---
name: sast-security-audit
description: Executa auditoria de segurança estática (SAST), verificação de segredos, validação de scripts bash e typecheck/testes antes de commit ou PR.
---

# Skill: SAST Security Audit

Use esta skill antes de finalizar qualquer entrega de código, pipeline CI/CD ou alteração de infraestrutura.

## Checklist de Execução

1. **TypeScript & Testes Unitários**:
   ```bash
   cd mcp-adr-governance && npx tsc --noEmit && npm test
   ```
2. **Validação Sintática de Scripts & Hooks**:
   ```bash
   bash -n scripts/publish-nexus.sh
   bash -n scripts/harness-sync.sh
   bash -n plugins/enterprise-harness/hooks/block-sensitive-files.sh
   ```
3. **Docker Compose & Infra**:
   ```bash
   docker compose config -q
   ```
4. **SAST com Semgrep (via Docker Profile `sast`)**:
   ```bash
   docker compose --profile sast run --rm semgrep
   ```
5. **Verificação de Segredos**:
   - Confirmar que nenhum arquivo `.env`, `.pem`, `.key` ou credencial real está staged no Git (`git status`).
   - Garantir aderência às regras de `.gitguardian.yaml` e `sonar-project.properties`.
