# Roadmap — ambiente de MLOps no SageMaker Studio

Visão única do plano. Detalhe por passo em `plans/`, decisões em `03-decisoes.md`, lista de trabalho em `to-do.md` (raiz do repo). Atualizado em 2026-12-08.

## Objetivo

Dar ao time de 3 DS um ambiente em np para treinar, explorar, versionar dados e artefatos e versionar modelos do Cycle Crop (cascata de 4 famílias, imagem no ECR, Batch Transform hoje).

## Fases

| Fase | Frente | Estado | Depende de | Plano / decisão |
|---|---|---|---|---|
| 0 | Rede: subnets de ML (`100.64.32.0/20`, `100.64.48.0/20`) em `01-network` | Feito. Código em `carboncloud-infrastructure`, subnets já existem na AWS, saída pelo TGW (sem NAT). | — | DEC-06 |
| 1 | **Domínio Studio em np** (P01): stack `03-ml-platform`, bucket, roles, domínio SSO + `VpcOnly`, profile por DS, spaces, smoke test | **Próximo.** Não iniciado. | Identity store np (DEC-05), permissão `CreateDomain`, login AWS | `plans/P01-dominio-studio-np.md` |
| 1b | Endpoints VPC (`sagemaker.api`, `studio`, `sts`, `logs`, `ecr.api`, `ecr.dkr`, `sagemaker.runtime`) | **Adiado (DEC-20).** Não criar agora; testar todos de dentro do Studio via `artifacts/test-studio-endpoints.sh`. | Fase 1 | DEC-20 |
| 2 | Sem infra, em paralelo: fases 0 a 2 do plano de treino do DS (testes golden, contratos, interfaces) | Não iniciado | — | `artifacts/training-mlops-plan.md` |
| 2b | Repo `ml-bundle-template` dentro deste repo, para validação (uv, Python 3.11, src-layout, ruff, mypy, pytest) | Não iniciado | — | DEC-11 |
| 2c | Skill para criar linhas de estudo e duas linhas de estudo (modelo único vs. cascata; treino) | Não iniciado | — | `to-do.md` |
| 3 | Training Job a partir do Studio, gravando no S3 (fase 3 do treino) | Depende da fase 1 | Fase 1 | DEC-16 |
| 4 | MLflow gerenciado, 1 servidor em np, experimentos `<escopo>/<modelo>/<tema>` | Plano separado ainda não criado | Fase 1 | DEC-09 |
| 5 | Model Registry: estrutura de grupos | Aberta | Fase 4 | DEC-10 (recomendação: 1 grupo por produto) |
| 6 | Importar `remote-sensing-crop-models` para dentro do template | Depende de achar onde o treino vive hoje | Fase 2b | DEC-12 |
| 7 | Serving: batch, endpoint ou ambos; pesos na imagem ou `model.tar.gz` no S3 | Aberta | Fase 6 | DEC-13 (recomendação: S3) |
| 8 | Métricas e drift com os DS | Aberta | Fase 3 | DEC-14 |
| 9 | Cópia do BigQuery para S3 (Parquet, 1 vez por versão do dataset) | Aberta | Fase 1 | DEC-08 |
| 10 | Integração GitHub nos spaces (identidade por DS) | Aberta | Fase 1 | DEC-07 |
| 11 | Ambiente prd (só serve; promover o mesmo artefato por digest) | Aberta: np e prd são contas separadas? | Fase 7 | DEC-18 |
| 12 | Orquestração com SageMaker Pipelines | Depois que o treino manual estiver estável | Fases 3 e 4 | DEC-16 |

## Decisões que precisam de você

1. **Endpoints VPC (fase 1b):** criar agora ou adiar?
2. **Identity store e região da conta np (DEC-05):** confirmar com quem administra o Identity Center.
3. **Permissão `CreateDomain`:** quem vai aplicar tem essa permissão?
4. **Model Registry (DEC-10):** 1 grupo por produto (recomendado) ou por componente?
5. **Pesos do modelo (DEC-13):** S3 (recomendado) ou imagem?
6. **np e prd em contas separadas (DEC-18):** confirmar.
7. **Conflitos do plano de treino do DS:** isolamento do bucket de avaliação (exige 2 roles, conflita com DEC-03), e um `ModelDataUrl` por modelo (conflita com artefatos separados por estágio).
8. **Métricas e drift (DEC-14):** levar as perguntas ao time de DS.

## Regras de trabalho

- Discussão de arquitetura é só análise até você pedir para criar ou implementar (`.cursor/rules/review-then-melhorias.mdc`).
- AWS é somente leitura para o agente (`.cursor/rules/aws-readonly.mdc`).
- Infra fica em `carboncloud-infrastructure`. Harness e template ficam neste repo.
