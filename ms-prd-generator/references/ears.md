# EARS — referência para escrever os requisitos do PRD

EARS (Easy Approach to Requirements Syntax) é um conjunto de templates de
frase em linguagem natural controlada: gatilho, condição e resposta
sempre nas mesmas posições. É o que deixa design, tasks e testes saírem
do PRD sem ninguém adivinhar intenção. Criado por Alistair Mavin e
colegas na Rolls-Royce (RE'09, 2009).

Toda frase segue a mesma ordem:

```
<pré-condição opcional> <gatilho opcional>, o <sistema> SHALL <resposta do sistema>
```

## Palavras-chave deste pool

**Em inglês, em maiúsculas**, com o resto da frase em português:
`WHEN`, `WHILE`, `IF … THEN`, `WHERE`, `SHALL`. Nunca `QUANDO`/`DEVE`, e
nunca as duas formas no mesmo documento.

O motivo é a etapa seguinte: `tlc-spec-driven/scripts/validate_spec.py`
reprova critério de aceite sem `SHALL` e reconhece o padrão pelas
palavras-chave em inglês. A regra ubíqua escrita como "O sistema SHALL…"
passa (tem `SHALL`), só com aviso de padrão não reconhecido — o
validador procura "The … shall" — e esse aviso é aceito.

## Os padrões

| Padrão | Palavra-chave | Template | Exemplo |
|---|---|---|---|
| Ubíquo | — | O sistema SHALL <resposta> | O sistema SHALL registrar em log toda alteração de permissão. |
| Evento | WHEN | WHEN <gatilho>, o sistema SHALL <resposta> | WHEN o usuário solicitar recuperação de senha, o sistema SHALL enviar um link válido por 30 minutos. |
| Estado | WHILE | WHILE <estado>, o sistema SHALL <resposta> | WHILE o app estiver offline, o sistema SHALL armazenar os pedidos localmente. |
| Indesejado | IF … THEN | IF <condição indesejada>, THEN o sistema SHALL <resposta> | IF o gateway de pagamento não responder em 10 s, THEN o sistema SHALL cancelar a transação. |
| Opcional | WHERE | WHERE <feature> estiver habilitada, o sistema SHALL <resposta> | WHERE o MFA estiver habilitado, o sistema SHALL exigir o segundo fator após o login. |
| Complexo | combinação | WHILE <estado>, WHEN <gatilho>, o sistema SHALL <resposta> | WHILE a conta estiver bloqueada, WHEN o usuário tentar login, o sistema SHALL exibir o tempo restante de bloqueio. |

O padrão já diz o tipo de teste: evento é teste de ação e resposta,
estado é teste de pré-condição, indesejado é teste de erro, opcional é
teste com a feature ligada e desligada.

## Regras de escrita

- **Um SHALL por frase.** Duas ações ligadas por "e" viram dois critérios,
  cada um com seu teste.
- **Resposta observável.** O que se vê ou se mede (tela, mensagem,
  registro, status HTTP), não a intenção.
- **Sem termos vagos.** "Rápido", "amigável", "adequado", "quando
  possível" viram número — se o contexto não dá o número, vira Lacuna,
  não número inventado.
- **Sem implementação.** O requisito diz o quê; tabela, framework e
  endpoint ficam no design.
- **Sistema nomeado** quando houver mais de um sistema no contexto (use o
  nome que o contexto usa); com um só, "o sistema".

| Anti-padrão | Problema | Reescrita |
|---|---|---|
| O sistema deve ser rápido. | Vago, não testável | WHEN o usuário abrir a lista de pedidos, o sistema SHALL exibi-la em até 1,5 s no p95. |
| O sistema deve validar o CPF e salvar o cliente. | Duas ações | WHEN o usuário enviar o cadastro, o sistema SHALL validar o CPF. + WHEN o CPF for válido, o sistema SHALL salvar o cliente. |
| Tratar erros do pagamento. | Sem gatilho nem resposta | IF o gateway retornar recusa, THEN o sistema SHALL exibir MSG-05 e manter o carrinho. → dois critérios: exibir MSG-05; manter o carrinho. |
| O sistema deve gravar na tabela TB_LOGIN via NestJS. | Implementação | O sistema SHALL registrar cada tentativa de login com data, IP e resultado. |

## Conversão Gherkin (US) → EARS (PRD)

A US usa Gherkin porque descreve exemplos na linguagem do PO; o PRD usa
EARS porque descreve a regra geral que cobre esses exemplos.

| Gherkin (US) | EARS (PRD) |
|---|---|
| Quando <ação> / Então <resultado> | WHEN <ação>, o sistema SHALL <resultado> |
| Dado <estado contínuo> + Então | WHILE <estado>, o sistema SHALL <resultado> |
| Cenário de erro ou exceção | IF <condição>, THEN o sistema SHALL <tratamento> |
| Dado <feature ou configuração habilitada> | WHERE <feature> estiver habilitada, o sistema SHALL … |
| Regra sem gatilho | O sistema SHALL <comportamento> |

Exemplo:

> US-86ajrqjc7-001/CA-02 (Gherkin): **Dado** que o usuário errou a senha 4
> vezes nos últimos 15 minutos, **Quando** errar pela quinta vez, **Então**
> a conta é bloqueada por 30 minutos.
>
> RF-003, critério 1 (EARS): WHEN o usuário errar a senha pela quinta vez
> em 15 minutos, o sistema SHALL bloquear a conta por 30 minutos.
> *(origem: US-86ajrqjc7-001/CA-02)*

Regras da conversão:

- Todo CA de toda US de origem gera **pelo menos um** critério EARS com
  `origem` declarada.
- `Então … E …` com dois resultados vira dois critérios, os dois com a
  mesma origem.
- Critério sem origem em US só entra citando RN, ADR ou exigência legal
  presente no contexto.

## Limites

- **Forma não é conteúdo.** Requisito errado em EARS continua errado, só
  que mais convincente — a revisão com o PO continua obrigatória.
- **Não substitui fluxo nem tela.** Jornada longa e layout ficam em
  diagrama e protótipo; o EARS cobre a regra de cada passo.
- **Glossário é pré-requisito.** "Cliente ativo" ou "pedido concluído"
  precisam de definição única na seção de Glossário, senão a ambiguidade
  só muda de lugar.
- **Completude não é automática.** EARS não aponta o cenário que ninguém
  escreveu; a matriz de rastreabilidade e o padrão IF … THEN ajudam, mas
  o que falta vira Lacuna.

## Referências

- Mavin, A.; Wilkinson, P.; Harwood, A.; Novak, M. "Easy Approach to
  Requirements Syntax (EARS)". 17th IEEE International Requirements
  Engineering Conference (RE'09), 2009.
- Mavin, A.; Wilkinson, P. "Big EARS (The Return of Easy Approach to
  Requirements Syntax)". IEEE RE'10, 2010.
