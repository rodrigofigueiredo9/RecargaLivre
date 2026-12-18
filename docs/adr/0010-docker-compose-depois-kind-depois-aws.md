# ADR 0010: Docker Compose, depois kind, depois AWS

- **Status:** aceito
- **Data:** 2026-12-18

## Contexto

Docker, Kubernetes e nuvem são novos para o autor, e a nuvem tem custo.

## Decisão

Compose no desenvolvimento, kind para aprender Kubernetes local e AWS no fim (K3s em EC2 por padrão, EKS opcional), com Terraform, alerta de orçamento e terraform destroy ao terminar.

## Consequências

Aprendizado incremental com custo controlado.
