# Plano: estrutura modular de treino (SageMaker)

Objetivo: treinar modelos novos neste repositório, usando o SageMaker, sem afetar a inferência em produção,
e de um jeito que **novos treinos e modelos entrem como módulos**, sem reescrever o pipeline.

Versão detalhada (contexto, decisões e justificativas): [`training-mlops-plan-detalhado.md`](training-mlops-plan-detalhado.md).

> **Premissa principal.** O que roda hoje continua rodando e gerando exatamente os mesmos dados.
> A modularidade é um caminho para **substituir, uma de cada vez, quem gera as quatro informações básicas**:
> plantio, colheita, cultura e manejo de solo (`soil_management`). Todo o resto (refinamento, métricas, séries, JSON)
> continua sendo produzido pelo código atual a partir dessas informações.

## 1. Necessidades e onde o repositório atual falha

| # | Necessidade | Onde o repositório atual falha |
|---|---|---|
| 1 | Treinar modelos aqui, usando o SageMaker | Não há código de treino. O treino antigo está em outro repo, com caminhos locais e sem testes |
| 2 | Mudar os dados de entrada (bandas e estatísticas novas do GEE, índices, suavização) sem afetar a produção | As features são constantes em `configs/*.py` (`SPECTRAL_FEATURES`), importadas direto pelos modelos. A extração do GEE não tem versão |
| 3 | Trocar a arquitetura (modelo unificado de ciclo e cultura) e testar losses | A arquitetura é reconstruída pelo código (`seq_model.py` + `load_weights`). O pipeline é fixo em dois estágios e dá uma cultura por série |
| 4 | Evoluir o **modelo de solo** de forma independente, com extração e treino próprios | O modelo de solo é um `.joblib` passado por caminho, com a extração embutida em `inference_soil_management`. Não há treino nem versão de extração |
| 5 | **Adicionar treinos e modelos novos no futuro com pouco esforço** | Não há interfaces nem registro. Um modelo novo exige mexer em `api/`, `batch/`, `configs/` e `serve.py` |
| 6 | Comparar todo experimento com um teste rotulado e congelado | Não há conjunto de teste, harness de avaliação nem métricas padronizadas |
| 7 | Dados e rótulos versionados e reprodutíveis | Os rótulos não estão em bucket versionado. Não há manifesto de dataset nem sementes registradas |
| 8 | Promover um modelo só depois de testes automáticos e da aprovação de cientista de dados ou MLOps | Os pesos são copiados manualmente para a imagem. Não há Model Registry nem gates |
| 9 | Saber qual modelo gerou cada predição | A saída não traz identificador nem versão dos modelos |

## 2. Estrutura desejada

### 2.1 O que precisa continuar igual: as quatro informações básicas

Cada informação básica tem um **provedor**. Hoje o provedor é o código atual (legacy), que continua sendo o padrão.
Um modelo novo é só um provedor alternativo de uma ou mais informações. Um provedor pode cobrir mais de uma informação:
o modelo unificado, por exemplo, entrega plantio, colheita e cultura de uma vez.

| Informação básica | Campo na saída | Provedor atual (padrão) | O que o substituto também precisa entregar |
|---|---|---|---|
| Plantio | `start` / `dt_planted` em `cycle_crop_events` | Modelo de ciclos (`inference_dates`) | `field_id`, `id_time_index`; opcionalmente `planted_prob` por passo de tempo (aceita nulo, como em `run_from_user_cycles`) |
| Colheita | `end` / `dt_harvested` | Modelo de ciclos (`inference_dates`) | Opcionalmente `harvested_prob` por passo de tempo (aceita nulo) |
| Cultura | `crop` | Modelo de cultura (`inference_crop`) | `probability` e `crop_prob_<classe>` para **todas** as classes publicadas |
| Manejo de solo | `soil_management` e `soil_management_details` | Modelo de solo (`inference_soil_management`, `.joblib`) | Mesmo esquema de saída atual, por janela e por imagem |

