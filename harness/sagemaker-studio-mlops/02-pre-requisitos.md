# Pré-requisitos

- Repo de IaC: `/home/dnyyd/carboncloud-infrastructure/` (`bayer-int/carboncloud-infrastructure`); Terraform 1.14.8; state por layer.
- Código do modelo e da imagem: `/home/dnyyd/remote-sensing-crop-models` (`Dockerfile.sagemaker`, `scripts/build-push-sagemaker.sh`, `docs/sagemaker-batch-transform.md`).
- Região `us-east-1`. Este ambiente começa em `np`.
- Inferência atual: `environments/np/03-rs-delivery/sagemaker.tf` — ECR `carboncloud-cycle-crop-batch`, role `cycle-crop-transform`, `aws_sagemaker_model` quando `sagemaker_model_image_uri` está setado. `put_job` usa esse ModelName.
- Famílias assadas na imagem: `s2l8l9_model/v0/*.joblib`, `models/planting_harvesting/`, `models/crop/`, `models/soil_management/`.
- Login Studio: SSO (IAM Identity Center). Falta o grupo/usuários que entram no domínio.
- Rede existente, sem VPC nova: `vpc-03071253df7268e29`; subnets `subnet-0a5e643db353811da` e `subnet-0240166c9640c4660` (`environments/np/01-network/terraform.tfvars`). Endpoints já criados: S3, SSM, Lambda. Studio VPC-only ainda pede endpoints de SageMaker, logs, ECR e STS.
- Bucket de uploads do delivery (`carboncloud-<env>-use1-rs-delivery-uploads`) segue só com payload de inferência. ML pede bucket novo, mesmo padrão de nome.
- GEE em runtime do batch: SSM `/carboncloud/gee`. Treino/avaliação usam dataset no S3.
- Não há domínio Studio, Model Package Group nem bucket de ML no Terraform.
- Permissão da conta para `CreateDomain` via Terraform (ou produto de Service Catalog) ainda não confirmada.
- Conjunto rotulado que serve de referência para comparar v2 e v3 ainda não está no S3.
