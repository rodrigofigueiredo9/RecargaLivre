# Backlog

As 23 histórias priorizadas com MoSCoW e ligadas às fases do plano. Este arquivo é a fonte; o quadro Kanban no GitHub Projects é gerado a partir dele pelo script [`scripts/github/criar-backlog.ps1`](../../scripts/github/criar-backlog.ps1).

## Prioridades

| Prioridade | Significado | Histórias |
| --- | --- | --- |
| **Must** | Sem ela, o fluxo principal não funciona: o motorista não reserva, não recarrega ou não paga | 13 (57%) |
| **Should** | Importante, mas o fluxo funciona sem ela por um tempo | 8 |
| **Could** | Desejável, entra se sobrar tempo | 2 |
| **Won't** (desta vez) | Fora desta versão, registrado de propósito | 6 itens |

Regra de corte: Must fica abaixo de cerca de 60% do total, para sobrar margem quando algo atrasar. Por isso, três histórias ficaram como Should: o detalhe do eletroposto (US-02), porque a busca já traz os conectores; o acompanhamento ao vivo da recarga (US-12), porque a energia é medida de qualquer forma e falta só a tela; e a lista de reservas (US-08), porque a consulta de uma reserva já faz parte da US-05.

## Backlog priorizado

"Fases" diz onde a história é construída; a última é onde ela fica pronta e é o milestone da issue. Todas ganham tela na Fase 8.

| História | Épico | Prioridade | Fases | Depende de |
| --- | --- | --- | --- | --- |
| US-22 Entrar e acessar só o que o papel permite | E6 Acesso | Must | 2 | — |
| US-01 Buscar eletropostos próximos | E1 Catálogo | Must | 3 | — |
| US-03 Importar eletropostos do Open Charge Map | E1 Catálogo | Must | 3 | US-22 |
| US-05 Reservar um conector | E2 Reservas | Must | 4, 6 | US-03, US-15 |
| US-07 Cancelar uma reserva | E2 Reservas | Must | 4, 6 | US-05 |
| US-18 Pedido repetido não duplica reserva nem cobrança | E4 Pagamento | Must | 4, 5 | US-05 |
| US-06 Ver o valor estimado antes de reservar | E2 Reservas | Must | 5 | US-03 |
| US-15 Pré-autorizar o pagamento ao reservar | E4 Pagamento | Must | 5, 6 | US-06 |
| US-16 Receber o recibo da recarga | E4 Pagamento | Must | 5, 6 | US-13 |
| US-09 Expirar reservas sem comparecimento | E2 Reservas | Must | 6 | US-05, US-15 |
| US-11 Iniciar a recarga | E3 Recarga | Must | 6, 7 | US-05 |
| US-13 Encerrar a recarga | E3 Recarga | Must | 6, 7 | US-11 |
| US-14 Encerramento automático no fim da janela | E3 Recarga | Must | 6, 7 | US-11 |
| US-02 Ver detalhe de um eletroposto | E1 Catálogo | Should | 3 | US-01 |
| US-04 Colocar conector fora de serviço | E1 Catálogo | Should | 3, 6 | US-03, US-05 |
| US-08 Consultar minhas reservas | E2 Reservas | Should | 4 | US-05 |
| US-17 Consultar meus pagamentos | E4 Pagamento | Should | 5 | US-15 |
| US-19 Configurar tarifa e taxas | E5 Administração | Should | 5 | US-22 |
| US-21 Rastrear um pagamento | E5 Administração | Should | 5 | US-15 |
| US-20 Resolver pagamentos pendentes | E5 Administração | Should | 5, 6 | US-16 |
| US-12 Acompanhar a recarga | E3 Recarga | Should | 7 | US-11 |
| US-23 Cadastrar eletroposto manualmente | E1 Catálogo | Could | 3 | US-22 |
| US-10 Ver a ocupação dos meus conectores | E2 Reservas | Could | 4 | US-05 |

**Won't nesta versão** (ADR 0018 e glossário): isolamento completo de dados por empresa (multi-tenant), login por empresa no Keycloak, tarifa por horário, carregadores reais via OCPP, provedor de pagamento real e estorno de valor já capturado.

## Ordem de entrega

Cada história aparece na fase em que fica pronta.

```mermaid
flowchart LR
    classDef must fill:#bbdefb,stroke:#1565c0,color:#000
    classDef should fill:#ffffff,stroke:#757575,color:#000
    classDef could fill:#ffffff,stroke:#9e9e9e,stroke-dasharray:4 3,color:#000

    subgraph F2["Fase 2 · Base"]
        u22["US-22"]:::must
    end
    subgraph F3["Fase 3 · Stations"]
        u01["US-01"]:::must
        u03["US-03"]:::must
        u02["US-02"]:::should
        u23["US-23"]:::could
    end
    subgraph F4["Fase 4 · Reservations"]
        u08["US-08"]:::should
        u10["US-10"]:::could
    end
    subgraph F5["Fase 5 · Billing"]
        u06["US-06"]:::must
        u18["US-18"]:::must
        u17["US-17"]:::should
        u19["US-19"]:::should
        u21["US-21"]:::should
    end
    subgraph F6["Fase 6 · Saga"]
        u05["US-05"]:::must
        u07["US-07"]:::must
        u09["US-09"]:::must
        u15["US-15"]:::must
        u16["US-16"]:::must
        u04["US-04"]:::should
        u20["US-20"]:::should
    end
    subgraph F7["Fase 7 · Simulador"]
        u11["US-11"]:::must
        u13["US-13"]:::must
        u14["US-14"]:::must
        u12["US-12"]:::should
    end
    F2 --> F3 --> F4 --> F5 --> F6 --> F7
```

Azul = Must; borda cinza = Should; tracejado = Could.

## Quadro Kanban

Kanban, e não Scrum com sprints, porque o projeto tem uma pessoa só e ritmo variável: o que importa é o fluxo contínuo e não ter trabalho demais aberto ao mesmo tempo. Do Scrum aproveitamos a Definition of Ready, a Definition of Done e a revisão no fim de cada fase (BUILDLOG).

| Coluna | O que está ali | Limite de WIP |
| --- | --- | --- |
| Backlog | Histórias e tarefas ainda não preparadas | sem limite |
| Ready | Atende à Definition of Ready; pode ser puxada | 5 |
| In progress | Branch aberta, código ou documento sendo escrito | 2 |
| In review | PR aberto, CI rodando, revisão | 2 |
| Done | Squash merge na `main` e Definition of Done atendida | sem limite |

No início de cada fase, cada história da fase é quebrada em tarefas técnicas (sub-issues), cada uma do tamanho de um PR. Exemplo: a US-05 na Fase 4 vira "agregado Reservation e invariantes", "endpoint POST com validação" e "concorrência com rowversion".

### Definition of Ready
- [ ] Ligada a uma história (US) ou é tarefa técnica com objetivo claro
- [ ] Critérios de aceite em Gherkin e regras (RN) citadas
- [ ] Dependências concluídas
- [ ] Cabe em um PR revisável; se não couber, é quebrada

### Definition of Done
- [ ] Cada cenário Gherkin tem teste automatizado; testes de unidade citam a regra no nome (ex.: `RN012_janela_sobreposta_e_recusada`)
- [ ] CI verde: build, testes, formatação, CodeQL e análise de dependências
- [ ] PR com o template preenchido, ligado à issue (`Closes #n`), merge por squash
- [ ] Documentação atualizada: ADR se houve decisão, catálogo de mensagens se mudou contrato, BUILDLOG da fase
- [ ] Sem warnings novos
