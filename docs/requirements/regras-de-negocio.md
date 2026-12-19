# Regras de negócio

Cada regra tem um número fixo (RN-001, RN-002...). O número é citado nas histórias de usuário, nos nomes dos testes e nos comentários do código que a implementa, para que qualquer regra possa ser rastreada do requisito até o teste. Uma regra que deixar de valer não é apagada: fica marcada como revogada, e o número não é reutilizado.

Os valores entre parênteses vêm da tabela de parâmetros no fim do documento. Eles são configuráveis pelo administrador, salvo quando indicado.

## Catálogo de eletropostos (Stations)

| Regra | Descrição |
| --- | --- |
| RN-001 | A busca por proximidade aceita um raio de até 50 km a partir de uma coordenada e devolve resultados ordenados pela distância, em páginas de no máximo 50 itens. |
| RN-002 | A busca pode ser filtrada por tipo de conector e potência mínima. |
| RN-003 | Cada eletroposto pertence a um operador. Um operador só altera os eletropostos e conectores que são dele. |
| RN-004 | A importação do Open Charge Map cria ou atualiza eletropostos de uma região e os atribui ao operador que a executou. Ela atualiza só eletropostos de origem `Imported` e só os dados vindos do Open Charge Map (nome, endereço, coordenada, conectores); nunca sobrescreve o status operacional definido pelo operador. |
| RN-005 | Um conector `OutOfService` não aparece como disponível na busca e não pode ser reservado. |
| RN-006 | Toda criação ou alteração de eletroposto ou conector, inclusive de status operacional, publica `StationSynced`. |
| RN-007 | O operador pode cadastrar, editar e desativar eletropostos e conectores manualmente. Eles têm origem `Manual` e nunca são alterados pela importação. |
| RN-008 | Todo eletroposto pertence a um operador (`OperatorId`), e esse operador é gravado em cada reserva e em cada pagamento feitos nos conectores dele. |

## Reservas (Reservations)

| Regra | Descrição |
| --- | --- |
| RN-010 | Uma reserva é de um conector, para uma janela com início e fim. A duração fica entre 30 e 120 minutos (duração mínima e máxima). |
| RN-011 | O início da janela não pode estar no passado nem a mais de 7 dias no futuro (antecedência máxima). |
| RN-012 | Duas reservas ativas do mesmo conector nunca têm janelas sobrepostas. Em caso de pedidos simultâneos para a mesma janela, só um é aceito; o outro recebe conflito. |
| RN-013 | Um motorista tem no máximo 1 reserva ativa ao mesmo tempo (limite de reservas ativas). Reserva ativa é a que ainda não terminou: aguardando pagamento, confirmada ou em recarga. |
| RN-014 | A reserva só é confirmada depois que a pré-autorização é aprovada. Enquanto aguarda, a janela fica bloqueada por no máximo 2 minutos (prazo da pré-autorização); se o prazo vencer ou a pré-autorização for recusada, a reserva falha e a janela é liberada. |
| RN-015 | O motorista pode cancelar a reserva sem custo até o início da janela. A pré-autorização é anulada por inteiro. |
| RN-016 | Depois do início da janela, a reserva não pode mais ser cancelada pelo motorista. Se a recarga não começar, vale a RN-017. |
| RN-017 | Se a recarga não começar até 15 minutos depois do início da janela (tolerância de chegada, decisão fixa de produto), a reserva expira, a taxa de não comparecimento é cobrada da pré-autorização e o restante é liberado. |
| RN-018 | Se um conector for colocado fora de serviço, as reservas confirmadas dele que ainda não começaram são canceladas pelo sistema, com anulação integral da pré-autorização. |
| RN-019 | O motorista vê só as próprias reservas. O operador vê as reservas dos conectores dos seus eletropostos. O administrador vê todas. |

## Recarga (Sessions)

