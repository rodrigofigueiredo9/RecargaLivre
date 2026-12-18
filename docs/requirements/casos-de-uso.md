# Casos de uso

As histórias de usuário dizem **o que** cada persona quer. Os casos de uso dizem **como** o sistema responde, passo a passo: o fluxo principal, os desvios aceitáveis (fluxos alternativos) e as falhas (fluxos de erro). Só os fluxos com mais de um passo ou mais de um serviço viram caso de uso; consultas simples (US-02, US-08, US-17) ficam só nas histórias.

Cada caso de uso cita as histórias (US) e as regras (RN) que cobre. Os nomes de mensagens estão no [catálogo de mensagens](catalogo-de-mensagens.md).

## Diagrama

```mermaid
flowchart LR
    classDef actor fill:#fff9c4,stroke:#f9a825,color:#000
    classDef uc fill:#e3f2fd,stroke:#1e88e5,color:#000
    classDef ext fill:#fce4ec,stroke:#d81b60,color:#000

    mot(["Motorista"]):::actor
    op(["Operador"]):::actor
    adm(["Administradora"]):::actor
    rel(["Relógio do sistema"]):::actor

    subgraph sys["RecargaLivre"]
        uc1["UC-01 Buscar eletropostos"]:::uc
        uc2["UC-02 Reservar um conector"]:::uc
        uc3["UC-03 Cancelar uma reserva"]:::uc
        uc4["UC-04 Recarregar"]:::uc
        uc5["UC-05 Expirar reserva sem comparecimento"]:::uc
        uc6["UC-06 Importar eletropostos"]:::uc
        uc7["UC-07 Manter eletropostos e conectores"]:::uc
        uc8["UC-08 Configurar preços"]:::uc
        uc9["UC-09 Resolver pagamento pendente"]:::uc
    end

    ocm["Open Charge Map"]:::ext
    car["Carregador<br/>(simulador ou OCPP)"]:::ext
    pp["Provedor de pagamento<br/>(simulado)"]:::ext

    mot --> uc1 & uc2 & uc3 & uc4
    op --> uc6 & uc7
    adm --> uc8 & uc9
    rel --> uc5
    uc6 --> ocm
    uc4 --> car
    uc2 & uc4 & uc5 & uc9 --> pp
```

## Rastreabilidade

| Caso de uso | Histórias | Regras |
| --- | --- | --- |
| UC-01 Buscar eletropostos | US-01, US-02 | RN-001, RN-002, RN-005 |
| UC-02 Reservar um conector | US-05, US-06, US-15, US-18 | RN-010 a RN-014, RN-030 a RN-032, RN-038 |
| UC-03 Cancelar uma reserva | US-07 | RN-015, RN-016 |
| UC-04 Recarregar | US-11 a US-14, US-16 | RN-020 a RN-025, RN-030, RN-031, RN-033, RN-034, RN-036 |
| UC-05 Expirar reserva sem comparecimento | US-09 | RN-017, RN-035 |
| UC-06 Importar eletropostos | US-03 | RN-003, RN-004, RN-006 |
| UC-07 Manter eletropostos e conectores | US-04, US-23 | RN-003, RN-005 a RN-008, RN-018 |
| UC-08 Configurar preços | US-19 | RN-031, RN-032, RN-035 |
| UC-09 Resolver pagamento pendente | US-20, US-21 | RN-036, RN-037 |

US-08, US-10, US-17 e US-22 são consultas ou regras de acesso sem fluxo próprio; a US-22 vale para todos os casos de uso (RN-040, RN-041).

---

## UC-01: Buscar eletropostos

- **Ator:** motorista (ou visitante, porque a busca é pública).
- **Serviço:** Stations.
- **Pré-condição:** nenhuma.

**Fluxo principal**
1. O motorista informa uma coordenada, o raio e, se quiser, tipo de conector e potência mínima.
2. O Stations procura no cache (Redis); se não achar, consulta o MongoDB com índice geoespacial e grava o resultado no cache.
3. O Stations devolve os eletropostos ordenados pela distância, paginados, com os conectores de cada um.

