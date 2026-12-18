# Personas

Personas são retratos fictícios de quem usa o sistema. Elas servem para escrever histórias de usuário com um objetivo real por trás ("Como motorista, quero... para...") e para decidir prioridades: uma funcionalidade que nenhuma persona precisa não entra no MVP.

Cada persona corresponde a uma role no Keycloak, que define o que ela pode fazer nas APIs.

## Matheus, motorista (role `driver`)

- **Quem é:** motorista de aplicativo, 30 anos, roda cerca de 250 km por dia com um carro elétrico. Recarrega na rua duas ou três vezes por semana.
- **Objetivo:** chegar a um eletroposto e encontrar o conector livre, sem fila, e saber quanto vai pagar.
- **Dores hoje:**
  - chega ao eletroposto e o conector está ocupado ou quebrado;
  - não sabe se o conector é compatível com o carro antes de ir;
  - descobre o preço só depois da recarga.
- **O que faz no RecargaLivre:** busca eletropostos por proximidade e tipo de conector, reserva um conector por uma janela de tempo, inicia e acompanha a recarga, vê o valor final e o histórico de recargas e pagamentos.
- **O que importa para ela:** rapidez no celular, confiança de que a reserva vale, preço claro antes de começar.

## Rodri, operador (role `operator`)

- **Quem é:** responsável por uma rede de 12 eletropostos em estacionamentos de shopping. Trabalha num escritório e recebe chamados quando um equipamento falha.
- **Objetivo:** manter os conectores funcionando e ocupados, e saber rapidamente quando algo dá errado.
- **Dores hoje:**
  - motoristas reservam conectores que estão em manutenção;
  - os dados dos eletropostos ficam desatualizados;
  - não vê a ocupação de cada conector ao longo do dia.
- **O que faz no RecargaLivre:** importa e atualiza eletropostos a partir do Open Charge Map, coloca conectores fora de serviço e de volta em operação, consulta reservas e sessões dos seus eletropostos.
- **O que importa para ele:** dados corretos, poucas reclamações de motoristas, visão da operação.

## Alice, administradora (role `admin`)

- **Quem é:** analista da equipe que opera a plataforma RecargaLivre.
- **Objetivo:** manter as regras de cobrança corretas e resolver problemas que os motoristas e operadores não conseguem resolver sozinhos.
- **Dores hoje:**
  - recargas que terminaram sem cobrança e ninguém percebeu;
  - não consegue reconstruir o que aconteceu com um pagamento.
- **O que faz no RecargaLivre:** define tarifas, consulta qualquer reserva, sessão ou pagamento, acompanha pagamentos pendentes e o histórico de lançamentos.
- **O que importa para ela:** rastreabilidade (cada centavo tem um lançamento) e alertas quando algo sai do fluxo normal.

## Atores que não são pessoas

| Ator | Papel |
| --- | --- |
| Carregador (Charger Simulator) | Equipamento físico, simulado. Recebe comandos de início e fim e envia leituras do medidor. |
| Open Charge Map | API pública de onde vêm os dados de eletropostos. |
| Provedor de pagamento | Sistema que autoriza e captura pagamentos. Simulado dentro do Billing. |
| Relógio | Dispara os prazos: expiração de reservas e novas tentativas de captura. |
