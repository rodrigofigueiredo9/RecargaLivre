# ADR 0017: .NET 11 como plataforma do back-end

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

O projeto começou em .NET 10 (LTS). O .NET 11 (STS) saiu em 10/11/2026 e, com a regra de 24 meses de suporte para versões STS, tem suporte até 14/11/2028, a mesma data do .NET 10. O Visual Studio 2026 e o SDK 11 já estão instalados na máquina de desenvolvimento.

## Decisão

Todo o back-end usa `net11.0`. O `global.json` pede o SDK 11.0.100 com `rollForward: latestFeature` (aceita qualquer 11.0.x mais novo, nunca o 12). A CI instala o SDK lendo o mesmo `global.json`.

## Consequências

- Acesso ao C# 15 (union types e hierarquias fechadas) sem perder tempo de suporte em relação ao .NET 10.
- Bibliotecas de terceiros podem demorar a declarar suporte oficial ao .NET 11. Cada uma é verificada na fase em que entra (MassTransit v8, Testcontainers, NetArchTest).
- O mercado ainda usa mais .NET 8 e 10; as diferenças relevantes ficam registradas nas mini-aulas.
- Quando o .NET 12 (LTS) sair, em novembro de 2027, a migração é avaliada em um novo ADR.
