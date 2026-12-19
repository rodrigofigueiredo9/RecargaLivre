# Architecture Decision Records

Cada decisão de arquitetura tem um arquivo curto. Enquanto a decisão ainda não foi implementada, o ADR pode ser ajustado. Depois que existe código baseado nela, o ADR não é editado: se a decisão mudar, um ADR novo o substitui e o antigo fica com status "substituído". Modelo: [0000-template.md](0000-template.md).

| ADR | Decisão | Status |
| --- | --- | --- |
| [0001](0001-microsservicos-por-bounded-context-um-banco-por-servico.md) | Microsserviços por bounded context, um banco por serviço | aceito |
| [0002](0002-rabbitmq-com-masstransit-v8-apache-2-0-versao-fixada.md) | RabbitMQ com MassTransit v8 (Apache 2.0, versão fixada) | aceito |
| [0003](0003-transactional-outbox-e-inbox.md) | Transactional Outbox e Inbox | aceito |
| [0004](0004-saga-orquestrada-state-machine-no-reservations.md) | Saga orquestrada (state machine) no Reservations | aceito |
| [0005](0005-keycloak-como-provedor-de-identidade-jwt-e-gateway-yarp.md) | Keycloak como provedor de identidade, JWT e gateway YARP | aceito |
| [0006](0006-sql-server-mongodb-e-redis.md) | SQL Server, MongoDB e Redis | aceito |
| [0007](0007-opentelemetry-com-grafana-tempo-loki-e-prometheus.md) | OpenTelemetry com Grafana, Tempo, Loki e Prometheus | aceito |
| [0008](0008-handlers-e-mapeamentos-escritos-a-mao-sem-mediatr-e-automapp.md) | Handlers e mapeamentos escritos à mão, sem MediatR e AutoMapper | aceito |
| [0009](0009-controllers-e-minimal-api-por-tipo-de-servico.md) | Controllers e Minimal API conforme o tipo de serviço | aceito |
| [0010](0010-docker-compose-depois-kind-depois-aws.md) | Docker Compose, depois kind, depois AWS | aceito |
| [0011](0011-fluxo-de-git-com-main-protegida-e-ci-obrigatoria.md) | Fluxo de Git com main protegida e CI obrigatória | aceito |
| [0012](0012-visual-studio-no-back-end-vs-code-no-front-end.md) | Visual Studio no back-end, VS Code no front-end | aceito |
| [0013](0013-monorepo-com-backend-e-frontend.md) | Monorepo com backend/ e frontend/ | aceito |
| [0014](0014-contratos-de-mensagem-versionados-em-projetos-contracts.md) | Contratos de mensagem versionados em projetos Contracts | aceito |
| [0015](0015-versionamento-de-api-na-url.md) | Versionamento de API na URL | aceito |
| [0016](0016-testes-de-arquitetura-com-netarchtest-na-ci.md) | Testes de arquitetura com NetArchTest na CI | aceito |
| [0017](0017-dotnet-11-como-plataforma-do-back-end.md) | .NET 11 como plataforma do back-end | aceito |
| [0018](0018-preparacao-para-operadores-reais.md) | Preparação para operadores reais | aceito |
| [0019](0019-billing-e-dono-dos-precos-e-dos-valores.md) | Billing é dono dos preços e de todo cálculo de valores | aceito |
