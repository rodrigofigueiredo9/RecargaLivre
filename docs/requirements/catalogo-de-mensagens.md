# Catálogo de mensagens

Todas as mensagens que passam pelo RabbitMQ, com produtor, consumidor e campos. É a fonte para os projetos `*.Contracts` (ADR 0014): cada linha das tabelas vira uma propriedade de um `record` C#.

## Convenções

- **Comando** tem nome no imperativo (`AuthorizePayment`), um único destinatário e pode ser recusado. No MassTransit é enviado com `Send` para a fila do destinatário.
- **Evento** tem nome no particípio (`PaymentAuthorized`), qualquer número de consumidores e não é recusado. No MassTransit é publicado com `Publish`.
- Os nomes não levam sufixo `Command` ou `Event`; o tempo verbal já diz o que é.
- Toda mensagem sai pelo outbox e é recebida com inbox (ADR 0003): pode chegar repetida e o consumidor ignora a repetição.
- **Correlação:** toda mensagem da saga leva `ReservationId`, que é o `CorrelationId` da saga. O `MessageId`, a data de envio e o trace do OpenTelemetry vão no envelope do MassTransit, não no corpo.
- **Tipos:** ids são `Guid`; datas são `DateTimeOffset` em UTC; dinheiro é `decimal` em BRL com 2 casas; energia é `decimal` em kWh com 3 casas.
- **Versão:** todas começam em V1, no namespace `...Contracts.V1`. Mudança que só adiciona campo opcional fica na mesma versão; renomear ou remover campo cria V2 (ADR 0014).

## Visão geral

```mermaid
flowchart LR
    classDef st fill:#90caf9,stroke:#0d47a1,color:#000
    classDef rs fill:#ffcc80,stroke:#e65100,color:#000
    classDef bl fill:#a5d6a7,stroke:#1b5e20,color:#000
    classDef ch fill:#e0e0e0,stroke:#616161,color:#000

    st["Stations"]:::st
    rs["Reservations<br/>(saga)"]:::rs
    bl["Billing"]:::bl
    ch["Carregador"]:::ch

    st -- "StationSynced" --> rs
    st -- "StationSynced" --> bl
    rs == "AuthorizePayment · CapturePayment<br/>VoidPayment · CaptureNoShowFee" ==> bl
    bl -- "PaymentAuthorized · PaymentAuthorizationFailed<br/>PaymentCaptured · PaymentCaptureFailed<br/>PaymentVoided · NoShowFeeCaptured" --> rs
    rs == "StartCharging · StopCharging" ==> ch
    ch -- "ChargingStarted · ChargingStartFailed<br/>MeterValuesReceived · ChargingCompleted" --> rs
```

Seta grossa = comando; seta fina = evento.

## Resumo

| Mensagem | Tipo | Produtor | Consumidor | Contrato | Regras |
| --- | --- | --- | --- | --- | --- |
| `StationSynced` | evento | Stations | Reservations, Billing | `Stations.Contracts` | RN-006, RN-008 |
| `AuthorizePayment` | comando | Reservations | Billing | `Billing.Contracts` | RN-014, RN-031, RN-032 |
| `PaymentAuthorized` | evento | Billing | Reservations | `Billing.Contracts` | RN-014 |
| `PaymentAuthorizationFailed` | evento | Billing | Reservations | `Billing.Contracts` | RN-014 |
| `CapturePayment` | comando | Reservations | Billing | `Billing.Contracts` | RN-030, RN-033, RN-034 |
| `PaymentCaptured` | evento | Billing | Reservations | `Billing.Contracts` | RN-033 |
| `PaymentCaptureFailed` | evento | Billing | Reservations | `Billing.Contracts` | RN-036 |
| `VoidPayment` | comando | Reservations | Billing | `Billing.Contracts` | RN-014, RN-015, RN-018, RN-021 |
| `PaymentVoided` | evento | Billing | Reservations | `Billing.Contracts` | RN-037 |
| `CaptureNoShowFee` | comando | Reservations | Billing | `Billing.Contracts` | RN-017, RN-035 |
| `NoShowFeeCaptured` | evento | Billing | Reservations | `Billing.Contracts` | RN-035 |
| `StartCharging` | comando | Reservations | Carregador | `Charging.Contracts` | RN-020, RN-021 |
| `ChargingStarted` | evento | Carregador | Reservations | `Charging.Contracts` | RN-021 |
| `ChargingStartFailed` | evento | Carregador | Reservations | `Charging.Contracts` | RN-021 |
| `MeterValuesReceived` | evento | Carregador | Reservations | `Charging.Contracts` | RN-023 |
| `StopCharging` | comando | Reservations | Carregador | `Charging.Contracts` | RN-022 |
| `ChargingCompleted` | evento | Carregador | Reservations | `Charging.Contracts` | RN-022, RN-024 |