Restrições que vêm do código atual:

- **O vocabulário de classes publicado não muda.** O refinamento importa `CROP_CLASS_LIST` de `configs/crop_model.py` e aplica regras por classe (Soybeans, Corn, Sugarcane, Other e outras). Um provedor novo pode usar classes internas, como `no_crop` para pousio, mas a saída publicada usa só as classes atuais, com probabilidades para todas elas.
- **Pousio não vira ciclo na saída.** Ele é usado no treino e na decodificação, mas `cycle_crop_events` continua contendo só ciclos com cultura.
- Mudar o vocabulário de classes publicado é uma mudança do estágio C (refinamento), tratada à parte, nunca como efeito colateral de um modelo novo.

### 2.2 Três estágios no pipeline de produção

| Estágio | Treinável? | Entrada | Saída | Peças plugáveis |
|---|---|---|---|---|
| **A. Ciclo e cultura** | Sim | Série temporal do talhão | `cycle_crop_events` | Extração de série, feature set, família de modelo |
| **B. Solo** | Sim, **com treino e extração próprios** | Janelas de off-season entre os ciclos do estágio A + imagens do GEE | `soil_management` e `soil_management_details` | Extração de solo, modelo de solo |
| **C. Refinamento e dados derivados** | **Não**. Roda só na produção | Saídas de A e B | Ciclos refinados, métricas por ano-safra, métricas globais e de qualidade | Nenhuma no treino. A configuração é versionada como perfil de produção |

Consequências:

- **Os estágios A e B são independentes no treino.** O modelo de solo treina com os **ciclos rotulados** (não com os preditos), gerando as janelas de off-season pela mesma lógica que já existe em `run_from_user_cycles`. Trocar o modelo de ciclo não obriga a retreinar o de solo.
- **O estágio C não entra no treino.** Ele continua no código de produção atual (`utils/cycle_refinement.py`, calendário agrícola, métricas). Os parâmetros dele ficam num perfil versionado, porque foram calibrados para o modelo atual e podem precisar de ajuste quando o estágio A mudar.

### 2.3 Ideia central: contratos fixos, peças plugáveis

A modularidade vem de **contratos estáveis entre os estágios**. Tudo o que fica entre eles é uma peça trocável, registrada por nome.

| Contrato | O que define | Quem usa |
|---|---|---|
| **Rótulos de ciclo e cultura** | `field_id`, `geometry`, `dt_planted`, `dt_harvested`, `crop`; uma linha por ciclo; janela = `min(dt_planted) − margem` até `max(dt_harvested) + margem` | Treino e avaliação do estágio A; janelas de off-season do estágio B |
| **Rótulos de solo** | Rótulo de manejo por janela de off-season ou por imagem (formato a definir) | Treino e avaliação do estágio B |
| **Saída de ciclo e cultura** | Formato `cycle_crop_events` | Estágio B, estágio C e avaliação |
| **Saída de solo** | Formato `soil_management` e `soil_management_details` | Estágio C e avaliação |
| **Bundle** | `model_bundle.json` no artefato de **cada estágio treinável**: extração, features, família, pesos, classes, versão | Treino (escreve) e inferência (lê) |
| **Release** | `release.json` que diz **qual provedor gera cada informação básica** (plantio, colheita, cultura, manejo de solo) e qual perfil do estágio C usar. O release padrão aponta tudo para o legacy | Produção (Batch Transform) |

Peças plugáveis, cada uma com um registro (nome → implementação):

| Peça | Estágio | Responsabilidade | Versão inicial |
|---|---|---|---|
| Extração de série | A | Bandas, estatísticas (mediana, moda, percentis), harmonização → série em cache | `ts_extraction_v1` = download atual |
| Feature set | A | Série → colunas de entrada (índices, suavização) | `features_v1` = colunas atuais |
| Família de ciclo e cultura | A | Arquitetura, alvos, losses, decodificação para `cycle_crop_events` | `legacy_two_stage` = pipeline atual |
| Extração de solo | B | Imagens das janelas de off-season → features de solo | `soil_extraction_v1` = extração atual |
| Modelo de solo | B | Features de solo → manejo | `soil_legacy_v1` = `.joblib` atual |

