# ms-ticket-generator

## Descrição

Gera um ou mais **tickets** em markdown a partir de um arquivo local ou de
texto colado: o pedido escrito de forma que o resto do fluxo de
Spec-Driven Development (SDD) do pool [ms-ai-tools](../README.md) consiga
trabalhar sem voltar a perguntar o básico. Cada ticket tem contexto,
problema, objetivo, escopo, fora do escopo, critérios de aceite em
**Gherkin** (rascunho), restrições, perguntas em aberto, riscos e, quando
o contexto traz, notas técnicas.

O objetivo é fechar o pedido **antes** de alguém começar a especificar:

- **Nada obrigatório fica em branco.** Se o contexto não sustenta uma
  seção obrigatória (problema, objetivo, critérios de aceite…), a skill
  pergunta ao usuário, em rodadas, sempre com uma resposta recomendada
  para ele só confirmar quando servir. O que ninguém souber responder
  vira Pergunta em aberto, visível — não suposição.
- **O pedido, não a solução.** O ticket diz o quê e por quê. Decisão
  técnica já tomada vai em Restrições; pista de implementação vai em
  Notas técnicas, marcada como não normativa. Quem decide o "como" é a
  etapa de Design — se o ticket trouxer a solução pronta, as US e o PRD
  herdam escolha técnica como se fosse requisito.
- **Um ticket por entrega.** Contexto com mais de uma entrega
  independente vira mais de um ticket — e a skill mostra o fatiamento
  para você confirmar antes de gravar.
- **Tipos e prioridades da sua empresa.** Vêm de um arquivo de
  configuração editável, não de lista fixa na skill.

## Onde se encaixa no fluxo SDD

```
contexto (arquivo ou texto)
        │
        ▼
ms-ticket-generator ──▶ docs-dev/ticket/ticket-<n>-<seq>-<título>.md      ◀── você está aqui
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

É a **primeira etapa**: transforma um pedido solto (e-mail, ata, conversa,
documento) no ticket que as demais consomem. Daí há dois caminhos:

- **Pelo board**: o [ms-ticket-include-board](../ms-ticket-include-board/README.md)
  cria o ticket no ClickUp, no Jira ou no Linear, e o fluxo segue com
  `/ms-prd-generator --ticket <id>` — o time vê e comenta o ticket onde já
  trabalha.
- **Direto**: `/ms-prd-generator --file docs-dev/ticket/ticket-….md` gera as
  US e o PRD a partir do arquivo, sem passar pelo board. As US e o PRD
  herdam o número do ticket (`ticket-seq001-002-….md` → `us-seq001-002-…`,
  `prd-seq001-002.md`).

Nos dois caminhos, o [ms-us-generator](../ms-us-generator/README.md)
reconhece a estrutura do ticket: os critérios de aceite em rascunho viram
a base dos critérios das US, e cada pergunta em aberto (`P-xx`) vira
Lacuna da US a que se refere.

## Como usar

```bash
/ms-ticket-generator --file <caminho>
/ms-ticket-generator --text "<conteúdo>"
```

Exemplos:

```bash
/ms-ticket-generator --file docs/ata-reuniao-cliente.md
/ms-ticket-generator --text "Cliente quer cancelar pedido ainda não pago pelo app; hoje só o atendimento cancela"
```

Grava na raiz do projeto onde a skill está rodando (não no pool):

```
docs-dev/ticket/ticket-<número>-<seq>-<título>.md    ex.: ticket-seq001-001-cancelar-pedido-nao-pago.md
```

- `<número>`: o nome do arquivo de origem em slug, ou `seqNNN` para texto
  colado — sequência compartilhada com `docs-dev/us/` e `docs-dev/prd/`.
- `<seq>`: `001`, `002`… — um contexto pode render mais de um ticket.
- `<título>`: o título do ticket, curto e no infinitivo, em slug.

Rodar de novo para o mesmo número pergunta se você quer reaproveitar os
tickets existentes ou regenerar (regenerar apaga os daquele número antes,
para nenhum ficar órfão).

### As perguntas

Quando falta algo obrigatório, a skill pergunta em rodadas numeradas:

```
❓ **Q1 - Problema: o que acontece hoje?**: o contexto diz o que o cliente
quer, mas não o que dá errado sem isso.

