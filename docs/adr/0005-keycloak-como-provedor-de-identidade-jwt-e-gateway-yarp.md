# ADR 0005: Keycloak como provedor de identidade, JWT e gateway YARP

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

A vaga pede OAuth 2.0, OIDC e JWT. Escrever um emissor de tokens próprio é um risco de segurança.

## Decisão

Keycloak emite os tokens (Authorization Code com PKCE para o React, client credentials entre serviços). Cada API valida o JWT, e o YARP é o gateway de entrada. OpenIddict foi avaliado e descartado.

## Consequências

Padrão de mercado sem código de segurança próprio. O Keycloak é pesado (0,5 a 1 GB de RAM) e adiciona um banco Postgres.
