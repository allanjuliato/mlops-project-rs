# Divergências: decisões (`03-decisoes.md`) x plano de treino (`artifacts/training-mlops-plan.md`)

Relatório vivo. Atualizar quando uma decisão ou o plano mudar. Status: `resolvida` (já alinhada nos dois), `aberta` (decidir), `ajustar plano` (decisão vigente, plano precisa mudar), `ajustar decisão` (plano propõe algo que a decisão ainda não aceitou).

Última revisão: 2026-12-09.

## Resumo

| # | Tema | Decisão | Plano | Status |
|---|---|---|---|---|
| 1 | Prefixo S3 de produção | DEC-08 (fechada) | Seção 2.8 | resolvida |
| 2 | Bucket | DEC-03 (`carboncloud-np-use1-ml`, a confirmar) | Usava `<bucket>` | resolvida (plano agora cita o bucket) |
| 3 | Origem dos rótulos | DEC-08: cópia do BigQuery para Parquet | Seção 2.8: DS faz upload em `labels/` | aberta |
| 4 | Conteúdo do manifesto | DEC-08: URI, VersionId, SHA256, hash do SQL, horário, linhas | Não especificado | ajustar plano |
| 5 | Roles de treino e avaliação | DEC-03: 1 role para tudo | Seção 2.8: role de treino sem acesso a `eval/` | ajustar decisão |
| 6 | Template x refactor in-place | DEC-11 e DEC-12 (fechadas): primeiro `ml-bundle-template`, depois importar | Seção 2.6: evoluir `remote-sensing-crop-models` in-place (`src/cycle_crop_models_v2/`) | aberta (conflito grave) |
| 7 | Estrutura de pacotes e ferramentas | DEC-11: uv workspace, `mlops-core`, ruff, mypy, pytest, `uv.lock` | Plano cita `pyproject.toml` e Dockerfiles, sem uv/ruff/mypy | ajustar plano |
| 8 | Model Registry | DEC-10: aberta; recomendação B (1 grupo por produto); usuário escolheu A sem certeza | Seção 2.8: 1 grupo por estágio (A e B) | aberta (3 respostas diferentes) |
| 9 | MLflow | DEC-09 (fechada): MLflow gerenciado em np, experimentos `<escopo>/<modelo>/<tema>` | Não citado; experimentos só em `experiments/<id>/` no S3 | ajustar plano |
| 10 | Pesos do modelo | DEC-13: aberto (imagem ou S3) | Fase 6 e 2.8: release com `ModelDataUrl` no S3 | ajustar decisão |
| 11 | Promoção para produção | DEC-15 (fechada): PR no `tfvars` com `sagemaker_model_image_uri`; automação fora | Release aponta `ModelDataUrl`; fase 6 tem gates no CI | ajustar decisão ou plano |
| 12 | Automação dos gates | DEC-15 e backlog: automação adiada | Fase 6 e passos 7 e 8: CI dispara avaliação no SageMaker em todo PR | ajustar plano |
| 13 | Serving | DEC-13: batch, endpoint ou ambos; flags no Terraform; `predict()` único com adaptadores | Só Batch Transform (`serve.py`) | ajustar plano |
| 14 | Orquestração | DEC-16: fase 1 jobs manuais no Studio; fase 2 SageMaker Pipelines | Fase 12: Pipelines depois de estável | resolvida |
| 15 | Métricas e gabarito | DEC-14: aberta, validar com os DS | Seção 3.2 com pendências (margem, formato do solo, tolerância) | resolvida (plano lista as pendências) |
| 16 | Credencial da extração | DEC-08: credencial GCP em SSM ou Secrets Manager, a decidir | Plano cita só a chave do GEE em `/carboncloud/gee` | aberta |
| 17 | Nomes de experimento | DEC-09: `<escopo>/<modelo>/<tema>` | Plano usa `experiments/<id>/` | ajustar plano |
| 18 | Ambiente de exemplo | Nada decidido | Não existe no plano | resolvida (exemplo em `examples/`, fora do prefixo de produção) |

## Detalhe

### 1. Prefixo S3 de produção: resolvida
- Decisão: `s3://carboncloud-np-use1-ml/remote-sensing/carboncloud-model-crop-cycle/<tipo>/<estágio>/<versão>/` (DEC-08).
- Plano: atualizado nesta rodada (seção 2.8 e exemplos).
- Antes havia três prefixos diferentes: `cycle-crop-models/` (plano), `datasets/<modelo>/vN/` sem raiz (DEC-08 antiga) e `rs/cycle-crop/` (conversa).

### 3. Origem dos rótulos: aberta
- DEC-08 diz que o snapshot vem do BigQuery e vira Parquet no S3, uma vez por versão.
- O plano (seção 2.8, passo 2 e tabela de prefixos) diz que o DS faz upload em `labels/<nome>/<versão>/`.
- Decidir: quem produz o snapshot (Airflow do DataOps, Processing Job ou o DS) e se `labels/` continua existindo como etapa separada.

### 4. Manifesto: ajustar plano
- DEC-08 exige: URI, VersionId, SHA256, hash do SQL usado, horário do snapshot, linhas.
- Plano: só diz "manifesto", sem campos.
- Exemplo já implementado: `manifest.json` do exemplo tem hash de `train`, `val` e `eval`. Faltam VersionId e hash do SQL, que só existem com a extração real.