Os eventos do Billing para a saga são publicados (`Publish`), não respondidos (`Respond`): assim, no futuro, um serviço de notificações pode ouvir `PaymentCaptured` sem mudar o Billing.

## Stations

### `StationSynced` (evento)
Publicado a cada criação ou alteração de eletroposto ou conector. Leva o **estado completo** do eletroposto, não só o que mudou: o consumidor substitui a cópia inteira e não precisa juntar mudanças parciais.

| Campo | Tipo | Descrição |
| --- | --- | --- |
| `StationId` | Guid | Id do eletroposto. |
| `OperatorId` | Guid | Empresa operadora dona (RN-008). |
| `Source` | `Imported` ou `Manual` | Origem (ADR 0018). |
| `ExternalId` | string? | Id no Open Charge Map; vazio se manual. |
| `Name` | string | Nome. |
| `Latitude`, `Longitude` | double | Coordenada. |
| `IsActive` | bool | Falso quando o eletroposto foi desativado. |
| `Connectors` | lista | `ConnectorId` (Guid), `ConnectorType`, `PowerKw` (decimal), `OperationalStatus`. |
| `Version` | long | Cresce a cada alteração. O consumidor ignora versão menor ou igual à que já tem, porque o RabbitMQ não garante ordem. |
| `OccurredAt` | DateTimeOffset | Quando a alteração aconteceu. |

## Billing

### `AuthorizePayment` (comando)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação e chave de idempotência no Billing. |
| `DriverId` | Guid | Motorista que paga (RN-039). |
| `OperatorId` | Guid | Operador do eletroposto (RN-008). |
| `StationId`, `ConnectorId` | Guid | Para a política de tarifas e para achar a potência no `PricedConnector`. |
| `WindowStart`, `WindowEnd` | DateTimeOffset | Janela; a duração entra na estimativa (RN-032). |
| `ReservationCreatedAt` | DateTimeOffset | Instante que define a tarifa vigente (RN-031). |

### `PaymentAuthorized` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação. |
| `PaymentId` | Guid | Id do pagamento no Billing. |
| `TariffPerKwh` | decimal | Tarifa aplicada; o Reservations grava na reserva para exibir. |
| `AuthorizedAmount` | decimal | Valor pré-autorizado. |

### `PaymentAuthorizationFailed` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação. |
| `Reason` | `Declined`, `ProviderUnavailable` | Motivo. |

### `CapturePayment` (comando)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação e idempotência. |
| `ChargingSessionId` | Guid | Sessão que gerou a cobrança, para o recibo. |
| `EnergyDeliveredKwh` | decimal | Energia entregue (RN-024). O valor em reais é calculado pelo Billing (ADR 0019). |
| `EndedAt` | DateTimeOffset | Fim da recarga, para o recibo. |

### `PaymentCaptured` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `PaymentId` | Guid | Correlação. |
| `EnergyDeliveredKwh` | decimal | Energia cobrada. |
| `TariffPerKwh` | decimal | Tarifa usada. |
| `CapturedAmount` | decimal | Valor cobrado. |
| `ReleasedAmount` | decimal | Restante liberado da pré-autorização. |

### `PaymentCaptureFailed` (evento)
Publicado só depois de esgotadas as tentativas automáticas (RN-036). Uma falha isolada não gera evento.

| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `PaymentId` | Guid | Correlação. |
| `Attempts` | int | Tentativas feitas. |
| `LastError` | string | Último erro do provedor, para a administradora. |

### `VoidPayment` (comando)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação e idempotência. |
| `Reason` | `CancelledByDriver`, `AuthorizationTimedOut`, `ChargerFailed`, `ConnectorOutOfService` | Motivo, gravado no lançamento. |

### `PaymentVoided` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `PaymentId` | Guid | Correlação. |
| `ReleasedAmount` | decimal | Valor liberado. |

### `CaptureNoShowFee` (comando)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação e idempotência. |
| `ExpiredAt` | DateTimeOffset | Quando a reserva expirou. A taxa vigente nesse instante é a aplicada. |

