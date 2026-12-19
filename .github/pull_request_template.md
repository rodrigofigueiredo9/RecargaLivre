## O que muda

<!-- Uma ou duas frases. Cite a história (US-XX) e a tarefa da fase. -->

## Como testar

<!-- Passos, endpoint no Swagger, arquivo .http ou comando. -->

## Checklist (substitui o segundo revisor: ADR 0011)

- [ ] A branch é curta e os commits seguem Conventional Commits
- [ ] Build e testes passam localmente (`dotnet build` e `dotnet test` em `backend/`)
- [ ] Testes novos ou alterados cobrem a mudança
- [ ] Nada de segredo, senha ou connection string real no código
- [ ] Regra de dependência entre camadas respeitada (Domain não depende de nada)
- [ ] Contratos de mensagem só ganharam campos; quebra virou V2 (ADR 0014)
- [ ] Documentação atualizada (ADR, BUILDLOG, README) quando a decisão ou o uso mudou
- [ ] Li o diff inteiro como se fosse de outra pessoa
