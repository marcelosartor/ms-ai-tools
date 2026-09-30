# US-<número>-<seq>: <Título curto no infinitivo>

| Campo       | Valor                                      |
|-------------|--------------------------------------------|
| Status      | Rascunho / Refinada / Pronta / Implementada |
| Prioridade  | Must / Should / Could                      |
| Plataforma  | Mobile / Web / API / Todas                 |
| Épico       | EP-<número> (opcional)                     |
| Autor       | <nome>                                     |
| Atualizada  | AAAA-MM-DD                                 |

## Narrativa
**Como** <persona/ator>,
**quero** <ação/capacidade>,
**para** <benefício/valor de negócio>.

## Contexto
<Por que essa história existe agora? Qual dor, evidência ou gatilho
de negócio. Situação atual vs. desejada.>

## Fora de Escopo
- <o que esta história explicitamente NÃO cobre>

## Critérios de Aceite

### CA-01: <nome do cenário> (caminho feliz)
- **Dado** <pré-condição>
- **E** <pré-condição adicional>
- **Quando** <ação do usuário/evento>
- **Então** <resultado observável>
- **E** <resultado adicional>

### CA-02: <nome do cenário> (erro / exceção)
- **Dado** ...
- **Quando** ...
- **Então** ...

### CA-03: <nome do cenário> (limite / borda)
- ...

## Regras de Negócio
- RN-XX: <resumo em uma linha>, aplicada em CA-01, CA-02
- RN-YY: <resumo em uma linha>, aplicada em CA-03

## Requisitos Não Funcionais Observáveis
- RNF-XX: <ex.: resposta em até 2s no p95 ao salvar>

## Telas e Mensagens
| ID      | Plataforma | Descrição                  | Usada em |
|---------|------------|----------------------------|----------|
| TELA-XX | Mobile     | <nome/objetivo da tela>    | CA-01    |
| MSG-XX  | Mobile     | "<texto exato da mensagem>" | CA-02    |

## Rastreabilidade
| Tipo | IDs      | Observação                    |
|------|----------|-------------------------------|
| CU   | CU-XX    | caso de uso de origem         |
| RF   | RF-XXX   | gerado/atualizado no PRD      |
| RNF  | RNF-XX   |                               |
| ADR  | ADR-XXXX | decisão que restringe esta US |

## Depende de
- US-<número>-<seq>: <motivo>
- <sistema/API externa/time>: <motivo>

## Lacunas
| ID   | Pergunta/Dúvida | Responsável | Bloqueia? | Status  |
|------|-----------------|-------------|-----------|---------|
| L-01 | <dúvida>        | <nome>      | Sim/Não   | Aberta  |

## Definition of Ready
- [ ] Narrativa validada com o PO
- [ ] Todos os CAs com Dado/Quando/Então completos
- [ ] Nenhuma lacuna bloqueante aberta
- [ ] RNs referenciadas existem no catálogo
- [ ] Telas/mensagens identificadas (quando aplicável)