### 2.4 Interfaces dos estágios treináveis

Um modelo novo implementa só a interface do seu estágio:

```python
class CycleCropFamily(Protocol):           # estágio A
    def build(self, spec, n_features): ...
    def make_targets(self, labels, series): ...
    def losses(self, spec): ...
    def decode(self, outputs, series) -> pd.DataFrame: ...   # cycle_crop_events

class SoilFamily(Protocol):                # estágio B
    def fit(self, soil_features, soil_labels, spec): ...
    def predict(self, soil_features) -> pd.DataFrame: ...    # soil_management
    def save(self, path): ...
    def load(self, path): ...
```

Como cada estágio sempre devolve o seu contrato de saída, o estágio seguinte, o refinamento e a avaliação não mudam quando um modelo muda.

### 2.5 Fluxo

Produção (com o release):

```mermaid
flowchart LR
  subgraph A["A · Ciclo e cultura"]
    GEE["GEE"] --> TSX["Extração de série"] --> FEAT["Feature set"] --> CC["Modelo de ciclo e cultura"] --> CCE[/"cycle_crop_events"/]
  end
  subgraph B["B · Solo"]
    OFF["Janelas de off-season"] --> SX["Extração de solo"] --> SM["Modelo de solo"] --> SME[/"soil_management"/]
  end
  subgraph C["C · Só produção"]
    REF["Refinamento e dados derivados"] --> OUT["Resultado publicado"]
  end
  CCE --> OFF
  CCE --> REF
  SME --> REF
```

Treino (separado por estágio; o refinamento não participa):

```mermaid
flowchart LR
  subgraph TA["Treino A · ciclo e cultura"]
    LA["Rótulos de ciclo e cultura"] --> XA["Extração de série"] --> FA["Feature set"] --> MA["Família de ciclo e cultura"] --> BA[("Bundle A")]
  end
  subgraph TB["Treino B · solo"]
    LB["Rótulos de solo + ciclos rotulados"] --> OB["Janelas de off-season"] --> XB["Extração de solo"] --> MB["Modelo de solo"] --> BB[("Bundle B")]
  end
```

O solo treina com ciclos rotulados, não com os preditos. Trocar o modelo de ciclo não obriga a retreinar o de solo.

### 2.6 Organização no repositório

O código atual continua rodando a produção, e o código novo fica em pastas próprias.

