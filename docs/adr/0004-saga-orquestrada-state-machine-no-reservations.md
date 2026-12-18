# ADR 0004: Saga orquestrada (state machine) no Reservations

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

A recarga envolve reserva, pré-autorização, início da sessão, medição e captura, com falhas possíveis em cada passo.

## Decisão

Uma saga orquestrada pelo MassTransit no Reservations coordena o fluxo, os timeouts e as compensações. A captura do pagamento é o passo pivô.

## Consequências

Fluxo, timeouts e compensações ficam em um único lugar, fácil de testar. O Reservations conhece a sequência do processo.
