# PRD-<número>: <Nome da Feature>

| Campo        | Valor                                   |
|--------------|-----------------------------------------|
| Status       | Rascunho / Em revisão / Aprovado        |
| Plataforma   | Mobile / Web / API / Todas              |
| Épico        | EP-<número>                             |
| US de origem | US-<número>-001, US-<número>-002        |
| Autor        | <nome>                                  |
| PO           | <nome>                                  |
| Dev responsável | <nome>                               |
| Estimativa   | <P / M / G ou pontos>                   |
| Versão       | 0.1                                     |
| Atualizado   | AAAA-MM-DD                              |

## 1. Contexto e Problema
<Consolidação do "Contexto" das US de origem. Dor atual, evidências,
situação atual vs. desejada.>

## 2. Objetivos
- OBJ-01: <objetivo mensurável>

### Métricas de sucesso
| Métrica | Valor atual | Meta | Como medir |
|---------|-------------|------|------------|

## 3. Fora de Escopo
- <união dos "Fora de Escopo" das US + exclusões de nível de produto>

## 4. Personas / Atores
| Ator | Descrição | Permissões relevantes | US |
|------|-----------|-----------------------|-----|

## 5. Glossário
| Termo | Definição |
|-------|-----------|

## 6. Convenção EARS e Regra de Conversão
Palavras-chave adotadas: WHEN / WHILE / IF ... THEN / WHERE / SHALL, em
inglês e maiúsculas; o resto da frase em português. Nunca misturar com
a forma em português no mesmo documento.

| Gherkin (US)                          | EARS (PRD)                                          |
|---------------------------------------|-----------------------------------------------------|
| Quando <ação> / Então <resultado>     | WHEN <ação>, o sistema SHALL <resultado>            |
| Dado <estado contínuo> + Então        | WHILE <estado>, o sistema SHALL <resultado>         |
| Cenário de erro/exceção               | IF <condição>, THEN o sistema SHALL <tratamento>    |
| Dado <feature/config habilitada>      | WHERE <feature> estiver habilitada, o sistema SHALL ... |
| Regra sempre válida (sem gatilho)     | O sistema SHALL <comportamento>                     |

Regras:
- Todo CA-XX de uma US de origem gera ≥ 1 critério EARS com `origem`.
- Um único "SHALL" por critério; ações encadeadas viram critérios separados.
- Critério sem origem em US só é permitido com justificativa (ex.: RN, ADR, legal).

## 7. Requisitos Funcionais

### RF-001: <título curto>
**Descrição:** <o que o sistema faz, sem detalhar implementação>
**Prioridade:** Must / Should / Could
**US de origem:** US-<número>-001
**Regras de negócio:** RN-XX, RN-YY
**Telas/Mensagens:** TELA-XX, MSG-XX (plataforma: Mobile/Web)
**Critérios de aceite (EARS):**
1. WHEN <evento>, o sistema SHALL <resposta>. *(origem: US-<número>-001/CA-01)*
2. IF <condição indesejada>, THEN o sistema SHALL <tratamento>. *(origem: US-<número>-001/CA-02)*
3. WHILE <estado>, o sistema SHALL <comportamento>. *(origem: US-<número>-001/CA-03)*
4. O sistema SHALL <comportamento>. *(origem: RN-XX)*

### RF-002: <título curto>
...

## 8. Requisitos Não Funcionais (EARS)
- RNF-01 (Performance): WHEN <ação>, o sistema SHALL responder em até <X> ms no p95. *(origem: US-<número>-001)*
- RNF-02 (Segurança): O sistema SHALL <regra>. *(origem: ADR-XXXX / legal)*
- RNF-03 (LGPD / Acessibilidade / Auditoria / Disponibilidade): ...

## 9. Regras de Negócio
| ID    | Regra                        | Usada em        |
|-------|------------------------------|-----------------|
| RN-01 | <regra independente de fluxo> | RF-001, RF-003 |

