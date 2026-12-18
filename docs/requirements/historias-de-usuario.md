# Histórias de usuário

Cada história segue o formato **Como [persona], quero [ação], para [benefício]**, cita as regras de negócio que a governam e traz critérios de aceite em Gherkin. Os critérios viram testes: cada cenário corresponde a pelo menos um teste automatizado, e o nome do teste cita o número da história ou da regra.

As histórias estão agrupadas em épicos. A prioridade (MoSCoW) e a ligação de cada épico com uma fase do plano ficam no backlog, na última entrega da Fase 1.

| Épico | Tema | Histórias |
| --- | --- | --- |
| E1 | Catálogo de eletropostos | US-01 a US-04 e US-23 |
| E2 | Reservas | US-05 a US-10 |
| E3 | Recarga | US-11 a US-14 |
| E4 | Pagamento | US-15 a US-18 |
| E5 | Administração | US-19 a US-21 |
| E6 | Acesso | US-22 |

## E1: Catálogo de eletropostos

### US-01: Buscar eletropostos próximos
Como **motorista**, quero buscar eletropostos perto de mim filtrando pelo tipo de conector, para ir só a um lugar onde meu carro pode recarregar.
Regras: RN-001, RN-002, RN-005.

```gherkin
# language: pt
Funcionalidade: Busca de eletropostos por proximidade

  Cenário: Resultados ordenados pela distância
    Dado eletropostos a 2 km, 8 km e 30 km da minha localização
    Quando eu busco num raio de 10 km
    Então recebo os eletropostos a 2 km e 8 km, nessa ordem

  Cenário: Filtro por tipo de conector
    Dado um eletroposto só com conectores Tipo 2 e outro com CCS2
    Quando eu busco filtrando por CCS2
    Então recebo só o eletroposto com CCS2

  Cenário: Raio acima do limite
    Quando eu busco num raio de 80 km
    Então recebo um erro de validação informando o raio máximo de 50 km
```

### US-02: Ver detalhe de um eletroposto
Como **motorista**, quero ver os conectores de um eletroposto com tipo, potência e disponibilidade, para escolher qual reservar.
Regras: RN-005.

```gherkin
# language: pt
Funcionalidade: Detalhe do eletroposto

  Cenário: Conector fora de serviço aparece indisponível
    Dado um eletroposto com um conector operacional e um fora de serviço
    Quando eu abro o detalhe do eletroposto
    Então vejo os dois conectores com tipo e potência
    E o conector fora de serviço aparece como indisponível para reserva
```

### US-03: Importar eletropostos do Open Charge Map
Como **operador**, quero importar os eletropostos de uma região a partir do Open Charge Map, para não cadastrar cada um à mão.
Regras: RN-003, RN-004, RN-006.

```gherkin
# language: pt
Funcionalidade: Importação do Open Charge Map

  Cenário: Importação cria e atualiza eletropostos
    Dado que o Open Charge Map tem 20 eletropostos na região
    E 5 deles já existem no catálogo
    Quando eu importo a região
    Então 15 eletropostos são criados e 5 são atualizados, todos atribuídos a mim
    E um StationSynced é publicado para cada um

  Cenário: Importação não sobrescreve o status definido pelo operador
    Dado um conector que eu coloquei fora de serviço
    Quando eu importo a região de novo
    Então o conector continua fora de serviço
```

### US-04: Colocar conector fora de serviço
Como **operador**, quero colocar um conector fora de serviço e de volta em operação, para que ninguém reserve um equipamento quebrado.
Regras: RN-003, RN-005, RN-006, RN-018.

```gherkin
# language: pt
Funcionalidade: Status operacional do conector

  Cenário: Conector fora de serviço cancela reservas futuras
    Dado um conector meu com uma reserva confirmada para amanhã
    Quando eu coloco o conector fora de serviço
    Então a reserva é cancelada pelo sistema
    E a pré-autorização do motorista é anulada por inteiro

  Cenário: Operador não altera eletroposto de outro operador
    Dado um eletroposto que pertence a outro operador
    Quando eu tento colocar um conector dele fora de serviço
    Então recebo acesso negado
```

### US-23: Cadastrar eletroposto manualmente
Como **operador**, quero cadastrar meus eletropostos e conectores diretamente na plataforma, para operar locais que não estão no Open Charge Map.
Regras: RN-003, RN-006, RN-007, RN-008.

```gherkin
# language: pt
Funcionalidade: Cadastro manual de eletropostos

  Cenário: Eletroposto manual fica disponível para reserva
    Quando eu cadastro um eletroposto com dois conectores CCS2 de 60 kW
    Então o eletroposto é criado com origem manual e atribuído a mim
    E um StationSynced é publicado
    E os conectores podem ser reservados

  Cenário: Importação não altera eletroposto manual
    Dado um eletroposto que eu cadastrei manualmente
    Quando eu importo a região do Open Charge Map
    Então o eletroposto manual continua igual

  Cenário: Dados inválidos
    Quando eu cadastro um conector com potência de 0 kW
    Então recebo um erro de validação
```

