# Arquitetura de Governança Multi-Harness

Este documento descreve a arquitetura de referência para **centralização, validação e disseminação** de harnesses de IA em ambientes corporativos usando **GitHub/GitLab**, **Sonatype Nexus**, **SAST (Semgrep, SonarQube, GitGuardian)** e o **MCP Server `mcp-adr-governance`**.

---

## Fluxo de Governança End-to-End

```mermaid
flowchart TB
    subgraph SSOT["1. Single Source of Truth (GitHub / GitLab)"]
        REPO["ai-harness-enterprise-kit\n(CLAUDE.md, AGENTS.md, GEMINI.md,\nopencode.json, Skills, Hooks, MCP)"]
        CI["Dual CI/CD\n(GitHub Actions & GitLab CI)"]
        SAST["Quality & Security Gate\nSemgrep + GitGuardian + SonarQube + Vitest"]
        REPO --> CI --> SAST
    end

    subgraph REGISTRY["2. Distribuição Corporativa"]
        NEXUS["Sonatype Nexus 3\n(npm / raw / Docker Registry)"]
        ARGO["ArgoCD / Rancher OCI\n(GitOps Sync)"]
        SAST -->|"publish-nexus.sh\n(SemVer Tag)"| NEXUS
        SAST -->|"Manifest / OCI Sync"| ARGO
    end

    subgraph DEV["3. Estação do Desenvolvedor (50+ Devs)"]
        SYNC["scripts/harness-sync.sh\n(Bootstrap CLI)"]
        NEXUS -->|"Download versão homologada"| SYNC
        SYNC -->|"Injeta arquivos de harness"| WORKSPACE["Repositório do Produto"]
    end

    subgraph HARNESS["4. Execução Multi-Harness & MCP"]
        CC["Claude Code"]
        CDX["Codex CLI"]
        OC["OpenCode"]
        GEM["Gemini / Antigravity"]
        GROK["Grok"]
        MCP["MCP Server:\nmcp-adr-governance"]
        HOOK["PreToolUse Hook:\nblock-sensitive-files.sh"]

        WORKSPACE --> CC & CDX & OC & GEM & GROK
        CC & CDX & OC & GEM & GROK -->|"stdio JSON-RPC\n(list_adrs, validate_sdd_structure)"| MCP
        CC -->|"Bloqueia .env / chaves"| HOOK
    end
```

---

## Pilares Arquiteturais

### 1. Single Source of Truth & Quality Gates
Toda alteração nas regras de IA, hooks ou skills passa por Pull Request / Merge Request com execução obrigatória de:
- **Testes Unitários (Vitest)** e **Typecheck (`tsc --noEmit`)** no `mcp-adr-governance`.
- **SAST**: Semgrep (regras de segurança estática), GitGuardian (detecção de segredos) e SonarQube (qualidade e cobertura).
- **Validação de Scripts**: verificação sintática (`bash -n`) em todos os hooks e scripts de automação.

### 2. Distribuição via Sonatype Nexus
Em vez de depender de cópias manuais ou submódulos Git frágeis:
- O script `scripts/publish-nexus.sh` empacota o `mcp-adr-governance` e os templates de harness em um artefato versionado (SemVer) e publica no **Sonatype Nexus**.
- O script `scripts/harness-sync.sh` atua como CLI de bootstrap para desenvolvedores e containers (`.devcontainer`), garantindo que todos utilizem exatamente a versão homologada pela equipe de Plataforma/Segurança.

### 2.1 Plugin Versionável
`plugins/enterprise-harness/` (SemVer em `plugin.json`) é a fonte única de skills e hooks para o Claude Code (o registro MCP segue no `.mcp.json` da raiz), incluído no tarball do Nexus e sincronizado pelo `harness-sync.sh`. Decisão em [ADR 0002](docs/adr/0002-plugin-packaging.md). Os testes de contrato vivem em `tests/` e rodam via `scripts/test.sh`.

### 3. Governança em Tempo de Execução (MCP + Hooks)
- **Camada Preventiva (Hooks)**: `plugins/enterprise-harness/hooks/block-sensitive-files.sh` intercepta chamadas de leitura/escrita antes da execução (`PreToolUse`) e bloqueia acesso a `.env`, chaves `.pem`/`.key` e arquivos de segredos.
- **Camada Estrutural (MCP Server)**: `mcp-adr-governance` fornece um contrato padrão via *Model Context Protocol* para consultar ADRs existentes (`list_adrs`) e validar a estrutura SDD (`validate_sdd_structure`) antes que o agente considere uma tarefa concluída.
