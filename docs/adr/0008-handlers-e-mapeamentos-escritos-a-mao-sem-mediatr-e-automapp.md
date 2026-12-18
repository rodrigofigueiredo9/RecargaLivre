# ADR 0008: Handlers e mapeamentos escritos à mão, sem MediatR e AutoMapper

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Bibliotecas de mediação e mapeamento escondem o fluxo e mudaram de licença recentemente.

## Decisão

Casos de uso como classes simples injetadas por DI, e mapeamentos como métodos explícitos.

## Consequências

Menos mágica e CQRS entendido na prática. Um pouco mais de código repetitivo.
