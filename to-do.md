# to-do
- Criar um skill para criar linhas de estudo 
- Criar um linah de estudo para modelos unicos e modelos de cascata
- Criar um linha de estudo sobre training

## Próximo passo (DEC-19, plano em `harness/sagemaker-studio-mlops/plans/P01-dominio-studio-np.md`)
- Renovar login AWS: `aws sso login` (token SSO expirado; sem ele não há validação de subnet nem Terraform)
- Fechar DEC-05 e DEC-06 para liberar o domínio
- Confirmar permissão de `CreateDomain`
- Em paralelo (sem infra): fase 0 do `training-mlops-plan.md` (testes golden)

## Decisões a fechar (detalhe em `harness/sagemaker-studio-mlops/03-decisoes.md`)
- DEC-03: confirmar nome do bucket e prefixo `<escopo>/<modelo>/`
- DEC-04: fechada, `environments/np/03-ml-platform/`
- DEC-03: fechada, bucket `carboncloud-np-use1-ml`
- DEC-05: fechada, lista de e-mails no tfvars (mesmo padrão do baiflow); confirmar `identity_store_id` da np
- DEC-06: implementada em `carboncloud-infrastructure` (`environments/np/01-network`, `module "ml_subnets"`, ADR emendado). Falta: `aws sso login`, `describe-subnets` para confirmar CIDRs livres e `terraform plan` (sem apply)
- DEC-05: confirmar Identity Center (região, conta) e lista vs grupo
- DEC-06: escolher subnets (primárias, pod ou dedicadas)
- DEC-07: definir integração com GitHub
- DEC-08: definir cópia BigQuery → S3 e credencial GCP
- DEC-10: confirmar grupo por produto (recomendação revista)
- DEC-13: pesos na imagem ou no S3; adaptadores batch e online
- DEC-14: levar métricas e drift aos DS
- DEC-18: confirmar np → prd e se são contas separadas

## Verificar (leitura)
- IPs livres e rota de saída das subnets
- Identity Center no np
- Permissão de `CreateDomain`
- MLflow gerenciado: disponibilidade e custo
- Saída da VPC para GitHub, PyPI, BigQuery, GEE

## Perguntar aos DS
- Onde o treino do Cycle Crop vive hoje
- Métricas, tolerâncias e fonte do gabarito
- Quem tem credencial do BigQuery

## Criar
- Repo `ml-bundle-template` aqui (DEC-11), para validação
- Plano no harness (rascunho): P01 contrato e layout, P02 esqueleto do template, P03 exemplo modelo único, P04 exemplo cascata, P05 cola SageMaker, P06 importar o Cycle Crop, P07 infra