➡️ Hoje só o atendimento cancela pedido; o cliente liga e espera.
```

Responda "ok" para aceitar a recomendação, ou com a sua resposta. "Não
sei" é uma resposta válida: o ticket sai com a dúvida em Perguntas em
aberto. Tipo é sempre obrigatório; prioridade, só se você souber.

## Configuração: tipos e prioridades

Os tipos de ticket, as seções obrigatórias de cada um e as prioridades
ficam em:

```
~/.config/ms-ai-tools/ticket.json        ($MS_AI_TOOLS_CONFIG_DIR muda o diretório)
```

O instalador cria o arquivo com a lista padrão (cópia de
[`config/ticket.json`](config/ticket.json)) na primeira instalação e
**nunca o sobrescreve** — nem numa atualização da skill. Sem ele, a skill
usa a cópia de fábrica. Edite para a sua empresa:

```json
{
  "tipos": [
    {
      "id": "bug",
      "label": "Bug",
      "descricao": "Comportamento diferente do esperado em algo que já existe",
      "secoes_extras": ["Reprodução"],
      "obrigatorias": ["Contexto", "Problema", "Objetivo", "Escopo", "Fora do escopo", "Reprodução", "Critérios de aceite"],
      "board": { "clickup": "bug", "jira": "Bug", "linear": "Bug" }
    }
  ],
  "prioridades": [
    { "id": "alta", "label": "Alta", "board": { "clickup": 2, "jira": "High", "linear": 2 } }
  ]
}
```

| Campo | Para que serve |
|---|---|
| `tipos[].id` / `label` | Identificador e nome mostrado ao usuário; o `label` é o que vai no ticket. |
| `tipos[].descricao` | Aparece junto da opção quando a skill pergunta o tipo. |
| `tipos[].obrigatorias` | Seções que, faltando, geram pergunta. Use os títulos de seção do template. |
| `tipos[].secoes_extras` | Seções que só este tipo tem (ex.: Reprodução no Bug); nos outros tipos elas são removidas. |
| `tipos[].board` | Como o tipo vai para cada board: issue type no Jira, label nos outros dois. Usado pelo `ms-ticket-include-board`. |
| `prioridades[].board` | Prioridade nativa de cada board: número no ClickUp e no Linear (1 urgente … 4 baixa), nome no Jira. |

Padrão de fábrica: tipos **Feature**, **Melhoria** e **Bug** (o Bug exige
a seção Reprodução); prioridades **Urgente**, **Alta**, **Normal** e
**Baixa**. Na volta, o `ms-us-generator` lê Urgente/Alta como Must,
Normal como Should e Baixa como Could.

Quando a skill precisa perguntar o tipo ou a prioridade, as opções vêm
deste arquivo — tipo que não está nele não é oferecido. Arquivo
inválido (sem tipos, tipo sem `id`/`label`/`obrigatorias`) é erro, com a
mensagem dizendo o que falta.

## O que é Gherkin, e por que o ticket o usa

**Gherkin** é uma forma estruturada de escrever um exemplo de
comportamento, em linguagem natural, com palavras-chave fixas:

```gherkin
Cenário: cliente cancela pedido ainda não pago
  Dado o pedido 1042 do cliente "Ana", com status "aguardando pagamento"
  Quando Ana toca em "Cancelar pedido" no app
  Então o pedido 1042 passa para "cancelado"
  E Ana recebe a mensagem "Pedido cancelado"
