# Glossário (linguagem ubíqua)

Cada termo tem **um único significado** em todo o projeto: nas conversas, na documentação, nas histórias de usuário e no código. A documentação é escrita em português e o código em inglês; a coluna "No código" é o nome exato que a classe, a propriedade ou a mensagem vai ter.

Quando um termo pertence a um bounded context, ele aparece na seção daquele contexto. O mesmo nome pode significar coisas diferentes em contextos diferentes (veja "Conector" no Stations e no Reservations); isso é esperado em DDD e está explicado em cada caso.

## Stations (catálogo de eletropostos)

| Termo | No código | Definição |
| --- | --- | --- |
| Eletroposto | `Station` | Local físico com um ou mais conectores de recarga, com endereço e coordenadas. Importado do Open Charge Map ou cadastrado pelo operador. |
| Conector | `Connector` | Ponto de recarga de um eletroposto onde um veículo é ligado. É a menor unidade que pode ser reservada. |
| Tipo de conector | `ConnectorType` | Padrão físico do plugue: CCS2, Tipo 2, CHAdeMO ou GB/T. Determina quais veículos podem usar o conector. |
| Potência | `PowerKw` | Potência máxima do conector, em kW. Define se a recarga é lenta (AC) ou rápida (DC). |
| Status operacional | `OperationalStatus` | Se o conector pode receber recargas: `Operational` ou `OutOfService`. É definido pelo operador ou pela importação. |
| Coordenada | `GeoPoint` | Latitude e longitude de um eletroposto. Usada na busca por proximidade. |
| Origem | `StationSource` | De onde vem o eletroposto: `Imported` (Open Charge Map) ou `Manual` (cadastrado pelo operador). |
| Id externo | `ExternalId` | Identificador do eletroposto na origem externa. Vazio quando a origem é manual. |
| Importação | `StationImport` | Processo que traz eletropostos do Open Charge Map e atualiza o catálogo. |
| Sincronização de estação | `StationSynced` | Evento publicado quando um eletroposto é criado ou alterado no catálogo, para os outros serviços atualizarem suas cópias. |

## Reservations & Sessions (reservas e recargas)

| Termo | No código | Definição |
| --- | --- | --- |
| Conector reservável | `ReservableConnector` | Cópia local, no Reservations, dos dados de um conector necessários para reservar (id, eletroposto, tipo, potência, status operacional). É alimentada pelo `StationSynced`. Não é o mesmo objeto do Stations. |
| Reserva | `Reservation` | Direito de um motorista usar um conector durante uma janela de tempo. É o agregado central do Reservations. |
| Estado da reserva | `ReservationStatus` | `AwaitingPayment` (aguardando pagamento), `Confirmed` (confirmada), `Charging` (em recarga), `Completed` (concluída), `Cancelled` (cancelada), `Expired` (expirada) ou `Failed` (falhou). |
| Janela da reserva | `ReservationWindow` | Início e fim do período reservado. Duas reservas confirmadas do mesmo conector nunca têm janelas sobrepostas. |
| Tolerância de chegada | `ArrivalGracePeriod` | Tempo, contado do início da janela, que o motorista tem para iniciar a recarga antes de a reserva expirar. 15 minutos (regra de negócio). |
| Expiração | `Expired` | Fim de uma reserva porque a recarga não começou dentro da tolerância de chegada. |
| Cancelamento | `Cancelled` | Fim de uma reserva por decisão do motorista antes do início da recarga. |
| Sessão de recarga | `ChargingSession` | Período em que o conector entrega energia ao veículo. Começa quando o carregador confirma o início e termina quando a recarga é encerrada. Toda sessão nasce de uma reserva e é um agregado separado dela, porque recebe muitas leituras. |
| Leitura do medidor | `MeterReading` | Valor de energia acumulada (kWh) informado periodicamente pelo carregador durante a sessão. |
| Energia entregue | `EnergyDeliveredKwh` | Total de kWh entregues na sessão, calculado a partir da última leitura do medidor. |
| Saga de recarga | `ChargingSaga` | Processo que coordena reserva, pagamento e recarga entre os serviços, do início ao fim, incluindo as compensações. |
| Compensação | `Compensation` | Ação que desfaz o efeito de um passo anterior quando um passo seguinte falha (por exemplo, anular a pré-autorização se a recarga não começa). |

## Billing (cobrança)

