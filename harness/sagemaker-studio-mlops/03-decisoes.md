# Decisões vigentes

ID canônico: `DEC-xx`. Os antigos D1–D8 foram absorvidos (coluna "Antes").

Status: `fechada` (decidida) · `parcial` (direção decidida, detalhe aberto) · `aberta` (ainda sem decisão).

| ID | Tema | Decisão vigente | Status | Antes |
|----|------|-----------------|--------|-------|
| DEC-01 | Produto de Studio | SageMaker AI Studio (`aws_sagemaker_domain`), Terraform nativo. Não usar SageMaker Unified Studio / DataZone (modelo do `baiflow`). Reconfirmada em 2026-12-08: o dado de vocês fica em BigQuery e S3 gerenciado por Airflow e dbt, sem lakehouse AWS; o Unified não traz ganho de dados e a dependência de acesso (atribuição no Identity Center) é a mesma nos dois. Revisitar se o time crescer ou precisar de projetos com separação de acesso. | fechada | — |
| DEC-02 | Domínios | 1 domínio por ambiente, criado só em `np`. Sem domínio em `prd`. | fechada | — |
| DEC-03 | Bucket e IAM | 1 bucket único de ML (`carboncloud-np-use1-ml`) e 1 role de execução; os 3 DS acessam tudo. Sem IAM por escopo hoje. Prefixo `<escopo>/<modelo>/...`. | fechada | D5 |
| DEC-04 | Stack Terraform | Stack própria em `carboncloud-infrastructure`, `environments/np/03-ml-platform/`, separada de `03-rs-delivery`. | fechada | D1 |
| DEC-05 | Login | Revisada em 2026-12-08: `auth_mode = IAM` (não SSO). Usuários entram com o login SSO da conta np (já atribuído) e abrem o Studio pelo console (Open Studio no user profile). Motivo: a aplicação do Identity Center que o SSO cria exige atribuição feita por admin da conta `910988655505`, sem acesso nosso. Profiles são só slugs em `studio_users`. Domínio recriado. | fechada (revisada) | D3 |
| DEC-06 | Rede | Studio em VPC privada (`VPCOnly`), sem VPC nova e sem VPC secundária nova. Duas subnets `/20` de ML dentro do `100.64.0.0/16` já associado: `100.64.32.0/20` (AZ a) e `100.64.48.0/20` (AZ b). Subnets primárias ficam fora. Exige emendar o ADR `adr-eks-secondary-subnets.md`. | fechada; código feito em `carboncloud-infrastructure` (não aplicado, falta `plan` com AWS válida) | D4 |
| DEC-07 | Spaces e GitHub | Space JupyterLab privado por DS, instância pequena, desligamento automático por inatividade. Treino pesado sempre via Training Job. Integração com GitHub a definir. | parcial | — |
| DEC-08 | Versionamento de dados | Prefixo de produção: `s3://carboncloud-np-use1-ml/remote-sensing/carboncloud-model-crop-cycle/<tipo>/<estágio>/<versão>/`, com `<tipo>` em `datasets`, `eval`, `models`, `experiments`, `releases` e `<estágio>` em `cycle_crop` (depois `soil`). Datasets e eval são imutáveis por versão (`<versão>`, ex.: `2027-01-v1`). Eval é gravado uma vez. Manifesto com URI, VersionId e SHA256 de todos os arquivos (train, val e eval). Exemplos e testes ficam em `s3://carboncloud-np-use1-ml/examples/` e nunca no prefixo de produção. Sem DVC e sem DagsHub. Origem BigQuery a definir: a cópia para Parquet fica com a extração. | fechada | — |
| DEC-09 | MLflow | 1 servidor MLflow gerenciado, compartilhado, em np (tamanho Small). Experimentos nomeados `<escopo>/<modelo>/<tema>`. | fechada | — |
| DEC-10 | Model Registry | Estrutura dos Model Package Groups (por produto ou por componente). | aberta | — |
| DEC-11 | Template | Repo `ml-bundle-template` criado aqui para validação; depois o usuário cria o repo template oficial e linka. Padrão: uv (`uv.lock`, `uv sync --frozen`), Python 3.11, código em inglês, src-layout, workspace uv, pacote `mlops-core` (logging central, seed única, manifesto, S3/MLflow), componentes + bundles + `rules/`, ruff + mypy + pytest. | fechada | — |
| DEC-12 | Treino do Cycle Crop | Template primeiro; depois importar `remote-sensing-crop-models`, trazendo o treino para dentro. Depende de achar onde o treino vive hoje. | fechada | — |
| DEC-13 | Serving | A estrutura precisa servir batch Transform, endpoint ou os dois, conforme o modelo. Pesos na imagem ou em `model.tar.gz` no S3: aberto. | parcial | D6 |
| DEC-14 | Métricas e drift | Proposta: gabarito congelado em S3, métricas por família + ponta a ponta, comparação com a campeã. A validar com os DS. | aberta | D7 |
| DEC-15 | Promoção | Aprovação humana, sem automação hoje. Tag/versão aprovada entra em `sagemaker_model_image_uri` por PR no `tfvars`. | fechada | D8 |
| DEC-16 | Orquestração | Fase 1: jobs disparados pelo DS no Studio. Fase 2: SageMaker Pipelines. Airflow fora por ora. | fechada | — |
| DEC-17 | Onde vive cada coisa | Harness neste repo; IaC em `carboncloud-infrastructure`; template dentro deste repo por ora; código do modelo em `remote-sensing-crop-models` até a migração. | fechada | D2 |
| DEC-18 | np → prd | Studio só em np; prd só serve. Construir uma vez e promover o mesmo artefato (digest). A confirmar se np e prd são contas separadas. | parcial | — |
| DEC-19 | Primeiro passo | Primeiro passo de infra é o domínio SageMaker Studio em np para os 3 DS, seguindo `plans/P01-dominio-studio-np.md`. As fases 0 a 2 do plano de treino (testes golden, contratos) rodam em paralelo, sem infra. | fechada | — |
| DEC-20 | Endpoints VPC | Não criar endpoints de interface VPC (`sagemaker.api`, `runtime`, `studio`, `sts`, `logs`, `ecr`) agora; volume baixo e saída via TGW. Testar conectividade de dentro do Studio com `artifacts/test-studio-endpoints.sh` assim que subir e reavaliar se houver bloqueio ou custo relevante. | fechada | — |

