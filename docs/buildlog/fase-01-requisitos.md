# Fase 1: Requisitos e modelagem de domínio

- **Período:** 2026-12-18 a (em andamento)
- **PRs:** (um por entrega)

## O que foi construído

- Entrega 1: [glossário](../requirements/glossario.md) com os termos de cada bounded context, o nome de cada um no código e os termos a evitar; [personas](../requirements/personas.md) (motorista, operador, administrador e atores externos); índice de `docs/requirements/`.

- Entrega 2: [regras de negócio](../requirements/regras-de-negocio.md) RN-001 a RN-041, agrupadas por contexto, com uma tabela de parâmetros e valores padrão; [histórias de usuário](../requirements/historias-de-usuario.md) US-01 a US-23 em 6 épicos, cada uma ligada às regras e com critérios de aceite em Gherkin.

- Entrega 3: [casos de uso](../requirements/casos-de-uso.md) UC-01 a UC-09, [Event Storming](../requirements/event-storming.md), [context map](../requirements/context-map.md) e [catálogo de mensagens](../requirements/catalogo-de-mensagens.md), com diagramas Mermaid; [diagrama da saga](../architecture/README.md#saga-de-recarga) refeito.

## Decisões tomadas

- Entrega 3:
  - ADR 0019: só o Billing calcula dinheiro (estimativa, pré-autorização, captura, taxa). O Reservations manda ids, janela e energia; o Billing consome `StationSynced` para saber a potência e mantém os preços em versões com vigência.
  - `ChargingSession` é agregado separado da `Reservation`, porque recebe leituras frequentes e não deve disputar a linha da reserva.
  - Sobreposição de janelas e limite de reservas ativas são regras entre várias reservas; ficam no caso de uso, protegidas pela `rowversion` do `ReservableConnector`.
  - Estados da reserva: `AwaitingPayment`, `Confirmed`, `Charging`, `Completed`, `Cancelled`, `Expired`, `Failed`. A saga tem estados a mais (`StartingCharge`, `Stopping`, `Capturing`, `PaymentPending`).
  - Regra nova RN-025: carregador que não confirma o fim em 60 segundos tem a sessão fechada com a última leitura.
  - Mensagens sem sufixo `Command`/`Event`; evento é do publicador, comando é de quem executa, e o contrato do carregador é do Reservations.
  - `StationSynced` leva o estado completo e um número de versão, porque o RabbitMQ não garante ordem.
  - Mensagens atrasadas têm reação definida (pré-autorização tardia é anulada; início tardio do carregador é parado).

- Documentação em português e código em inglês. O glossário é a ponte: cada termo tem o nome exato que terá no código.
- O conector que o Reservations usa é uma cópia local (`ReservableConnector`), alimentada pelo evento `StationSynced`, e não o `Connector` do Stations. É o mesmo conceito do mundo real com um modelo diferente em cada contexto.
- "Anulação" (liberar uma pré-autorização) e "estorno" (devolver um valor já cobrado) são termos diferentes. Estorno fica fora do MVP.
- As roles do Keycloak são `driver`, `operator` e `admin`, uma por persona.
- Decisões de produto (tomadas pelo dono do produto em 18/12/2026):
  - tolerância de chegada de 15 minutos a partir do início da janela;
  - cobrança só por kWh entregue;
  - não comparecimento gera uma taxa fixa, capturada da pré-autorização, e o restante é liberado. Isso muda a compensação da expiração na saga: em vez de anular tudo, captura a taxa (`CaptureNoShowFee`);
  - a pré-autorização é a estimativa da janela (potência × duração × tarifa), com teto.
- Regras numeradas por faixa de contexto (001 Stations, 010 Reservations, 020 recarga, 030 Billing, 040 acesso), com espaço para regras novas em cada faixa. Uma regra revogada não é apagada e o número não é reutilizado.
- A tarifa fica congelada na reserva (RN-031): o motorista paga o preço que viu ao reservar.
- Cancelamento gratuito até o início da janela; depois disso, só a expiração com taxa (RN-015 a RN-017).
- Uma reserva ativa por motorista (RN-013), para evitar que alguém bloqueie vários conectores.
- Conector colocado fora de serviço cancela as reservas futuras com anulação integral (RN-018).
- Arredondamento comercial (meio para cima) em 2 casas; em C#, `MidpointRounding.AwayFromZero`, porque o padrão do `Math.Round` é o arredondamento bancário.
- ADR 0018, preparação para operadores reais: eletroposto independente da origem (`Source`, `ExternalId` e cadastro manual, RN-007 e US-23), `OperatorId` em eletroposto, reserva e pagamento (RN-008), tarifa obtida de uma política (RN-030) e mensagens do carregador mapeadas para o OCPP, para um futuro OCPP Gateway substituir o simulador.
- No glossário, a pré-autorização passou a se chamar `PaymentAuthorization` no código, e não `Authorization`, para não confundir com a autorização de acesso do ASP.NET Core.
- Valores padrão propostos e configuráveis: tarifa R$ 2,00/kWh, teto da pré-autorização R$ 300,00, taxa de não comparecimento R$ 5,00, janela de 30 a 120 minutos, antecedência de até 7 dias.

## Conceitos aprendidos

- Linguagem ubíqua, bounded context, persona, história de usuário (critério INVEST), critérios de aceite em Gherkin, rastreabilidade de regra até teste.
- Caso de uso (fluxo principal, alternativo e de erro), Event Storming (evento, comando, agregado, política, modelo de leitura), invariante e limite de agregado, subdomínio core/supporting/generic, context map (ACL, Open Host Service, Published Language, Customer/Supplier, conformista), comando versus evento, mensagens fora de ordem e atrasadas.

## Problemas e como foram resolvidos

- 

## Próximos passos

- Entrega 4: backlog priorizado (MoSCoW) e quadro Kanban no GitHub Projects.
