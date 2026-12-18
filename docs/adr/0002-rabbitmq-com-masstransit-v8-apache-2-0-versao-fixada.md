# ADR 0002: RabbitMQ com MassTransit v8 (Apache 2.0, versão fixada)

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Os serviços precisam trocar comandos e eventos de forma assíncrona e confiável, com retry, outbox e saga.

## Decisão

RabbitMQ como broker e MassTransit v8 como biblioteca. A versão fica fixada em 8.x; a v9 tem licença comercial e não será usada. O Dependabot ignora a atualização de major.

## Consequências

MassTransit traz outbox, saga state machine, retry e test harness prontos e é comum no mercado. Risco aceito: a v8 deixará de receber correções em algum momento; a migração para outra biblioteca seria trocar adaptadores na Infrastructure.