| Pasta ou arquivo | O que tem | Situação |
|---|---|---|
| `src/cycle_crop_models_v2/api/` | `CropCycleModels`, entrada por talhão. Passa a montar os provedores a partir do release; sem release, monta os atuais | Muda uma vez |
| `src/cycle_crop_models_v2/batch/` | `CropCycleModelsBatchProcessor`. Só repassa o release para a `api/` | Muda uma vez |
| `src/cycle_crop_models_v2/sagemaker/serve.py` | Servidor do Batch Transform. Passa a ler `release.json`; sem ele, usa os caminhos atuais | Muda uma vez |
| `src/cycle_crop_models_v2/processing/` | Harmonização e inferência atual de ciclos, cultura e solo. Vira a implementação dos provedores legacy | Sem mudança |
| `src/cycle_crop_models_v2/utils/` | Refinamento, calendário agrícola e métricas (estágio C) | Sem mudança |
| `src/cycle_crop_models_v2/configs/` | Constantes dos modelos atuais. `CROP_CLASS_LIST` segue como vocabulário publicado | Sem mudança |
| `src/cycle_crop_models_v2/sagemaker/train.py` | Entrypoint dos jobs de treino e extração | Novo |
| `src/cycle_crop_models_v2/contracts/` | Validação de rótulos, saídas, bundle e release | Novo |
| `src/cycle_crop_models_v2/extraction/timeseries/` | Extrações de série; `v1` envolve `processing/harmonization` | Novo |
| `src/cycle_crop_models_v2/extraction/soil/` | Extrações de solo; `v1` envolve a extração de `inference_soil_management` | Novo |
| `src/cycle_crop_models_v2/features/` | Feature sets; `v1` são as colunas atuais | Novo |
| `src/cycle_crop_models_v2/model_families/cycle_crop/` | `legacy_two_stage/` (adaptador do atual) e `unified/` (primeiro modelo novo) | Novo |
| `src/cycle_crop_models_v2/model_families/soil/` | `legacy_v1/` (adaptador do `.joblib` atual) e modelos de solo futuros | Novo |
| `src/cycle_crop_models_v2/postprocess/` | Perfis versionados que parametrizam o refinamento de `utils/` | Novo |
| `src/cycle_crop_models_v2/training/` | Treino genérico por estágio, datasets e guardas | Novo |
| `src/cycle_crop_models_v2/evaluation/` | Métricas e relatório por estágio, a partir dos contratos | Novo |
| `configs/experiments/` | Um YAML por experimento, em `cycle_crop/` e `soil/` | Novo |
| `Dockerfile.train` | Imagem de treino com as mesmas versões do `pyproject.toml` | Novo |
| `Dockerfile.sagemaker` | Imagem de inferência. Na fase 6 deixa de copiar pesos; eles vêm do release | Muda uma vez |

**O que acontece com** `api/`**,** `batch/`**,** `serve.py` **e o refinamento.** Nada fica legado agora: eles continuam sendo as portas de entrada da produção. A única mudança acontece nas fases 1 e 2. Hoje `CropCycleModels.__init__` cria diretamente `CycleFinderUltraOptimized`, `CropPredictionModel` e `SoilManagementProcessor`; esse ponto passa a pedir os provedores ao release. Sem release, ele monta exatamente os mesmos objetos de hoje, com a mesma assinatura. `processing/` não é reescrito, porque os provedores legacy só chamam o código que já existe. Ele só vira legado quando nenhum release em produção o usar, e removê-lo é uma decisão separada.

Um experimento é só configuração:

```yaml
stage: cycle_crop
experiment: unified-focal-v2
dataset: s3://carboncloud-np-use1-ml/remote-sensing/carboncloud-model-crop-cycle/datasets/cycle_crop/<versão>/
extraction: ts_extraction_v2
features: features_v2
model_family: unified
model: {max_sequence_length: 512, classes: [no_crop, Other, Corn, Soybeans, Cotton, Sugarcane, Other grass, Other legum]}
loss: {crop: focal, events: weighted_bce, pos_weight: 5}
train: {epochs: 300, batch_size: 64, lr: 0.001, seed: 42}
```

### 2.7 Regras que protegem a produção

- **Sem release explícito, tudo roda pelo legacy**, e um artefato sem `model_bundle.json` também é tratado como legacy (`legacy_two_stage` ou `soil_legacy_v1`). A produção atual continua igual.
- Testes golden do pipeline completo (estágios A, B e C). O CI falha se a saída do caminho legacy mudar **em qualquer tabela**, não só nas quatro informações básicas.
- **Teste de contrato para todo provedor novo**: a saída dele precisa passar pelo refinamento e pelas métricas atuais sem erro, com as classes publicadas e as colunas auxiliares da seção 2.1.
- A imagem de inferência contém todas as peças registradas. O release escolhido no Transform Job decide qual caminho roda.
- O cache de séries e de imagens de solo inclui o id da extração, então extrações diferentes nunca se misturam.
- O estágio A é avaliado **antes e depois do refinamento**: antes, para isolar o modelo; depois, porque é o que o usuário recebe.
- Treino não roda no CI. O CI valida contratos e avalia artefatos já treinados.

### 2.8 Fluxo na AWS

