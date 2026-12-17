# AI Harness Enterprise Kit

![CI](https://github.com/TadeuCS/ai-harness-enterprise-kit/actions/workflows/ci.yml/badge.svg?branch=main)
![CI/CD](https://github.com/TadeuCS/ai-harness-enterprise-kit/actions/workflows/ci-cd.yml/badge.svg?branch=main)
![shell tests](https://img.shields.io/badge/shell%20tests-48%20passing-brightgreen)
![vitest](https://img.shields.io/badge/vitest-7%20passing-brightgreen)
![coverage](https://img.shields.io/badge/coverage-90.29%25-brightgreen)
![node](https://img.shields.io/badge/node-22-brightgreen)

Kit de governança para times que usam vários assistentes de IA: regras, hooks de segurança, skills e um MCP Server escritos uma vez e distribuídos de forma centralizada, sem *configuration drift*.

Projeto de portfólio de Tadeu Sousa. Estado atual: nada publicado nem implantado (veja [Estado e limitações](#estado-e-limitações)).

## Em 30 segundos

- **Problema:** com Claude Code, Codex CLI, OpenCode, Gemini e Grok no mesmo time, cada dev acaba com prompts e regras próprios, agentes mexem em `.env` e chaves, e features entram sem spec ou ADR.
- **Solução:** um único repositório com as regras traduzidas para cada harness, um plugin do Claude Code (skills + hooks) e o MCP Server `mcp-adr-governance`, com scripts para empacotar (`publish-nexus.sh`) e sincronizar (`harness-sync.sh`) o kit nos repositórios de produto.
- **Diferencial técnico:** plugin como fonte única (sem cópias geradas), hook `PreToolUse` que bloqueia arquivos sensíveis e testes em shell puro para hook, scripts e plugin.
- **Medido localmente:** 48 testes shell, 7 testes Vitest e 90,29% de cobertura de linhas em `governance.ts`, com gate de 90% no CI (veja [Qualidade e evidências](#qualidade-e-evidências)).

## Destaques de engenharia

| Decisão | O que foi feito | Onde está |
| :--- | :--- | :--- |
| Fonte única, sem drift | Skills e hook vivem só no plugin; as cópias em `.claude/` foram removidas em vez de geradas | [ADR 0002](docs/adr/0002-plugin-packaging.md) |
| Trade-off documentado | O MCP fica fora do plugin porque um caminho relativo quebraria fora deste repo; evolução futura descrita no ADR | [ADR 0002](docs/adr/0002-plugin-packaging.md) |
| Guardrail executável | Hook `PreToolUse` bloqueia `.env`, `*.pem` e `secrets/`; coberto por teste | [`block-sensitive-files.sh`](plugins/enterprise-harness/hooks/block-sensitive-files.sh), [`hook.test.sh`](tests/hook.test.sh) |
| Distribuição versionada | Empacotamento SemVer e publicação no Nexus, com modo `DRY_RUN` testado | [`publish-nexus.sh`](scripts/publish-nexus.sh), [`publish-nexus.test.sh`](tests/publish-nexus.test.sh) |
| Governança consultável por agentes | MCP Server com as tools `list_adrs` e `validate_sdd_structure` | [`governance.ts`](mcp-adr-governance/src/governance.ts) |
| Testes sem dependências | Shell puro, estilo BDD, descrições em pt-BR, sem framework extra (bats descartado no ADR) | [`scripts/test.sh`](scripts/test.sh), [`tests/`](tests) |
| Gate de cobertura | O CI falha abaixo de 90% em linhas, instruções e funções | [`ci.yml`](.github/workflows/ci.yml) |
| Spec-Driven Development | Templates de spec e ADR; o MCP valida a estrutura antes do PR | [`docs/specs`](docs/specs), [`docs/adr`](docs/adr) |

## Arquitetura

O mesmo conjunto de regras chega a cada harness por seu arquivo de entrada. O repositório é a fonte única, o CI valida, o Nexus guarda a versão homologada e o `harness-sync.sh` injeta os arquivos nos repositórios de produto.

```mermaid
flowchart LR
    SSOT["Repositório do kit<br/>(fonte única)"] --> CI["CI: lint, testes, SAST"]
    CI -->|publish-nexus.sh| NEXUS["Sonatype Nexus"]
    NEXUS -->|harness-sync.sh| PROD["Repositório de produto"]
    PROD --> H["Claude Code, Codex CLI,<br/>OpenCode, Gemini, Grok"]
    H -->|stdio| MCP["mcp-adr-governance"]
    H -.->|PreToolUse| HOOK["block-sensitive-files.sh"]
```

Diagrama completo, com GitLab CI e ArgoCD/Rancher: [ARCHITECTURE.md](ARCHITECTURE.md).

| Harness | Arquivo(s) de entrada | Guardrails | Skills / comandos | MCP |
| :--- | :--- | :--- | :--- | :--- |
| Claude Code | `CLAUDE.md`, `.claude/settings.json` | `PreToolUse` (`block-sensitive-files.sh`), `PostToolUse` | `plugins/enterprise-harness/skills/*/SKILL.md` | `.mcp.json` |
| Codex CLI | `AGENTS.md` | Regras explícitas de bloqueio e SAST | Fluxo SDD e auditoria | Via CLI / stdio |
| OpenCode | `opencode.json` | Permissões e instruções globais | Prompts reutilizáveis | `mcp` nativo no JSON |
| Gemini / Antigravity | `GEMINI.md` | Guardrails de segurança e SAST | Skills compatíveis | MCP stdio |
| Grok | `harnesses/grok/system-prompt.md` | System prompt com restrições | Tool schemas equivalentes | Contrato JSON |

## Stack

| Camada | Tecnologia |
| :--- | :--- |
| MCP Server | TypeScript, Node.js 22, Vitest |
| Scripts e testes | Bash 5+ (testes em shell puro) |
| Qualidade e segurança | ShellCheck, Semgrep, SonarQube, GitGuardian |
| Infra local | Docker Compose (Nexus 3, SonarQube, Semgrep) |
| CI | GitHub Actions e GitLab CI |

## Como rodar e testar

Pré-requisitos: Node.js 22+, Bash 5+ e, para a infraestrutura local, Docker com Compose.

```bash
# Build e testes do MCP Server
cd mcp-adr-governance
npm install
npx tsc --noEmit
npm test
npm run build
cd ..

# Testes shell (exige mcp-adr-governance/dist, gerado por npm run build)
bash scripts/test.sh

# Verificação de sintaxe dos scripts e do hook
bash -n scripts/publish-nexus.sh
bash -n scripts/harness-sync.sh
bash -n plugins/enterprise-harness/hooks/block-sensitive-files.sh
```

Infraestrutura local opcional (Nexus em `http://localhost:8081`, SonarQube em `http://localhost:9000`) e SAST com Semgrep:

```bash
docker compose up -d
docker compose --profile sast run --rm semgrep
```

`bash scripts/test.sh` executa todos os `tests/*.test.sh`: `harness-sync.sh`, hook de arquivos sensíveis, validade do plugin, CI e `publish-nexus.sh` em modo `DRY_RUN`.

## Qualidade e evidências

O workflow `.github/workflows/ci.yml` roda em PR e push para `main`: lint (`bash -n`, ShellCheck, `tsc --noEmit`), os testes shell (com total no resumo do job) e o Vitest com cobertura, que falha abaixo de 90% (linhas, instruções e funções de `mcp-adr-governance/src/governance.ts`; `index.ts` é só a ligação do servidor MCP e fica fora da medição). Os números aparecem no resumo de cada job e os relatórios sobem como artifact. O job de testes shell builda o MCP server antes (`publish-nexus.test.sh` exige `mcp-adr-governance/dist`). A cobertura mede só `governance.ts`.

O `ci-cd.yml` (publicação) continua rodando typecheck e Vitest de forma duplicada ao `ci.yml`: foi mantido assim para não alterar o gate de release. Achados conhecidos do zizmor no `ci-cd.yml`, deixados de fora por tocarem o fluxo de publicação: `cache-poisoning` (2, `setup-node` com cache), `archived-uses` (`semgrep-action`) e `template-injection` informativo (`vars.HARNESS_S3_BUCKET`).

Os badges acima são **badges estáticos**, atualizados manualmente a partir da última medição local em 2026-12-17 (antes da reescrita do histórico; o SHA original não existe mais). Os testes shell não têm instrumentação: são **shell sem percentual de cobertura**, por isso o percentual do badge vale só para o código TypeScript medido pelo Vitest. Para reproduzir:

```bash
bash scripts/test.sh                                  # TOTAL: 48 passed, 0 failed
cd mcp-adr-governance && npm ci && npx vitest run --coverage   # 7 testes, 90.29% de linhas
```

## Estado e limitações

- Nada foi publicado: o Nexus, o registry e a distribuição para 50+ devs descritos na arquitetura são o desenho de referência; o fluxo foi exercitado apenas localmente e em `DRY_RUN`.
- CI executado no GitHub Actions: `ci.yml` e `ci-cd.yml` verdes na `main` em 2026-12-17, commit `98b641c`. Jobs de `ci.yml`: Vitest + coverage (>= 90%), Lint (bash -n, ShellCheck, tsc) e Shell tests. Jobs de `ci-cd.yml`: SAST (Semgrep & GitGuardian), Validate Scripts, Typecheck & Vitest e Publish to Nexus & Trigger AWS / Rancher. O job de publicação passou sem que isso confirme um Nexus, AWS ou Rancher reais: nada foi publicado de fato. Os números de cobertura dos badges continuam sendo a medição local.
- A cobertura Vitest mede só `governance.ts`; os testes shell não têm percentual de cobertura.
- Não há teste de integração com os harnesses reais (Codex, OpenCode, Gemini, Grok): os arquivos de entrada são regras e configurações, não foram validados contra cada ferramenta.
- O plugin não carrega o MCP (decisão do ADR 0002); o `.mcp.json` da raiz continua necessário.

## Plugin `enterprise-harness`

`plugins/enterprise-harness/` empacota no formato de plugin do Claude Code as skills `sdd-feature-kickoff` e `sast-security-audit`, o hook `PreToolUse` que bloqueia `.env`, `*.pem` e `secrets/`, e o `PostToolUse` de typecheck. É a fonte única dessas peças (veja o [ADR 0002](docs/adr/0002-plugin-packaging.md)). As skills só existem via plugin: carregue-o com `claude --plugin-dir plugins/enterprise-harness` (teste local) ou instale-o via marketplace/`claude plugin install` quando publicado. O `harness-sync.sh` e o `publish-nexus.sh` distribuem o diretório `plugins/` junto com o kit.

## Fluxo SDD e distribuição

1. **Spec** (`docs/specs/<feature>.md`, a partir de [`_template-spec.md`](docs/specs/_template-spec.md)): objetivo, requisitos, contratos e critérios de aceite.
2. **ADR** (`docs/adr/NNNN-<titulo>.md`, a partir de [`_template-adr.md`](docs/adr/_template-adr.md)): decisões arquiteturais relevantes.
3. **Validação via MCP:** `list_adrs` e `validate_sdd_structure` checam a conformidade antes do PR.
4. **Distribuição:** o CI empacota o MCP Server e os templates, `scripts/publish-nexus.sh` publica no Nexus com tag SemVer e `scripts/harness-sync.sh` injeta `CLAUDE.md`, `AGENTS.md`, `opencode.json`, `GEMINI.md` e `.claude/` nos repositórios de produto.

Decisões registradas: [ADR 0001](docs/adr/0001-multi-harness-and-nexus-distribution.md) (multi-harness e Nexus) e [ADR 0002](docs/adr/0002-plugin-packaging.md) (plugin). Regras de engenharia: [GUIDELINES.md](GUIDELINES.md).

---

## Estrutura do Repositório

```text
.
├── .devcontainer/devcontainer.json       # Ambiente padronizado (Java 21, Node 22, Python 3.12, SonarLint)
├── .claude/                              # Configuração completa para Claude Code
│   └── settings.json                     # Aponta o hook para o plugin
├── plugins/enterprise-harness/           # Plugin versionável do Claude Code (ADR 0002)
│   ├── .claude-plugin/plugin.json
│   ├── hooks/{hooks.json,block-sensitive-files.sh}
│   └── skills/{sdd-feature-kickoff,sast-security-audit}/SKILL.md
├── tests/                                # Testes em shell puro (BDD, descrições em pt-BR)
├── .github/workflows/ci-cd.yml           # GitHub Actions (Testes + SAST + Nexus + AWS/Rancher)
├── .gitlab-ci.yml                        # GitLab CI (SAST + Build + Nexus + ArgoCD/Rancher OCI)
├── .mcp.json                             # Registro do MCP Server para clientes compatíveis
├── AGENTS.md                             # Harness para Codex CLI
├── GEMINI.md                             # Harness para Gemini / Antigravity
├── CLAUDE.md                             # Harness para Claude Code
├── opencode.json                         # Harness para OpenCode
├── harnesses/grok/system-prompt.md       # Harness para Grok
├── mcp-adr-governance/                   # MCP Server em TypeScript + testes Vitest
├── docs/
│   ├── adr/                              # Architecture Decision Records
│   └── specs/                            # Templates de Spec-Driven Development
├── scripts/
│   ├── publish-nexus.sh                  # Publica artefato homologado no Sonatype Nexus
│   └── harness-sync.sh                   # Sincroniza harness corporativo em projetos alvo
├── docker-compose.yml                    # Nexus 3 + SonarQube + Semgrep (profile sast)
├── sonar-project.properties              # Configuração SonarQube
├── .gitguardian.yaml                     # Configuração GitGuardian SAST
├── ARCHITECTURE.md                       # Arquitetura detalhada e diagrama Mermaid
└── GUIDELINES.md                         # Regras de engenharia, SDD, TDD e SAST
```
