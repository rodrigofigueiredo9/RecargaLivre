# ADR 0001: Microsserviços por bounded context, um banco por serviço

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

A plataforma tem três contextos com regras e ritmos de mudança diferentes: catálogo de estações, reservas e sessões de recarga, e cobrança.

## Decisão

Cada bounded context vira um microsserviço (Stations, Reservations, Billing) com banco próprio. Nenhum serviço lê ou escreve no banco de outro.

## Consequências

Sem acoplamento por dados e com deploy independente. Em troca, a consistência entre serviços passa a ser eventual e exige mensageria, saga e idempotência.
