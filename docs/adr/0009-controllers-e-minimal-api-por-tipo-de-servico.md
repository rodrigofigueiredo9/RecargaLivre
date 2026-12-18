# ADR 0009: Controllers e Minimal API conforme o tipo de serviço

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

O ASP.NET Core oferece dois estilos de API: controllers com `[ApiController]`, o formato mais comum no mercado e em bases de código existentes, e Minimal API, que é mais enxuta e um pouco mais rápida, e que é cada vez mais usada em serviços pequenos e projetos novos. Saber quando escolher cada estilo é uma decisão de arquitetura que vale demonstrar.

## Decisão

- **Controllers com `[ApiController]`** nas APIs com muitas regras de negócio, endpoints e policies de autorização: Reservations & Sessions API e Billing API.
- **Minimal API** nas APIs pequenas e de leitura: Stations API (busca por proximidade, detalhe da estação e importação) e os endpoints de controle do Charger Simulator.
- Em Minimal API, os endpoints são agrupados com `MapGroup` por recurso, ficam em arquivos próprios (não no `Program.cs`), retornam `TypedResults` e usam endpoint filters para validação e regras transversais.
- Nos dois estilos, o endpoint só traduz HTTP: valida a entrada, chama o caso de uso da Application e converte o `Result` em resposta. Nenhuma regra de negócio fica no endpoint.

## Consequências

- O projeto mostra os dois estilos lado a lado, com o motivo de cada escolha.
- Convenções transversais (ProblemDetails, versionamento, autenticação, OpenAPI) precisam ser configuradas para os dois estilos; isso fica nos projetos de BuildingBlocks da Api.
- Se a Stations API crescer em regras, migrar para controllers é trocar a camada Api; Domain e Application não mudam.
