# ms-prd-generator

## Descrição

Gera um PRD (Product Requirements Document) em markdown com os
requisitos escritos em **EARS**, montado a partir das **histórias de
usuário (US)** da feature. O PRD é a base do restante do fluxo de
Spec-Driven Development (SDD) do pool [ms-ai-tools](../README.md): quem
projeta, quebra em tasks e implementa trabalha a partir dele, não do
ticket bruto.

Cada critério de aceite (Gherkin) de cada US vira pelo menos um critério
EARS no PRD, com a origem declarada (`origem: US-86ajrqjc7-001/CA-02`), e
uma matriz de rastreabilidade liga CA → RF → RN → tela/mensagem → teste.
O PRD segue um template fixo de 19 seções, explicadas uma a uma em
[O template, seção por seção](#o-template-seção-por-seção).

**Palavras-chave EARS em inglês** (`WHEN`, `WHILE`, `IF … THEN`,
`WHERE`, `SHALL`), com o resto da frase em português: é o que o validador
do [tlc-spec-driven](../tlc-spec-driven/README.md), a etapa seguinte do
fluxo, reconhece. A referência completa que a skill segue está em
[`references/ears.md`](references/ears.md).

### Referência

O EARS (Easy Approach to Requirements Syntax) é de Alistair Mavin et al.,
"Easy Approach to Requirements Syntax (EARS)", IEEE RE'09, 2009. A skill
usa o conceito; texto, templates e código são do pool.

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

Esta skill é o `ms-prd-generator` no centro do diagrama. É o **fim da
especificação**: recebe o ticket (do board com `--ticket`,
o arquivo do `ms-ticket-generator` com `--file`, ou texto solto com
`--text`), chama o `ms-us-generator` para quebrá-lo em histórias e monta
o PRD a partir delas. O PRD aprovado no DoR é a entrada do
[tlc-spec-driven](../tlc-spec-driven/README.md), que faz Design, Tasks e
Execute — e cujo validador reconhece as palavras-chave EARS do PRD.

PRD gerado de um arquivo de ticket herda o número dele:
`ticket-seq001-002-….md` → `prd-seq001-002.md`.

## Por que o PRD importa

Em SDD, o código nasce de uma especificação acordada, não do que parece
razoável enquanto se escreve. O PRD é essa especificação: o documento
único que diz **o que** a feature precisa fazer, **por que** e **como se
sabe que ficou pronta** — antes de alguém decidir como implementar.

Sem ele, cada etapa seguinte reinterpreta o ticket por conta própria:
quem projeta supõe o escopo, quem implementa supõe a regra, quem testa
supõe o resultado esperado, e as três suposições raramente coincidem. O
PRD fecha essas portas de uma vez:

- **Requisito testável em vez de intenção.** Cada critério em EARS tem
  gatilho, condição e um único `SHALL` — vira um teste, não uma
  discussão. "Tratar erros" não passa; `IF o pagamento for recusado, THEN
  o sistema SHALL exibir MSG-02` passa.
- **Rastreabilidade.** Todo requisito aponta para a história e o critério
  de aceite que o originaram, e todo critério aponta para o teste que o
  cobre. Requisito sem origem é requisito inventado; critério sem teste é
  risco não declarado.
- **O que não se sabe fica visível.** O que as US não dizem vira Lacuna,
  com dono e marcação de bloqueio, em vez de virar suposição silenciosa
  no código.
- **Portões explícitos.** O DoR diz quando a feature está pronta para ser
  projetada; o DoD, quando está pronta de verdade. "Está pronto?" deixa
  de ser opinião.
- **Entrada estável para a IA.** O `tlc-spec-driven` e qualquer agente
  que planeje ou implemente leem um formato fixo, e não um ticket com
  comentários contraditórios.

## O template, seção por seção

O template está em [`templates/prd.md`](templates/prd.md). Toda seção é
preenchida a partir das US; o que elas não sustentam fica em branco ou
vira Lacuna.

**Cabeçalho.** Status (sempre começa `Rascunho`), plataforma, épico, US
de origem, autor, PO, Dev responsável, estimativa, versão e data.
Identifica o documento e responde "de quem é e de onde veio". PO, Dev e
estimativa só são preenchidos se alguém os nomear — o DoR cobra os três.

**1. Contexto e Problema.** A dor atual, as evidências e a diferença
entre a situação atual e a desejada, consolidadas das US. É o que
justifica a feature existir; sem isso, não há como julgar se uma
solução resolve o problema certo.

**2. Objetivos e métricas de sucesso.** Objetivos mensuráveis
(`OBJ-01`) e a tabela métrica / valor atual / meta / como medir. Só
entra número que as US ou o contexto trazem; sem número, a métrica vira
Lacuna. É o que permite dizer depois se a feature funcionou, não só se
foi entregue.

**3. Fora de Escopo.** A união dos "Fora de Escopo" das US mais as
exclusões de produto. Tão importante quanto o escopo: é o que impede a
feature de crescer durante a implementação.

**4. Personas / Atores.** Quem interage com a feature, com descrição,
permissões relevantes e as US de cada um. Requisito de permissão e de
visibilidade depende disso.

**5. Glossário.** Termos do domínio com definição única. Evita que
"pedido", "ordem" e "compra" sejam três coisas no código.

**6. Convenção EARS e Regra de Conversão.** Fixa: palavras-chave em
inglês (`WHEN`, `WHILE`, `IF … THEN`, `WHERE`, `SHALL`), resto em
português, e a tabela de como cada forma de Gherkin vira EARS. Fica no
PRD para que quem o lê saiba a regra usada, sem depender desta skill.

**7. Requisitos Funcionais.** O núcleo do documento. Cada `RF-001`… agrupa
uma capacidade, com descrição, prioridade (Must/Should/Could, herdada da
US), US de origem, regras e telas usadas, e os critérios em EARS — cada
um com um `SHALL` e a origem `(origem: US-…/CA-XX)`. Todo CA de toda US
gera ao menos um critério.

**8. Requisitos Não Funcionais.** Desempenho, segurança, LGPD,
acessibilidade, auditoria, disponibilidade — também em EARS e com
origem. Ficam separados porque atravessam vários RFs.

**9. Regras de Negócio.** Catálogo único de regras (`RN-01`…)
independentes de fluxo, com onde são usadas. As RNs de US diferentes são
renumeradas sem colisão; a mesma regra fica com um ID só. Regra no
catálogo muda em um lugar; regra espalhada nos RFs muda em vários.

**10. Telas e Mensagens.** Catálogo de telas (`TELA-01`) e mensagens
(`MSG-01`, com o texto exato quando conhecido), por plataforma. É onde
protótipos, prints e contratos são linkados.

**11. Restrições de Decisão (ADRs vigentes).** Decisões de arquitetura
**já tomadas** que restringem a feature. Decisão ainda em aberto não
entra aqui: vai para Lacunas, como candidata a ADR.

**12. Dependências e Premissas.** Outras US, sistemas, APIs e times de
que a feature depende, e o que se assume como verdade. Premissa que a
IA identificou e o contexto não afirma entra marcada como tal.

**13. Riscos.** Cada risco com ID (`R-01`), impacto e mitigação. O ID
existe porque a estratégia de testes cobre riscos, não só critérios.

**14. Lacunas.** Toda pergunta sem resposta: as herdadas das US e as do
próprio PRD, com origem, responsável, status e **Bloqueia DoR?**. Lacuna
bloqueante aberta impede o PRD de passar no DoR.

**15. Estratégia de Testes.** Por **risco e valor, não por cobertura**.
Uma linha por teste (`TST-01`): nível, CA ou risco que justifica o
teste, o que valida e que bug previne. Regras:

- teste sem CA ou risco de referência não existe;
- cada comportamento no nível mais baixo que o valide com confiança
  (unitário > integração > E2E), sem repetir a verificação em dois
  níveis;
- unitário só para regra, cálculo, validação e lógica condicional;
  integração só nas fronteiras de risco real (banco, contrato de API,
  mensageria, serviço externo); E2E só para jornadas críticas, **no
  máximo 3**;
- nada de teste que só verifica mock.

Fecha com **Fora do escopo de testes** (o que não é testado, e por quê)
e **Riscos residuais** (o que fica sem cobertura automatizada). O nível é
abstrato: o PRD não conhece a stack.

**16. Matriz de Rastreabilidade.** Uma linha por CA de US, apontando
RF/RNF, RN, TELA/MSG, ADR e os testes (`TST`) que o cobrem. É a
conferência de que nada se perdeu entre a história e o teste — e o que
mostra o impacto quando um CA muda.

**17. DoR — Definition of Ready.** Portão de entrada para o Design, com
12 itens: problema e objetivo com métrica, escopo revisado com o PO,
requisitos em EARS com ID e prioridade, critério com origem para todo RF
Must/Should, todo CA na matriz, US de origem prontas, catálogos
consistentes, protótipos/contratos linkados, dependências destravadas,
nenhuma lacuna bloqueante, PO e Dev definidos, estimativa que cabe numa
iteração. Termina com `Resultado: __/12 → Pronto para Design?`. Sai
desmarcado: quem avalia é o PO.

**18. DoD — Definition of Done.** Portão de saída. Itens fixos do time
(merge, testes, code review, CI, documentação, homologação, aceite do
PO) mais os desta feature: os testes da estratégia passando e os riscos
residuais aceitos pelo PO.

**19. Histórico de Alterações.** Versão, data, autor e mudança. O PRD é
um documento vivo; o histórico diz o que mudou depois que alguém já
começou a trabalhar a partir dele.

## Como usar

```bash
/ms-prd-generator --ticket <id> [--refresh]
/ms-prd-generator --file <caminho>
/ms-prd-generator --text "<conteúdo>"
/ms-prd-generator --us <número>
```

Exemplos:

```bash
/ms-prd-generator --ticket 86ajrqjc7
/ms-prd-generator --ticket ENG-451 --refresh   # busca o ticket de novo
/ms-prd-generator --file docs/feature-exemplo.md
/ms-prd-generator --text "Adicionar botão de exportar CSV na tela de relatórios"
/ms-prd-generator --us 86ajrqjc7              # usa as US já existentes (ex.: editadas pelo PO)
```

Com `--ticket`, `--file` ou `--text`, a skill calcula o `<número>` e
chama o [ms-us-generator](../ms-us-generator/README.md) com a mesma
origem e esse número, para US e PRD saírem amarrados. Se já existirem US
para o número, o `ms-us-generator` pergunta se reaproveita ou regenera.
Com `--us`, pula a geração e usa `docs-dev/us/us-<número>-*.md` como estão.

Grava em `docs-dev/prd/prd-<número>.md`, na raiz do projeto onde a skill
está rodando (não no pool). O número é o id do ticket, o nome do arquivo
em slug (o número do ticket, se o arquivo for um ticket do
`ms-ticket-generator`) ou um sequencial `seqNNN` compartilhado com
`docs-dev/ticket/` e `docs-dev/us/`. Rodar de
novo para o mesmo número pergunta antes de sobrescrever o PRD.

Status sai `Rascunho` e o DoR e o DoD saem desmarcados: quem avalia é
o PO. O que as US não dizem vira Lacuna, não requisito inventado.

### Dependência

Requer a skill `ms-us-generator` (que por sua vez usa a
`ms-context-raw-generator` para `--ticket`); o instalador instala as duas
junto. Sem credenciais próprias — usa a configuração de board do
[ms-context-raw-generator](../ms-context-raw-generator/README.md).

### Testes

```bash
bash ms-prd-generator/tests/run.sh
```

Confere que `scripts/id.sh` é idêntico ao do `ms-us-generator` (é ele que
amarra US e PRD) e que o template não tem palavra-chave EARS em
português, `HU` nem critério com mais de um `SHALL`, e que as seções
estão numeradas em sequência, com Estratégia de Testes, DoR e DoD.
