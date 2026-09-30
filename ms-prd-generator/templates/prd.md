# PRD-<número>: <Nome da Feature>

| Campo        | Valor                                   |
|--------------|-----------------------------------------|
| Status       | Rascunho / Em revisão / Aprovado        |
| Plataforma   | Mobile / Web / API / Todas              |
| Épico        | EP-<número>                             |
| US de origem | US-<número>-001, US-<número>-002        |
| Autor        | <nome>                                  |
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
| Risco | Impacto | Mitigação |
|-------|---------|-----------|

## 14. Lacunas
| ID   | Pergunta/Dúvida | Origem  | Responsável | Bloqueia? | Status |
|------|-----------------|---------|-------------|-----------|--------|
| L-01 | <dúvida>        | US-<número>-001   | <nome>      | Sim/Não   | Aberta |
<Lacunas das US são herdadas aqui. Candidatas a ADR também entram aqui.>

## 15. Matriz de Rastreabilidade
| US / CA     | RF / RNF | RN     | TELA / MSG      | ADR      | Teste (futuro) |
|-------------|----------|--------|-----------------|----------|----------------|
| US-<número>-001/CA-01 | RF-001   | RN-01  | TELA-01         | —        | <preenchido no design/tasks> |
| US-<número>-001/CA-02 | RF-001   | RN-01  | MSG-03          | ADR-0004 |                |

## 16. Gate de Aprovação (pronto para Design)
- [ ] Todas as US de origem passaram no Definition of Ready
- [ ] Todo CA de US aparece na matriz de rastreabilidade
- [ ] Todo critério EARS tem origem declarada
- [ ] Nenhuma lacuna bloqueante aberta
- [ ] RNs, TELAs e MSGs referenciadas existem nos catálogos
- [ ] Fora de Escopo revisado com o PO

## 17. Histórico de Alterações
| Versão | Data | Autor | Mudança |
|--------|------|-------|---------|
