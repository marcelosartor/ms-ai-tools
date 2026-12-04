---
name: ms-ticket-include-board
description: Insere no board configurado (ClickUp, Jira ou Linear) um ticket gerado pelo ms-ticket-generator — título, descrição, tipo, prioridade e labels — e grava o id e a URL criados de volta no ticket. Aceita um arquivo de ticket, ou um arquivo/texto de contexto, que primeiro vira ticket pelo ms-ticket-generator. Use quando o usuário pedir para criar, abrir, subir, cadastrar ou inserir um ticket, uma issue ou um card no board, no ClickUp, no Jira ou no Linear. Aceita <arquivo de ticket>, --file <caminho> ou --text "<conteúdo>", e --dest <board>:<alvo>.
license: Apache-2.0
metadata:
  version: 0.2.0
  requires: [ms-ticket-generator]
---

# Inserção de ticket no board

Entrada em `$ARGUMENTS`:

- **Arquivo de ticket** (`docs-dev/ticket/ticket-<número>-<seq>-<título>.md`,
  gerado pelo `ms-ticket-generator`) — insere direto.
- `--file <caminho>` de um arquivo que **não** é ticket, ou
  `--text "<conteúdo>"` — invoca primeiro a skill `ms-ticket-generator`
  com a mesma origem; os tickets que ela gravar são a entrada desta.
- `--dest <board>:<alvo>` (opcional) — destino desta execução, vencendo
  o `.env`: `clickup:<list_id>`, `jira:<PROJETO>[/<tipo>]`,
  `linear:<time>[/<projeto>]`.

Arquivo é ticket quando o nome segue o padrão acima **e** a primeira linha
é o título (`# …`) com os campos Tipo e Board na tabela — o script
confere (código 3 se não for). Sem nenhuma entrada, perguntar ao usuário.

O `ms-ticket-generator` precisa estar instalado (ele traz o `ticket.json`
de tipos e prioridades); sem ele, avisar e parar.

## Procedimento

1. **Obter os tickets.** Arquivo de ticket: ele mesmo. Contexto: invocar
   o `ms-ticket-generator` e usar a lista de caminhos que ele devolver; se
   ele falhar ou o usuário desistir, parar.

2. **Confirmar antes de criar.** Mais de um ticket: mostrar a lista
   (título, tipo, prioridade de cada) e confirmar que todos vão para o
   board. Um só: seguir. Criar no board é visível para o time — nunca
   criar sem o usuário saber o que vai subir.

3. **Inserir cada ticket**, na ordem de `<seq>`:

   ```bash
   scripts/include-board.sh <ticket.md> [--dest <board>:<alvo>]
   ```

   e tratar o código de saída (a saída vem em linhas `chave: valor`):

   | Código | O que fazer |
   |---|---|
   | 0 | Criado: guardar `board`, `id`, `url`. Se vier `labels_ignoradas`, avisar que essas labels não existem no time do Linear e ficaram de fora. |
   | 3 | Não é ticket do pool: oferecer gerar com o `ms-ticket-generator` a partir dele. |
   | 4 | Já está no board (`motivo` traz o id): avisar e pular — nunca criar de novo. |
   | 5 | Sem credencial: dizer ao usuário para configurar o board em `~/.config/ms-ai-tools/.env` (ver README) e parar. |
   | 6 | Vários boards possíveis (`opcoes`): perguntar qual usar e o destino, e rodar de novo com `--dest`. |
   | 7 | Board sem destino (`variavel`): perguntar o destino (lista, projeto ou time), rodar de novo com `--dest`, e **oferecer** gravar `<variavel>=<valor>` no `~/.config/ms-ai-tools/.env` para as próximas vezes — só grava com o "sim" do usuário, acrescentando a linha sem tocar nas outras. |
   | 8 | Tipo ou prioridade sem correspondente (`motivo`, `opcoes` = valores reais do board ou do `ticket.json`): perguntar qual usar, entre as opções, e rodar de novo com `--tipo-board <nome>` ou `--prioridade-board <nome>`. Se o valor escolhido vale para os próximos tickets, **oferecer** atualizar o mapeamento `board` daquele tipo/prioridade no `ticket.json` da empresa (`~/.config/ms-ai-tools/ticket.json`). |
   | 9 | A API recusou (`motivo`): mostrar o motivo e parar os tickets restantes. |

   O script grava o board (`ClickUp 86abc — <url>`) no campo **Board**
   do próprio ticket; não editar o ticket à mão para isso.

4. **Reportar.** Para cada ticket: id e URL no board, ou por que não
   subiu. Dependência entre os tickets ("Depende de") fica só no texto da
   descrição — dizer isso quando houver. Sugerir o próximo passo do
   fluxo, sem executá-lo: `/ms-prd-generator --ticket <id>`.

## Credenciais

Lidas pelo script do `~/.config/ms-ai-tools/.env` compartilhado do pool,
nunca impressas, nunca lidas por você para mostrar ao usuário. Gravar
destino no `.env` (código 7) é a única escrita permitida nele.