Processing Job e Training Job são máquinas temporárias: o SageMaker sobe a máquina, roda o container deste repo, grava o resultado no S3 e desliga. Os passos 1 a 6 produzem um modelo candidato; os passos 7 a 12 decidem se ele vai para produção.

```mermaid
flowchart TB
  GEE["1 · Google Earth Engine"] --> PJ["2 · Processing Job: extração"]
  PJ --> DS[("3 · S3 datasets/")]
  DS --> TJ["4 · Training Job"]
  TJ --> MD[("5 · S3 models/")]
  EV[("6 · S3 eval/")] --> EJ["8 · Processing Job: avaliação"]
  CI["7 · GitHub Actions"] --> EJ
  MD --> EJ
  EJ --> MR["9 · Model Registry"]
  MR --> AP{{"10 · Aprovação DS/MLOps"}}
  AP --> TF["11 · tfvars no repo de infra"]
  TF --> BT["12 · Batch Transform"]
  MD --> BT
  GEE --> BT
```

| # | Caixa | O que faz | Lê | Grava |
|---|---|---|---|---|
| 1 | Google Earth Engine | Fonte das imagens. Acesso com a chave do SSM (`/carboncloud/gee`), como hoje | | |
| 2 | Processing Job (extração) | Para os talhões rotulados, baixa a série (A) ou as imagens de off-season (B), junta com os rótulos e separa treino e validação | `labels/`, cache | `series-cache/` ou `soil-cache/`, `datasets/` |
| 3 | S3 `datasets/` | Dataset pronto e imutável, com manifesto | | |
| 4 | Training Job | Lê um YAML de experimento, treina e empacota `model.tar.gz` com `model_bundle.json` | `datasets/` | `models/`, `experiments/` |
| 5 | S3 `models/` | Bundles treinados por estágio. Nada daqui vai para produção sem os passos 8 a 11 | | |
| 6 | S3 `eval/` | Teste congelado de cada estágio. Só leitura; a role de treino não acessa | | |
| 7 | GitHub Actions | No PR, roda os testes, dispara a avaliação do bundle e bloqueia o merge se os gates falharem | | |
| 8 | Processing Job (avaliação) | Roda o bundle no teste congelado, sem chamar o GEE, compara com o modelo atual e gera o relatório | `models/`, `eval/` | relatório em `experiments/`, versão no Registry |
| 9 | Model Registry | Catálogo de versões por estágio com métricas. Toda versão entra como pendente | | |
| 10 | Aprovação | DS ou MLOps revisa o relatório e aprova | | |
| 11 | tfvars | No repo de infra, aponta o release aprovado; o `terraform apply` atualiza o Model do SageMaker | | `releases/` |
| 12 | Batch Transform | A produção atual. Roda A, B e C com os provedores do release; sem release, roda como hoje | `models/`, `releases/` | |

Layout do S3. Há um prefixo raiz por modelo, `s3://carboncloud-np-use1-ml/remote-sensing/carboncloud-model-crop-cycle/` (DEC-08). Exemplos e testes ficam em `s3://carboncloud-np-use1-ml/examples/`, fora desse prefixo. Cada pasta tem um único dono que grava, e as demais só leem. O que tem versão no caminho é imutável: uma nova versão vira uma nova pasta.

| Prefixo | O que guarda | Quem grava | Quem lê |
|---|---|---|---|
| `labels/<nome>/<versão>/` | Rótulos no formato do contrato e manifesto | DS (upload) | Extração |
| `series-cache/<extraction_id>/` | Séries do GEE por talhão, por versão de extração; evita baixar de novo | Extração | Extração e avaliação |
| `soil-cache/<extraction_id>/` | O mesmo para as imagens e features de off-season | Extração | Extração e avaliação |
| `datasets/<estágio>/<versão>/` | Rótulos + séries, splits e manifesto | Extração | Treino |
| `eval/<estágio>/<versão>/` | Teste congelado: rótulos e séries | DS, uma vez por versão | Só avaliação |
| `experiments/<id>/` | YAML usado, métricas, logs e relatório | Treino e avaliação | DS e CI |
| `models/<estágio>/<bundle_id>/` | `model.tar.gz` com `model_bundle.json` | Treino | Avaliação e Batch Transform |
| `releases/<release_id>/` | `release.json` | DS/MLOps após aprovação | Batch Transform (via tfvars) |

