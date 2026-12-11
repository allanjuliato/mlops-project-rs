# Backlog

Ideias adiadas (não estão nos planos ativos).

- SageMaker Pipelines (treino → eval → registro) quando o fluxo manual no Studio estabilizar (DEC-16, fase 2).
- Apply automático do `sagemaker_model_image_uri` / PR automático no infra ao aprovar no Registry (DEC-15).
- Domínio Studio em `prd`.
- MLflow serverless ou outro tamanho, se o custo do servidor Small pesar.
- Model Package Group separado por família, se o ritmo de treino de ciclo, cultura, solo e harmonização divergir (DEC-10).
- HPO, spot training, Feature Store.
- Endpoint assíncrono por talhão para o Cycle Crop (DEC-13): depende de tirar o GEE do caminho crítico ou aceitar minutos por resposta.
- Pesos em `model.tar.gz` no S3 com imagem genérica só de código (se não entrar já na DEC-13).
- Drift contínuo sobre a saída de produção do batch (o primeiro passo é o conjunto de referência fixo).
- Separar buckets e IAM por escopo quando houver mais DS ou escopos com dado restrito (DEC-03).
- Orquestração via Airflow do DataOps disparando o SageMaker Pipeline, se o retreino passar a depender de DAGs de dados (DEC-16).
- Automatizar clone/credencial de GitHub nos spaces (DEC-07).
- Definir fluxo de extração BigQuery → S3 (DEC-08): dar liberdade ao DS para explorar e capturar dados no BQ, mas gravar snapshots imutáveis versionados no S3 (`datasets/<versão>/` com `manifest.json` + `eval/<versão>/`) via job de extração (Airflow/DataOps ou SageMaker Processing Job), sem nunca subir dados no GitHub.
- Refatoração do `remote-sensing-crop-models` (achados da revisão): treino versionado e com seed, config separada de treino/inferência, `uv.lock` na imagem, módulos grandes, duplicação em `download_and_adjust_time_series`, `predict` por linha, hints, logging central, saída em Parquet em vez de pickle, limiares das heurísticas em config.
