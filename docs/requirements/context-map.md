# Context map

O context map mostra **como os bounded contexts se relacionam**: quem depende de quem, quem define o contrato e onde existe tradução entre modelos. Em DDD, isso importa mais que o desenho de cada serviço, porque é nas fronteiras que os sistemas costumam se acoplar sem ninguém perceber.

## Subdomínios

| Subdomínio | Tipo | Contexto | Por quê |
| --- | --- | --- | --- |
| Reserva e recarga | **Core** | Reservations & Sessions | É o que diferencia o produto: garantir a vaga, coordenar carregador e pagamento, tratar falhas. Recebe o melhor modelo e a maior cobertura de testes. |
| Catálogo de eletropostos | Supporting | Stations | Necessário, mas sem regra complexa; é cadastro e busca. |
| Cobrança | Supporting | Billing | Tem regras próprias (pré-autorização, taxa, ledger), mas o processamento do cartão é de terceiros. |
| Pagamento com cartão | Generic | Provedor de pagamento (simulado) | Comprado pronto no mundo real. |
| Identidade e acesso | Generic | Keycloak | Comprado pronto; não escrevemos autenticação. |
| Dados públicos de eletropostos | Generic | Open Charge Map | Fonte externa. |
| Comunicação com o carregador | Generic | Charger Simulator agora, OCPP Gateway no futuro | Protocolo de mercado (OCPP). |

## Mapa

```mermaid
flowchart LR
    classDef core fill:#ffcc80,stroke:#e65100,color:#000
    classDef sup fill:#90caf9,stroke:#0d47a1,color:#000
    classDef gen fill:#e0e0e0,stroke:#616161,color:#000
    classDef ext fill:#f48fb1,stroke:#880e4f,color:#000

    ocm["Open Charge Map"]:::ext
    st["Stations<br/>(supporting)"]:::sup
    rs["Reservations & Sessions<br/>(core)"]:::core
    bl["Billing<br/>(supporting)"]:::sup
    car["Charger Simulator /<br/>OCPP Gateway"]:::gen
    pp["Provedor de pagamento"]:::ext
    kc["Keycloak"]:::gen

    ocm -- "U → D<br/>ACL no Stations" --> st
    st -- "OHS + PL: StationSynced<br/>ACL leve: ReservableConnector" --> rs
    st -- "OHS + PL: StationSynced<br/>ACL leve: PricedConnector" --> bl
    rs -- "Customer / Supplier<br/>comandos de pagamento" --> bl
    bl -- "eventos de pagamento" --> rs
    rs -- "PL: contrato do carregador<br/>o carregador é conformista" --> car
    bl -- "U → D<br/>ACL: IPaymentProvider" --> pp
    kc -. "Conformista: JWT e roles" .-> st & rs & bl
```

`U → D` significa upstream (quem fornece) para downstream (quem consome). A seta aponta no sentido em que o modelo flui.

## Relações

| Relação | Padrão | Como fica no código |
| --- | --- | --- |
| Open Charge Map → Stations | **Anti-corruption layer (ACL).** O modelo do Open Charge Map (nomes, códigos de conector, campos opcionais) não entra no domínio. | Porta `IStationSource` no Application; adaptador `OpenChargeMapStationSource` no Infrastructure traduz para `Station`. Trocar a fonte não muda o domínio (ADR 0018). |
| Stations → Reservations e Billing | **Open Host Service + Published Language.** O Stations publica um contrato estável e documentado, igual para todos os consumidores. Cada consumidor guarda só o que precisa, no próprio modelo. | `StationSynced` em `RecargaLivre.Stations.Contracts`. O Reservations grava `ReservableConnector`; o Billing grava `PricedConnector`. Nenhum dos dois chama o Stations para reservar ou cobrar. |
| Reservations ↔ Billing | **Customer / Supplier.** O Reservations (cliente) precisa de pré-autorização, captura e anulação; o Billing (fornecedor) define como recebe os pedidos e o que responde. | Comandos e eventos em `RecargaLivre.Billing.Contracts`. A saga no Reservations envia comandos e reage aos eventos. O Billing não conhece reservas, só o `ReservationId` como referência. |
| Reservations → carregador | **Published Language, com o carregador conformista.** O Reservations define o contrato; o simulador obedece. O futuro OCPP Gateway também obedece e traduz para OCPP (é uma ACL do lado dele). | Comandos e eventos em `RecargaLivre.Charging.Contracts`, mantido pelo Reservations. Tabela de equivalência com OCPP no ADR 0018. |
| Billing → provedor de pagamento | **Anti-corruption layer.** | Porta `IPaymentProvider`; adaptador simulado com falhas configuráveis. Um provedor real entra como outro adaptador. |
| Keycloak → serviços | **Conformista.** Aceitamos o formato do token como ele vem. | Cada serviço valida o JWT e lê `sub` (id do usuário) e as roles `driver`, `operator`, `admin`. O `OperatorId` vem de um claim do token (no MVP, um operador por usuário). |

## Quem é dono de cada contrato

A regra segue o ADR 0014 e tem uma lógica simples:

- **Evento é do publicador.** Quem fez a coisa descreve o fato: `StationSynced` é do Stations; `PaymentAuthorized`, do Billing.
- **Comando é de quem executa.** Quem faz o trabalho define o que aceita: `AuthorizePayment` é do Billing, não do Reservations.
- **Exceção: o carregador.** `StartCharging` e os eventos do carregador são do Reservations (`Charging.Contracts`), porque o carregador é um componente trocável que se adapta ao nosso contrato, e não o contrário.

## O que nunca atravessa a fronteira

- **Entidades e agregados.** Os serviços trocam só records de contrato, sem lógica (ADR 0014).
- **Chamadas síncronas entre serviços no fluxo de reserva e cobrança.** Tudo vai pelo RabbitMQ, com outbox. A única leitura síncrona é do frontend para o Billing, para mostrar a estimativa antes de reservar (US-06), e ela não participa da transação.
- **Banco compartilhado.** Cada serviço tem o seu (ADR 0001).
