---
name: sdd-feature-kickoff
description: Inicia uma nova feature seguindo Spec-Driven Development (SDD), criando Spec, ADR (quando aplicável) e validando a estrutura via MCP antes da implementação.
---

# Skill: SDD Feature Kickoff

Use esta skill sempre que o usuário solicitar uma nova funcionalidade ou mudança arquitetural.

## Passos Obrigatórios

1. **Consultar Contexto Existente**:
   - Chame a tool `list_adrs` do MCP `adr-governance` para entender as decisões arquiteturais vigentes.
   - Leia `GUIDELINES.md` para garantir aderência às convenções de idioma (`en-US` no código, `pt-BR` na documentação).
2. **Criar a Spec da Feature**:
   - Copie a estrutura de `docs/specs/_template-spec.md` para `docs/specs/<feature-kebab-case>.md`.
   - Preencha Contexto, Objetivos, Requisitos Funcionais, Segurança/SAST, Plano de Testes (TDD) e Critérios de Aceite.
3. **Avaliar Necessidade de ADR**:
   - Se houver decisão de stack, protocolo, segurança ou contrato público, crie `docs/adr/NNNN-<titulo>.md` a partir de `docs/adr/_template-adr.md`.
4. **Validar Conformidade**:
   - Execute a tool `validate_sdd_structure` do MCP `adr-governance` passando o nome da feature.
   - Só avance para a escrita de testes e código após a validação retornar `valid: true`.