**Fluxos alternativos**
- 2a. Nenhum eletroposto no raio: devolve lista vazia (não é erro).
- 3a. Conectores `OutOfService` aparecem no detalhe, mas não contam como disponíveis (RN-005).

**Fluxos de erro**
- 1a. Raio acima de 50 km ou página acima de 50 itens: erro de validação (RN-001).
- 2b. Redis fora do ar: a busca vai direto ao MongoDB, sem erro para o motorista (o cache é só otimização).

---

## UC-02: Reservar um conector

- **Ator:** motorista (`driver`).
- **Serviços:** Reservations (orquestra), Billing.
- **Pré-condições:** motorista autenticado; conector conhecido pelo Reservations (cópia `ReservableConnector`).

**Fluxo principal**
1. O motorista escolhe conector e janela e pede a estimativa. O Billing aplica a política de tarifas e devolve tarifa e valor estimado (US-06, RN-032).
2. O motorista confirma. O frontend envia `POST /api/v1/reservations` com `Idempotency-Key`.
3. O Reservations valida a janela (RN-010, RN-011), o limite de reservas ativas (RN-013) e a sobreposição (RN-012), cria a reserva em `AwaitingPayment` e grava `AuthorizePayment` no outbox, na mesma transação. Responde `202 Accepted` com o id da reserva.
4. A saga agenda o prazo da pré-autorização (2 minutos, RN-014).
5. O Billing recebe `AuthorizePayment`, aplica a tarifa vigente no momento da criação da reserva (RN-031), calcula o valor estimado com teto (RN-032), pede a pré-autorização ao provedor, grava o lançamento (RN-037) e publica `PaymentAuthorized`.
6. A saga grava a tarifa e o valor na reserva, que fica `Confirmed`, e agenda o fim da tolerância de chegada (início da janela + 15 minutos).
7. O frontend consulta a reserva e mostra "confirmada".

**Fluxos alternativos**
- 2a. Mesma `Idempotency-Key` e mesmo corpo: devolve a mesma resposta, sem nova reserva (RN-038).
- 5a. A mensagem `AuthorizePayment` chega duas vezes: o Billing usa o id da reserva como chave e não pré-autoriza de novo.

**Fluxos de erro**
- 3a. Janela sobreposta ou pedido simultâneo perdedor: `409 Conflict` (RN-012). A concorrência é resolvida pela versão (`rowversion`) do `ReservableConnector`: cada reserva nova altera a versão do conector, e a segunda gravação concorrente falha.
- 3b. Limite de reservas ativas: `422` com o código do erro (RN-013).
- 3c. Sem `Idempotency-Key`, ou a mesma chave com outro corpo: erro de validação ou `409` (RN-038).
- 5b. Provedor recusa: o Billing publica `PaymentAuthorizationFailed`; a reserva fica `Failed` e a janela é liberada.
- 4a. O prazo de 2 minutos vence sem resposta: a reserva fica `Failed` e a janela é liberada. Se depois chegar um `PaymentAuthorized` atrasado, a saga envia `VoidPayment` para não deixar dinheiro bloqueado.

---

## UC-03: Cancelar uma reserva

- **Ator:** motorista dono da reserva.
- **Serviços:** Reservations, Billing.
- **Pré-condição:** reserva `Confirmed` e janela ainda não iniciada.

**Fluxo principal**
1. O motorista pede o cancelamento.
2. O Reservations confere dono e horário (RN-015, RN-016), marca a reserva `Cancelled`, libera a janela e grava `VoidPayment` (motivo `CancelledByDriver`) no outbox.
3. O Billing anula a pré-autorização inteira, grava o lançamento e publica `PaymentVoided`.