## E2: Reservas

### US-05: Reservar um conector
Como **motorista**, quero reservar um conector por uma janela de tempo, para ter a vaga garantida quando eu chegar.
Regras: RN-010, RN-011, RN-012, RN-013, RN-014.

```gherkin
# language: pt
Funcionalidade: Criação de reserva

  Cenário: Reserva confirmada após a pré-autorização
    Dado um conector operacional sem reservas amanhã das 14h às 15h
    Quando eu reservo esse conector das 14h às 15h
    Então a reserva fica aguardando pagamento
    E depois que a pré-autorização é aprovada, a reserva fica confirmada

  Cenário: Janela sobreposta é recusada
    Dado uma reserva confirmada do conector das 14h às 15h
    Quando eu tento reservar o mesmo conector das 14h30 às 15h30
    Então recebo um conflito informando que a janela está ocupada

  Cenário: Dois pedidos simultâneos para a mesma janela
    Dado dois motoristas pedindo o mesmo conector das 14h às 15h ao mesmo tempo
    Então só uma reserva é criada
    E o outro motorista recebe um conflito

  Cenário: Limite de uma reserva ativa
    Dado que eu já tenho uma reserva confirmada
    Quando eu tento criar outra reserva
    Então recebo um erro informando o limite de reservas ativas

  Cenário: Janela fora dos limites
    Quando eu tento reservar uma janela de 15 minutos
    Então recebo um erro de validação informando a duração mínima de 30 minutos
```

### US-06: Ver o valor estimado antes de reservar
Como **motorista**, quero ver a tarifa e o valor que será pré-autorizado antes de confirmar a reserva, para saber quanto vou pagar.
Regras: RN-030, RN-031, RN-032.

```gherkin
# language: pt
Funcionalidade: Estimativa de valor

  Cenário: Estimativa pela janela
    Dado um conector de 22 kW e a tarifa de R$ 2,00 por kWh
    Quando eu simulo uma reserva de 60 minutos
    Então vejo a tarifa de R$ 2,00 por kWh e o valor estimado de R$ 44,00

  Cenário: Estimativa limitada pelo teto
    Dado um conector de 150 kW e a tarifa de R$ 2,00 por kWh
    Quando eu simulo uma reserva de 120 minutos
    Então o valor estimado é o teto de R$ 300,00
```

### US-07: Cancelar uma reserva
Como **motorista**, quero cancelar uma reserva antes do horário, para liberar o conector e não pagar nada se meus planos mudarem.
Regras: RN-015, RN-016.

```gherkin
# language: pt
Funcionalidade: Cancelamento de reserva

  Cenário: Cancelamento antes do início é gratuito
    Dado uma reserva confirmada para daqui a 2 horas
    Quando eu cancelo a reserva
    Então a reserva fica cancelada
    E a pré-autorização é anulada por inteiro

  Cenário: Cancelamento depois do início é recusado
    Dado uma reserva cuja janela começou há 5 minutos
    Quando eu tento cancelar a reserva
    Então recebo um erro informando que a janela já começou
```

### US-08: Consultar minhas reservas
Como **motorista**, quero ver minhas reservas com o estado de cada uma, para saber o que está confirmado, em andamento ou encerrado.
Regras: RN-019.

```gherkin
# language: pt
Funcionalidade: Consulta de reservas do motorista

  Cenário: Motorista vê só as próprias reservas
    Dado reservas minhas e de outro motorista
    Quando eu consulto minhas reservas
    Então recebo só as minhas, com o estado de cada uma

  Cenário: Reserva de outro motorista
    Quando eu peço o detalhe de uma reserva de outro motorista
    Então recebo "não encontrado"
```

### US-09: Expirar reservas sem comparecimento
Como **operador**, quero que reservas sem comparecimento expirem automaticamente, para que o conector fique livre para outros motoristas.
Regras: RN-017, RN-035.

```gherkin
# language: pt
Funcionalidade: Expiração por não comparecimento

  Cenário: Reserva expira após a tolerância
    Dado uma reserva confirmada que começou às 14h, com R$ 44,00 pré-autorizados
    E nenhuma recarga iniciada
    Quando o relógio passa das 14h15
    Então a reserva fica expirada
    E a taxa de não comparecimento de R$ 5,00 é cobrada
    E os R$ 39,00 restantes são liberados
    E o conector fica livre a partir desse momento

  Cenário: Recarga iniciada dentro da tolerância não expira
    Dado uma reserva que começou às 14h
    Quando a recarga começa às 14h10
    Então a reserva não expira
```

