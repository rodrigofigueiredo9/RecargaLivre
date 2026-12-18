# Event Storming

Event Storming é uma técnica de modelagem em que se descreve o negócio como uma linha do tempo de **eventos** (coisas que aconteceram) e, depois, se descobre o que os provoca. Aqui ela foi feita em formato simplificado, direto em diagramas. As cores seguem a convenção usual dos post-its:

| Cor | Elemento | O que é |
| --- | --- | --- |
| 🟧 Laranja | Evento | Fato de negócio no passado: "Reserva confirmada". Vira mensagem ou evento de domínio. |
| 🟦 Azul | Comando | Pedido de um ator ou do sistema: "Reservar conector". Pode ser recusado. |
| 🟨 Amarelo | Agregado | Quem recebe o comando, aplica as regras e gera o evento. |
| 🟪 Lilás | Política | Reação automática: "quando X acontecer, faça Y". |
| 🟩 Verde | Modelo de leitura | Dado que alguém consulta para decidir. |
| 🩷 Rosa | Sistema externo | Algo fora do nosso controle. |

## Linha do tempo completa (big picture)

O caminho feliz de uma recarga, da busca ao recibo, atravessando os três serviços.

```mermaid
flowchart LR
    classDef ev fill:#ffb74d,stroke:#e65100,color:#000
    classDef ctx fill:#eceff1,stroke:#90a4ae,color:#000

    subgraph S["Stations"]
        e1["Eletroposto sincronizado"]:::ev
    end
    subgraph R["Reservations & Sessions"]
        e2["Reserva criada"]:::ev
        e4["Reserva confirmada"]:::ev
        e5["Recarga iniciada"]:::ev
        e6["Leitura registrada"]:::ev
        e7["Recarga encerrada"]:::ev
        e9["Reserva concluída"]:::ev
    end
    subgraph B["Billing"]
        e3["Pagamento pré-autorizado"]:::ev
        e8["Pagamento capturado"]:::ev
    end

    e1 --> e2 --> e3 --> e4 --> e5 --> e6 --> e7 --> e8 --> e9
```