### 5. Roles de treino e avaliação: ajustar decisão
- DEC-03: 1 bucket, 1 role de execução, sem IAM por escopo.
- Plano (passo 6): role de treino não acessa `eval/`. Isso exige pelo menos 2 roles de job (`ml-training-role` com `Deny` em `*/eval/*` e `ml-eval-role` com leitura em `*/eval/*`).
- Decidir se DEC-03 ganha uma exceção para o `eval/` ou se o plano aceita a proteção só por convenção.

### 6. Template x refactor in-place: conflito grave
- DEC-11 e DEC-12 (fechadas): criar `ml-bundle-template` primeiro, com uv, `mlops-core`, componentes e bundles; depois importar `remote-sensing-crop-models`.
- Plano (seção 2.6): evoluir `remote-sensing-crop-models` in-place, com `src/cycle_crop_models_v2/` e pastas `contracts/`, `training/`, `model_families/`, `postprocess/`.
- São dois caminhos diferentes para o mesmo código. Precisa de decisão do time antes da Fase 1 do plano.
- Sugestão já discutida: o `cycle-crop` evolui in-place (caso em produção, menor risco); o template absorve as boas ideias para os próximos modelos. Isso exige mudar DEC-12.

### 7. Estrutura de pacotes e ferramentas: ajustar plano
- DEC-11: uv (`uv.lock`, `uv sync --frozen`), Python 3.11, src-layout, workspace uv, `mlops-core`, ruff, mypy, pytest.
- Plano: `pyproject.toml` e Dockerfiles, sem falar em uv, ruff ou mypy.
- Ajuste: incluir essas ferramentas na seção 2.6 e nas fases 1 a 3.

### 8. Model Registry: aberta
- DEC-10 tem três respostas: opção A (grupo por componente, escolhida pelo usuário sem certeza), opção B (grupo por produto, recomendação revisada) e o plano (um grupo por estágio treinável, A e B).
- Decidir uma das três. O plano só deve ser ajustado depois.

### 9. MLflow: ajustar plano
- DEC-09 (fechada): MLflow gerenciado compartilhado em np, tamanho Small.
- Plano: não menciona MLflow. Os experimentos ficam só em `experiments/<id>/` no S3.
- Proposta: o treino e a avaliação continuam gravando no S3 e também logam params, seed e métricas no MLflow.

### 10. Pesos do modelo: ajustar decisão
- DEC-13 deixa aberto se os pesos ficam na imagem ou em `model.tar.gz` no S3.
- Plano assume S3 (release com `ModelDataUrl`, fase 6).
- A recomendação de DEC-13 já era S3. Decidir formalmente e registrar.

### 11 e 12. Promoção e gates: ajustar decisão ou plano
- DEC-15 (fechada): aprovação humana, sem automação. Promoção por PR no `tfvars` com `sagemaker_model_image_uri`.
- Plano: release aponta `ModelDataUrl` (não a imagem), e a fase 6 e os passos 7 e 8 colocam gates automáticos no CI disparando o Processing Job de avaliação em todo PR.
- Decidir: a promoção muda para `ModelDataUrl` (ajustar DEC-15) ou continua sendo a imagem. Os gates no CI ficam para depois (backlog) ou entram já (ajustar plano).

### 13. Serving: ajustar plano
- DEC-13 pede suporte a batch, endpoint ou os dois, com flags no Terraform e um `predict()` com adaptadores `batch` e `online`.
- Plano só tem Batch Transform (`serve.py`).
- A decisão já diz que o Cycle Crop tem tempo dominado pelo GEE, então real-time não serve; o candidato é o assíncrono. O plano precisa refletir isso.

### 14. Orquestração: resolvida
- DEC-16: jobs manuais no Studio na fase 1; SageMaker Pipelines na fase 2; Airflow fora por ora.
- Plano: fase 12 (Pipelines depois de estável). Consistente.

### 15. Métricas e gabarito: resolvida
- DEC-14 aberta. Plano lista as pendências na seção 3.2. Consistente.

### 16. Credencial da extração: aberta
- DEC-08: credencial GCP fora do GitHub, em SSM ou Secrets Manager, a decidir.
- Plano: só cita a chave do GEE em `/carboncloud/gee`.

### 17. Nomes de experimento: ajustar plano
- DEC-09: `<escopo>/<modelo>/<tema>`.
- Plano: `experiments/<id>/`.
- Depende do item 9.

### 18. Ambiente de exemplo: resolvida
- Exemplo em `s3://carboncloud-np-use1-ml/examples/carboncloud-model-example/`, com o mesmo layout (`datasets/<estágio>/<versão>/`, `eval/<estágio>/<versão>/`) e fora do prefixo de produção.

## Pendências do exemplo (fora do relatório, mas relacionadas)

- Regeneração dos dados locais no novo layout (`artifacts/datasets/example/v1/`, `artifacts/eval/example/v1/`): bloqueada pelo auto-review nesta rodada. Depois de rodar, apagar `artifacts/datasets/v1` e `artifacts/eval/v1` antes do `aws s3 sync`, senão o layout antigo sobe junto.
- Link `training-mlops-plan-detalhado.md` no início do plano aponta para um arquivo que não existe.