### `NoShowFeeCaptured` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `PaymentId` | Guid | Correlação. |
| `FeeAmount` | decimal | Taxa cobrada (ou o pré-autorizado, se menor; RN-035). |
| `ReleasedAmount` | decimal | Restante liberado. |

## Carregador

Contrato mantido pelo Reservations; o Charger Simulator e o futuro OCPP Gateway o implementam (ADR 0018).

### `StartCharging` (comando)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId` | Guid | Correlação. |
| `ChargingSessionId` | Guid | Sessão criada pelo Reservations. |
| `StationId`, `ConnectorId` | Guid | Onde iniciar. |
| `DriverId` | Guid | Quem recarrega. No OCPP vira o `idTag`. |

### `ChargingStarted` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `ChargingSessionId` | Guid | Correlação. |
| `ChargerTransactionId` | string | Id da transação no carregador. |
| `ConnectorId` | Guid | Conector. |
| `MeterStartKwh` | decimal | Leitura do medidor no início (OCPP `meterStart`). |
| `StartedAt` | DateTimeOffset | Início. |

### `ChargingStartFailed` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `ChargingSessionId` | Guid | Correlação. |
| `Reason` | `Rejected`, `Faulted`, `VehicleNotConnected` | Motivo. O prazo de 60 segundos sem resposta é tratado pela saga, sem mensagem. |

### `MeterValuesReceived` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `ChargingSessionId` | Guid | Correlação. |
| `ChargerTransactionId` | string | Transação no carregador. |
| `EnergyKwh` | decimal | Energia acumulada **desde o início da sessão** (o carregador ou o gateway subtrai o `meterStart`). |
| `MeasuredAt` | DateTimeOffset | Hora da leitura. Ordena as leituras (RN-023). |

### `StopCharging` (comando)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `ChargingSessionId` | Guid | Correlação. |
| `ChargerTransactionId` | string | Transação a encerrar. |
| `Reason` | `DriverRequested`, `WindowEnded`, `LateStart` | Motivo. `LateStart` é o início que chegou depois do prazo. |

### `ChargingCompleted` (evento)
| Campo | Tipo | Descrição |
| --- | --- | --- |
| `ReservationId`, `ChargingSessionId` | Guid | Correlação. |
| `ChargerTransactionId` | string | Transação. |
| `EnergyKwh` | decimal | Energia final da sessão. |
| `StoppedAt` | DateTimeOffset | Fim. |
| `Reason` | `Remote`, `BatteryFull`, `EvDisconnected`, `Faulted` | Motivo (OCPP `reason`). `Remote` é o fim pedido por `StopCharging`. |

## Mensagens agendadas da saga

Não são contratos entre serviços: a saga agenda para si mesma, pelo agendador do MassTransit, e cancela quando não precisa mais. Ficam no projeto do Reservations, fora dos `Contracts`.

| Mensagem | Quando dispara | Efeito | Regra |
| --- | --- | --- | --- |
| `PaymentAuthorizationTimeout` | 2 minutos depois de `AuthorizePayment` | Reserva `Failed`, janela liberada | RN-014 |
| `ArrivalGracePeriodEnded` | Início da janela + 15 minutos | Expiração e `CaptureNoShowFee` | RN-017 |
| `ChargingStartTimeout` | 60 segundos depois de `StartCharging` | Reserva `Failed`, `VoidPayment` | RN-021 |
| `ReservationWindowEnded` | Fim da janela | `StopCharging` com `WindowEnded` | RN-022 |
| `ChargingStopTimeout` | 60 segundos depois de `StopCharging` | Fecha a sessão com a última leitura | RN-025 |

## Mensagens que chegam atrasadas

Com mensageria, uma resposta pode chegar depois que a saga já desistiu. Cada caso tem reação definida, para nunca deixar dinheiro bloqueado ou carregador ligado:

| Chega atrasada | Estado da saga | Reação |
| --- | --- | --- |
| `PaymentAuthorized` | `Failed` (prazo vencido) ou `Cancelled` | Envia `VoidPayment`. |
| `ChargingStarted` | `Failed` (prazo vencido) | Envia `StopCharging` com `LateStart`. A anulação já foi pedida; a energia mínima entregue não é cobrada. |
| Qualquer outra repetida | qualquer | A inbox descarta; a saga ignora eventos que não esperam no estado atual. |
