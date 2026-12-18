# ADR 0015: Versionamento de API na URL

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Clientes (React, Swagger, outros serviços) precisam continuar funcionando quando a API muda.

## Decisão

Versão na URL (/api/v1/...) com Asp.Versioning, roteada pelo gateway. Uma quebra cria a v2 sem desligar a v1. Versão por cabeçalho foi considerada; a URL foi escolhida por ser simples de testar no Swagger e de rotear no YARP.

## Consequências

A v1 continua no ar enquanto a v2 nasce, e o front migra no seu ritmo.
