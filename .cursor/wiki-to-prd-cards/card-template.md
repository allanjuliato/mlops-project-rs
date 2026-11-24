# Template do body do card

Usar este markdown como body da issue no GitHub. Preencher **só com a wiki** (fonte interna — **não** citar wiki, paths, repos ou links no body).

```markdown
## Por quê

<2–4 linhas: papel deste serviço no fluxo ponta a ponta>

## Referência de nome (np → prd)

- NP: `<nome ou padrão em np>`
- PRD: `<mesmo nome trocando np→prd, ou nome acordado>`

## Depende de

- <título do card anterior, ou “nenhuma”>

## Aceite

- [ ] Recurso existe em prd
- [ ] Wiring mínimo ok (IAM / trigger / env / rede conforme o tipo)
- [ ] Smoke objetivo: <um teste mensurável>
```

No máx. **dois** bullets de aceite a mais, se realmente precisar (ainda ≤ 5 no total).

---

## Exemplos de título (bons)

| Título | Serviço |
|--------|---------|
| Cognito / authorizer da API | Auth na borda |
| API Gateway rotas Cycle Crop | HTTP API |
| S3 bucket de uploads | Storage de entrada |
| DynamoDB tabela de executions | SoT de estado |
| Fila SQS parts-pending (+ DLQ) | Fila de parts |
| Lambda upload-presign | Presign PUT |
| Lambda create-execution | Abre execução |
| Lambda split-parts | Fatia input → parts |
| Lambda put-job | Launch + reconcile Transform |
| Lambda compact-output | Consolida saída |
| Lambda get-execution-status | Status |
| Lambda get-execution-results | Results / presign GET |
| Lambda get-execution-failures | Failures |
| Lambda reprocess | Reprocesso |
| EventBridge regras Transform / poll | Triggers do put-job |
| SageMaker Model + jobs de Transform | Runtime batch |

## Exemplos de título (ruins)

- `carboncloud-rs-delivery-np-put-job`
- `[prd] put_job env=prd`
- `PB04 — fila e put_job`
- `Como combinamos no fechamento`