## Em aberto — registro para não perder

### DEC-03 — bucket
- Decidido: 1 bucket, 1 role, sem IAM por escopo (3 DS com acesso total).
- A confirmar: nome `carboncloud-np-use1-ml` e prefixo `<escopo>/<modelo>/` (datasets, runs, bundles, drift). Mesmo com 1 bucket, o prefixo evita migração futura.
- Gatilho para rever: mais DS ou escopos com dados que não devem ser compartilhados.

### DEC-04 — nome da stack
- Número a definir: `02` ou `03`. Descartado `06`, que não segue a ordem da camada.
- Recomendação `03-ml-platform`: é uma carga de trabalho, como `03-rs-delivery`, e depende só de `01-network`. O `02` no README do infra é a camada do cluster EKS; usar `02` sugere uma dependência que não existe.
- Colisões de número já existem (`02-api-gateway`/`02-cluster`, `03-cluster-config`/`03-rs-delivery`). O `deploy.yml` aceita qualquer diretório sob `environments/np|prd/`.
- A stack só depende de `01-network` (endpoints).

### DEC-05 — SSO
- Fluxo: usuários no Identity Center → domínio com `auth_mode = SSO` → um user profile por DS (`single_sign_on_user_value` = e-mail) → DS entra pelo portal AWS.
- O modo de autenticação geralmente não muda depois (recriar o domínio).
- A confirmar com quem administra identidade: Identity Center em `us-east-1`, conta np na mesma organização. A instância do Identity Center é `ssoins-72236b892ddcaa4a`, identity store `d-906787179d`, e pertence à conta `910988655505` (`OwnerAccountId`, confirmado em `sso-admin list-instances`). Ela é compartilhada pela organização: a conta np (`420021022124`) e a do `baiflow` (`888453254797`) são contas-membro que usam o mesmo identity store.
- Mapeamento decidido: lista de e-mails no `tfvars`, como o `baiflow` (`teams.<x>.members`, em `terraform/_dev.tfvars` e `variables.tf`). O baiflow resolve cada e-mail com `data "aws_identitystore_user"` (`UserName`) no identity store e passa a lista ao domínio (`DomainMembers`, `datazone-domain.tf` linha 48).
- No nosso caso, cada e-mail vira um `aws_sagemaker_user_profile` com `single_sign_on_user_identifier = "UserName"`. A validar no provider antes do apply.
- O `identity_store_id` do baiflow (`d-906787179d`) é da conta dele (888453254797). A conta np tem o seu, a confirmar.
- Grupo do Identity Center fica como evolução futura.
  dei
