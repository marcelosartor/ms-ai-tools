# ms-us-generator

## Descrição

Gera uma ou mais **histórias de usuário (US)** em markdown a partir de um
ticket de board (ClickUp, Jira ou Linear), de um arquivo local ou de
texto colado. Cada US tem narrativa (Como / quero / para), contexto, fora
de escopo, critérios de aceite em **Gherkin** (Dado / Quando / Então),
regras de negócio, requisitos não funcionais observáveis, telas e
mensagens, rastreabilidade, dependências, lacunas e um checklist de
Definition of Ready.

É a etapa do fluxo de Spec-Driven Development (SDD) do pool
[ms-ai-tools](../README.md) que vem antes do PRD: o `ms-prd-generator` a
chama e converte cada critério de aceite em requisito EARS. Também roda
sozinha, quando o que se quer são só as histórias.

Por que Gherkin na US e EARS só no PRD: a US é negociada com o PO, na
linguagem dele, e o `Dado` do Gherkin carrega o exemplo concreto que ele
valida. O EARS descreve a regra geral que cobre esses exemplos, do ponto
de vista do sistema, e é o formato que o design e os testes consomem.
Cada artefato fica no formato de quem o lê.

O que é determinístico, por script: o número que amarra US e PRD
(`scripts/id.sh`), os nomes de arquivo e a limpeza na regeneração
(`scripts/us-files.sh`) e os metadados que vêm do board
(`scripts/meta-init.sh`). Fatiar o contexto em histórias e escrever os
cenários é trabalho da IA, sempre limitado ao que o contexto diz — o que
falta vira Lacuna, não suposição.

## Como usar

```bash
/ms-us-generator --ticket <id> [--refresh]
/ms-us-generator --file <caminho>
/ms-us-generator --text "<conteúdo>"
/ms-us-generator ... --id <número>     # força o número (o ms-prd-generator usa)
```

Exemplos:

```bash
/ms-us-generator --ticket 86ajrqjc7
/ms-us-generator --file docs/pedido-do-cliente.md
/ms-us-generator --text "Cliente quer cancelar pedido ainda não pago pelo app"
```

Grava na raiz do projeto onde a skill está rodando (não no pool):

```
temp/us/us-<número>-<seq>-<título>.md    ex.: us-86ajrqjc7-001-cancelar-pedido-nao-pago.md
temp/us/us-<número>-meta.json
```

- `<número>`: o id do ticket; o nome do arquivo em slug; ou `seqNNN` para
  texto colado (sequência compartilhada com `temp/prd/`, para US e PRD da
  mesma origem saírem com o mesmo número).
- `<seq>`: `001`, `002`… — um ticket pode render várias histórias, e o PRD
  daquele número usa todas.
- O ID dentro do documento é `US-<número>-<seq>`, e o critério é citado
  como `US-<número>-<seq>/CA-01`.

**Metadados** (Status, Prioridade, Plataforma, Épico, Autor, Atualizada):
`meta.json` guarda cada campo com o valor e a fonte. Vêm primeiro do board
(`metadata.json` do `ms-context-raw-generator`: prioridade mapeada para
Must/Should/Could, plataforma pelas labels, épico/pai), do
`git config user.name` e da data; a IA completa só o que o contexto diz
explicitamente. O que ninguém achou fica **em branco** na US. Status
sai sempre `Rascunho`, e o Definition of Ready sai desmarcado — quem
valida é o PO.

**Reexecução:** se já existem US para aquele número, a skill pergunta se
você quer reaproveitar ou regenerar. Regenerar apaga todas as US e o
`meta.json` daquele número antes de gravar as novas (e diz o que apagou),
para uma história que deixou de existir não ficar órfã. Se você editou
US à mão, não regenere: use `/ms-prd-generator --us <número>`.

### Dependência

Requer a skill `ms-context-raw-generator` para `--ticket` (o instalador a
instala junto) e `jq`. Credenciais de board: as mesmas do
`ms-context-raw-generator`, no `~/.config/ms-ai-tools/.env` compartilhado.

### Testes

```bash
bash ms-us-generator/tests/run.sh
```

Bash puro: confere o número (`id.sh`, inclusive a sequência compartilhada
com `temp/prd/`), nomes, listagem e limpeza sem tocar outro número
(`us-files.sh`) e o mapeamento de metadados do board (`meta-init.sh`).
