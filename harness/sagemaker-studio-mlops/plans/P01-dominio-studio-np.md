# P01 — Domínio SageMaker Studio em np

| Campo | Valor |
|-------|-------|
| Status | `draft` |
| Decisões | DEC-01 (SageMaker AI Studio), DEC-02 (1 domínio em np), DEC-03 (1 bucket, 1 role), DEC-04 (stack própria), DEC-05 (SSO), DEC-06 (rede), DEC-17 (IaC no infra) |
| Bloqueado por | DEC-05, DEC-06, permissão de `CreateDomain`, login AWS válido |
| Objetivo | Os 3 DS conseguem abrir o Studio em np, com SSO, dentro da VPC, e ler/gravar no bucket de ML |

## Por que é o primeiro passo

É o que o time de ciência precisa para começar. O plano de treino (`artifacts/training-mlops-plan.md`) depende dele a partir da fase 3 (Training Job). As fases 0 a 2 do plano de treino não dependem de infra e podem andar em paralelo.

## Pré-requisitos (antes de criar qualquer recurso)

1. **Login AWS válido.** Hoje `aws sts get-caller-identity` falha com "Token has expired". Rodar `aws sso login` com o profile np.
2. **Identity Center (DEC-05).** Confirmar a instância, que ela está em `us-east-1` e que a conta np pertence à mesma organização. Definir se os 3 DS entram por lista de usuários ou por grupo.
3. **Subnets (DEC-06, decidida: `100.64.32.0/20` e `100.64.48.0/20` dentro da `/16` já associada).** Antes de criar, confirmar que os blocos estão livres e que a rota de saída é a mesma das subnets de pod. Código já feito em `carboncloud-infrastructure` (`module "ml_subnets"` em `01-network`, ADR emendado; sem apply). Falta a verificação na AWS. Comandos:
   - `aws ec2 describe-subnets --subnet-ids subnet-0a5e643db353811da subnet-0240166c9640c4660 --query 'Subnets[].[SubnetId,CidrBlock,AvailableIpAddressCount]'`
   - `aws ec2 describe-route-tables --filters Name=association.subnet-id,Values=<id>`
   - Decidir entre subnets primárias, de pod (`100.64.0.0/16`) ou dedicadas.
4. **Permissão `CreateDomain`.** Confirmar que a role de quem aplica o Terraform pode criar domínio, role de execução e Identity Center.
5. **Permissão de criação de role de execução** para o domínio e para o Training Job (DEC-03 e fase 3 do plano de treino).

## Passos

| # | Passo | Depende de | Pronto quando |
|---|-------|-----------|---------------|
| 1 | Stack `environments/np/03-ml-platform/` com backend próprio (`carboncloud-np-use1-devops-terraform`, key nova) | 1 a 4 | `terraform init` e `plan` sem erro |
| 2 | ~~Endpoints VPC em `01-network`~~ **Adiado (DEC-20)** — saída via TGW; testar conectividade no passo 8 com `artifacts/test-studio-endpoints.sh` | — | Reavaliar se o teste falhar ou o tráfego crescer |
| 3 | Bucket `carboncloud-np-use1-ml` (versionamento, criptografia, bloqueio de acesso público, lifecycle) | 1 | Upload e leitura com a role de teste |
| 4 | Role de execução do domínio e role do DS, com acesso ao bucket de ML | 3 | Simulador de política OK |
| 5 | `aws_sagemaker_domain` (`auth_mode = SSO`, `app_network_access_type = VpcOnly`, subnets e SG escolhidos, role padrão) | 2, 4 | Domínio `InService` |
| 6 | `aws_sagemaker_user_profile` por DS, com `single_sign_on_user_value` | 5 | Cada DS entra pelo portal AWS e abre o Studio |
| 7 | Space JupyterLab privado por DS, instância pequena, desligamento automático por inatividade | 6 | Space abre, lê o bucket e roda `uv sync` |
| 8 | Smoke test: clonar repo, ler S3, buscar credencial GEE no SSM, subir Training Job de teste que grava no S3 | 7 | Os cinco passos passam |

## Fora deste plano

- MLflow gerenciado (DEC-09 fechada, mas a criação é outro plano).
- Domínio em `prd` (DEC-02).
- Integração GitHub nos spaces (DEC-07).
- Cópia do BigQuery para o S3 (DEC-08).

## Notas e mudanças

- Criado em 2026-12-08, a partir da conversa "primeiro passo é o domínio".