```

- **Dado** — o estado antes: quem, com que dados, em que situação.
- **Quando** — a ação ou o evento.
- **Então** — o resultado que dá para observar (tela, mensagem, registro,
  status).
- **E** / **Mas** — continuam o passo anterior.

Nasceu no BDD (Behaviour-Driven Development) e é a linguagem da
ferramenta Cucumber, mas aqui é usado como **formato de escrita**, sem
exigir ferramenta nenhuma.

Por que no ticket:

- **Quem pede consegue ler e corrigir.** Não é código nem jargão: o PO, o
  cliente ou o suporte leem o cenário e dizem "não é bem isso" — no
  ticket, quando custa uma conversa, e não no code review.
- **Força o exemplo concreto.** "O cliente pode cancelar" esconde as
  perguntas; "Dado o pedido 1042 com status aguardando pagamento" as
  expõe: e se já foi pago? E se já saiu para entrega? Cada pergunta
  dessas vira um novo cenário ou uma Pergunta em aberto.
- **O resultado precisa ser observável.** O `Então` obriga a dizer como se
  sabe que funcionou — que é exatamente o que um teste vai verificar.
- **É o formato do passo seguinte.** O `ms-us-generator` escreve os
  critérios das US em Gherkin; os do ticket entram lá como base, só
  refinados por persona. Depois, o `ms-prd-generator` converte cada
  cenário em requisito EARS.

Por isso os critérios do ticket são **rascunho**: o bastante para
entender o pedido e expor as dúvidas, sem a pretensão de cobrir tudo — a
cobertura é trabalho das US.

## O template, seção por seção

O template está em [`templates/ticket.md`](templates/ticket.md).
Seção opcional sem conteúdo é removida; obrigatória sem conteúdo vira
pergunta.

**Título.** Curto, no infinitivo, dizendo a entrega ("Cancelar pedido não
pago pelo app"). Vira o nome do arquivo e o título no board.

**Tabela de campos.** Tipo e Prioridade (do `ticket.json`), Labels,
Rastreabilidade (casos de uso, regras e ADRs **existentes** que o
contexto cita), Fontes (de onde veio o pedido), Depende de e Desbloqueia
(com o estado de cada dependência). **Board** sai vazio e é preenchido
pelo `ms-ticket-include-board` com o id e a URL criados.

**Contexto.** A situação atual: o que existe hoje, o que já foi
decidido, de onde vem o pedido. Fatos, não solução.

**Problema.** O que dá errado (ou deixa de acontecer) por causa da
situação atual, e quem sofre com isso. Separado do contexto para que
fique claro o que a entrega precisa resolver.

**Objetivo.** O que deve ser possível depois da entrega, do ponto de
vista de quem usa, em condições observáveis.

**Escopo.** Capacidades (o que passa a ser possível) e regras de negócio
já conhecidas (`RN-01`…), em linguagem de produto.

**Fora do escopo.** O que não entra nesta entrega e, quando o contexto
diz, para onde vai. É o que impede o ticket de crescer na implementação.

**Reprodução** (só Bug, no padrão). Passos, resultado esperado, resultado
obtido e ambiente. Vira o cenário de erro nas US.

**Critérios de aceite (rascunho, em Gherkin).** Caminho feliz, erro e
borda quando o contexto dá base, com dado concreto. Ver a seção acima.

**Restrições.** Decisões já tomadas que limitam a solução: ADR, padrão
adotado, norma, lei. Decisão em aberto não entra aqui — vira pergunta.

**Perguntas em aberto.** `P-01`… com "por que importa": o que muda
conforme a resposta. Seguem para as US como Lacunas, com o mesmo `P-xx`.

**Riscos.** O que pode dar errado e a salvaguarda conhecida. Risco que a
IA identificou e o contexto não afirma sai marcado como tal.

**Notas técnicas (não normativas).** Pistas de implementação que o
contexto trouxe (módulo, tabela, endpoint). Ficam registradas para o
Design, mas não são requisito.

### Testes

```bash
bash ms-ticket-generator/tests/run.sh
```

Bash puro: confere o número (`id.sh`, idêntico ao do `ms-us-generator` e
do `ms-prd-generator`), nomes, listagem e limpeza sem tocar outro número
(`ticket-files.sh`), a leitura da configuração da empresa e da de fábrica
(`config.sh`) e que toda seção obrigatória do `ticket.json` existe no
template.