| Regra | Descrição |
| --- | --- |
| RN-020 | A recarga só pode ser iniciada pelo motorista dono da reserva, entre o início da janela e o fim da tolerância de chegada. |
| RN-021 | Se o carregador não confirmar o início em 60 segundos (prazo do carregador), a recarga falha, a pré-autorização é anulada e a reserva termina como falha. |
| RN-022 | A recarga termina quando o motorista a encerra, quando o carregador informa carga completa ou, no máximo, no fim da janela, quando o sistema a encerra. |
| RN-023 | As leituras do medidor são acumuladas e só crescem. Uma leitura menor que a anterior ou repetida é ignorada. |
| RN-024 | A energia entregue é a última leitura do medidor da sessão, em kWh com 3 casas decimais. |
| RN-025 | Se o carregador não confirmar o encerramento em 60 segundos (prazo do carregador), a sessão é encerrada com a última leitura recebida e a cobrança segue normalmente. |

## Cobrança (Billing)

| Regra | Descrição |
| --- | --- |
| RN-030 | A recarga é cobrada só pela energia entregue: kWh × tarifa (decisão fixa de produto). A tarifa de um conector é obtida de uma política de tarifas, que recebe operador, eletroposto e conector; no MVP ela devolve sempre a tarifa padrão. |
| RN-031 | A tarifa usada é a vigente no momento em que a reserva foi criada, e fica gravada na reserva. Mudar a tarifa vale só para reservas novas. |
| RN-032 | O valor pré-autorizado é a estimativa da janela: potência do conector × duração da janela em horas × tarifa, limitado ao teto da pré-autorização. |
| RN-033 | O valor capturado nunca passa do valor pré-autorizado. Depois da captura, o restante da pré-autorização é liberado. |
| RN-034 | Valores monetários são `decimal` em reais (BRL), arredondados para 2 casas com arredondamento comercial (meio para cima). |
| RN-035 | A taxa de não comparecimento é um valor fixo, cobrado só na expiração (RN-017). Se a pré-autorização for menor que a taxa, cobra-se o valor pré-autorizado. |
| RN-036 | Se a captura falhar, o sistema tenta de novo até 3 vezes, com intervalo crescente. Depois disso o pagamento fica pendente e aparece para o administrador, que pode disparar uma nova tentativa. A recarga não é desfeita. |
| RN-037 | Todo movimento de dinheiro (pré-autorização, captura, anulação, taxa) gera um lançamento imutável. Uma correção é feita com um lançamento novo, nunca alterando ou apagando um existente. |
| RN-038 | Os pedidos que criam reserva ou movimentam dinheiro exigem `Idempotency-Key`. A mesma chave, dentro de 24 horas, devolve a mesma resposta sem repetir o efeito. A mesma chave com um corpo diferente é recusada. |
| RN-039 | O motorista vê só os próprios pagamentos. O administrador vê todos e os lançamentos de cada um. |

## Acesso

| Regra | Descrição |
| --- | --- |
| RN-040 | Todo endpoint, exceto a busca pública de eletropostos e os health checks, exige um token JWT válido emitido pelo Keycloak. |
| RN-041 | Cada ação exige uma role: reservar e recarregar exigem `driver`; importar e mudar status operacional exigem `operator`; tarifas e pagamentos pendentes exigem `admin`. |

## Parâmetros

| Parâmetro | Valor padrão | Configurável | Regras |
| --- | --- | --- | --- |
| Tolerância de chegada | 15 minutos | Não (decisão de produto) | RN-017, RN-020 |
| Duração mínima da janela | 30 minutos | Sim | RN-010 |
| Duração máxima da janela | 120 minutos | Sim | RN-010 |
| Antecedência máxima | 7 dias | Sim | RN-011 |
| Limite de reservas ativas por motorista | 1 | Sim | RN-013 |
| Prazo da pré-autorização | 2 minutos | Sim | RN-014 |
| Prazo do carregador para iniciar e para encerrar | 60 segundos | Sim | RN-021, RN-025 |
| Tarifa padrão | R$ 2,00 por kWh | Sim (administrador) | RN-030, RN-031 |
| Teto da pré-autorização | R$ 300,00 | Sim (administrador) | RN-032 |
| Taxa de não comparecimento | R$ 5,00 | Sim (administrador) | RN-035 |
| Tentativas automáticas de captura | 3 | Sim | RN-036 |
| Validade da chave de idempotência | 24 horas | Sim | RN-038 |
| Raio máximo de busca | 50 km | Sim | RN-001 |
| Tamanho máximo de página | 50 itens | Sim | RN-001 |