### DEC-06 — subnet
- Opções: (a) subnets primárias das Lambdas (`subnet-0a5e643db353811da`, `subnet-0240166c9640c4660`); (b) subnets secundárias de pod (`modules/subnets`, `100.64.0.0/16`, /20, AZs a/b); (c) subnets dedicadas via Service Catalog `vpc-add-unreserved-cidr`.
- Contra (b): foram criadas para pods do EKS (competição por IP); faixa "unreserved", normalmente não roteável pela rede corporativa; o módulo só cria a subnet, a rota de saída não está nele.
- Atualização: a subnet primária tem pouco IP livre, e a subnet de pod não é usada.
- Base no repo: `docs/adr-eks-secondary-subnets.md` decidiu que as subnets secundárias são reservadas para pods, e que as primárias são um `/24` dividido em quatro `/26`. O VPC CNI usa custom networking (`ENIConfig`, `AWS_VPC_K8S_CNI_CUSTOM_NETWORK_CFG=true`) e prefix delegation (`ENABLE_PREFIX_DELEGATION=true`, em `modules/addons-core-before-nodes/main.tf`).
- Motivos para descartar (b), subnet de pod:
  - Competição por IP com os pods do EKS. Studio, espaços e Training Jobs criam ENIs na subnet. Se faltar IP, o escalonamento de pods de produção falha. Um workload de ML pode derrubar o cluster.
  - A subnet é gerida pela camada de rede do EKS. Mudança ou compartilhamento acopla o ciclo de vida do ML à rede do cluster.
  - A tabela de rota dessas subnets é compartilhada com o endpoint S3 do `modules/vpc-endpoints`. A saída para internet (GitHub, PyPI, BigQuery, GEE) precisa estar confirmada nela. Não consegui ler a rota (SSO expirado).
  - Faixa `100.64.0.0/10` (CGNAT, "unreserved"). Pode não ser roteável pela rede corporativa.
- Decisão do usuário (2026-12-08): opção A. As subnets de ML são as próximas duas `/20` da `/16` já associada, contíguas às de pod. Deixa `100.64.32.0/19` para ML crescer e `100.64.64.0/18` em diante livre. Só np (DEC-02).
- Implementado (2026-12-08, sem apply) em `carboncloud-infrastructure`:
  - `modules/subnets`: nova variável `tag_as_pod_secondary` (default `true`, sem mudança para pods).
  - `environments/np/01-network`: `module "ml_subnets"` (`name_prefix = ml-subnet`, `tag_as_pod_secondary = false`, tag `networking.carboncloud/usage = ml`), variável `ml_subnets_cidr_block`, outputs `ml_subnet_ids` e `ml_subnets`, ML incluídas em `route_table_subnet_ids` do `vpc_endpoints`.
  - ADR `docs/adr-eks-secondary-subnets.md`: emenda de 2026-12-08 com as regras.
  - Validado com `terraform validate` numa cópia em `/tmp`. Falta `terraform plan` com AWS válida e `describe-subnets` para confirmar que os CIDRs estão livres.
- Condições técnicas (já refletidas no código acima):
  - ENIConfig é um objeto por AZ (nome = AZ). Uma AZ só pode ter uma subnet de pod. Por isso as subnets de ML **não entram** no output `subnets` / `subnet_ids` de `module.pod_subnets`, que alimenta o `pod_subnets` do ENIConfig.
  - Criar as subnets de ML como uma segunda instância de `modules/subnets`, com outputs próprios.
  - O endpoint S3 Gateway usa `route_table_subnet_ids = concat(endpoint_subnet_ids, module.pod_subnets.subnet_ids)`. As subnets de ML precisam entrar nessa lista para ter rota para S3 sem NAT.
  - Confirmar no AWS (`describe-subnets`) que os blocos `100.64.32.0/20` e `100.64.48.0/20` estão livres. O IaC mostra só os dois `/20` atuais, mas algo pode ter sido criado fora do Terraform.
  - Rota de saída (NAT) da tabela nova: igual à das subnets de pod. Confirmar.
- ADR a emendar: a seção "Decisão final" hoje diz que as subnets secundárias são reservadas para pods. A emenda deve dizer que a `/16` secundária é do EKS, e que subnets de ML ocupam faixas livres dela, separadas das de pod.
- Recomendação anterior (c), dedicadas via Service Catalog, fica como alternativa caso a faixa deixe de ser suficiente. O README do infra diz que as subnets de pod são pedidas pelo produto `vpc-add-unreserved-cidr`. Esse mesmo produto serve para subnets de ML, com rota própria e dimensionamento para Studio e Training Jobs.
- (a) primárias: só se a contagem de IP livre permitir, após verificar com `describe-subnets`.
- A verificar: `AvailableIpAddressCount` e tabela de rotas (NAT) das subnets. Saída precisa cobrir GitHub, PyPI/uv, BigQuery e GEE.
- Endpoints a criar em `01-network`: `sagemaker.api`, `sagemaker.runtime`, Studio/notebook, `sts`, `logs`, `ecr.api`, `ecr.dkr`.

### DEC-07 — GitHub
- DS ↔ GitHub (clone/push no space): exige saída para `github.com` da VPC; cada DS com identidade própria (token pessoal ou `gh auth login`), sem token compartilhado.
- GitHub ↔ AWS (CI/CD): padrão do infra já é OIDC (`deploy.yml`, `role-to-assume: secrets.AWS_ROLE_ARN`, runners self-hosted). Repos de modelo seguem o mesmo padrão com role de privilégio mínimo.
- O `baiflow` faz mais pesado (Terraform `github` provider cria repos por template, injeta secrets, CodePipeline/CodeBuild). Não replicar por ora.

