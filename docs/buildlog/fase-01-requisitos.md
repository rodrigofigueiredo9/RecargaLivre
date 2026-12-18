# Fase 1: Requisitos e modelagem de domínio

- **Período:** 2026-12-18 a (em andamento)
- **PRs:** (um por entrega)

## O que foi construído

- Entrega 1: [glossário](../requirements/glossario.md) com os termos de cada bounded context, o nome de cada um no código e os termos a evitar; [personas](../requirements/personas.md) (motorista, operador, administrador e atores externos); índice de `docs/requirements/`.

## Decisões tomadas

- Documentação em português e código em inglês. O glossário é a ponte: cada termo tem o nome exato que terá no código.
- O conector que o Reservations usa é uma cópia local (`ReservableConnector`), alimentada pelo evento `StationSynced`, e não o `Connector` do Stations. É o mesmo conceito do mundo real com um modelo diferente em cada contexto.
- "Anulação" (liberar uma pré-autorização) e "estorno" (devolver um valor já cobrado) são termos diferentes. Estorno fica fora do MVP.
- As roles do Keycloak são `driver`, `operator` e `admin`, uma por persona.
- Decisões de produto (tomadas pelo dono do produto em 18/12/2026):
  - tolerância de chegada de 15 minutos a partir do início da janela;
  - cobrança só por kWh entregue;
  - não comparecimento gera uma taxa fixa, capturada da pré-autorização, e o restante é liberado. Isso muda a compensação da expiração na saga: em vez de anular tudo, captura a taxa (`CaptureNoShowFee`);
  - a pré-autorização é a estimativa da janela (potência × duração × tarifa), com teto.

## Conceitos aprendidos

- Linguagem ubíqua, bounded context, persona.

## Problemas e como foram resolvidos

- 

## Próximos passos

- Entrega 2: regras de negócio numeradas e histórias de usuário com Gherkin.
