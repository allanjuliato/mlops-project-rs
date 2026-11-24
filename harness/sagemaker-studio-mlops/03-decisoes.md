# Decisões vigentes

| ID | Decisão | Por quê (1 linha) |
|----|----------|-------------------|
| D1 | Terraform do ambiente MLOps fica em `carboncloud-infrastructure`, stack nova, separada de `03-rs-delivery`. | Delivery já é o batch; Studio e registry não entram nesse state. |
| D2 | Este harness é a conversa. Código de plataforma nasce no repo de infra; código do modelo continua em `remote-sensing-crop-models`. | Separa desenho, IaC e biblioteca. |
| D3 | Usuários do Studio entram por SSO (IAM Identity Center). | Definido pelo time. |
| D4 | O domínio usa a VPC `vpc-03071253df7268e29` e as subnets privadas já usadas pelas Lambdas. Sem VPC nova. | A rede np já existe; o que falta são endpoints. |
| D5 | Dataset, runs, manifesto e drift ficam num bucket S3 novo de ML, no padrão `carboncloud-np-use1-…`. | O bucket de uploads é payload de inferência. |
| D6 | A versão que o batch executa continua sendo uma tag única da imagem `carboncloud-cycle-crop-batch`, com as quatro famílias dentro. | O Transform chama um container; o pipeline é sequencial. |
| D7 | Métrica de v2 vs v3 e drift ficam no manifesto dessa tag (por família e do bundle), calculados num conjunto de referência no S3. | A tag sozinha não diz qual família mudou nem quanto acertou. |
| D8 | A tag aprovada entra em `sagemaker_model_image_uri` e o `aws_sagemaker_model` do `03-rs-delivery` passa a ser essa versão. | É o gancho que o `put_job` já usa. |

## Changelog

- 2026-11-17 — harness aberto; nenhuma decisão ainda.
- 2026-11-17 — D1 e D2: IaC no repo de infra, stack separada do delivery; este repo fica no harness.
- 2026-11-17 — D3–D8: SSO, VPC existente, bucket de ML, uma imagem como versão do batch, métricas no manifesto, promoção via `sagemaker_model_image_uri`.
