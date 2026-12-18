# ADR 0014: Contratos de mensagem versionados em projetos Contracts

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Mudar uma mensagem pode quebrar os consumidores de outros serviços.

## Decisão

Cada serviço publica seus contratos em um projeto Contracts, só com records e sem lógica. Mudanças são só aditivas; remover ou renomear um campo cria a mensagem V2, publicada junto da antiga até todos migrarem. Consumidores ignoram campos desconhecidos.

## Consequências

Os serviços compartilham o formato das mensagens, nunca o domínio, e evoluem sem deploy coordenado.
