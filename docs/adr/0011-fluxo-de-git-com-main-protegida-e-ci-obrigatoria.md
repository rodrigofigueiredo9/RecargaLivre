# ADR 0011: Fluxo de Git com main protegida e CI obrigatória

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Projeto de um só autor; o GitHub não deixa aprovar o próprio PR.

## Decisão

Toda mudança entra por PR com squash merge. A main exige os checks obrigatórios, branch atualizada, conversas resolvidas e histórico linear, inclusive para administradores. Aprovações exigidas: 0; o checklist do PR substitui o segundo revisor.

## Consequências

Código quebrado nunca chega na main. Os workflows sempre disparam e um job decide se roda, porque um check obrigatório filtrado por caminho travaria o PR.
