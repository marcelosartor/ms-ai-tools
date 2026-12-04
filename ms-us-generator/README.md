# ms-us-generator

## Descrição

Gera uma ou mais **histórias de usuário (US)** em markdown a partir de um
ticket de board (ClickUp, Jira ou Linear), de um arquivo local ou de
texto colado. Cada US tem narrativa (Como / quero / para), contexto, fora
de escopo, critérios de aceite em **Gherkin** (Dado / Quando / Então),
regras de negócio, requisitos não funcionais observáveis, telas e
mensagens, rastreabilidade, dependências, lacunas e um checklist de
Definition of Ready.

O que é determinístico, por script: o número que amarra US e PRD
(`scripts/id.sh`), os nomes de arquivo e a limpeza na regeneração
(`scripts/us-files.sh`) e os metadados que vêm do board
(`scripts/meta-init.sh`). Fatiar o contexto em histórias e escrever os
cenários é trabalho da IA, sempre limitado ao que o contexto diz — o que
falta vira Lacuna, não suposição.

## Onde se encaixa no fluxo SDD

```
contexto (arquivo ou texto)
        │
        ▼
ms-ticket-generator ──▶ docs-dev/ticket/ticket-<n>-<seq>-<título>.md
        │                         │
        ▼ (opcional)              │
ms-ticket-include-board ──▶ board │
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

Esta skill é o `ms-us-generator` no meio do diagrama. É a etapa do fluxo
de Spec-Driven Development (SDD) do pool
[ms-ai-tools](../README.md) que vem **antes do PRD**: o `ms-prd-generator`
a chama e converte cada critério de aceite em requisito EARS. Também roda
sozinha, quando o que se quer são só as histórias.

A entrada costuma ser um ticket — do board (via `ms-context-raw-generator`)
ou o arquivo gerado pelo `ms-ticket-generator`. Quando o ticket tem a
estrutura do `ms-ticket-generator` (mesmo depois de ir para o board), a
skill a aproveita em vez de reler o texto como prosa:

- os **critérios de aceite em rascunho** do ticket são a base dos CAs,
  distribuídos pelas US e refinados — nenhum é descartado em silêncio;
- cada **pergunta em aberto** (`P-xx`) vira Lacuna da US a que se refere,
  mantendo o `P-xx`;
- fora do escopo, riscos, dependências e restrições vão para as seções
  equivalentes; notas técnicas não viram requisito.

US gerada de um arquivo de ticket herda o número dele:
`ticket-seq001-002-….md` → `us-seq001-002-001-….md`.

## Por que a US importa

A US é o primeiro ponto em que o pedido vira algo verificável. O ticket
diz o que alguém quer em linguagem livre; a história diz **quem** quer,
**o quê** e **para quê**, e os critérios de aceite dizem, com exemplos
concretos, **como se sabe que funcionou**.

Ela importa por três motivos:

- **É negociada com o PO, na linguagem dele.** Gherkin (Dado / Quando /
  Então) é lido e validado por quem não programa. Discordância sobre um
  cenário aparece aqui, quando custa uma conversa, e não no code review.
- **Fatia a feature em partes testáveis.** Uma US por persona +
  capacidade: cada uma pode ser entendida, estimada e aceita sozinha.
- **Alimenta o PRD sem perda.** Cada critério de aceite vira ao menos um
  requisito EARS no PRD, com origem declarada. O que não está nas US não
  chega ao PRD — por isso as lacunas são registradas aqui, e não
  resolvidas por suposição.

## Gherkin na US, EARS no PRD

**Gherkin** é uma forma estruturada de escrever um exemplo de
comportamento, em linguagem natural, com palavras-chave fixas:

```gherkin
Cenário: cliente cancela pedido ainda não pago
  Dado o pedido 1042 do cliente "Ana", com status "aguardando pagamento"
  Quando Ana toca em "Cancelar pedido" no app
  Então o pedido 1042 passa para "cancelado"