Os desvios (pré-autorização recusada, carregador falhou, não comparecimento, captura falhou, cancelamento) estão nos detalhes de cada contexto abaixo e no [diagrama da saga](../architecture/README.md#saga-de-recarga).

## Stations

```mermaid
flowchart LR
    classDef ev fill:#ffb74d,stroke:#e65100,color:#000
    classDef cmd fill:#64b5f6,stroke:#0d47a1,color:#000
    classDef agg fill:#fff176,stroke:#f57f17,color:#000
    classDef pol fill:#ce93d8,stroke:#6a1b9a,color:#000
    classDef rm fill:#a5d6a7,stroke:#1b5e20,color:#000
    classDef ext fill:#f48fb1,stroke:#880e4f,color:#000
    classDef actor fill:#fff9c4,stroke:#f9a825,color:#000

    op(["Operador"]):::actor
    ocm["Open Charge Map"]:::ext

    c1["Importar região"]:::cmd
    c2["Cadastrar eletroposto"]:::cmd
    c3["Alterar status do conector"]:::cmd
    a1["Station"]:::agg
    e1["Eletroposto importado"]:::ev
    e2["Eletroposto cadastrado"]:::ev
    e3["Status do conector alterado"]:::ev
    p1["Toda mudança publica<br/>StationSynced (RN-006)"]:::pol
    ev["StationSynced"]:::ev
    p2["Toda mudança invalida<br/>o cache da região"]:::pol
    rm1["Busca por proximidade<br/>(MongoDB + Redis)"]:::rm

    op --> c1 & c2 & c3
    c1 -. "consulta" .-> ocm
    c1 & c2 & c3 --> a1
    a1 --> e1 & e2 & e3
    e1 & e2 & e3 --> p1 --> ev
    e1 & e2 & e3 --> p2 --> rm1
```

**Agregado `Station`** (raiz) com as entidades `Connector`.
- Value objects: `GeoPoint`, `ConnectorType`, `PowerKw`, `StationSource`, `ExternalId`, `OperatorId`.
- Invariantes: o eletroposto tem ao menos um conector; `ExternalId` é obrigatório quando a origem é `Imported` e vazio quando é `Manual`; só o operador dono altera (RN-003); a importação não altera o status operacional nem eletropostos manuais (RN-004, RN-007).
- Por que o conector não é agregado próprio: ele não existe sem o eletroposto, e as regras (dono, origem) são do eletroposto.

## Reservations & Sessions

```mermaid
flowchart LR
    classDef ev fill:#ffb74d,stroke:#e65100,color:#000
    classDef cmd fill:#64b5f6,stroke:#0d47a1,color:#000
    classDef agg fill:#fff176,stroke:#f57f17,color:#000
    classDef pol fill:#ce93d8,stroke:#6a1b9a,color:#000
    classDef rm fill:#a5d6a7,stroke:#1b5e20,color:#000
    classDef ext fill:#f48fb1,stroke:#880e4f,color:#000
    classDef actor fill:#fff9c4,stroke:#f9a825,color:#000

    mot(["Motorista"]):::actor
    clk(["Relógio"]):::actor
    car["Carregador"]:::ext

    rm1["ReservableConnector<br/>(cópia via StationSynced)"]:::rm
    c1["Reservar conector"]:::cmd
    c2["Cancelar reserva"]:::cmd
    c3["Iniciar recarga"]:::cmd
    c4["Encerrar recarga"]:::cmd
    a1["Reservation"]:::agg
    a2["ChargingSession"]:::agg

    e1["Reserva criada"]:::ev
    e2["Reserva confirmada"]:::ev
    e3["Reserva cancelada"]:::ev
    e4["Reserva expirada"]:::ev
    e5["Recarga iniciada"]:::ev
    e6["Leitura registrada"]:::ev
    e7["Recarga encerrada"]:::ev

    p1["Quando a reserva é criada,<br/>pedir pré-autorização"]:::pol
    p2["Quando a tolerância vence<br/>sem recarga, expirar (RN-017)"]:::pol
    p3["Quando a janela acaba,<br/>encerrar a recarga (RN-022)"]:::pol
    p4["Quando a recarga encerra,<br/>pedir a captura"]:::pol

    mot --> c1 & c2 & c3 & c4
    rm1 --> c1
    c1 & c2 --> a1
    c3 & c4 --> a2
    a1 --> e1 & e2 & e3 & e4
    e1 --> p1
    clk --> p2 --> e4
    clk --> p3 --> c4
    a2 --> e5 & e6 & e7
    car -. "ChargingStarted, MeterValuesReceived,<br/>ChargingCompleted" .-> a2
    e7 --> p4
```

**Agregado `Reservation`** (raiz).
- Value objects: `ReservationWindow` (início e fim), `TariffSnapshot` (tarifa gravada), `DriverId`, `OperatorId`, `ConnectorId`.
- Estados: `AwaitingPayment`, `Confirmed`, `Charging`, `Completed`, `Cancelled`, `Expired`, `Failed`.
- Invariantes: duração e antecedência da janela (RN-010, RN-011); cancelamento só antes do início (RN-015, RN-016); transições só na ordem permitida.
- Invariantes que atravessam reservas, e por isso não cabem em uma reserva sozinha: sem sobreposição no mesmo conector (RN-012) e no máximo 1 ativa por motorista (RN-013). Ficam no caso de uso, protegidas pela versão (`rowversion`) do `ReservableConnector` e por um índice no banco.

**Agregado `ChargingSession`** (raiz), separado da reserva.
- Por quê: recebe muitas leituras do medidor. Se as leituras ficassem na reserva, cada leitura disputaria a mesma linha com cancelamento, expiração e saga.
- Value objects: `MeterReading` (kWh acumulado e data), `ChargerTransactionId`.
- Invariantes: leituras só crescem (RN-023); energia entregue = última leitura (RN-024); termina uma vez só.

**Saga `ChargingSaga`:** não é agregado de domínio; é o processo que coordena as políticas acima com os outros serviços. Os estados dela estão no [diagrama da saga](../architecture/README.md#saga-de-recarga).

## Billing

```mermaid
flowchart LR
    classDef ev fill:#ffb74d,stroke:#e65100,color:#000
    classDef cmd fill:#64b5f6,stroke:#0d47a1,color:#000
    classDef agg fill:#fff176,stroke:#f57f17,color:#000
    classDef pol fill:#ce93d8,stroke:#6a1b9a,color:#000
    classDef rm fill:#a5d6a7,stroke:#1b5e20,color:#000
    classDef ext fill:#f48fb1,stroke:#880e4f,color:#000
    classDef actor fill:#fff9c4,stroke:#f9a825,color:#000

    adm(["Administradora"]):::actor
    pp["Provedor de pagamento"]:::ext

    rm1["PricedConnector<br/>(cópia via StationSynced)"]:::rm
    rm2["Pendências e lançamentos"]:::rm
    c0["Configurar preços"]:::cmd
    a0["PriceList<br/>(versões com vigência)"]:::agg
    c1["Pré-autorizar"]:::cmd
    c2["Capturar"]:::cmd
    c3["Anular"]:::cmd
    c4["Capturar taxa de<br/>não comparecimento"]:::cmd
    c5["Tentar captura de novo"]:::cmd
    a1["Payment"]:::agg

    e1["Pagamento pré-autorizado"]:::ev
    e2["Pré-autorização recusada"]:::ev
    e3["Pagamento capturado"]:::ev
    e4["Captura falhou"]:::ev
    e5["Pagamento anulado"]:::ev
    e6["Taxa capturada"]:::ev
    p1["Captura falhou: tentar 3 vezes,<br/>depois deixar pendente (RN-036)"]:::pol

    adm --> c0 --> a0
    a0 & rm1 --> c1
    c1 & c2 & c3 & c4 & c5 --> a1
    a1 -. "autoriza, captura, anula" .-> pp
    a1 --> e1 & e2 & e3 & e4 & e5 & e6
    e4 --> p1 --> rm2
    adm --> c5
```

**Agregado `Payment`** (raiz), um por reserva.
- Value objects: `Money` (sempre `decimal` e BRL), `PaymentAuthorization` (valor e tarifa), `ReservationId`, `OperatorId`, `DriverId`.
- Estados: `Authorizing`, `Authorized`, `Declined`, `Captured`, `CapturePending`, `Voided`, `NoShowFeeCaptured`.
- Invariantes: captura nunca passa do pré-autorizado (RN-033); só uma captura ou anulação por pagamento; arredondamento comercial (RN-034).
- Cada mudança gera `LedgerEntry` imutável (RN-037). O `LedgerEntry` não é parte do agregado: é gravado na mesma transação e nunca alterado.

**Agregado `PriceList`:** cada alteração cria uma versão nova com início de vigência (RN-031). A política de tarifas (`ITariffPolicy`) recebe operador, eletroposto, conector e instante, e devolve a tarifa da versão vigente; no MVP, a tarifa padrão (RN-030).

## O que mudou no modelo com este Event Storming

1. **Quem calcula dinheiro é só o Billing** ([ADR 0019](../adr/0019-billing-e-dono-dos-precos-e-dos-valores.md)). O Reservations informa energia e janela; o Billing aplica tarifa, teto, taxa e arredondamento. Antes, o plano deixava em aberto quem calculava a captura.
2. **`ChargingSession` virou agregado separado da reserva**, pelas leituras frequentes.
3. **Estados da reserva alinhados com as histórias:** `AwaitingPayment` (aguardando pagamento), `Confirmed`, `Charging`, `Completed`, `Cancelled`, `Expired`, `Failed`. Os nomes antigos do plano (`Pending`, `SlotReserved`, `PaymentAuthorized`) misturavam estado da reserva com nome de evento.
4. **Regra nova RN-025:** se o carregador não confirmar o encerramento em 60 segundos, a sessão fecha com a última leitura. Sem ela, um carregador mudo deixaria a recarga aberta para sempre.