| Termo | No código | Definição |
| --- | --- | --- |
| Tarifa | `Tariff` | Preço por kWh entregue. A recarga é cobrada só pela energia, não pelo tempo. |
| Tabela de preços | `PriceList` | Tarifa padrão, teto da pré-autorização e taxa de não comparecimento, com versões e início de vigência. Mudar um preço cria uma versão nova (ADR 0019). |
| Estimativa | `Quote` | Consulta da tarifa e do valor estimado antes de reservar. Não bloqueia nada. |
| Conector precificável | `PricedConnector` | Cópia local, no Billing, do conector (eletroposto, operador, potência), alimentada pelo `StationSynced`. |
| Política de tarifas | `TariffPolicy` | Regra que define a tarifa de um conector a partir do operador, do eletroposto e do conector. No MVP devolve a tarifa padrão definida pelo administrador. |
| Valor estimado | `EstimatedAmount` | Valor pré-autorizado antes da recarga: potência do conector × duração da janela × tarifa, limitado a um teto. |
| Taxa de não comparecimento | `NoShowFee` | Valor fixo cobrado quando a reserva expira porque o motorista não iniciou a recarga dentro da tolerância. É capturado da pré-autorização; o restante é liberado. |
| Pagamento | `Payment` | Agregado que acompanha o dinheiro de uma reserva: pré-autorização, captura ou anulação. |
| Pré-autorização | `PaymentAuthorization` | Bloqueio de um valor no meio de pagamento do motorista antes da recarga, sem cobrar. Garante que ele pode pagar. |
| Captura | `Capture` | Cobrança efetiva do valor final da recarga, limitada ao valor pré-autorizado. É o passo pivô da saga: depois dela não se desfaz nada automaticamente. |
| Anulação | `Void` | Liberação da pré-autorização sem cobrança, quando a recarga não acontece por motivo que não é culpa do motorista (pagamento recusado, carregador falhou, cancelamento dentro do prazo). |
| Pagamento pendente | `PaymentPending` | Situação em que a recarga terminou mas a captura falhou. A cobrança é tentada de novo; a recarga não é desfeita. |
| Lançamento | `LedgerEntry` | Registro imutável de cada movimento de dinheiro (autorização, captura, anulação). O histórico financeiro é a soma dos lançamentos; nada é apagado ou alterado. |
| Provedor de pagamento | `PaymentProvider` | Sistema externo que autoriza e captura pagamentos. Neste projeto é simulado; nenhum dado real de cartão é usado. |
| Valor monetário | `Money` | Quantia com moeda, sempre em `decimal`. A moeda do projeto é o real (BRL). |

## Pessoas e acesso

| Termo | No código (role no Keycloak) | Definição |
| --- | --- | --- |
| Motorista | `driver` | Pessoa que busca eletropostos, reserva conectores, recarrega e paga. |
| Operador | `operator` | Pessoa que administra eletropostos: cadastra ou importa do Open Charge Map, coloca conectores fora de serviço e acompanha a ocupação. |
| Empresa operadora | `OperatorId` | Dona de um conjunto de eletropostos (no mercado, CPO, *Charge Point Operator*). Todo eletroposto, reserva e pagamento tem o operador gravado. |
| Administrador | `admin` | Equipe da plataforma: define tarifas, consulta qualquer reserva ou pagamento e resolve pagamentos pendentes. |

## Termos técnicos usados nas regras

| Termo | No código | Definição |
| --- | --- | --- |
| Chave de idempotência | `Idempotency-Key` | Identificador enviado pelo cliente em um POST. Repetir a requisição com a mesma chave devolve o mesmo resultado, sem criar uma segunda reserva ou cobrança. |
| Comando | nome no imperativo, sem sufixo | Mensagem que pede a um serviço que faça algo (ex.: `AuthorizePayment`). Tem um único destinatário e pode ser recusada. |
| Evento | nome no particípio, sem sufixo | Mensagem que informa algo que já aconteceu (ex.: `PaymentAuthorized`). Pode ter vários consumidores e não é recusada. |

## Carregadores reais

| Termo | No código | Definição |
| --- | --- | --- |
| OCPP | — | *Open Charge Point Protocol*, protocolo aberto que carregadores reais usam para conversar com o sistema central. |
| OCPP Gateway | `OcppGateway` | Serviço futuro que fala OCPP com carregadores reais e publica as mesmas mensagens do Charger Simulator (ADR 0018). |
| Transação do carregador | `ChargerTransactionId` | Identificador que o carregador dá a uma recarga. Vem em todos os eventos do carregador. |

## Termos a evitar

| Evitar | Usar | Motivo |
| --- | --- | --- |
| Carregador (para a coisa reservada) | Conector | Um carregador pode ter vários conectores; o motorista reserva um conector específico. "Carregador" fica só para o equipamento simulado (Charger Simulator). |
| Agendamento | Reserva | Um termo só para o mesmo conceito. |
| Cobrança (para a pré-autorização) | Pré-autorização | Pré-autorizar não cobra; confundir os dois leva a erro de regra. |
| Estorno (para a anulação) | Anulação | Estorno devolve um valor já cobrado; anulação libera um valor que nunca foi cobrado. Estorno de captura está fora do MVP. |
| Usuário (genérico) | Motorista, operador ou administrador | Cada papel tem permissões diferentes. |
| Posto | Eletroposto | "Posto" é ambíguo (posto de combustível). |
