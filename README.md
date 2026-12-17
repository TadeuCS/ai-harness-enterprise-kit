# AI Harness Enterprise Kit

![shell tests](https://img.shields.io/badge/shell%20tests-48%20passing-brightgreen)
![vitest](https://img.shields.io/badge/vitest-7%20passing-brightgreen)
![coverage](https://img.shields.io/badge/coverage-90.29%25-brightgreen)
![node](https://img.shields.io/badge/node-22-brightgreen)

Kit corporativo de **governança, padronização e distribuição Multi-Harness** para engenharia assistida por IA em escala.

Este repositório demonstra como estruturar regras de engenharia (*Spec-Driven Development*, ADRs, Hooks de segurança, Skills e MCP Servers) de forma **agnóstica ao agente** e distribuí-las de maneira centralizada para dezenas de desenvolvedores sem *configuration drift*.

---

## O Problema que Este Projeto Resolve

Quando times de engenharia adotam múltiplos assistentes de IA (**Claude Code**, **Codex CLI**, **OpenCode**, **Gemini / Antigravity**, **Grok**), surgem quatro problemas críticos em produção:

1. **Harness Drift**: cada desenvolvedor cria seus próprios prompts e regras locais, gerando código inconsistente entre squads.
2. **Vazamento de Segredos e Falhas de Segurança**: agentes editando arquivos `.env`, chaves privadas ou ignorando padrões de SAST.
3. **Falta de Rastreabilidade (Context Loss)**: features implementadas sem especificação prévia (*Spec-Driven Development*) ou registro de decisões arquiteturais (ADRs).
4. **Dificuldade de Distribuição Corporativa**: copiar e colar `.claude/` ou `AGENTS.md` manualmente entre 50+ repositórios não escala.

---

## Arquitetura Multi-Harness

O mesmo conjunto de regras de negócio, segurança e SDD é traduzido para os principais harnesses de mercado, mantendo paridade funcional:

| Ferramenta / Harness | Arquivo(s) de Entrada | Hooks / Guardrails | Skills / Comandos | Integração MCP |
| :--- | :--- | :--- | :--- | :--- |
| **Claude Code** | `CLAUDE.md`, `.claude/settings.json` | `PreToolUse` (`block-sensitive-files.sh`), `PostToolUse` | `plugins/enterprise-harness/skills/*/SKILL.md` | `.mcp.json` |
| **Codex CLI** | `AGENTS.md` | Regras explícitas de bloqueio e SAST | Fluxo SDD & Audit | Via CLI / stdio |
| **OpenCode** | `opencode.json` | Permissões e instruções globais | Prompts reutilizáveis | `mcp` nativo no JSON |
| **Gemini / Antigravity** | `GEMINI.md` | Guardrails de segurança e SAST | Skills compatíveis | MCP stdio |
| **Grok** | `harnesses/grok/system-prompt.md` | System prompt com restrições rígidas | Tool schemas equivalentes | Contrato JSON |

---

## Spec-Driven Development (SDD) & ADRs

Nenhuma feature deve ser implementada diretamente no código antes de passar pelo fluxo SDD:

1. **Spec (`docs/specs/<feature>.md`)**: define objetivo, requisitos funcionais, não-funcionais, contratos de API e critérios de aceite usando `docs/specs/_template-spec.md`.
2. **ADR (`docs/adr/NNNN-<titulo>.md`)**: registra decisões arquiteturais relevantes usando `docs/adr/_template-adr.md`.
3. **Validação Automatizada via MCP**: o servidor `mcp-adr-governance` expõe as tools `list_adrs` e `validate_sdd_structure` para que qualquer agente valide a conformidade do repositório antes de abrir PR.

---

## Centralização e Disseminação Corporativa (Nexus + GitHub/GitLab)

Para eliminar o *drift* entre times:

1. **Single Source of Truth**: este repositório no GitHub/GitLab versionado com **SemVer** via tags (`v1.0.0`).
2. **Empacotamento & Registry Interno**: o pipeline CI/CD compila o MCP Server (`mcp-adr-governance`), executa testes e SAST, e publica o pacote npm/tarball homologado no **Sonatype Nexus Repository** (`scripts/publish-nexus.sh`).
3. **Disseminação (`scripts/harness-sync.sh`)**: desenvolvedores ou pipelines de bootstrap executam o script de sincronização que baixa a versão aprovada do Nexus/Git e injeta os arquivos de harness (`CLAUDE.md`, `AGENTS.md`, `opencode.json`, `GEMINI.md`, `.claude/`) nos repositórios de produto.

Para detalhes visuais do fluxo completo, consulte [ARCHITECTURE.md](./ARCHITECTURE.md).

---

## Como Rodar Localmente

### Pré-requisitos
- Docker & Docker Compose
- Node.js 22+
- Bash 5+

### 1. Subir a Infraestrutura Local (Nexus + SonarQube)

```bash
docker compose up -d
```

Serviços disponíveis após os healthchecks ficarem `healthy`:
- **Sonatype Nexus 3**: `http://localhost:8081`
- **SonarQube Community**: `http://localhost:9000`

### 2. Executar SAST Local com Semgrep

```bash
docker compose --profile sast run --rm semgrep
```

### 3. Compilar e Testar o MCP Server (`mcp-adr-governance`)

```bash
cd mcp-adr-governance
npm install
npx tsc --noEmit
npm test
npm run build
```

### 4. Validar Scripts de Distribuição e Hooks

```bash
bash -n scripts/publish-nexus.sh
bash -n scripts/harness-sync.sh
bash -n plugins/enterprise-harness/hooks/block-sensitive-files.sh
```

### 5. Rodar os Testes Shell (`scripts/test.sh`)

```bash
bash scripts/test.sh
```

Executa todos os `tests/*.test.sh` (shell puro, sem dependências): `harness-sync.sh`, hook de arquivos sensíveis, validade do plugin e `publish-nexus.sh --dry-run` (requer `mcp-adr-governance/dist`, gerado por `npm run build`).

### 6. CI e badges

O workflow `.github/workflows/ci.yml` roda em PR e push para `main`: lint (`bash -n`, ShellCheck, `tsc --noEmit`), os testes shell (com total no resumo do job) e o Vitest com cobertura, que falha abaixo de 90% (linhas, instruções e funções de `mcp-adr-governance/src/governance.ts`; `index.ts` é só a ligação do servidor MCP e fica fora da medição). Os números aparecem no resumo de cada job e os relatórios sobem como artifact. O job de testes shell builda o MCP server antes (`publish-nexus.test.sh` exige `mcp-adr-governance/dist`). A cobertura mede só `governance.ts`.

O `ci-cd.yml` (publicação) continua rodando typecheck e Vitest de forma duplicada ao `ci.yml`: foi mantido assim para não alterar o gate de release. Achados conhecidos do zizmor no `ci-cd.yml`, deixados de fora por tocarem o fluxo de publicação: `cache-poisoning` (2, `setup-node` com cache), `archived-uses` (`semgrep-action`) e `template-injection` informativo (`vars.HARNESS_S3_BUCKET`).

Os badges acima são **badges estáticos**, atualizados manualmente a partir da última medição local em 2026-12-17 (commit-base `4f9239f`). Os testes shell não têm instrumentação: são **shell sem percentual de cobertura**, por isso o percentual do badge vale só para o código TypeScript medido pelo Vitest. Para reproduzir:

```bash
bash scripts/test.sh                                  # TOTAL: 48 passed, 0 failed
cd mcp-adr-governance && npm ci && npx vitest run --coverage   # 7 testes, 90.29% de linhas
```

---

## Plugin `enterprise-harness`

`plugins/enterprise-harness/` empacota no formato de plugin do Claude Code as skills `sdd-feature-kickoff` e `sast-security-audit`, o hook `PreToolUse` que bloqueia `.env`, `*.pem` e `secrets/`, e o `PostToolUse` de typecheck. O MCP `adr-governance` não vai no plugin: é distribuído pelo `.mcp.json` da raiz (ADR 0002). É a fonte única dessas peças (as cópias em `.claude/skills` foram removidas; veja o [ADR 0002](docs/adr/0002-plugin-packaging.md)). As skills só existem via plugin: carregue-o com `claude --plugin-dir plugins/enterprise-harness` (teste local) ou instale-o via marketplace/`claude plugin install` quando publicado. O `harness-sync.sh` e o `publish-nexus.sh` distribuem o diretório `plugins/` junto com o kit.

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