### US-10: Ver a ocupação dos meus conectores
Como **operador**, quero ver as reservas e recargas dos meus eletropostos, para acompanhar a ocupação ao longo do dia.
Regras: RN-019.

```gherkin
# language: pt
Funcionalidade: Ocupação dos conectores do operador

  Cenário: Operador vê só os próprios eletropostos
    Dado reservas em eletropostos meus e de outro operador
    Quando eu consulto as reservas de hoje
    Então recebo só as reservas dos meus eletropostos
```

## E3: Recarga

### US-11: Iniciar a recarga
Como **motorista**, quero iniciar a recarga quando chego ao conector reservado, para começar a carregar sem depender de ninguém.
Regras: RN-020, RN-021.

```gherkin
# language: pt
Funcionalidade: Início da recarga

  Cenário: Início dentro da janela
    Dado minha reserva confirmada das 14h às 15h
    Quando eu inicio a recarga às 14h05
    E o carregador confirma o início
    Então a recarga fica em andamento

  Cenário: Início antes da janela é recusado
    Dado minha reserva confirmada das 14h às 15h
    Quando eu tento iniciar a recarga às 13h50
    Então recebo um erro informando que a janela ainda não começou

  Cenário: Carregador não responde
    Dado que eu iniciei a recarga
    Quando o carregador não confirma o início em 60 segundos
    Então a recarga falha
    E a pré-autorização é anulada por inteiro
```

### US-12: Acompanhar a recarga
Como **motorista**, quero ver a energia entregue e o valor parcial durante a recarga, para decidir quando parar.
Regras: RN-023, RN-024, RN-030.

```gherkin
# language: pt
Funcionalidade: Acompanhamento da recarga

  Cenário: Valor parcial pela última leitura
    Dado uma recarga em andamento com tarifa de R$ 2,00 por kWh
    Quando o carregador informa 12,400 kWh
    Então vejo 12,400 kWh e o valor parcial de R$ 24,80

  Cenário: Leitura fora de ordem é ignorada
    Dado que a última leitura foi 12,400 kWh
    Quando chega uma leitura de 11,900 kWh
    Então a energia entregue continua 12,400 kWh
```

### US-13: Encerrar a recarga
Como **motorista**, quero encerrar a recarga quando quiser, para pagar só pelo que usei.
Regras: RN-022, RN-030, RN-033.

```gherkin
# language: pt
Funcionalidade: Encerramento pelo motorista

  Cenário: Encerramento cobra a energia entregue
    Dado uma recarga em andamento, com tarifa de R$ 2,00 por kWh, 20,000 kWh entregues e R$ 44,00 pré-autorizados
    Quando eu encerro a recarga
    Então são cobrados R$ 40,00
    E os R$ 4,00 restantes da pré-autorização são liberados
    E a reserva fica concluída
```

### US-14: Encerramento automático no fim da janela
Como **operador**, quero que a recarga seja encerrada no fim da janela reservada, para que o próximo motorista encontre o conector livre.
Regras: RN-022.

```gherkin
# language: pt
Funcionalidade: Encerramento automático

  Cenário: Fim da janela encerra a recarga
    Dado uma recarga em andamento numa reserva que termina às 15h
    Quando o relógio chega às 15h
    Então o sistema encerra a recarga
    E a energia entregue até ali é cobrada
```

## E4: Pagamento

### US-15: Pré-autorizar o pagamento ao reservar
Como **motorista**, quero que o valor estimado seja pré-autorizado ao reservar, sem ser cobrado, para garantir a vaga sem pagar antes de recarregar.
Regras: RN-014, RN-032, RN-037.

```gherkin
# language: pt
Funcionalidade: Pré-autorização

  Cenário: Pré-autorização aprovada
    Quando minha reserva de R$ 44,00 estimados é criada
    Então R$ 44,00 são pré-autorizados, sem cobrança
    E um lançamento de pré-autorização é registrado
    E a reserva fica confirmada

  Cenário: Pré-autorização recusada
    Dado que o provedor de pagamento recusa a pré-autorização
    Quando minha reserva é criada
    Então a reserva falha
    E a janela é liberada para outros motoristas

  Cenário: Provedor não responde no prazo
    Dado que o provedor de pagamento não responde em 2 minutos
    Então a reserva falha e a janela é liberada
```

### US-16: Receber o recibo da recarga
Como **motorista**, quero ver o recibo com energia, tarifa e valor cobrado ao fim da recarga, para conferir a cobrança.
Regras: RN-030, RN-031, RN-033, RN-034.

