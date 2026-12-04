# ms-ticket-include-board

## Descrição

Insere no board — **ClickUp**, **Jira** (Cloud e Server/DC) ou
**Linear** — um ticket gerado pelo
[ms-ticket-generator](../ms-ticket-generator/README.md), e grava o id e a
URL criados de volta no próprio ticket.

O objetivo é levar o ticket para onde o time já trabalha **sem copiar e
colar** e sem perder a estrutura:

- **Título, descrição, tipo, prioridade e labels** vão para os campos
  nativos de cada board, traduzidos pelo `ticket.json` da empresa (o mesmo
  que o `ms-ticket-generator` usa).
- **Confere antes de criar.** No Jira, tipo e prioridade variam por
  instância e por projeto: a skill consulta os valores reais do destino
  e, se o mapeado não existir, pergunta qual usar — em vez de deixar a API
  recusar ou criar no tipo errado.
- **Não duplica.** Depois de criado, o campo Board do ticket guarda o id e
  a URL; rodar de novo no mesmo ticket avisa e não cria outro.
- **Aceita contexto cru.** Recebendo um arquivo que não é ticket, ou texto
  colado, chama o `ms-ticket-generator` primeiro e insere o que ele gerar.

## Onde se encaixa no fluxo SDD

```
contexto (arquivo ou texto)
        │
        ▼
ms-ticket-generator ──▶ docs-dev/ticket/ticket-<n>-<seq>-<título>.md
        │                         │
        ▼ (opcional)              │
ms-ticket-include-board ──▶ board │                                     ◀── você está aqui
                             │    │
             --ticket <id>   │    │  --file <ticket>
                             ▼    ▼
                       ms-prd-generator ──chama──▶ ms-us-generator ──(se --ticket)──▶ ms-context-raw-generator
                             │                            │
                             ▼                            ▼
                  docs-dev/prd/prd-<n>.md     docs-dev/us/us-<n>-<seq>-<título>.md
                             │
                             ▼
                      tlc-spec-driven (Design → Tasks → Execute)
```

Fica entre o ticket e a especificação, e é **opcional**: o
`ms-prd-generator` também parte do arquivo do ticket direto
(`--file`). Vale passar pelo board quando o ticket precisa ser visto,
priorizado ou comentado pelo time antes da especificação. Depois de
inserido, o fluxo segue com `/ms-prd-generator --ticket <id>`, e o
[ms-context-raw-generator](../ms-context-raw-generator/README.md) busca o
ticket — já com os comentários que o time tiver deixado.

## Como usar

```bash
/ms-ticket-include-board <arquivo de ticket> [--dest <board>:<alvo>]
/ms-ticket-include-board --file <caminho>     # contexto: gera o ticket antes
/ms-ticket-include-board --text "<conteúdo>"  # idem
```

Exemplos:

```bash
/ms-ticket-include-board docs-dev/ticket/ticket-seq001-001-cancelar-pedido-nao-pago.md
/ms-ticket-include-board docs-dev/ticket/ticket-seq001-001-cancelar-pedido-nao-pago.md --dest jira:ENG
/ms-ticket-include-board --text "Cliente quer cancelar pedido ainda não pago pelo app"
```

