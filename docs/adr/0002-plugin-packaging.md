# ADR 0002: Empacotamento do Harness como Plugin do Claude Code

- **Status**: Aceito
- **Data**: 2026-12-16
- **Autores**: Tadeu Sousa

---

## Contexto

Skills, hook e registro MCP viviam soltos em `.claude/` e `.mcp.json`, copiados por `harness-sync.sh`. Não havia unidade versionável nem instalável pelo mecanismo nativo de plugins do Claude Code, e faltavam testes automatizados para o hook e os scripts.

## Decisão

1. Criar `plugins/enterprise-harness/` (SemVer em `.claude-plugin/plugin.json`) com `skills/`, `hooks/hooks.json`, `hooks/block-sensitive-files.sh`; os comandos do hook usam `${CLAUDE_PLUGIN_ROOT}`.
2. O plugin é a **fonte única**: as skills em `.claude/skills/` e o hook em `.claude/hooks/` foram removidos (sem cópia gerada, para não haver drift). `.claude/settings.json` do próprio repositório aponta para o script dentro do plugin e mantém as regras `permissions.deny`.
3. `harness-sync.sh` e `publish-nexus.sh` passam a distribuir `plugins/`.
4. Testes em shell puro (`tests/`, `scripts/test.sh`) validam scripts, hook e JSON do plugin, e rodam nos dois pipelines de CI.

## Alternativas Consideradas

1. **Manter `.claude/skills` como cópia gerada**: exige passo de geração e checagem de drift; descartado por custo sem benefício.
2. **Framework de testes (bats)**: nova dependência; descartado, shell puro basta.

## Consequências

### Positivas
- Unidade versionada e instalável (`--plugin-dir`/marketplace); hook testado.

### Negativas / Riscos e Mitigações
- O plugin **não** carrega `.mcp.json`: um caminho relativo (`mcp-adr-governance/dist/index.js`) quebra fora deste repositório e duplicaria o `adr-governance` do `.mcp.json` da raiz em projetos sincronizados. Decisão: o MCP continua distribuído pelo `.mcp.json` da raiz (copiado pelo `harness-sync.sh`). Evolução futura: empacotar o servidor dentro do plugin e registrá-lo com `${CLAUDE_PLUGIN_ROOT}`, removendo a dependência do `.mcp.json` da raiz.
- O hook depende de `node` no PATH -> mesmo requisito do MCP.