**Fluxos de erro**
- 2a. Janela já começou: erro informando que não pode mais cancelar (RN-016).
- 2b. Reserva de outro motorista: `404` (RN-019; não revelamos que ela existe).
- 2c. Reserva ainda em `AwaitingPayment`: o cancelamento é aceito; a saga envia `VoidPayment` quando a pré-autorização chegar.

---

## UC-04: Recarregar

- **Ator:** motorista dono da reserva; o carregador e o relógio participam.
- **Serviços:** Reservations, Billing, carregador (Charger Simulator agora, OCPP Gateway no futuro).
- **Pré-condição:** reserva `Confirmed`, entre o início da janela e o fim da tolerância (RN-020).

**Fluxo principal**
1. O motorista pede para iniciar a recarga.
2. O Reservations cria a `ChargingSession`, envia `StartCharging` e agenda o prazo do carregador (60 segundos, RN-021). A saga passa para `StartingCharge`.
3. O carregador começa e publica `ChargingStarted` com o `ChargerTransactionId`. A reserva fica `Charging`, e o prazo da tolerância de chegada é cancelado.
4. A cada intervalo, o carregador publica `MeterValuesReceived`. O Reservations guarda só leituras maiores que a anterior (RN-023), e o motorista acompanha a energia (US-12).
5. O motorista pede para encerrar. O Reservations envia `StopCharging` (motivo `DriverRequested`).
6. O carregador para e publica `ChargingCompleted` com a leitura final. A energia entregue é a última leitura (RN-024).
7. A saga envia `CapturePayment` com a energia e passa para `Capturing`.
8. O Billing calcula kWh × tarifa gravada, arredonda (RN-034), limita ao pré-autorizado (RN-033), captura, libera o restante e publica `PaymentCaptured`.
9. A reserva fica `Completed`, e o recibo fica disponível (US-16).

**Fluxos alternativos**
- 5a. O carregador informa carga completa antes do pedido do motorista: segue do passo 6 (RN-022).
- 5b. A janela termina: o relógio dispara o fim da janela, o Reservations envia `StopCharging` (motivo `WindowEnded`) e segue do passo 6 (US-14).
- 4a. Leitura repetida ou menor: é ignorada (RN-023).
- 6a. O carregador não confirma o fim em 60 segundos: a sessão é encerrada com a última leitura recebida (RN-025) e segue do passo 7.

**Fluxos de erro**
- 1a. Fora do horário permitido ou reserva de outro motorista: erro (RN-020).
- 2a. O carregador recusa ou não responde em 60 segundos (`ChargingStartFailed` ou prazo vencido): a reserva fica `Failed`, e a saga envia `VoidPayment` (motivo `ChargerFailed`) (RN-021). Se um `ChargingStarted` chegar depois, a saga envia `StopCharging` imediatamente.
- 8a. A captura falha: o Billing tenta 3 vezes com intervalo crescente (RN-036). Se todas falharem, publica `PaymentCaptureFailed`; a saga passa para `PaymentPending` e a reserva continua `Completed`, porque a energia já foi entregue (passo pivô). Segue no UC-09.

---

## UC-05: Expirar reserva sem comparecimento

- **Ator:** relógio do sistema (agendamento da saga).
- **Serviços:** Reservations, Billing.
- **Pré-condição:** reserva `Confirmed`, sem recarga iniciada.

**Fluxo principal**
1. Chega o fim da tolerância de chegada (início da janela + 15 minutos, RN-017).
2. A saga confere que a recarga não começou, marca a reserva `Expired`, libera o conector e envia `CaptureNoShowFee`.
3. O Billing captura a taxa de não comparecimento (ou o pré-autorizado, se for menor, RN-035), libera o restante, grava os lançamentos e publica `NoShowFeeCaptured`.

**Fluxos alternativos**
- 1a. A recarga começou dentro da tolerância: o agendamento foi cancelado no UC-04, passo 3, e nada acontece.
- 2a. Um pedido de início chega ao mesmo tempo que o prazo: vale o que a saga processar primeiro. Se a expiração vier antes, o pedido de início recebe erro (RN-020).

