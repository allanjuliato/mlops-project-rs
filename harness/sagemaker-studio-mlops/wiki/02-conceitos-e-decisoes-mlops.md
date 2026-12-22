# Conceitos e Decisões do Fluxo MLOps (Resumo)

Resumo dos principais tópicos fechados na definição do template de produção (`carboncloud-model-example`) em `np`.

## 1. Por que automatizar treino e extração (em vez de rodar no PC ou Studio)

- **Exploração** em notebook é manual.
- **Candidato a produção** roda via **GitHub Actions (OIDC) → SageMaker Jobs** para garantir:
  - **Rastreabilidade:** qual commit/imagem, qual config YAML e qual versão de dataset geraram cada `model.tar.gz`.
  - **Segurança:** o DS não precisa de permissão de escrita em produção; quem dispara é a role OIDC do CI.
  - **Reprodutibilidade:** qualquer pessoa do time reexecuta o treino com um clique.

## 2. SageMaker Processing Job vs. Training Job

- **Processing Job:** máquina temporária gerenciada pela AWS para rodar qualquer script que não seja treino, usando a imagem do ECR. Baixa entradas do S3 em `/opt/ml/processing/input`, executa o comando (ex.: `extract` ou `evaluate`), sobe `/opt/ml/processing/output` para o S3 e desliga.
- **Training Job:** especializado em treinar e empacotar `/opt/ml/model` automaticamente em `model.tar.gz`.

## 3. Caminho enxuto (GitHub Actions) vs. SageMaker Pipelines

- **Escolha para v1:** caminho enxuto — workflows no GitHub Actions (`workflow_dispatch`) chamando Processing Job e Training Job via Python/CLI.
- **Motivo:** SageMaker Pipelines exige DSL própria (`sagemaker.workflow`), IAM extra e validação remota no `upsert`. O caminho enxuto entrega o mesmo resultado com menos complexidade de manutenção para o time.

## 4. MLflow na v1

- **Decisão:** incluir **MLflow** já na primeira versão para centralizar parâmetros, métricas de treino/avaliação, comparação entre versões e dashboard para os DS.

## 5. `manifest.json` e layout de dados (DEC-08)

Gerado **automaticamente** pelo código de extração no S3 (em `datasets/<estágio>/<versão>/manifest.json`). Contém:

- **Classes:** rótulos que o modelo pode prever (ex.: `Soybeans`, `Corn`, `Other`), garantindo consistência entre treino, validação e inferência.
- **Contagem de linhas (`rows`):** quantidade de registros em `train`, `val` e `eval` para sanidade e auditoria.
- **Splits:**
  - `train`: usado para o modelo aprender os pesos.
  - `val`: usado durante o desenvolvimento para comparar hiperparâmetros e detectar overfitting.
  - `eval`: holdout congelado que o treino **nunca vê**.
- **Integridade:** `sha256` (e `VersionId` no S3 versionado) de cada arquivo.

## 6. Garantias do `eval`

- Criado uma única vez junto com a extração daquela `dataset_version`.
- **Todas as versões de modelo** treinadas sobre a mesma `dataset_version` usam o **mesmo `eval`** (régua fixa de comparação).
- Se o `eval` mudar (nova versão de dataset), é preciso reavaliar os modelos que se quer comparar contra o novo `eval`.
- **Proteção contra sobrescrita:** o código de extração deve recusar sobrescrever um `eval` já existente no S3, e o código de avaliação deve validar o `sha256` contra o `manifest.json` antes de rodar.

## 7. Linhagem ponta a ponta

A linhagem fica encadeada em três arquivos no S3 (além dos runs no MLflow):

1. `datasets/.../manifest.json` → origem, linhas e hashes dos dados.
2. `model_bundle.json` (dentro do `model.tar.gz`) → experimento, `dataset_version`, hiperparâmetros, seed e métricas de validação.
3. `releases/.../release.json` → `model.tar.gz`, `image_tag` do ECR e relatório do `eval` que passou no gate.

Por fim, o `terraform.tfvars` registra `model_image_tag` + `model_data_url` (DEC-15).

## 8. Conceitos de apoio

- **Hiperparâmetro:** configuração definida antes do treino que controla como o modelo aprende (ex.: `n_estimators`, `max_depth`, `seed`). O modelo não aprende isso sozinho.
- **`.joblib`:** formato binário usado para salvar o objeto do modelo já treinado (ex.: as árvores de decisão aprendidas pelo `RandomForestClassifier`). O `serve.py` carrega esse arquivo com `joblib.load()` para responder `/invocations` sem precisar treinar novamente. Só deve ser carregado de fontes confiáveis e com versão compatível do `scikit-learn` (garantida pela imagem única).