## 10. Telas e Mensagens
| ID      | Plataforma | Descrição                   | RFs     |
|---------|------------|-----------------------------|---------|
| TELA-01 | Mobile     | <nome/objetivo>             | RF-001  |
| MSG-01  | Web        | "<texto exato da mensagem>" | RF-002  |

## 11. Restrições de Decisão (ADRs vigentes)
| ADR      | Decisão resumida        | Impacta     |
|----------|-------------------------|-------------|
| ADR-XXXX | <decisão já tomada>     | RF-001, RNF-02 |
<Só ADRs existentes. Decisões ainda não tomadas vão para Lacunas.>

## 12. Dependências e Premissas
- Dependências: <US, sistemas, APIs externas, times>
- Premissas: <o que assumimos como verdade>

## 13. Riscos
| ID   | Risco   | Impacto | Mitigação |
|------|---------|---------|-----------|
| R-01 | <risco> | <impacto> | <mitigação> |

## 14. Lacunas
| ID   | Pergunta/Dúvida | Origem  | Responsável | Bloqueia DoR? | Status |
|------|-----------------|---------|-------------|---------------|--------|
| L-01 | <dúvida>        | US-<número>-001   | <nome>      | Sim/Não       | Aberta |
<Lacunas das US são herdadas aqui. Candidatas a ADR também entram aqui.>

## 15. Estratégia de Testes
Por risco e valor, não por cobertura: todo teste referencia um CA ou um
risco (R-XX); cada comportamento é testado no nível mais baixo que o
valide com confiança; no máximo 3 cenários E2E.

| ID     | Nível                       | CA/Risco                        | O que valida | Bug que previne |
|--------|-----------------------------|---------------------------------|--------------|-----------------|
| TST-01 | Unitário / Integração / E2E | US-<número>-001/CA-02 ou R-01   | <comportamento> | <defeito concreto> |

- **Fora do escopo de testes:** <o que deliberadamente NÃO é testado e por quê>
- **Riscos residuais:** <o que fica sem cobertura automatizada>

## 16. Matriz de Rastreabilidade
| US / CA     | RF / RNF | RN     | TELA / MSG      | ADR      | Teste  |
|-------------|----------|--------|-----------------|----------|--------|
| US-<número>-001/CA-01 | RF-001   | RN-01  | TELA-01         | —        | TST-01 |
| US-<número>-001/CA-02 | RF-001   | RN-01  | MSG-03          | ADR-0004 | TST-02 |

## 17. DoR — Definition of Ready (portão de entrada)
- [ ] Problema e objetivo claros, com métrica (seções 1–2)
- [ ] Escopo e fora de escopo definidos e revisados com o PO (seção 3)
- [ ] Todos os requisitos em EARS, com ID e prioridade (seções 7–8)
- [ ] Todo RF Must/Should tem critério EARS com origem declarada
- [ ] Todo CA de US aparece na matriz de rastreabilidade
- [ ] Todas as US de origem passaram no próprio Definition of Ready
- [ ] RNs, TELAs e MSGs referenciadas existem nos catálogos
- [ ] Protótipos/prints/contratos anexados ou linkados (seção 10)
- [ ] Dependências identificadas e destravadas (seção 12)
- [ ] Nenhuma lacuna aberta com "Bloqueia DoR? = Sim" (seção 14)
- [ ] Responsável (PO e Dev) definido
- [ ] Estimativa aceitável: cabe em uma iteração (senão, quebrar)

**Resultado do DoR: __/12 → Pronto para Design? Sim/Não**

## 18. DoD — Definition of Done (portão de saída)
**Fixos (do time):**
- [ ] Código implementado e mergeado
- [ ] Testes unitários/integração passando
- [ ] Code review aprovado
- [ ] Lint/build/CI verdes
- [ ] Documentação atualizada (README/API/changelog)
- [ ] Deploy e validação em homologação
- [ ] Aceite do PO

**Desta feature:**
- [ ] Todo teste da Estratégia de Testes (seção 15) implementado e passando
- [ ] Riscos residuais (seção 15) aceitos pelo PO

## 19. Histórico de Alterações
| Versão | Data | Autor | Mudança |
|--------|------|-------|---------|
