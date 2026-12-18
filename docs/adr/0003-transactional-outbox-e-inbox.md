# ADR 0003: Transactional Outbox e Inbox

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Gravar no banco e publicar um evento são duas operações; se uma falhar depois da outra, o sistema fica inconsistente.

## Decisão

Cada serviço grava a mudança e a mensagem de saída na mesma transação (outbox); um processo publica depois. Na entrada, a inbox registra as mensagens já processadas.

## Consequências

Publicação atômica em relação ao banco e consumidores idempotentes. Custa tabelas extras e um pequeno atraso na publicação.