Exemplo: `s3://carboncloud-np-use1-ml/remote-sensing/carboncloud-model-crop-cycle/datasets/cycle_crop/2027-01-v1/` é a versão `2027-01-v1` do dataset do estágio A. O `model_bundle.json` de cada modelo aponta para a pasta com que ele treinou.

## 3. Como implementar

| Fase | Entrega | Pronto quando |
|---|---|---|
| 0. Proteger a produção | Testes golden do pipeline completo (ciclo e cultura, solo, refinamento, métricas e JSON) | O CI detecta qualquer mudança em qualquer dado que o pipeline gera hoje |
| 1. Contratos | Validadores de rótulos (com a janela), contratos de saída, `model_bundle.json`, `release.json`, `load_bundle()` com fallback legacy | A inferência carrega um release, e os modelos atuais funcionam sem manifesto |
| 2. Registros | Registros de extração (série e solo), feature set e famílias (ciclo e cultura, solo); código atual envolvido como legacy; refinamento como perfil de produção | A inferência resolve tudo pelo release, e os testes golden continuam passando |
| 3. Treino genérico | `trainer.py` por estágio, guardas (NaN, validação, sementes), `sagemaker/train.py`, `Dockerfile.train`, launcher, YAML | Um experimento sintético de cada estágio treina no SageMaker e gera um bundle válido |
| 4. Avaliação | Harness do estágio A (bruto e refinado) e do estágio B (com ciclos rotulados); teste congelado; baseline do v1 | Qualquer bundle é avaliado com um comando, e o v1 tem métricas de referência |
| 5. Primeiro modelo novo | Família `unified`, `ts_extraction_v2` (moda, percentis, bandas novas), `features_v2` | O modelo unificado é treinado e comparado com o v1 |
| 6. Promoção | Gates no CI, Model Registry por estágio, release no `ModelDataUrl`, troca via tfvars | Um release aprovado entra em produção sem rebuild manual de pesos |

As fases 0 a 3 podem avançar com dados sintéticos. As fases 4 e 5 dependem dos rótulos no S3 e do teste congelado.
Um modelo de solo novo segue o mesmo caminho das fases 3 a 6, sem depender do estágio A.

### 3.1 Como portar um treino ou modelo novo depois que a estrutura existir

1. Implementar a interface do estágio (`CycleCropFamily` ou `SoilFamily`) em `model_families/<estágio>/<nome>/` e registrá-la.
2. Se precisar de entradas novas, adicionar um feature set ou uma extração do estágio e registrá-lo.
3. Criar um YAML em `configs/experiments/<estágio>/` e rodar o treino no SageMaker.
4. Avaliar o bundle no teste congelado do estágio e abrir o PR com o relatório.
5. Para produção, criar um release novo que troca só o provedor das informações que o modelo novo gera. As demais continuam no provedor atual.

Depois das fases 1 e 2, não é preciso mexer em `api/`, `batch/`, `serve.py`, no refinamento nem na avaliação. Eles continuam rodando a produção e recebem o modelo novo pelo registro e pelo release (ver seção 2.6).

### 3.2 Decisões pendentes

- Margem da janela da série (sugestão inicial: 90 dias, igual ao pipeline atual).
- Formato dos rótulos de solo (por janela de off-season ou por imagem).
- Bucket e prefixo do S3.
- Composição dos testes congelados (talhões que o v1 não viu no treino), para ciclo e cultura e para solo.
- Tolerância em dias para considerar um ciclo correto, e limiares dos gates.
