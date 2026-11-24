# Versão do Cycle Crop até o batch

A tag da imagem é a versão que o Transform executa. O manifesto diz quais pesos entraram e quanto cada família acertou no conjunto de referência.

```mermaid
flowchart LR
  A[Studio treina uma família] --> B[S3 runs + metrics.json]
  B --> C[Manifesto do bundle]
  C --> D[Build da imagem ECR tag]
  D --> E[sagemaker_model_image_uri]
  E --> F[aws_sagemaker_model]
  F --> G[put_job Transform]
```

Famílias no mesmo bundle: harmonização, ciclo, cultura, solo.

Comparar v2 e v3 = ler `drift/reports/<tag>/metrics.json` das duas tags, não só o digest da imagem.
