# ADR 0006: SQL Server, MongoDB e Redis

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Os dados de cada serviço têm formatos e padrões de acesso diferentes.

## Decisão

SQL Server para Reservations e Billing (transações e concorrência), MongoDB para Stations (documentos e busca geográfica) e Redis para cache e chaves de idempotência.

## Consequências

Cada dado no modelo que melhor o atende. Mais tecnologias para operar e aprender.
