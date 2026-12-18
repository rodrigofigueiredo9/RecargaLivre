# ADR 0019: Billing é dono dos preços e de todo cálculo de valores

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Vários passos precisam de dinheiro: a estimativa antes de reservar (US-06), a pré-autorização (RN-032), a captura pela energia entregue (RN-030, RN-033), a taxa de não comparecimento (RN-035) e o arredondamento (RN-034). O plano dizia que a captura usaria "kWh × tarifa", mas não dizia quem fazia a conta. Se o Reservations calculasse alguns valores e o Billing outros, a mesma regra ficaria em dois serviços, e a estimativa poderia não bater com a pré-autorização.

## Decisão

- O Billing é o único serviço que conhece preços e faz contas com dinheiro.
- Os preços (tarifa, teto da pré-autorização, taxa de não comparecimento) ficam no agregado `PriceList`, com versões e início de vigência. Mudar um preço cria uma versão nova; a anterior não é alterada.
- A política de tarifas (`ITariffPolicy`, ADR 0018) recebe operador, eletroposto, conector e instante, e devolve a tarifa da versão vigente.
- O Billing consome `StationSynced` e guarda uma cópia mínima de cada conector (`PricedConnector`: conector, eletroposto, operador, potência).
- A estimativa é uma leitura do Billing: `GET /api/v1/quotes?connectorId=...&start=...&end=...`, chamada pelo frontend.
- `AuthorizePayment` leva ids, janela e o instante de criação da reserva, sem valores. O Billing aplica a tarifa vigente nesse instante (RN-031) e devolve tarifa e valor em `PaymentAuthorized`. O Reservations grava esses dois números na reserva só para exibir.
- `CapturePayment` leva só a energia entregue. O Billing calcula o valor com a tarifa da pré-autorização.

## Consequências

- Uma regra de preço muda em um lugar só. Estimativa e pré-autorização usam o mesmo código, então mostram o mesmo valor.
- O Reservations não tem nenhuma aritmética de dinheiro, e o domínio dele fica menor.
- `StationSynced` passa a ter dois consumidores. Se o Billing ainda não tiver recebido o conector quando chegar um `AuthorizePayment`, o consumidor tenta de novo (retry do MassTransit); o prazo de 2 minutos da saga limita a espera.
- A tarifa por operador e por horário (ADR 0018) entra só no Billing, sem mudar contratos.
