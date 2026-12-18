# RecargaLivre

Plataforma de recarga de veículos elétricos construída como projeto de portfólio: microsserviços em .NET 11 que se comunicam por RabbitMQ, com saga, Transactional Outbox, idempotência, OAuth 2.0/OIDC com Keycloak, observabilidade com OpenTelemetry e deploy em Docker, Kubernetes e AWS.

[![ci-backend](https://github.com/rodrigofigueiredo9/RecargaLivre/actions/workflows/ci-backend.yml/badge.svg)](https://github.com/rodrigofigueiredo9/RecargaLivre/actions/workflows/ci-backend.yml)

## Serviços

| Serviço | Responsabilidade | Dados |
| --- | --- | --- |
| Stations API | Catálogo de estações e conectores, importado do Open Charge Map | MongoDB, Redis (cache) |
| Reservations & Sessions API | Reservas, sessões de recarga e a saga que orquestra o processo | SQL Server |
| Billing API | Pré-autorização, captura, estorno e ledger | SQL Server, Redis (idempotência) |
| Charger Simulator | Simula carregadores enviando medições | — |

Desenhos: [docs/architecture](docs/architecture/README.md). Decisões: [docs/adr](docs/adr/README.md).

## Estrutura

```text
backend/    solution .NET (Visual Studio): src/, tests/
frontend/   React + TypeScript (VS Code), a partir da Fase 8
deploy/     compose, Kubernetes e Terraform
docs/       ADRs, arquitetura, requisitos, buildlog e mini-aulas
.github/    workflows, template de PR e Dependabot
```

## Como rodar

Pré-requisitos: .NET 11 SDK, Docker Desktop e Git. Visual Studio 2026 para o back-end.

```bash
# Infraestrutura local
cd deploy/compose
cp .env.example .env          # PowerShell: Copy-Item .env.example .env
docker compose up -d
docker compose ps

# Back-end
cd ../../backend
dotnet build
dotnet test
```

| Ferramenta | Endereço |
| --- | --- |
| RabbitMQ (painel) | http://localhost:15672 |
| Grafana | http://localhost:3000 (admin / admin) |
| SQL Server | localhost,1433 (usuário sa, senha do `.env`) |
| MongoDB | localhost:27017 |
| Redis | localhost:6379 |

## Como contribuir

Toda mudança entra por PR na `main`, que exige CI verde (ADR 0011). Commits seguem [Conventional Commits](https://www.conventionalcommits.org/pt-br/).

## Licença

[MIT](LICENSE)
