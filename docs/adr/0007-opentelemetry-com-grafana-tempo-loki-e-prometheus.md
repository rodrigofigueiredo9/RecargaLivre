# ADR 0007: OpenTelemetry com Grafana, Tempo, Loki e Prometheus

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Com vários serviços e mensagens, é preciso seguir uma requisição de ponta a ponta.

## Decisão

Instrumentação com OpenTelemetry (traces, métricas e logs) enviada a Grafana, Tempo, Loki e Prometheus. Em desenvolvimento, a imagem grafana/otel-lgtm reúne tudo.

## Consequências

Observabilidade neutra de fornecedor; trocar o destino é configuração.
