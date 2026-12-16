# ADR 0001: Arquitetura Multi-Harness e Distribuição Corporativa via Sonatype Nexus

- **Status**: Aceito
- **Data**: 2026-12-16
- **Autores**: Tadeu Sousa

---

## Contexto

Times de engenharia utilizam diferentes agentes e CLIs de IA no dia a dia (Claude Code, Codex CLI, OpenCode, Gemini/Antigravity e Grok). Sem uma camada central de governança, cada repositório e desenvolvedor acumula configurações divergentes (*harness drift*), ausência de validação SDD e risco de exposição de segredos durante edições automatizadas.

## Decisão

Adotar uma **arquitetura Multi-Harness versionada em repositório único** com os seguintes pilares:

1. **Paridade entre Harnesses**: manter arquivos equivalentes (`CLAUDE.md`, `AGENTS.md`, `opencode.json`, `GEMINI.md`, `harnesses/grok/system-prompt.md`) derivados das mesmas diretrizes (`GUIDELINES.md`).
2. **MCP Server Central (`mcp-adr-governance`)**: implementar um servidor MCP em TypeScript para validar estrutura SDD, listar ADRs e aplicar regras de segurança de caminhos de forma uniforme independente do cliente.
3. **Hooks Preventivos**: bloquear leitura/escrita de arquivos sensíveis (`.env`, chaves privadas) via `PreToolUse` antes da execução da ferramenta.
4. **Distribuição via Sonatype Nexus**: empacotar e versionar o kit via CI/CD (`scripts/publish-nexus.sh`) e distribuí-lo aos projetos consumidores via CLI de sincronização (`scripts/harness-sync.sh`).

## Alternativas Consideradas

1. **Submódulos Git**: descartado por adicionar fricção operacional para desenvolvedores no `git pull` / `checkout` e dificultar o consumo de pacotes TypeScript compilados.
2. **Padronização em apenas uma ferramenta de IA**: descartado pois equipes e ambientes diferentes demandam flexibilidade entre modelos e provedores (Cloud, CLI, IDE).

## Consequências

### Positivas
- Zero *configuration drift* entre repositórios corporativos.
- Governança auditável e testável automaticamente no CI/CD.
- Independência de fornecedor (*vendor-neutral*) na camada de regras de engenharia.

### Negativas / Riscos e Mitigações
- Necessidade de manter os arquivos de harness sincronizados quando uma nova regra é criada -> Mitigado via revisão em PR e validação automatizada no CI.
