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

A saga vive no Reservations e é identificada pelo id da reserva. Cada falha tem sua compensação; a captura do pagamento é o passo pivô: depois da energia entregue, nada é desfeito, só cobrado de novo. Mensagens e prazos estão no [catálogo de mensagens](../requirements/catalogo-de-mensagens.md).

```mermaid
stateDiagram-v2
    [*] --> AwaitingPayment: reserva criada / AuthorizePayment
    AwaitingPayment --> Confirmed: PaymentAuthorized
    AwaitingPayment --> Failed: PaymentAuthorizationFailed ou prazo de 2 min / libera a janela
    AwaitingPayment --> Cancelled: motorista cancela / VoidPayment quando autorizar
    Confirmed --> Cancelled: motorista cancela ou conector fora de serviço / VoidPayment
    Confirmed --> Expired: tolerância de 15 min vence / CaptureNoShowFee
    Confirmed --> StartingCharge: motorista inicia / StartCharging
    StartingCharge --> Charging: ChargingStarted
    StartingCharge --> Failed: ChargingStartFailed ou prazo de 60 s / VoidPayment
    Charging --> Charging: MeterValuesReceived
    Charging --> Stopping: motorista encerra ou fim da janela / StopCharging
    Charging --> Capturing: ChargingCompleted (carga completa) / CapturePayment
    Stopping --> Capturing: ChargingCompleted ou prazo de 60 s / CapturePayment
    Capturing --> Completed: PaymentCaptured
    Capturing --> PaymentPending: PaymentCaptureFailed (3 tentativas)
    PaymentPending --> Completed: PaymentCaptured (nova tentativa manual)
    Completed --> [*]
    Failed --> [*]
    Cancelled --> [*]
    Expired --> [*]
```

`StartingCharge`, `Stopping`, `Capturing` e `PaymentPending` são estados só da saga. A reserva, vista pelo motorista, fica `Charging` até a energia parar e `Completed` depois disso, mesmo com o pagamento pendente.