```gherkin
# language: pt
Funcionalidade: Recibo

  Cenário: Recibo com a tarifa da reserva
    Dado uma reserva criada com a tarifa de R$ 2,00 por kWh
    E a tarifa mudou para R$ 2,50 por kWh antes da recarga
    Quando a recarga termina com 10,000 kWh
    Então o recibo mostra 10,000 kWh, tarifa de R$ 2,00 e total de R$ 20,00

  Cenário: Arredondamento comercial no meio-termo
    Dado uma reserva com a tarifa de R$ 2,50 por kWh
    Quando a recarga termina com 10,002 kWh
    Então o valor calculado de R$ 25,005 é cobrado como R$ 25,01
```

### US-17: Consultar meus pagamentos
Como **motorista**, quero ver o histórico dos meus pagamentos, para controlar quanto gasto com recarga.
Regras: RN-039.

```gherkin
# language: pt
Funcionalidade: Histórico de pagamentos

  Cenário: Motorista vê só os próprios pagamentos
    Dado pagamentos meus e de outro motorista
    Quando eu consulto meus pagamentos
    Então recebo só os meus, com data, valor e situação
```

### US-18: Pedido repetido não duplica reserva nem cobrança
Como **motorista** com conexão instável, quero que tocar duas vezes em "reservar" não crie duas reservas, para não ser cobrado em dobro.
Regras: RN-038.

```gherkin
# language: pt
Funcionalidade: Idempotência

  Cenário: Mesma chave devolve a mesma reserva
    Dado que eu criei uma reserva com a chave "abc-123"
    Quando eu envio o mesmo pedido com a chave "abc-123"
    Então recebo a mesma reserva
    E nenhuma reserva ou pré-autorização nova é criada

  Cenário: Mesma chave com outro pedido
    Dado que eu criei uma reserva com a chave "abc-123"
    Quando eu envio um pedido diferente com a chave "abc-123"
    Então o pedido é recusado

  Cenário: Pedido sem chave
    Quando eu envio um pedido de reserva sem Idempotency-Key
    Então recebo um erro de validação
```

## E5: Administração

### US-19: Configurar tarifa e taxas
Como **administradora**, quero definir a tarifa por kWh, a taxa de não comparecimento e o teto da pré-autorização, para ajustar os preços da plataforma.
Regras: RN-031, RN-032, RN-035.

```gherkin
# language: pt
Funcionalidade: Configuração de preços

  Cenário: Nova tarifa vale só para reservas novas
    Dado uma reserva confirmada com a tarifa de R$ 2,00 por kWh
    Quando eu mudo a tarifa para R$ 2,50 por kWh
    Então a reserva existente continua com R$ 2,00
    E as reservas criadas depois usam R$ 2,50

  Cenário: Só administradora altera preços
    Dado um usuário com a role operator
    Quando ele tenta mudar a tarifa
    Então recebe acesso negado
```

### US-20: Resolver pagamentos pendentes
Como **administradora**, quero ver os pagamentos cuja cobrança falhou e disparar uma nova tentativa, para que nenhuma recarga fique sem pagamento.
Regras: RN-036.

```gherkin
# language: pt
Funcionalidade: Pagamentos pendentes

  Cenário: Captura falha três vezes e fica pendente
    Dado uma recarga encerrada com R$ 25,00 a cobrar
    Quando a captura falha nas 3 tentativas automáticas
    Então o pagamento fica pendente
    E aparece na lista de pendências da administração

  Cenário: Nova tentativa manual
    Dado um pagamento pendente
    Quando eu disparo uma nova tentativa e a captura é aprovada
    Então o pagamento fica capturado e sai da lista de pendências
```

### US-21: Rastrear um pagamento
Como **administradora**, quero ver todos os lançamentos de um pagamento em ordem, para reconstruir o que aconteceu com o dinheiro.
Regras: RN-037.

```gherkin
# language: pt
Funcionalidade: Lançamentos de um pagamento

  Cenário: Histórico completo de uma recarga
    Dado uma recarga com R$ 44,00 pré-autorizados e R$ 40,00 cobrados
    Quando eu consulto os lançamentos do pagamento
    Então vejo, em ordem: pré-autorização de R$ 44,00, captura de R$ 40,00 e liberação de R$ 4,00
```

## E6: Acesso

### US-22: Entrar e acessar só o que o papel permite
Como **usuário da plataforma**, quero entrar com meu login e ver só as funções do meu papel, para que ninguém acesse o que não deve.
Regras: RN-040, RN-041.

```gherkin
# language: pt
Funcionalidade: Autenticação e autorização

  Cenário: Busca de eletropostos é pública
    Quando eu busco eletropostos sem estar logado
    Então recebo os resultados

  Cenário: Reservar exige login
    Quando eu tento reservar sem token
    Então recebo "não autenticado"

  Cenário: Papel errado
    Dado que eu estou logado com a role driver
    Quando eu tento importar eletropostos
    Então recebo "acesso negado"
```
