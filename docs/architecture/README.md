# Arquitetura

Os três desenhos abaixo são a versão em Mermaid dos desenhos do plano. O GitHub renderiza Mermaid direto no Markdown.

## Visão geral

```mermaid
flowchart TB
    react["React + TypeScript<br/>(frontend)"]
    kc["Keycloak<br/>OAuth 2.0, OIDC, JWT"]
    gw["Gateway YARP<br/>valida JWT, roteia /api/v1"]

    subgraph st["Stations API"]
        stdb[("MongoDB")]
        stcache[("Redis<br/>cache")]
    end
    subgraph rs["Reservations & Sessions API (saga)"]
        rsdb[("SQL Server<br/>ReservationsDb")]
    end
    subgraph bl["Billing API"]
        bldb[("SQL Server<br/>BillingDb")]
        blidem[("Redis<br/>idempotência")]
    end

    mq{{"RabbitMQ (MassTransit v8)"}}
    sim["Charger Simulator"]
    ocm["Open Charge Map<br/>(API pública)"]
    obs["OpenTelemetry → Grafana<br/>Tempo · Loki · Prometheus"]

    react -. "login: code + PKCE" .-> kc
    react -- "HTTPS + JWT" --> gw
    gw --> st & rs & bl
    st <--> mq
    rs <--> mq
    bl <--> mq
    sim <--> mq
    st -- "importa estações" --> ocm
    st & rs & bl -. telemetria .-> obs
```

## Camadas de um serviço

A seta significa "depende de". O Domain não depende de nada; a regra é imposta por testes de arquitetura (ADR 0016).

```mermaid
flowchart TB
    api["Api<br/>controllers, JWT, ProblemDetails"]
    app["Application<br/>casos de uso e portas (interfaces)"]
    dom["Domain<br/>agregados, regras e eventos"]
    infra["Infrastructure<br/>EF Core ou Mongo, MassTransit, Redis"]
    db[("Banco próprio")]
    mq{{"RabbitMQ"}}

    api --> app --> dom
    infra --> app
    infra --> dom
    infra --> db
    infra --> mq
```

## Saga de recarga

Cada falha tem sua compensação; a captura do pagamento é o passo pivô.

```mermaid
stateDiagram-v2
    [*] --> Pending
    Pending --> SlotReserved: reserva a vaga
    SlotReserved --> PaymentAuthorized: AuthorizePayment ok
    SlotReserved --> Failed: PaymentAuthorizationFailed / libera a vaga
    PaymentAuthorized --> Charging: StartCharging ok
    PaymentAuthorized --> Failed: ChargingStartFailed / VoidPayment + libera a vaga
    Charging --> Completed: CapturePayment ok
    Charging --> PaymentPending: captura falhou / sem desfazer, nova tentativa
    PaymentPending --> Completed: PaymentCaptured
    Pending --> Expired: timeout
    Completed --> [*]
    Failed --> [*]
    Expired --> [*]
```
