# Fluxo de Trabalho do Cientista de Dados (DS) — do Template à Produção

Este documento descreve o fluxo ponta a ponta que um DS segue ao criar e colocar um modelo em produção usando o template padrão (`carboncloud-model-example`), separando **exploração (manual)** de **candidato a produção (automatizado a partir do Git)**.

## Desenho do fluxo completo

```mermaid
flowchart TD
    subgraph EXP["1. Exploração (manual — Studio ou local)"]
        CLONE["Clona template<br/>e cria branch"] --> NB["Explora em notebooks/<br/>(features, modelo, hiperparâmetros)"]
        NB --> SRC["Move código estável para src/<br/>e cria configs/experiments/&lt;exp&gt;.yaml"]
    end

    subgraph CI["2. Código e Imagem (GitHub Actions)"]
        SRC --> PR["Abre PR na main<br/>CI roda pytest + lint"]
        PR --> MERGE["Merge na main"]
        MERGE --> TAG["Cria tag imutável vX.Y.Z"]
        TAG --> BUILD["GitHub Actions (OIDC)<br/>Build + Push da imagem no ECR imutável"]
    end

    BUILD --> Q{"Precisa de nova versão de dados?"}

    subgraph DATA["3. Dataset Imutável (manual — workflow_dispatch)"]
        Q -- "Sim" --> GH_EXT["GitHub Actions: extract-dataset<br/>inputs: dataset_version + image_tag"]
        GH_EXT --> PJ_EXT["SageMaker Processing Job: extract<br/>Consulta BigQuery + split train/val/eval"]
        PJ_EXT --> S3_DATA["S3: datasets/&lt;estágio&gt;/&lt;versão&gt;/<br/>train.csv, val.csv, manifest.json"]
        PJ_EXT --> S3_EVAL["S3: eval/&lt;estágio&gt;/&lt;versão&gt;/<br/>eval.csv (congelado, grava 1x)"]
    end

    Q -- "Não" --> USE["Usa dataset_version<br/>já existente"]

    subgraph TRAIN_EVAL["4. Treino, MLflow e Avaliação (manual — workflow_dispatch)"]
        GH_TR["GitHub Actions: train-and-evaluate<br/>inputs: experiment + image_tag + dataset_version"] --> TJ["SageMaker Training Job: train<br/>(usa só train + val)"]
        TJ --> S3_MOD["S3: models/.../model.tar.gz<br/>(model.joblib + model_bundle.json)"]
        TJ --> MLF["MLflow Tracking Server<br/>(parâmetros, métricas, artefatos)"]

        S3_MOD --> PJ_EV["SageMaker Processing Job: evaluate<br/>Valida SHA256 do eval + testa modelo"]
        PJ_EV --> MLF

        PJ_EV --> GATE{"Gate de qualidade<br/>(ex.: F1 macro &gt;= 0.70)"}
        GATE -- "Reprovado" --> STOP["Não promove<br/>(relatório salvo no S3 e MLflow)"]
        GATE -- "Aprovado" --> REL["S3: releases/.../release.json<br/>Output: image_tag + model_data_url"]
    end

    S3_DATA --> GH_TR
    S3_EVAL --> PJ_EV
    USE --> GH_TR

    subgraph PROD["5. Promoção e Inferência (Terraform — DEC-15)"]
        REL --> PR_INFRA["PR no carboncloud-infrastructure<br/>Atualiza model_image_tag e model_data_url<br/>no terraform.tfvars"]
        PR_INFRA --> APPLY["terraform plan + apply"]
        APPLY --> SERVE["SageMaker Model<br/>(imagem ECR + model.tar.gz)"]
        SERVE --> EP["Endpoint (tempo real)<br/>InvokeEndpoint"]
        SERVE --> BT["Batch Transform<br/>SQS + DynamoDB + put_job"]
    end
```

## Passo a passo no dia a dia do DS

1. **Explorar (manual):**
   - Clona o repositório template e abre uma branch.
   - Experimenta em `notebooks/` (no SageMaker Studio ou localmente). Nada daqui vai direto para produção.
2. **Consolidar código:**
   - Passa o código de treino/inferência para `src/`.
   - Cria o arquivo declarativo do experimento em `configs/experiments/<nome>.yaml` (features, hiperparâmetros, `dataset_version`, seed).
   - Abre PR na `main`; o CI roda `pytest` e lint.
3. **Publicar imagem imutável:**
   - Após o merge, cria uma tag `vX.Y.Z`.
   - A tag **só publica a imagem** (build e push no ECR imutável). Ela **não dispara** extração nem treino.
4. **Gerar dataset (só quando há versão nova de dados):**
   - Dispara manualmente o workflow `extract-dataset` com `dataset_version` e `image_tag` (a imagem da etapa 3).
   - Um SageMaker Processing Job extrai os dados (ex.: BigQuery), separa `train`, `val` e `eval`, grava no S3 sem sobrescrever versões existentes e gera o `manifest.json` com SHA256.
   - Se a `dataset_version` já existe, este passo é pulado.
5. **Treinar e avaliar:**
   - Dispara manualmente o workflow `train-and-evaluate` com `experiment`, `image_tag` e `dataset_version`.
   - O Training Job treina usando apenas `train` e `val`, gera `model.tar.gz` no S3 e registra parâmetros e métricas no **MLflow**.
   - O Processing Job de avaliação verifica o hash do `eval` congelado, mede o modelo, registra no **MLflow** e aplica o gate (ex.: `F1 >= 0.70`).
   - Se aprovado, grava `release.json` e retorna `model_image_tag` + `model_data_url`.
6. **Promover para Endpoint e Batch:**
   - Abre PR no `carboncloud-infrastructure` atualizando `model_image_tag` e `model_data_url` no `terraform.tfvars` (primeiro em `np`, depois em `prd`).
   - Após `terraform apply`, o SageMaker atualiza o Endpoint (sem derrubar o anterior) e o Batch Transform (`put_job`) passa a usar o novo modelo.

## Regras

- Mesma `image_tag` do início ao fim de um experimento (extração, treino e avaliação).
- `eval` é gravado uma vez por `dataset_version` e nunca sobrescrito.
- Nenhuma etapa de dados ou treino roda automaticamente por tag ou merge: tudo é disparo explícito.
