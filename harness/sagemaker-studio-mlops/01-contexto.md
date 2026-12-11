# Contexto — requisitos

## Problema

O Cycle Crop que já roda em batch Transform (`environments/np/03-rs-delivery`, imagem ECR `carboncloud-cycle-crop-batch`) precisa de um ambiente de treino e de uma versão rastreável. Cada versão tem de dizer quanto acertou (v2 vs v3) e carregar dados de drift. A versão aprovada é a imagem que o Transform executa.

O produto é um pipeline de quatro famílias de peso na mesma imagem:

- harmonização S2/L8/L9 (`.joblib`)
- ciclo / data de plantio e colheita (`.h5`)
- classificação de cultura (`.h5`)
- manejo de solo (`.joblib`)

Código e bake da imagem: `/home/dnyyd/remote-sensing-crop-models` (`Dockerfile.sagemaker` copia `s2l8l9_model/` e `models/` para `/opt/ml/model`).

## Atores / consumidores

- Time de Ciência de Dados (3 DS hoje): exploração e treino no Studio, via SSO. Acesso total ao bucket de ML (DEC-03).
- Cloud / MLOps / DevOps (você): domínio, IAM, bucket, registry e a troca da imagem que o batch usa.

## Escopo

Em np:

- Studio para exploração e treino desse pipeline.
- Bucket S3 próprio para dataset rotulado, runs, manifesto do bundle e relatórios de acurácia/drift.
- Uma versão de produto = uma tag da imagem ECR, com manifesto das quatro famílias e as métricas de cada uma (quanto a v2 acertou, quanto a v3 acertou).
- Essa tag aprovada vira `sagemaker_model_image_uri` do `aws_sagemaker_model` que o `put_job` já usa.

IaC em `/home/dnyyd/carboncloud-infrastructure/`, stack nova. Este repositório guarda o harness.

## Não-escopo

- Reescrever o fluxo de `put_job` (SQS, EventBridge, teto de jobs). A troca de versão é a imagem do Model que já existe.
- Implementar endpoints para o Cycle Crop agora. A estrutura do template deve suportar batch, endpoint ou ambos (DEC-13).
- Feature Store, Canvas, SageMaker Unified Studio / DataZone (DEC-01), Model Monitor de endpoint.
- Domínio Studio em prd (DEC-02).
- Orquestração de treino no Airflow do EKS.
- SageMaker Pipelines e apply automático do tfvars (ver `backlog.md`).

## Restrições

- Terraform deste ambiente fica em `carboncloud-infrastructure`.
- Padrão do repo: `np` / `prd`, `us-east-1`, bucket `carboncloud-<env>-use1-<project>`.
- Studio entra na VPC já usada pelo np: `vpc-03071253df7268e29`, modo `VPCOnly`. Sem VPC nova. Qual subnet usar está em aberto (DEC-06).
- Escala prevista: vários modelos por escopo (`remote-sensing` hoje) e vários escopos no futuro. 1 domínio e 1 bucket por ambiente; modelos e escopos se separam por prefixo, repo e Model Package Group.
- Dataset de treino hoje no BigQuery; a estratégia de cópia para o S3 está em aberto (DEC-08).
- Login do Studio por SSO (IAM Identity Center).
- A role `cycle-crop-transform` continua sendo a do batch. O Studio tem role própria.
- Pesos hoje são assados na imagem (gitignored). A tag da imagem é a unidade que o Transform sabe executar.

## Sucesso (aceite de negócio / produto)

- Cientista entra no Studio por SSO, treina uma família e deixa métrica no S3.
- Dá para ler, lado a lado, quanto a imagem v2 e a v3 acertaram, por família e no bundle.
- Há um conjunto de referência em S3 para repetir essa comparação (drift / acurácia).
- A tag aprovada é a que o batch Transform do Cycle Crop passa a executar, pelo `sagemaker_model_image_uri` já existente.
