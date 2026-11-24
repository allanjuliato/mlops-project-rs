---
name: wiki-to-prd-cards
description: >-
  Transforma a wiki de fechamento (NP validado) em plano ordenado e issues filhas
  de um epic no GitHub para montar o mesmo stack em PRD — um card por serviço
  AWS/Lambda/endpoint. Use quando o usuário pedir cards PRD a partir da wiki,
  promover NP→PRD via wiki, abrir tasks sequenciais no Project/epic de produção,
  ou passar a URL do epic para delivery em PRD.
disable-model-invocation: true
---

# Wiki → cards PRD

## Quando usar

Pipeline de todo projeto:

1. Discutir o caminho → construir **NP** → fechar a **wiki**  
2. Esta skill: wiki + **URL do epic** → **plano** → (após confirmação) **cards sequenciais** sob o epic  

**Não** inventar arquitetura. **Não** ler Terraform nem código de Lambda. **Só a wiki.**

## Entrada

- Caminho da wiki de fechamento (default: `docs/**/wiki/` ou o path que o usuário indicar)
- **URL do epic** (ou `owner/repo#N`) — **perguntar no plano** se o usuário ainda não informou; não inventar epic e não criar issues sem ele

## Regras rígidas dos cards

- **Um card = um serviço** (bucket, tabela, fila, Lambda; grupo de rotas da API só se for de fato uma unidade deployável)
- **Ordem = ordem de build em PRD** (deps primeiro: storage/IAM → functions → triggers → API); nunca ordem de conversa ou playbook
- **Título:** só o papel — sem nome de recurso, sem `np`/`prd`, sem sufixo de env  
  - Bom: `S3 bucket de uploads`, `Lambda put_job`, `Fila SQS parts-pending`  
  - Ruim: `carboncloud-np-use1-rs-delivery-uploads`, `[prd] put-job`
- **Só na description:** por que o serviço existe; dica de nome np→prd (`np`↔`prd` ou mesmo nome); deps; aceite
- **Proibido no título e no body:** playbooks, PB0x, “cards” internos do trilho, transcript, “como falamos”, M1–M10 como etapas de processo, labels internos do trilho
- **Proibido no body:** referências à wiki, paths de repo (`docs/…`, `environments/…`, `lambdas/…`), links de repositório, “ver wiki §…”, notas meta do template (ex. “Nome operacional só aqui — não vai no título”)
- **Aceite:** no máx. **3–5** bullets — prova de que o serviço está vivo em PRD (existe, wiring, um smoke). Sem ensaio de edge cases
- **Tipo GitHub:** sempre `Task` (`--type Task`)
- Card continua curto; a wiki é só SoT interno do agente — **não** aparece no card

## Workflow

Copiar e acompanhar:

```
Progresso:
- [ ] 1. Ler wiki (SoT)
- [ ] 2. Rascunhar plano ordenado + perguntar o epic (ainda sem GitHub)
- [ ] 3. Usuário confirma plano e informa/confirma o epic
- [ ] 4. Criar issues filhas do epic na ordem
- [ ] 5. Reportar URLs das issues
```

### 1. Ler a wiki (SoT)

Preferir: visão/fluxo, serviços AWS, lambdas, endpoints, fila/eventbridge, layout S3/Dynamo, contratos.

Extrair cada **serviço deployável** e seu papel. Ignorar melhorias/backlog salvo se o usuário pedir para incluir (default: **só promover o stack**, não melhorias futuras).

### 2. Rascunhar o plano (gate obrigatório)

Mostrar plano numerado ao usuário — **não** criar issues ainda.

**Sempre** incluir no plano a pergunta do epic (mesmo que já tenha vindo na mensagem — pedir confirmação):

```markdown
## Plano PRD (wiki → epic)

| # | Título do card | Por quê (1 linha) | Depende de |
|---|----------------|-------------------|------------|
| 1 | … | … | — |
| 2 | … | … | #1 |

**Epic:** qual a URL (ou `owner/repo#N`) onde estas issues devem ser criadas como filhas?
(Se já tiver passado: confirmar — Epic: <url>)

Confirmar o plano e o epic para criar as issues?
```

Esperar confirmação explícita do **plano** e do **epic** (“pode criar”, “ok”, “cria” + link se ainda faltava). Sem epic confirmado → não chamar `gh`.

### 3. Criar as issues

Para cada linha, criar issue no repo do epic:

1. Parse do epic → `owner`, `repo`, `epic_number`
2. Body = template em [card-template.md](card-template.md) — sem citar wiki/repo no texto
3. Preferir sub-issue do epic quando a API/`gh` permitir; senão linha no body `Epic: #<epic_number>` e vincular pelo UI se der
4. Criar **na ordem** (#1 primeiro) com **`--type Task`**. Idempotente: pular se já existir issue aberta com o **mesmo título** nesse epic/repo
5. Labels opcionais só se o usuário nomear (ex. `prd`); não inventar story points sem pedido

```bash
gh issue create --repo OWNER/REPO --parent EPIC_NUMBER --type Task --title "TITLE" --body "$(cat <<'EOF'
…template…
EOF
)"
```

### 4. Reportar

Tabela: `#` | título | URL da issue | depende de.

## Anti-padrões

- Abrir TF / Lambda / repos de infra para “enriquecer” cards
- Colocar ARN ou nome com env no **título**
- Mega-cards (“toda a API”, “todas as Lambdas”)
- Aceite com mais de 5 bullets
- Criar issues antes da confirmação do plano
- Misturar melhoria/backlog na sequência de promote sem pedido
- Colocar “ver wiki §…”, paths ou links de repositório no body
- Criar sem `--type Task`
