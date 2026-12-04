# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/).
Versionamento em [semver](https://semver.org): a versão do pool vive em
`package.json`, a de cada ferramenta em `metadata.version` no `SKILL.md`
dela — ver a seção "Versões" do [README](README.md). Cada versão do pool
vira uma tag git (`vX.Y.Z`).

## [Pool 0.15.0] - 2026-12-04

### Alterado

- **Pasta de trabalho `temp/` passa a se chamar `docs-dev/` em todas as
  skills do pool** — `ms-codereview` 0.10.0, `ms-context-raw-generator`
  0.5.0, `ms-ticket-generator` 0.2.0, `ms-ticket-include-board` 0.2.0,
  `ms-us-generator` 0.3.0 e `ms-prd-generator` 0.5.0. As subpastas não
  mudam: `docs-dev/cr/`, `docs-dev/contexts/<ticket>/`, `docs-dev/ticket/`,
  `docs-dev/us/` e `docs-dev/prd/`. O `ms-codereview` e o
  `ms-context-raw-generator` passam a acrescentar `docs-dev/` ao
  `.gitignore` do projeto. Artefato já gerado em `temp/` não é lido nem
  reaproveitado: mover `temp/` para `docs-dev/` à mão (a linha `temp/` do
  `.gitignore` do projeto pode então ser removida).

## [Pool 0.14.1] - 2026-12-03

### Corrigido

- **`ms-context-raw-generator` 0.4.1 e `ms-codereview` 0.9.1: `temp/` não
  é mais acrescentado ao `.gitignore` a cada execução.** Num projeto com
  arquivo versionado dentro de `temp/`, o `git check-ignore` respondia "não
  ignorado" mesmo com `temp/` já no `.gitignore`, e o bloco era duplicado a
  cada rodada. A checagem agora usa `--no-index`, que olha só as regras de
  ignore.

## [Pool 0.14.0] - 2026-12-03

### Alterado

- **`ms-context-raw-generator` 0.4.0: contexto por ticket vai para
  `temp/contexts/<ticket>/`.** O contexto bruto passa a ser gravado em
  `temp/contexts/<ticket>/context-raw/context-raw-<ticket>.md` (brutos em
  `temp/contexts/<ticket>/context-raw/raw/`), em vez de
  `temp/<ticket>/context-raw/`, para não misturar pasta de ticket com as
  pastas fixas do pool (`temp/cr/`, `temp/us/`, `temp/prd/`,
  `temp/ticket/`) nem colidir com elas. Contexto já gerado no caminho antigo
  não é reaproveitado: regerar ou mover a pasta à mão.
- **`ms-us-generator` 0.2.1:** lê o contexto bruto e o `metadata.json` do
  board no caminho novo.

## [Pool 0.12.0] - 2026-10-03

### Adicionado

- **`ms-ticket-generator` 0.1.0: nova ferramenta, primeira etapa da
  especificação.** Gera um ou mais tickets a partir de arquivo ou texto:
  contexto, problema, objetivo, escopo, fora do escopo, reprodução (Bug),
  critérios de aceite em Gherkin (rascunho), restrições, perguntas em
  aberto, riscos e notas técnicas não normativas — o pedido, não a
  solução. Seção obrigatória que o contexto não sustenta vira pergunta ao
  usuário, em rodadas com resposta recomendada. Contexto com mais de uma
  entrega vira mais de um ticket, com o fatiamento confirmado antes de
  gravar. Grava em `temp/ticket/ticket-<número>-<seq>-<título>.md`.
  Tipos (com as seções obrigatórias de cada um), prioridades e o
  mapeamento para cada board vêm de `~/.config/ms-ai-tools/ticket.json`,
  editável pela empresa.
- **`ms-ticket-include-board` 0.1.0: nova ferramenta.** Cria no ClickUp,
  no Jira ou no Linear o ticket do `ms-ticket-generator` (ou gera o ticket
  antes, recebendo contexto cru): título, descrição, tipo, prioridade e
  labels nos campos nativos, traduzidos pelo `ticket.json`. Destino por
  `--dest`, pelo `.env` (`CLICKUP_LIST_ID`, `JIRA_PROJECT_KEY`,
  `LINEAR_TEAM_ID`) ou perguntado. No Jira, descrição convertida para wiki
  markup e tipo/prioridade conferidos contra os valores reais do projeto
  antes de criar; no Linear, só labels existentes. O id e a URL criados
  voltam para o campo Board do ticket, e ticket já inserido não é criado
  de novo.
- **Instalador grava configuração padrão.** `config/*.json` de uma
  ferramenta é copiado para `~/.config/ms-ai-tools/` só se ainda não
  existir lá, e nunca sobrescrito.

### Alterado

- **`ms-us-generator` 0.2.0: reconhece o ticket do `ms-ticket-generator`.**
  Critérios em rascunho viram a base dos CAs, perguntas em aberto (`P-xx`)
  viram Lacunas, e fora do escopo, riscos, dependências e restrições vão
  para as seções equivalentes. README com o lugar no fluxo SDD e uma
  seção sobre Gherkin.
- **`ms-prd-generator` 0.4.0:** PRD e US gerados de um arquivo de ticket
  herdam o número dele (`ticket-seq001-002-….md` → `prd-seq001-002.md`),
  e o sequencial de texto passa a olhar `temp/ticket/` também. README com
  o lugar no fluxo SDD.

### Corrigido

- **`us-files.sh` não confunde números de prefixo igual com sequência.**
  As US do número `seq001-002` deixam de ser listadas (e apagadas numa
  regeneração) junto com as do número `seq001`.

## [Pool 0.11.0] - 2026-10-03

### Alterado

- **`ms-prd-generator` 0.3.0: estratégia de testes, DoR e DoD no PRD.**
  Template passa a 19 seções. Nova **Estratégia de Testes** por risco e
  valor: cada `TST-xx` referencia um CA ou um risco (`R-xx`, ID novo na
  seção de Riscos), no nível mais baixo que o valida, no máximo 3 E2E,
  com "Fora do escopo de testes" e "Riscos residuais"; a matriz de
  rastreabilidade preenche a coluna Teste. O **DoR** substitui o Gate de
  Aprovação (12 itens, juntando os do gate antigo), com "Bloqueia DoR?"
  nas Lacunas e PO, Dev responsável e Estimativa no cabeçalho. Novo
  **DoD** com os itens fixos do time mais os testes da estratégia.

## [Pool 0.10.0] - 2026-09-30

### Adicionado

- **`ms-us-generator` 0.1.0: nova ferramenta, etapa de especificação.**
  Gera uma ou mais histórias de usuário a partir de ticket de board (via
  `ms-context-raw-generator`), arquivo ou texto: narrativa, contexto, fora
  de escopo, critérios de aceite em Gherkin, regras, RNF, telas e
  mensagens, rastreabilidade, dependências, lacunas e Definition of Ready,
  num template embutido. Uma US por persona + capacidade, em
  `temp/us/us-<número>-<seq>-<título>.md`. Por script: o `<número>`
  (`id.sh`), nomes e limpeza na regeneração (`us-files.sh`, que apaga as
  US antigas daquele número para nenhuma ficar órfã) e os metadados
  vindos do board (`meta-init.sh`: prioridade mapeada para
  Must/Should/Could, plataforma pelas labels, épico, autor pelo git) em
  `us-<número>-meta.json`; o que ninguém achou fica em branco.
- **Instalador resolve dependências entre skills.** `metadata.requires`
  no `SKILL.md` declara as skills do pool que uma ferramenta chama;
  instalar a ferramenta instala as dependências junto, em cadeia, e o
  `--doctor` aponta skill instalada sem a skill de que depende.
- **`ms-context-raw-generator` 0.3.0: `raw/metadata.json`.** Os três
  providers (ClickUp, Jira, Linear) gravam os campos estruturados do
  ticket nas mesmas chaves (status, prioridade, responsáveis, autor,
  épico/pai, labels, datas). Higienizado e escaneado como o resto do que
  vem do board; cache anterior sem o arquivo é refeito.

### Alterado

- **`ms-prd-generator` 0.2.0: PRD em EARS montado a partir das US.**
  `--ticket`, `--file` e `--text` passam pelo `ms-us-generator`, com o
  mesmo número; `--us <número>` usa US já existentes. Template de 17
  seções embutido, com cada critério de aceite de cada US virando ao
  menos um critério EARS com origem declarada e matriz de
  rastreabilidade. Palavras-chave EARS em inglês (`WHEN`, `WHILE`,
  `IF … THEN`, `WHERE`, `SHALL`), as que o `validate_spec.py` do
  `tlc-spec-driven` reconhece; referência em `references/ears.md`. O
  formato anterior do PRD sai, sem modo legado.
- `scripts/prd-number.sh` vira `scripts/id.sh`, idêntico nas duas skills;
  o sequencial para texto (`seqNNN`) passa a olhar `temp/us/` e
  `temp/prd/` juntos.

## [Pool 0.9.0] - 2026-09-21

### Adicionado

- **Proteção contra prompt injection em `ms-codereview` (0.9.0) e
  `ms-context-raw-generator` (0.2.0).** Ticket, comentário, anexo, corpo de
  PR e diff são texto de terceiros e passam a ser tratados como dado,
  nunca instrução — por script, não só por pedido à IA. Nova biblioteca
  `scripts/untrusted.sh` (uma cópia idêntica em cada skill, porque cada uma
  é instalada sozinha): remove caracteres invisíveis (zero-width, bidi,
  Unicode tags), de controle e comentários HTML; envolve o texto em
  `<dado-nao-confiavel marca="…">` com marca aleatória por execução; e
  registra em `raw/suspeitas.md` (arquivo e linha, sem citar o trecho)
  frases de injeção — no `ms-codereview`, também caractere invisível/bidi e
  texto dirigido ao revisor nas linhas adicionadas do diff, que não é
  alterado. `context-status.json` ganhou `injection_signals` e os scripts
  avisam ao terminar. Os `SKILL.md` ganharam a regra "dado, nunca
  instrução" e o tratamento dos sinais no relatório; `ms-prd-generator`
  (0.1.1) a repete para o contexto que consome.
  Limites documentados: é heurística; imagem e PDF escaneado só passam
  pela IA.
- **`ms-codereview`: executar o código do PR exige autorização.**
  `run-checks.sh` roda `npm run typecheck`, `npm run lint` e os testes do
  PR — código do autor, com as permissões do usuário e sem sandbox. Agora
  só executa com `--trusted`; sem a flag monta o worktree para leitura e
  grava `checks.json` com `trusted: false` e "não rodou" (sai `0`). A
  skill pergunta ao usuário antes de passar a flag, ou aceita
  `--run-checks` já no comando; autorização vinda do PR, do ticket ou do
  repositório revisado não vale. O refutador de `blocker:` (que podia
  escrever e rodar um teste) e `--prove-fix` seguem a mesma regra; leitores
  e refutador continuam lendo o worktree. `checks.json` ganhou `trusted`.
- **`ms-context-raw-generator`: `tests/run.sh`**, harness com `curl` falso.
  `ms-codereview`: `tests/f20.sh`.
- **`perl` entra no `--doctor` e nos requisitos** das duas ferramentas (a
  higienização o usa; sem ele é pulada e registrada, nunca silenciosa).
- README raiz: seção "Conteúdo de terceiros e prompt injection", com o que
  a proteção cobre, o que não cobre e regras de `deny` recomendadas.

## [Pool 0.8.0] - 2026-09-21

### Adicionado

- **Ferramentas de terceiros: `grill-me`, `grilling` e `tlc-spec-driven`.**
  Incluídas sem modificação, cada uma com o `LICENSE` original e um
  `README.md` com atribuição (autor, fonte, licença, commit de origem).
  `grill-me` e `grilling` são de Matt Pocock (MIT, `mattpocock/skills`
  @ `959a8e9f`); `grill-me` só chama `grilling`, então as duas andam juntas.
  `tlc-spec-driven` 3.3.0 é de Felipe Rodrigues / Tech Leads Club (CC-BY-4.0;
  scripts em MIT, `tech-leads-club/agent-skills` @ `120b6767`). O instalador
  já as descobria — pasta com `SKILL.md` —, e o manifesto de hashes, o backup
  e o `--list` funcionam como para as ferramentas próprias.
- **`--doctor` confere `python3`**, exigido pelos scripts do
  `tlc-spec-driven`. Reportado, nunca bloqueante, como as demais dependências.
- README raiz: seção "Ferramentas de terceiros" (o que é copiado e com que
  licença, por que os nomes não levam `ms-`, conflito com instalação por
  outro caminho) e a convenção para incluir ferramenta de terceiro.

## [0.1.0] - 2026-09-15

### Adicionado

- **`ms-context-raw-generator`: nova ferramenta, etapa de especificação.**
  Gera o contexto bruto de um ticket (ClickUp, Jira Cloud/Server-DC ou
  Linear) em markdown — título, metadados, descrição, campos
  personalizados, comentários e anexos. Anexo com texto extraível
  (markdown, txt, json, csv, log, yml, sql, html, xml, PDF com camada de
  texto) é extraído por script; o resto (imagem, PDF escaneado) é
  descrito pela IA a partir do arquivo baixado. Mesmo contrato de
  provider do `ms-codereview` (`scripts/providers/*.sh`:
  `<p>_id_matches`, `<p>_credentials`, `<p>_fetch`), estendido com
  `<p>_attachments`. Reaproveita o contexto já coletado para o mesmo
  ticket a menos que `--refresh` force nova busca.
- **`ms-prd-generator`: nova ferramenta, etapa de especificação.** Gera um
  PRD (objetivo, contexto, requisitos, fora de escopo, critérios de
  aceite, lacunas) a partir de um ticket — via `ms-context-raw-generator`
  —, de um arquivo local ou de texto colado. Nome do arquivo por
  prioridade: id do ticket, nome do arquivo, ou sequencial `prd-seqNNN`
  (`scripts/prd-number.sh`). Nunca sobrescreve um PRD existente sem
  perguntar antes.

## [0.8.0] - 2026-09-15

### Adicionado

- **`ms-codereview`: tracker Linear.** Novo provider (`providers/linear.sh`)
  no mesmo contrato de ClickUp/Jira, descoberto sozinho por id no PR ou na
  branch (`linear.app/<workspace>/issue/ENG-142`, badge `ENG-142`). A API
  do Linear é só GraphQL, sem endpoint REST por ticket — `fetch-context.sh`
  ganhou `http_post` (mesma passagem de credencial por stdin do
  `http_get`) para viabilizar isso. Como o identificador do Linear
  (`ENG-123`) tem o mesmo formato de uma chave do Jira, o desempate segue a
  mesma solução já usada para o id customizado do ClickUp: Jira vence por
  padrão quando os dois estão configurados, fixável com
  `TRACKER_PROVIDER=linear`. Instalador (`credentials.json`) e `.env.example`
  atualizados; `--provider linear` responde a pergunta do tracker sem
  interação.

## [0.7.0] - 2026-09-05

### Corrigido

- **`ms-codereview`: modo incremental.** A condição de entrada estava
  invertida; rebase ou force-push fazia o delta incluir commits da base que
  não são do PR; achado da rodada anterior não reancorava depois de novos
  commits deslocarem a linha. `fetch-context.sh` agora grava
  `previous_is_ancestor`, `previous_base_sha` e `base_moved`; sem
  `previous_is_ancestor: true` a skill não entra em modo incremental, e o
  relatório passa a gravar uma âncora (função/símbolo) por achado para
  reabri-lo no arquivo atual.

### Adicionado

- **`ms-codereview`: checklists `database-mssql`, `database-sqlite-android`
  e `database-mongodb`.** SQL Server (migration com `XACT_ABORT`/`GO`,
  isolamento e `NOLOCK`, `NVARCHAR`/`DATETIME2`), SQLite no Android via
  Room (versão do motor pelo `minSdk`, migration exata ao schema,
  `WAL`/único escritor) e MongoDB (modelagem por padrão de acesso,
  índice ESR, injeção de operador em filtro). Os quatro checklists de
  banco entram no grupo de desempate `database`: `index.json` ganha
  `exclusive_group`, e `detect-checklists.sh` passa a avaliar todos os
  métodos de cada entrada (não só o primeiro) — `why` lista todos
  separados por `; `, `level` decide quem fica quando mais de um
  checklist do grupo casa (empate mantém todos), e o descartado aparece
  em `raw/checklists.json.suppressed` em vez do relatório.
  `database-postgres-pgvector` ganha detecção por `deps`/`manifest`
  (só tinha `paths`/`content`) e entra no mesmo grupo.
- **`ms-codereview`: checklist `java-spring`.** Java 25 LTS (records,
  sealed/pattern matching, virtual threads, `StructuredTaskScope`) e
  Spring Boot 4/Framework 7 (com nota onde o Boot 3.x difere): camadas,
  beans e transação (`@Transactional` fora do proxy, `open-in-view`),
  contratos web, configuração e segurança de plataforma (actuator,
  `ddl-auto`), mais `JPA/Hibernate`, `Spring Security`, `WebFlux` e
  `Mensageria` por variante. Kotlin com Spring carrega pelo `manifest`
  com `ext: .kt`, sem carregar `android-kotlin` junto.
- **`ms-codereview`: checklist `android-kotlin`.** Kotlin, Coroutines/
  Flow, arquitetura (MVVM/UDF), ciclo de vida e plataforma (permissões,
  edge-to-edge, predictive back), rede e dados, segurança
  (`exported`, WebView, cleartext), build/release e acessibilidade,
  mais `Compose`, `Views (XML)`, `Room` e `Hilt` por variante.
  `detect-checklists.sh` ganha `paths_require_manifest`: `**/*.kts`
  sozinho não carrega o checklist num projeto Gradle Kotlin que não é
  Android.
- **`ms-codereview`: checklists transversais `common`, `ci-infra` e
  `llm-integration`.** `common` (`always: true`) cobre o que nenhum
  checklist de stack vê (`.env.example`, contrato quebrado, TODO sem
  dono, i18n, licença) e carrega em todo PR. `ci-infra` cobre GitHub
  Actions, Dockerfile e infra como código (workflow malicioso via
  `pull_request_target`, segredo em log, imagem `latest`). `llm-
  integration` cobre prompt, saída do modelo, custo/latência e RAG —
  domínio do próprio pool.
- **`ms-codereview`: reforço dos checklists existentes.**
  `frontend-vue.md` ganha seções de acessibilidade e testes (não tinha
  nenhuma) e itens de reatividade/Pinia/formulário; `frontend-react.md`
  ganha itens de hooks, efeitos, rota e teste assíncrono;
  `database-postgres-pgvector.md` ganha migration sem lock longo (`NOT
  VALID`/`VALIDATE CONSTRAINT`, `lock_timeout`), soft-delete com índice
  parcial, `SET LOCAL` atrás de PgBouncer, e limite de dimensão do
  pgvector (`halfvec` acima de 2000).
- **`ms-codereview`: checklist `backend-node` (Express, Fastify, NestJS,
  Node puro).** Substitui `backend-node-nest.md` (assumia NestJS). Seção
  `Comum` cobre camadas, assincronia, banco e configuração para qualquer
  framework; `Express`, `Fastify`, `NestJS` e `NestJS sobre Fastify`
  aplicam pela variante detectada (`variants["backend-node"]`).
- **`ms-codereview`: leitores independentes e refutador que executa.**
  `prompts/reader.md` despacha três subagents em paralelo (lentes `spec`,
  `correcao`, `checklist`) sobre o mesmo diff, com acesso ao worktree de
  `--keep`; achados são mesclados (passo 6c), com marca `(2 leitores)`
  quando duas lentes concordam. PR acima de 400 linhas ganha um leitor
  `correcao` por diretório de primeiro nível; acima de 1500, revisão por
  amostragem com os grupos não cobertos listados. O refutador
  (`prompts/refute.md`) ganha `{{worktree}}` e pode escrever um teste de
  até 30 linhas para reproduzir o cenário — `evidencia` de um
  `CONFIRMADO` por execução começa com `executado:`; achado confirmado
  mas de efeito abaixo do limiar de bloqueio é rebaixado para
  `sugestão:`/`dúvida:` em vez de ficar `blocker:`. `run-checks.sh
  --prove-fix` roda o teste tocado contra o código da base (sem o fix):
  se passa nos dois lados, o teste não prova o bug e vira `sugestão:` no
  relatório.
- **`ms-codereview`: sinais baratos.** `raw/pr-comments.md` agora é lido —
  ponto já levantado por outro revisor e respondido não é reportado de
  novo. `gh pr checks` grava `raw/ci.json`/`raw/ci.md`; check vermelho é
  `blocker:` mesmo sem verificação local rodada. GitHub Issues entra como
  tracker (`scripts/providers/github.sh`, sem variável de `.env` — usa o
  `gh` autenticado), candidato só quando ClickUp/Jira não estão
  configurados. Achado com correção de 1–5 linhas sai como bloco
  ` ```suggestion``` ` commitável no comentário do PR. `post-review.sh`
  confere cada `comments[].line` contra os hunks do `gh pr diff` atual
  antes de postar — linha fora do diff recusa com exit `5`, nada
  parcial.
- **`ms-codereview`: segurança afinada.** Gatilhos de caminho e conteúdo
  trocados por versões de menor falso positivo (saem `**/*auth*` e
  `**/*token*`, genéricos demais); dependência nova cobre também
  `pom.xml`/`build.gradle*`/`libs.versions.toml`, não só `package.json`.
  `raw/advisories.md` consulta o GitHub Advisory Database para
  dependência nova ou alterada (nunca bloqueia a coleta). `prompts/
  security.md` ganha `{{achados_existentes}}` (não repetir achado do
  leitor principal), `{{advisories}}`, e as categorias configuração/open
  redirect/CSRF/prototype pollution/ReDoS/CI/mobile.
- **`ms-codereview`: `run-checks.sh` com baseline, monorepo e worktree
  vivo.** Agrupa arquivos tocados pelo `package.json` mais próximo (um
  pacote por manifesto, com seu próprio typecheck/lint/teste). Quando
  typecheck ou teste falha no head, compara com a `base_sha` num segundo
  worktree: erro ou teste que já falhava na base não vira `blocker:` do
  PR. `--keep` mantém o worktree do head vivo (para o refutador executar
  código depois); descoberta de teste passa a casar o caminho relativo
  importado, não o nome nu — `index.ts` não casa a suíte inteira. Projeto
  Java/Gradle/Maven sem `package.json` é detectado e registrado como
  "stack fora do Node" em vez de "sem script".
- **`ms-codereview`: detecção v2 de checklist.** `checklists/index.json`
  ganha `manifest` (casa por conteúdo do manifesto mais próximo, qualquer
  ecossistema — não só npm), `always` (checklist transversal, carrega
  sempre) e `variants` (diz quais seções de um checklist aplicar, sem
  mudar se ele carrega). `deps` agora usa o manifesto **mais próximo** de
  cada arquivo tocado em vez do `package.json` da raiz — monorepo sem
  manifesto na raiz passa a detectar corretamente.

### Alterado

- **`ms-codereview`: `SKILL.md` quebrado em núcleo e referência.** Precedência,
  calibragem, barra de verificação, formato do relatório e veredito continuam
  no `SKILL.md`, palavra por palavra. O que só se usa em situação específica
  (PR mecânico, script de contexto com erro, re-review, rascunho de
  comentário, segunda passagem) foi para `reference/`, lido pelo passo que o
  cita — a revisão que rejeita cedo por falta de dados nunca chega a ler
  `comentario.md` nem `segunda-passagem.md`.

## [0.6.0] - 2026-09-05

Fecha o PRD de `docs/prd/ms-codereview-0.6.0.md` (local, não versionado):
sete melhorias sobre o `/code-review` nativo e ferramentas de mercado,
sem mudar o critério da skill.

### Adicionado

- **PR mecânico dispensa ticket.** `fetch-context.sh` classifica bump de
  dependência, formatação, rename e doc em `context-status.json`
  (`mechanical`/`mechanical_kind`) e pula ticket/`--spec-file` quando
  reconhece um — a própria mudança é a spec. `SKILL.md` ganha revisão
  reduzida por tipo.
- **Detecção determinística de checklist.** `scripts/detect-checklists.sh`
  decide, a partir do diff e de `checklists/index.json` (dado, não
  código), quais checklists carregar e grava o motivo em
  `raw/checklists.json`. Mesmo diff, mesmo conjunto, toda vez — antes
  dependia de julgamento na hora.
- **Refutador independente.** Todo `blocker:` que sobrevive à segunda
  passagem vai para um subagent à parte (`prompts/refute.md`), que não vê
  o relatório e tenta derrubar a afirmação. Achado refutado sai do
  relatório e vai para `temp/cr/<alvo>/refuted.md`; inconclusivo vira
  `dúvida:`.
- **Re-review incremental.** `fetch-context.sh` grava `head_sha`/`base_sha`
  e detecta `previous_report`/`previous_sha` (o `report-<sha7>.md` mais
  recente em `temp/cr/<alvo>/`); a skill grava um relatório por rodada e,
  na próxima, revisa só o delta e classifica cada achado anterior como
  resolvido, aberto ou novo, em vez de recomeçar do zero.
- **Review inline pronto para postar.** Junto do rascunho de comentário, a
  skill grava `temp/cr/<pr>/review-<sha7>.json` no formato de review do
  GitHub (`comments[]` com `path`/`line`/`body`); `scripts/post-review.sh
  <pr>` publica quando o usuário decidir, e recusa (exit `3`) se o PR
  mudou desde que o review foi escrito.
- **Roda o que for barato.** `scripts/run-checks.sh` roda typecheck e os
  testes que o diff tocou, num worktree isolado (nunca mexe no working
  tree do usuário, nunca roda `npm install` — reaproveita `node_modules`
  via symlink quando o diff não altera dependências). Teste e typecheck
  que falham viram `blocker:` no relatório; lint continua fora, coberto
  pela regra de não reportar o que o CI já cobre.
- **Passagem de segurança dedicada.** `detect-checklists.sh` aciona
  `security`/`security_why` em `raw/checklists.json` quando o diff toca
  caminho sensível (auth, sessão, token, cripto, upload, middleware...),
  um padrão de API perigosa (`eval`, `exec`, query interpolada,
  `innerHTML`, `child_process`, `jwt`/`bcrypt`/`crypto`...) ou ganha
  dependência nova; a skill despacha um subagent com `prompts/security.md`
  (lente OWASP restrita ao diff) antes de reportar.
- `ms-codereview/tests/run.sh`: primeiro harness de testes da skill —
  bash puro, fixtures de repositório git em diretório temporário, um
  arquivo `f<N>.sh` por feature acima.

## [0.5.0] - 2026-09-05

### Adicionado

- `ms-codereview`: `--spec-file <caminho>` no `fetch-context.sh` usa um
  documento local (PRD, spec, ata) como contexto da revisão, para quem não
  tem ClickUp nem Jira. Só roda quando passado; sem descoberta automática
  de arquivo em diretório.
- `ms-codereview`: checklists `frontend-react.md` (React / Vite / Tailwind
  / shadcn) e `database-postgres-pgvector.md` (migration, schema, query,
  pgvector).

### Alterado

- `ms-codereview`: provider de tracker sem credencial configurada não é
  mais tentado na descoberta automática; sem nenhum configurado, o script
  sai `4` sem procurar id. `--provider` explícito continua sendo tentado.

Pool e `ms-codereview` vão a 0.5.0.

## [0.4.0] - 2026-09-05

### Alterado

- README reorganizado em **Objetivo**, **Instalação** e **Ferramentas**; o
  pool passa a se posicionar explicitamente como a formalização de um
  workflow de Spec-Driven Development (SDD), com uma ferramenta por etapa.
- Seção "Ferramentas" passa a explicar, para cada uma, por que ela existe,
  quando usar e por que usar — não só o que faz.
- Convenção do README de cada ferramenta (descrição, atribuição quando
  adaptada de terceiro, como usar) documentada no README raiz e aplicada ao
  `ms-codereview`.

Pool e `ms-codereview` vão a 0.4.0 — mudança só de documentação, sem
alteração de comportamento do instalador ou da skill.

## [0.3.0] - 2026-09-03

### Adicionado

- Instalador pergunta **onde instalar** (global em `~/.claude/skills/`, ou
  local em `./.claude/skills/`) e **qual tracker de tickets** usar,
  escrevendo o `.env` sozinho com as variáveis do tracker escolhido.
- `--global`, `--local`, `--dir`, `--provider` respondem sem prompt; fora de
  terminal (CI, pipe) o instalador nunca pergunta.
- Cada ferramenta declara seus trackers em `credentials.json`, sem o
  instalador precisar conhecer tracker nenhum.

## [0.2.0] - 2026-09-03

### Adicionado

- Backup automático da instalação anterior quando ela tiver mudanças feitas
  pelo usuário: um manifesto de hashes (`.ms-ai-tools.json`) grava como cada
  arquivo saiu do pacote, e a atualização compara com a cópia instalada
  antes de substituir o diretório.
- `--no-backup` desliga o comportamento; o `.env` fica sempre fora do
  backup.

## [0.1.0] - 2026-09-03

### Adicionado

- Pool `ms-ai-tools` criado, com a skill `ms-codereview` (revisão de PR de
  terceiros cruzando ticket, descrição do PR e diff) instalável por
  `npx github:marcelosartor/ms-ai-tools`.
- Versionamento independente do pool e de cada ferramenta, refletido em
  `--version`, `--list` e no relatório de instalação (`v0.1.0 → v0.2.0`).
- Credenciais e dependências (`jq`, verificado por sha256) fora da pasta da
  skill, para sobreviver a atualizações que substituem o diretório inteiro.
