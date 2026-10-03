# <Título curto no infinitivo>

| Campo           | Valor                                             |
|-----------------|---------------------------------------------------|
| Tipo            | <label de um tipo do ticket.json>                 |
| Prioridade      | <label de uma prioridade do ticket.json>          |
| Labels          | `<label>`, `<label>`                              |
| Rastreabilidade | <CU, RN, RNF, ADR existentes que o contexto cita> |
| Fontes          | <arquivos, links, documentos de origem>           |
| Depende de      | <entrega, sistema ou time — e o estado dele>      |
| Desbloqueia     | <o que fica possível depois desta entrega>        |
| Board           |                                                   |

## Contexto
<Situação atual: o que existe hoje, o que já foi decidido, de onde vem o
pedido. Fatos, não solução.>

## Problema
<O que acontece de errado (ou deixa de acontecer) por causa da situação
atual, e quem sofre com isso.>

## Objetivo
<O que deve ser possível depois da entrega, do ponto de vista de quem usa.>
- <condição observável>

## Escopo
### Capacidades
- <o que o usuário/sistema passa a conseguir fazer>

### Regras de negócio
- RN-01: <regra conhecida, independente de fluxo>

## Fora do escopo
- <o que explicitamente não entra nesta entrega, e onde fica>

## Reprodução
**Passos:**
1. <passo>

**Esperado:** <comportamento correto>
**Obtido:** <comportamento atual>
**Ambiente:** <versão, plataforma, tenant, dados usados>

## Critérios de aceite (rascunho, em Gherkin)
```gherkin
Cenário: <nome do cenário>
  Dado <pré-condição com dado concreto>
  Quando <ação ou evento>
  Então <resultado observável>
```

## Restrições
- <ADR, padrão já adotado, norma ou lei que limita a solução>

## Perguntas em aberto
| #    | Pergunta   | Por que importa                  |
|------|------------|----------------------------------|
| P-01 | <pergunta> | <o que muda conforme a resposta> |

## Riscos
- **<risco>:** <salvaguarda conhecida ou "a definir">

## Notas técnicas (não normativas)
<Pistas de implementação que o contexto trouxe (módulo, tabela, endpoint).
Não são requisito: quem decide o "como" é a etapa de Design.>
