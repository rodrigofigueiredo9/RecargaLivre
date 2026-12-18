# ADR 0016: Testes de arquitetura com NetArchTest na CI

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Regras de dependência entre camadas e serviços se perdem com o tempo se dependem só de revisão.

## Decisão

Testes com NetArchTest na CI: Domain não referencia Application, Infrastructure nem pacotes de infraestrutura; Application não referencia Infrastructure; um serviço só enxerga outro pelo projeto Contracts; BuildingBlocks não referencia serviço.

## Consequências

Quebrar uma dependência proibida quebra o build.