### DEC-08 — dataset no BigQuery
- Recomendação: copiar snapshot para S3 em Parquet, 1 vez por versão do dataset. SQL no git; manifesto com hash do SQL, horário do snapshot, linhas, SHA256, VersionId.
- Motivos: BigQuery muda (time travel curto); evita credencial GCP e saída para o Google em todo treino.
- Custo: egress GCP → S3 depende do tamanho.
- `baiflow`: sem BigQuery/GCP; dados no lakehouse AWS (Glue, Redshift Serverless, S3) com S3 Versioning ligado, sem manifesto/hash.
- A decidir: quem roda a cópia e como guardar a credencial GCP (SSM/Secrets Manager, como o GEE).

### DEC-10 — Model Registry
- Opção A: grupo por componente (`rs-cycle-crop--dates`, `--crop`, `--soil`, `--harmonization`) + grupo do bundle.
- Opção B: 1 grupo por produto (`rs-cycle-crop`); cada versão é o bundle, métricas por família anexadas; componentes ficam como runs no MLflow.
- Usuário escolheu A sem ter certeza do entendimento. Recomendação revista: B para começar (3 DS; a unidade promovida é o bundle). Aguardando OK.

### DEC-13 — serving
- Requisito do usuário: alguns modelos viram API de resposta rápida, outros batch com muitos dados simultâneos, outros os dois.
- Desenho proposto: `predict()` único + adaptadores `batch` e `online`; manifesto lista os modos; flags no Terraform (`enable_batch`, `enable_realtime`, `enable_async`); mesmo `aws_sagemaker_model` serve Transform e endpoint.
- Cycle Crop: tempo dominado pelo download do GEE (minutos). Real-time (≈60 s) não serve; candidato a "API por talhão" é o assíncrono (até ≈1 h, pode escalar a zero).
- Aberto: pesos na imagem (hoje) ou `model.tar.gz` no S3 (recomendado para vários modelos, sem rebuild de imagem).

### DEC-14 — métricas e drift (levar aos DS)
- Que decisão o modelo apoia? Qual erro custa mais?
- De onde vem o gabarito? Qual a tolerância em dias?
- Quanto uma família pode piorar sem bloquear a promoção?
- Quando o drift vira alerta?
- Proposta de base: RMSE/MAE (harmonização, datas), F1 por classe (cultura, solo), ponta a ponta incluindo heurísticas (`cycle_refinement`).

### DEC-15 — portões de aprovação (detalhe)
- Dois portões naturais, ambos humanos: status no Model Registry (qualidade, líder dos DS) e revisão do PR no `tfvars` (deploy, MLOps). Automação segue no backlog.

### DEC-18 — np → prd
- Hoje o prd não tem `03-rs-delivery`.
- Se np e prd forem contas separadas: pull de ECR entre contas (ou replicação) e cópia do artefato no S3.

## Changelog

- 2026-11-17 — harness aberto; nenhuma decisão ainda.
- 2026-11-17 — D1 e D2: IaC no repo de infra, stack separada do delivery; este repo fica no harness.
- 2026-11-17 — D3–D8: SSO, VPC existente, bucket de ML, uma imagem como versão do batch, métricas no manifesto, promoção via `sagemaker_model_image_uri`.
- 2026-11-26 — IDs migrados para `DEC-xx`; D1→DEC-04, D2→DEC-17, D3→DEC-05, D4→DEC-06, D5→DEC-03, D6→DEC-13, D7→DEC-14, D8→DEC-15.
- 2026-11-26 — Fechadas: DEC-01 (A), DEC-02 (A), DEC-09 (A), DEC-11, DEC-12 (A), DEC-15, DEC-16 (A), DEC-17.
- 2026-11-26 — Parciais: DEC-03 (1 bucket, sem IAM por escopo), DEC-04, DEC-05, DEC-06 (VPC privada), DEC-07 (Opção A), DEC-08 (aceita, BigQuery aberto), DEC-13 (batch/endpoint/ambos), DEC-18.
- 2026-11-26 — Abertas: DEC-10 (recomendação revista para grupo por produto) e DEC-14 (a validar com os DS).
- 2026-12-08 — DEC-19 fechada: primeiro passo é o domínio do Studio em np (P01). Bloqueios: SSO, subnet, login AWS expirado.
- 2026-12-09 — DEC-08 fechada: prefixo de produção `remote-sensing/carboncloud-model-crop-cycle/<tipo>/<estágio>/<versão>/`; exemplo fica em `examples/`.
