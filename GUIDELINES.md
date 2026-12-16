# Diretrizes de Engenharia (GUIDELINES)

Este documento define as regras obrigatórias para humanos e agentes de IA que operam neste repositório ou em projetos que consomem este harness.

---

## 1. Idioma e Convenções de Nomenclatura

- **Código, variáveis, funções, classes, testes, commits e branches**: obrigatoriamente em **`en-US`**.
- **Documentação (`README.md`, `ARCHITECTURE.md`, `GUIDELINES.md`, `docs/specs/`, `docs/adr/`)**: obrigatoriamente em **`pt-BR`**, mantendo termos técnicos padrão de mercado em inglês (ex: *healthcheck*, *pipeline*, *hook*, *rollback*).
- **Commits**: seguir padrão *Conventional Commits* (`feat:`, `fix:`, `docs:`, `chore:`, `ci:`, `test:`, `refactor:`).

---

## 2. Spec-Driven Development (SDD) & ADRs

1. **Toda nova feature** deve iniciar com uma especificação em `docs/specs/<feature-name>.md`, baseada em `docs/specs/_template-spec.md`.
2. **Toda decisão arquitetural relevante** (escolha de ferramenta, protocolo, padrão de distribuição ou segurança) deve gerar um ADR em `docs/adr/NNNN-<titulo-kebab-case>.md`, baseado em `docs/adr/_template-adr.md`.
3. Antes de finalizar qualquer entrega, o agente deve validar a conformidade SDD executando a tool `validate_sdd_structure` do MCP `mcp-adr-governance`.

---

## 3. Test-Driven Development (TDD) & Qualidade de Código

- **Funções puras primeiro**: separar lógica de domínio/validação (testável sem I/O ou mocks complexos) da camada de transporte (MCP SDK, CLI, HTTP).
- **Cobertura mínima**: toda regra de negócio ou validação adicionada em `src/` deve possuir testes unitários correspondentes em `tests/`.
- **TypeScript estrito**: `strict: true` no `tsconfig.json`; proibida a utilização de `any` sem justificativa documentada.
- **Zero duplicação**: extrair helpers compartilhados quando duas rotinas repetirem lógica semelhante.

---

## 4. Segurança Estática (SAST) & Proteção de Segredos

1. **Nunca ler, expor ou editar arquivos sensíveis**: `.env`, `.env.*` (exceto `.env.example`), `*.pem`, `*.key`, `id_rsa`, `secrets.*`.
2. **Nunca commitar credenciais reais** (tokens, senhas, chaves AWS, chaves de API). Todo exemplo deve usar placeholders explícitos (ex: `changeme-example-token-not-real`).
3. **Validação pré-commit obrigatória**:
   - Typecheck (`npx tsc --noEmit`) e testes (`npm test`).
   - Sintaxe de shell scripts (`bash -n`).
   - SAST via Semgrep (`docker compose --profile sast run --rm semgrep`) e GitGuardian (`.gitguardian.yaml`).
