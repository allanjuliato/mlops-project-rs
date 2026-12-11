# Ciclo de vida do modelo → opções no SageMaker → evidência

Referência de estudo (2026-11-25). Não é decisão; decisões vão em `03-decisoes.md`.

| Etapa | Opções no SageMaker | Evidência que a etapa deixa |
|-------|---------------------|-----------------------------|
| Ingestão e preparo | S3 (+ versioning), Processing Job, Glue, Data Wrangler, Feature Store | Hash/versão do dataset, `manifest` de dados |
| Treino e avaliação | Training Job, Processing Job (avaliação), Experiments / MLflow | Params + seed, `metrics.json`, log do job |
| Registro e empacotamento | Model Registry (Model Package Group), ECR (imagem) | Versão com status de aprovação, tag da imagem |
| Deploy e operação | Batch Transform (nosso caso), endpoint real-time / async / serverless | Model + Transform Job no CloudTrail, `sagemaker_model_image_uri` |
| Monitoramento | Model Monitor (data/model quality), Processing Job próprio | Relatório de drift por tag |
| Gatilho de retreino e promoção | EventBridge + SageMaker Pipelines, aprovação no Registry, GitHub Actions | Execução do pipeline + quem aprovou |

## Scripts de um projeto de modelo

| Script | Papel | Equivalente SageMaker |
|--------|-------|----------------------|
| `load_data` | Lê o dado bruto, sem transformar | Entrada do Processing/Training (`/opt/ml/input/data`) |
| `preprocess_data` | Limpa, filtra, divide treino/validação/teste, ajusta scaler só no treino | Processing Job |
| `engineer_features` | Deriva features (NDVI suavizado, estatísticas) | Processing Job (mesmo código do inferência) |
| `train_model` | Define o modelo, recebe hiperparâmetros + seed, treina, salva em `/opt/ml/model` | Training Job (entrypoint) |
| `evaluate_model` | Mede no conjunto de teste/referência, escreve `metrics.json`, decide gate | Processing Job + Condition step |
