---
name: arch-harness
description: >-
  Bootstrap and run an architecture harness: fixed folder per topic for
  brainstorming, requirements engineering, prerequisites, decisions, mutable
  plans, artifacts, and mandatory NP-close wiki. Use when the user asks for
  arch-harness, harness de arquitetura, nova ideia/arquitetura, abrir harness,
  brainstorm de requisitos, fechar NP com wiki, or to continue a topic under
  harness/.
disable-model-invocation: true
---

# Architecture harness

Engenharia de requisitos + pasta fixa por tópico. **Não** use playbooks nem
arquivos micro/macro (D0… / M1…). Planos são a unidade de trabalho e podem
mudar no meio do caminho.

## Paths

| Item | Path |
|------|------|
| Skill | `.cursor/skills/arch-harness/` |
| Tópicos | `harness/<slug>/` |
| Templates | [templates/](templates/) |

`<slug>`: kebab-case curto (ex. `cycle-crop-delivery`).

## Layout fixo (obrigatório)

Ao criar um tópico, copiar os templates e materializar **exatamente**:

```text
harness/<slug>/
├── README.md
├── 01-contexto.md          # requisitos (problema, escopo, não-escopo, restrições)
├── 02-pre-requisitos.md    # só bullets — lista viva
├── 03-decisoes.md          # decisões vigentes + changelog curto
├── plans/
│   ├── 00-indice.md
│   └── Pxx-<nome>.md       # só quando existir plano
├── artifacts/              # contratos, fixtures, diagramas, exemplos
│   └── README.md
├── backlog.md
└── wiki/                   # stub no bootstrap; obrigatória preenchida ao fechar NP
    └── README.md
```

Não inventar outras pastas de topo. Conteúdo novo vai dentro desses slots
(ex. arquivo em `artifacts/`, novo `Pxx` em `plans/`), a não ser q seja explicitamente solicitado.

## Modo de conversa (brainstorm → planos)

Não trate como fases rígidas. Fluxo natural:

1. **Brainstorm** — sugestões, trade-offs, perguntas; anotar cedo e curto.
   - Exigências / escopo → `01-contexto.md`
   - Deps, acessos, repos, fixtures → `02-pre-requisitos.md` (**só bullets**)
2. **Consolidar** — o que sobreviveu → `03-decisoes.md` (1 linha de changelog)
3. **Planos** — quando a ideia estabilizar o bastante; coleção viva em `plans/`
4. **Executar** — só com pedido explícito (“implementa P02”, “faz o plano”)
5. **Fechar NP** → preencher `wiki/` (**obrigatório**, mesmo sem PRD)

Regras alinhadas ao projeto: discussão = análise/docs no harness; código só
quando o usuário pedir para criar/implementar. Ideias adiadas → `backlog.md`.

## Bootstrap

Quando o usuário pedir novo harness / nova arquitetura / novo tópico:

1. Pedir ou derivar `<slug>` + título curto
2. Criar a árvore a partir de [templates/](templates/)
3. Preencher `README.md` (título, status `brainstorm`)
4. Responder: path do harness + convite ao brainstorm (sem planos ainda)

Se `harness/<slug>/` já existir → **reabrir** (ler README + índice), não
recriar do zero.

## Arquivos vivos

### `01-contexto.md`

Requisitos: problema, atores, escopo, não-escopo, restrições, critérios de
sucesso. Atualizar durante o brainstorm. Manter digerível (seções curtas).

### `02-pre-requisitos.md`

**Apenas lista de bullets.** Sem prosa longa. Adicionar itens assim que
aparecerem no brainstorm (repos, contas, fixtures, deps, acessos).

### `03-decisoes.md`

Decisões **vigentes** (o que vale agora). No fim: changelog com data + 1 linha
por mudança. Não criar um arquivo por decisão.

### `plans/`

- Índice em `00-indice.md` = mapa atual (ordem, status, 1 linha de propósito)
- Cada plano: `P01-…`, `P02-…` (zero-pad)
- Status: `draft | active | done | dropped`
- Plano pode ser **reescrito**; ao mudar de forma relevante, atualizar o índice
  com o porquê (1 linha)
- Plano `dropped`: marcar no índice; **não apagar** o arquivo
- Proibido: gerar `playbook-0N` ou sequência D/M

Template de plano: [templates/plano.md](templates/plano.md).

### `artifacts/`

Quase toda arquitetura deixa artefato aqui (contrato JSON, fixture, mermaid,
exemplo de payload, print de aceite). Indexar no `artifacts/README.md` quando
adicionar algo relevante.

### `wiki/` (fechamento NP)

- No bootstrap: só stub (`wiki/README.md`)
- **Sem wiki preenchida = NP não fechou**
- Ao usuário declarar NP fechado (ou pedir “fechar NP” / “fechar wiki”):
  preencher a wiki a partir de contexto + decisões + planos `done` + artefatos
- PRD / `wiki-to-prd-cards` é passo **posterior** e opcional; não bloqueia a wiki

Sugestão de páginas (adaptar ao tópico): visão/fluxo, serviços, contratos,
layout de dados, roteiro de demo — espelhar o espírito da wiki Cycle Crop, sem
copiar playbooks.

## Progresso (copiar quando útil)

```
Harness:
- [ ] Bootstrap harness/<slug>/
- [ ] Brainstorm → contexto + pré-requisitos (bullets)
- [ ] Decisões vigentes
- [ ] Coleção de planos (índice)
- [ ] Artefatos conforme surgirem
- [ ] Execução (só se pedido)
- [ ] Wiki preenchida (fechamento NP)
```

## Anti-padrões

- Playbooks numerados como roteiro de implementação
- Um arquivo por micro-decisão (D0, M3, …)
- Prosa longa em `02-pre-requisitos.md`
- Implementar código sem pedido explícito
- Declarar NP fechado sem `wiki/` preenchida
- Inventar layout fora do harness