```

**Dado** é o estado antes (quem, com que dados), **Quando** é a ação ou o
evento, **Então** é o resultado observável; **E** e **Mas** continuam o
passo anterior. Vem do BDD (Behaviour-Driven Development) e da ferramenta
Cucumber, mas aqui é só formato de escrita — nenhuma ferramenta é
exigida.

Na US, o Gherkin é a **forma final** do critério de aceite, porque a US é
negociada com o PO, na linguagem dele: ele lê o cenário e diz "não é bem
isso", e o `Dado` carrega o exemplo concreto que ele valida — e que
expõe os casos que faltam (e se o pedido já foi pago?). O `Então` obriga
a dizer como se sabe que funcionou, que é o que o teste vai verificar.

No PRD, o mesmo comportamento vira **EARS** (`WHEN … o sistema SHALL …`):
a regra geral que cobre os exemplos, do ponto de vista do sistema, no
formato que o design e os testes consomem. Cada artefato fica no formato
de quem o lê — e por isso esta skill cuida para que cada `Então` tenha
**um** resultado observável: resultado vago ou duplo aqui vira requisito
vago ou duplo lá.

## O template, seção por seção

O template está em [`templates/us.md`](templates/us.md). Toda seção sai
do contexto (ticket, arquivo ou texto); o que o contexto não diz fica em
branco ou vira Lacuna.

**Título.** `US-<número>-<seq>: <título no infinitivo>` — o ID que o PRD
cita (`US-86ajrqjc7-001/CA-02`) e um título que diz a ação.

**Tabela de campos.** Status (sempre começa `Rascunho`), prioridade
(Must/Should/Could), plataforma, épico, autor e data. Vêm do board e do
git pelo `meta-init.sh`; a IA só completa o que o contexto diz
explicitamente. A prioridade é herdada pelo RF no PRD.

**Narrativa.** "Como <persona>, quero <ação>, para <benefício>". O
"para" é a parte que mais importa: é o que permite julgar se uma solução
alternativa serve. Sem benefício declarado no contexto, entra o mais
literal possível e a dúvida vai para Lacunas.

**Contexto.** Por que a história existe agora: a dor, a evidência, o
gatilho de negócio, a situação atual vs. a desejada. Vira a seção 1 do
PRD.

**Fora de Escopo.** O que esta história explicitamente não cobre.
Impede o "já que estamos aqui" durante a implementação.

**Critérios de Aceite.** O núcleo da US. Cenários `CA-01`, `CA-02`… em
Gherkin: caminho feliz, erro/exceção e limite/borda, quando o contexto
dá base para cada um — cenário sem base não é inventado. Cada `Então`
descreve **um resultado observável** (tela, mensagem, registro, status),
porque cada CA vira um critério EARS com um `SHALL`: resultado vago ou
duplo aqui vira requisito vago ou duplo no PRD.

**Regras de Negócio.** Regras independentes de fluxo (`RN-01`…), com os
CAs em que se aplicam. Separadas dos cenários para não se repetirem em
cada um; no PRD, entram num catálogo único.

**Requisitos Não Funcionais Observáveis.** Desempenho, segurança,
acessibilidade etc., só quando o contexto os traz e de forma que dê para
verificar ("até 2s no p95", não "rápido").

**Telas e Mensagens.** Telas (`TELA-01`) e mensagens (`MSG-01`) usadas
pelos CAs, por plataforma. Texto exato da mensagem só quando o contexto
o traz.

**Rastreabilidade.** Casos de uso e ADRs que o contexto cita como já
existentes. A linha `RF` fica em branco: quem a preenche é o PRD.

**Depende de.** Outras US do mesmo número, sistemas, APIs ou times de
que esta história depende. Define a ordem de implementação.

**Lacunas.** Toda pergunta que o contexto não responde, com responsável,
status e se bloqueia. O PRD herda todas.

**Definition of Ready.** Checklist para a história ser considerada
pronta: narrativa validada com o PO, CAs completos, nenhuma lacuna
bloqueante, RNs no catálogo, telas/mensagens identificadas. Sai
desmarcado — quem valida é o PO — e é um dos itens do DoR do PRD.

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
docs-dev/us/us-<número>-<seq>-<título>.md    ex.: us-86ajrqjc7-001-cancelar-pedido-nao-pago.md
docs-dev/us/us-<número>-meta.json
```

- `<número>`: o id do ticket; o nome do arquivo em slug (ou o número do
  ticket, se o arquivo for um ticket do `ms-ticket-generator`); ou
  `seqNNN` para texto colado (sequência compartilhada com `docs-dev/ticket/`
  e `docs-dev/prd/`, para ticket, US e PRD da mesma origem saírem com o mesmo
  número).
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
com `docs-dev/prd/`), nomes, listagem e limpeza sem tocar outro número
(`us-files.sh`) e o mapeamento de metadados do board (`meta-init.sh`).
