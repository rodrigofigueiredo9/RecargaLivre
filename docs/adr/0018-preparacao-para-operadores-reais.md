# ADR 0018: Preparação para operadores reais

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

O RecargaLivre começa como portfólio: os eletropostos vêm do Open Charge Map, a tarifa é única, o carregador é simulado e o pagamento é fictício. Uma evolução provável é vender o sistema para empresas que operam eletropostos de verdade (no mercado, CPO, *Charge Point Operator*). Essas empresas cadastram os próprios eletropostos, definem as próprias tarifas e usam carregadores reais, que falam o protocolo OCPP.

Algumas escolhas custam quase nada agora e muito depois, porque envolvem dados já gravados ou contratos de mensagem já publicados. Outras só devem ser feitas quando houver um cliente real.

## Decisão

Agora:

1. **Eletroposto independente da origem.** `Station` tem `Source` (`Imported` ou `Manual`) e `ExternalId` (id na origem externa, opcional). O Open Charge Map fica atrás de uma porta (`IStationSource`) na Infrastructure, com tradução para o domínio (anti-corruption layer). O operador também pode cadastrar eletropostos manualmente (RN-007), e a importação nunca altera um eletroposto manual.
2. **Operador em todos os dados.** `OperatorId` é obrigatório no `Station`, viaja no `StationSynced` e fica gravado na reserva e no pagamento (RN-008). Relatórios, tarifas e cobrança por operador passam a ser possíveis sem reconstruir histórico.
3. **Tarifa resolvida por política.** O Billing obtém a tarifa de um conector por uma porta (`ITariffPolicy`), recebendo operador, eletroposto e conector. No MVP a implementação devolve a tarifa padrão (RN-030). Tarifa por operador, por eletroposto ou por horário vira outra implementação, sem mudar quem pergunta. A tarifa continua congelada na reserva (RN-031).
4. **Carregador compatível com OCPP.** As mensagens entre o Reservations e o carregador mantêm nomes do nosso domínio, mas cada uma corresponde a uma operação OCPP e carrega os dados que um carregador real informa. No futuro, um serviço **OCPP Gateway** fala OCPP com os equipamentos e publica as mesmas mensagens que o Charger Simulator, que então deixa de ser usado em produção.

| Nossa mensagem | Operação OCPP 1.6 correspondente |
| --- | --- |
| `StartCharging` (comando) | `RemoteStartTransaction` |
| `ChargingStarted` (evento) | `StartTransaction` |
| `ChargingStartFailed` (evento) | `RemoteStartTransaction` recusado ou sem resposta |
| `MeterValuesReceived` (evento) | `MeterValues` |
| `StopCharging` (comando) | `RemoteStopTransaction` |
| `ChargingCompleted` (evento) | `StopTransaction` |

Os eventos do carregador levam o id da transação no carregador (`ChargerTransactionId`), o conector e as leituras do medidor com data e hora.

Fica para quando houver um cliente real: isolamento de dados por cliente (multi-tenant completo), login por empresa no Keycloak, tarifa por horário, implementação do OCPP e provedor de pagamento real.

## Consequências

- Cadastro manual, tarifa por operador, carregadores reais e pagamento real entram como adaptadores ou serviços novos. O domínio de Reservations não muda.
- O OCPP Gateway é uma anti-corruption layer: o vocabulário OCPP fica nele e não vaza para os outros serviços.
- Custo imediato: dois campos no `Station`, um campo nas mensagens e tabelas, uma porta no Billing e uma história de cadastro manual.
