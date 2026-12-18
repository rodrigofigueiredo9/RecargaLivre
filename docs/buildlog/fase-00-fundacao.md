# Fase 0: Fundação do repositório

- **Período:** 2026-12-18 a (em andamento)
- **PRs:** (o primeiro commit vai direto na main; daqui em diante, só por PR)

## O que foi construído

- Monorepo com `backend/`, `frontend/`, `deploy/` e `docs/` (ADR 0013), licença MIT, `.gitignore`, `.gitattributes` e `.editorconfig`.
- Back-end em .NET 11: `global.json`, `Directory.Build.props` (nullable, avisos como erro, analisadores `latest-recommended`, NuGet Audit) e Central Package Management em `Directory.Packages.props`.
- Solution `backend/RecargaLivre.slnx` com o projeto `RecargaLivre.BuildingBlocks` (tipos `Result` e `Error`) e seus testes xUnit v3.
- `deploy/compose/docker-compose.yml` com SQL Server, MongoDB, RabbitMQ, Redis e Grafana (otel-lgtm), todos com health check e volumes nomeados. Senhas em `.env`, fora do Git.
- GitHub Actions: `ci-backend` (restore, build Release, testes, cobertura), `quality` (formatação e revisão de dependências) e `codeql`. Ações fixadas por SHA, `permissions: contents: read`, timeouts e concurrency.
- Dependabot semanal (NuGet, Actions, imagens do Compose), com MassTransit travado na v8.
- Template de PR com checklist e ADRs 0001 a 0017.

## Decisões tomadas

- .NET 11 (STS, suporte até 14/11/2028, mesma data do .NET 10 LTS) e formato de solution `.slnx`, padrão do SDK e do Visual Studio 2026 (ADR 0017). O projeto começou em .NET 10 e foi migrado no mesmo dia.
- CA1716 desligado: o tipo `Error` conflita com uma palavra reservada do VB.NET, que o projeto não usa.
- Os workflows sempre disparam; o job `backend-changes` decide se há algo para testar (ADR 0011).

## Conceitos aprendidos

- Ver `docs/concepts/README.md` (Fase 0).

## Problemas e como foram resolvidos

- O primeiro `dotnet test` falhou: "Testing with VSTest target is no longer supported by Microsoft.Testing.Platform on .NET 10 SDK and later". O xUnit v3 4.x roda sobre o Microsoft.Testing.Platform (MTP), e a partir do SDK 10 o `dotnet test` precisa ser colocado nesse modo. Solução: seção `"test": { "runner": "Microsoft.Testing.Platform" }` no `global.json`, remoção dos pacotes de VSTest (`Microsoft.NET.Test.Sdk`, `xunit.runner.visualstudio`, `coverlet.collector`) e cobertura com `Microsoft.Testing.Extensions.CodeCoverage`.

- O analisador CA1716 quebrou o primeiro build por causa do nome `Error`. Resolvido no `.editorconfig`, com o motivo registrado.

- No primeiro push, o workflow `quality` falhou no `dotnet format`: "Naming rule violation: Missing prefix: '_'" no campo `private static readonly Error SlotUnavailable` dos testes. A regra de nomes exigia `_` em todo campo privado, inclusive `static readonly`, que por convenção usa PascalCase. O `dotnet build` não acusou porque a regra de nomes (IDE1006) não roda no build, só no `dotnet format` e no editor. Solução: uma regra mais específica no `.editorconfig` para campos `private static readonly` em PascalCase. É um exemplo da CI pegando o que a máquina local deixou passar.

## Como verificar

```bash
cd backend
dotnet build -c Release
dotnet test -c Release

cd ../deploy/compose
cp .env.example .env    # no PowerShell: Copy-Item .env.example .env
docker compose up -d
docker compose ps       # todos "healthy", exceto observability (sem health check)
```

## Próximos passos

- Publicar no GitHub, configurar a proteção da `main` e o quadro Kanban.
- Abrir um PR de teste verde e um PR com teste quebrado, que não pode ser mergeado.
- Fase 1: requisitos e modelagem.