Com vários tickets (um contexto que rendeu mais de um), a skill mostra a
lista e confirma antes de criar todos. Dependência entre eles ("Depende
de") fica só no texto da descrição — a skill não cria link nativo entre
issues.

Ao final, cada ticket mostra o id e a URL criados, e a skill sugere o
próximo passo (`/ms-prd-generator --ticket <id>`), sem executá-lo.

### Destino: onde o ticket é criado

Além da credencial, cada board precisa de um destino. Ordem de resolução:

1. `--dest <board>:<alvo>`, nesta execução;
2. a variável do board no `~/.config/ms-ai-tools/.env`;
3. a skill pergunta — e oferece gravar a resposta no `.env` para as
   próximas vezes.

| Board | `--dest` | Variável no `.env` | O alvo é |
|---|---|---|---|
| ClickUp | `clickup:<list_id>` | `CLICKUP_LIST_ID` | a lista (o número depois de `/li/` na URL dela) |
| Jira | `jira:<PROJETO>[/<tipo>]` | `JIRA_PROJECT_KEY` | a chave do projeto (o `ENG` de `ENG-123`); o `/<tipo>` opcional força o issue type |
| Linear | `linear:<time>[/<projeto>]` | `LINEAR_TEAM_ID` (+ `LINEAR_PROJECT_ID`) | a chave do time (ou o id) e, opcional, o projeto (nome ou id) |

Sem `--dest`, o board é o único com credencial no `.env`. Havendo
credencial de mais de um, vale o único que também tem destino
configurado; se ainda assim houver dúvida, a skill pergunta.

### Credenciais

As mesmas do pool, no `~/.config/ms-ai-tools/.env` compartilhado (o
instalador pergunta o board e escreve as variáveis com valores de exemplo;
ver também [`.env.example`](.env.example)):

| Board | Credencial |
|---|---|
| ClickUp | `CLICKUP_TOKEN` |
| Jira Cloud | `JIRA_BASE_URL`, `JIRA_EMAIL`, `JIRA_API_TOKEN` |
| Jira Server / Data Center | `JIRA_BASE_URL`, `JIRA_TOKEN` |
| Linear | `LINEAR_API_KEY` |

O token precisa de permissão para **criar** issue no destino — um token
só de leitura serve ao `ms-context-raw-generator`, mas não aqui.

### O que vai para cada board

| Ticket | ClickUp | Jira | Linear |
|---|---|---|---|
| Título | `name` | `summary` | `title` |
| Corpo (sem o título e sem a linha Board) | descrição em markdown | descrição convertida para **wiki markup** (o Jira não renderiza markdown) | descrição em markdown |
| Tipo | tag | **issue type**, conferido no projeto | label |
| Prioridade | prioridade nativa (1–4) | prioridade, conferida na instância | prioridade nativa (1–4) |
| Labels | tags | labels (espaço vira hífen) | labels **existentes** no time ou workspace; as outras são avisadas e ficam de fora |

A tradução de tipo e prioridade está no `ticket.json` (ver o
[README do ms-ticket-generator](../ms-ticket-generator/README.md#configuração-tipos-e-prioridades)).
Quando o valor mapeado não existe no destino — um projeto Jira sem
"Story", uma instância com prioridades renomeadas —, a skill lista os
valores reais, pergunta qual usar e oferece atualizar o `ticket.json`.

No Linear, label é entidade com dono e criá-la exige permissão de admin
do time; por isso a skill só usa as que já existem.

### Script

O trabalho determinístico fica em `scripts/include-board.sh`, que a skill
chama e cujo código de saída ela trata:

| Código | Significa |
|---|---|
| 0 | criado (ou, com `--dry-run`, pronto para criar) |
| 3 | o arquivo não é um ticket do `ms-ticket-generator` |
| 4 | o ticket já está no board |
| 5 | nenhum board com credencial |
| 6 | mais de um board possível |
| 7 | board sem destino configurado |
| 8 | tipo ou prioridade sem correspondente no destino |
| 9 | a API do board recusou |

`--dry-run` faz todas as conferências (inclusive as consultas ao Jira e
ao Linear) sem criar nada. Nenhuma credencial é impressa.

### Dependência

Requer o `ms-ticket-generator` (o instalador instala junto), `jq`, `curl`
e, para o Jira, `perl`.

### Testes

```bash
bash ms-ticket-include-board/tests/run.sh
```

Bash puro, com um `curl` falso que responde como os três boards: confere
a escolha de board e destino, o mapeamento de tipo, prioridade e labels,
a conversão para wiki markup, as opções reais devolvidas quando o valor
não existe no Jira, a gravação do Board no ticket e a recusa em inserir
duas vezes.
