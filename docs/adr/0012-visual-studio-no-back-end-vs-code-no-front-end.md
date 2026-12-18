# ADR 0012: Visual Studio no back-end, VS Code no front-end

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

O back-end precisa ser testado antes de existir front-end.

## Decisão

Visual Studio para backend/ e VS Code para frontend/. O back-end é testado pelo Swagger com login no Keycloak, por arquivos .http e por testes de integração.

## Consequências

Cada ferramenta onde é mais forte; o back-end é validado sem depender do React.