**Fluxos de erro**
- 3a. A captura da taxa falha: mesmo tratamento do UC-04, 8a.

---

## UC-06: Importar eletropostos

- **Ator:** operador (`operator`).
- **Serviço:** Stations, com o Open Charge Map.

**Fluxo principal**
1. O operador escolhe uma região (coordenada e raio) e pede a importação.
2. O Stations chama o Open Charge Map pela porta `IStationSource` e traduz a resposta para o modelo próprio (anti-corruption layer).
3. Para cada eletroposto, procura pelo `ExternalId`: cria um novo (origem `Imported`, operador que importou) ou atualiza os dados vindos da origem, sem mexer no status operacional (RN-004).
4. Cada eletroposto criado ou alterado publica `StationSynced` pelo outbox (RN-006) e invalida o cache da região.
5. O operador vê o resumo: criados, atualizados e ignorados.

**Fluxos alternativos**
- 3a. O eletroposto existe e é de origem `Manual`: é ignorado (RN-007).
- 3b. O eletroposto existe e é de outro operador: é ignorado e aparece no resumo (RN-003).
- 3c. Nada mudou: não publica `StationSynced`.

**Fluxos de erro**
- 2a. Open Charge Map fora do ar ou limitando requisições: tentativas com intervalo crescente e, depois, erro claro para o operador; nada é gravado pela metade, porque cada eletroposto é gravado em transação própria.

---

## UC-07: Manter eletropostos e conectores

- **Ator:** operador dono do eletroposto.
- **Serviços:** Stations; Reservations e Billing reagem ao `StationSynced`.

**Fluxo principal (cadastro manual, US-23)**
1. O operador informa nome, endereço, coordenada e conectores.
2. O Stations cria o eletroposto com origem `Manual` e o `OperatorId` do operador (RN-007, RN-008) e publica `StationSynced`.
3. O Reservations cria os `ReservableConnector`; o Billing cria os `PricedConnector`.

**Fluxo alternativo (conector fora de serviço, US-04)**
1. O operador muda o status de um conector para `OutOfService`.
2. O Stations publica `StationSynced`.
3. O Reservations atualiza a cópia, para de aceitar reservas nele (RN-005) e cancela as reservas confirmadas que ainda não começaram, enviando `VoidPayment` (motivo `ConnectorOutOfService`) para cada uma (RN-018).

**Fluxos de erro**
- 1a. Eletroposto de outro operador: `404` (RN-003).
- 1b. Conector com recarga em andamento: a mudança é aceita, mas a recarga atual continua até terminar; só reservas futuras são canceladas.

---

## UC-08: Configurar preços

- **Ator:** administradora (`admin`).
- **Serviço:** Billing.

**Fluxo principal**
1. A administradora informa tarifa padrão, teto da pré-autorização e taxa de não comparecimento.
2. O Billing grava uma nova versão dos preços com data de início de vigência; a versão anterior não é alterada.
3. Estimativas e pré-autorizações de reservas criadas a partir desse momento usam a nova versão; reservas já existentes mantêm a tarifa gravada (RN-031).

**Fluxos de erro**
- 1a. Valores zerados ou negativos: erro de validação.
- 1b. Usuário sem role `admin`: `403` (RN-041).

---

## UC-09: Resolver pagamento pendente

- **Ator:** administradora.
- **Serviços:** Billing, Reservations.
- **Pré-condição:** pagamento pendente (captura falhou 3 vezes).

**Fluxo principal**
1. A administradora vê a lista de pendências e os lançamentos de cada pagamento (US-21).
2. Dispara uma nova tentativa de captura.
3. A captura é aprovada; o Billing grava os lançamentos e publica `PaymentCaptured`.
4. A saga sai de `PaymentPending` e termina.

**Fluxos de erro**
- 3a. A nova tentativa falha: o pagamento continua pendente, com um lançamento da tentativa registrado.
