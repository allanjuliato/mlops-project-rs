# Backlog

Ideias adiadas (não estão nos planos ativos).

- SageMaker Pipelines (treino → eval → registro) quando o fluxo manual no Studio estabilizar.
- Apply automático do `sagemaker_model_image_uri` (o gancho manual já é escopo; a automação não).
- Domínio Studio em `prd`.
- MLflow gerenciado, se o manifesto no S3 + Registry ficar curto para comparar runs.
- Model Package Group separado por família, se o ritmo de treino de ciclo, cultura, solo e harmonização divergir.
- HPO, spot training, Feature Store.
- Endpoints real-time.
- Drift contínuo sobre a saída de produção do batch (o primeiro passo é o conjunto de referência fixo).
