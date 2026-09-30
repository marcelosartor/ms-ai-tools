# ms-prd-generator

## Descrição

Gera um PRD (Product Requirements Document) em markdown com os
requisitos escritos em **EARS**, montado a partir das **histórias de
usuário (US)** da feature. O PRD é a base do restante do fluxo de
Spec-Driven Development (SDD) do pool [ms-ai-tools](../README.md): quem
projeta, quebra em tasks e implementa trabalha a partir dele, não do
ticket bruto.

O fluxo:

```
ms-prd-generator ──chama──▶ ms-us-generator ──(se ticket)──▶ ms-context-raw-generator
      │                            │
      ▼                            ▼
temp/prd/prd-<número>.md    temp/us/us-<número>-<seq>-<título>.md
```

Cada critério de aceite (Gherkin) de cada US vira pelo menos um critério
EARS no PRD, com a origem declarada (`origem: US-86ajrqjc7-001/CA-02`), e
uma matriz de rastreabilidade liga CA → RF → RN → tela/mensagem. O PRD
segue um template fixo de 17 seções (contexto, objetivos e métricas, fora
de escopo, personas, glossário, convenção EARS, RF, RNF, regras de
negócio, telas e mensagens, ADRs, dependências, riscos, lacunas, matriz,
gate de aprovação, histórico).

**Palavras-chave EARS em inglês** (`WHEN`, `WHILE`, `IF … THEN`,
`WHERE`, `SHALL`), com o resto da frase em português: é o que o validador
do [tlc-spec-driven](../tlc-spec-driven/README.md), a etapa seguinte do
fluxo, reconhece. A referência completa que a skill segue está em
[`references/ears.md`](references/ears.md).

### Referência

O EARS (Easy Approach to Requirements Syntax) é de Alistair Mavin et al.,
"Easy Approach to Requirements Syntax (EARS)", IEEE RE'09, 2009. A skill
usa o conceito; texto, templates e código são do pool.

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
Com `--us`, pula a geração e usa `temp/us/us-<número>-*.md` como estão.

Grava em `temp/prd/prd-<número>.md`, na raiz do projeto onde a skill
está rodando (não no pool). O número é o id do ticket, o nome do arquivo
em slug ou um sequencial `seqNNN` compartilhado com `temp/us/`. Rodar de
novo para o mesmo número pergunta antes de sobrescrever o PRD.

Status sai `Rascunho` e o gate de aprovação sai desmarcado: quem aprova é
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
português, `HU` nem critério com mais de um `SHALL`.
