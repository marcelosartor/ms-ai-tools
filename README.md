# ms-ai-tools

Pool de ferramentas para desenvolvimento agêntico. Cada ferramenta é uma
skill do Claude Code — algumas próprias, outras de terceiros incluídas com a
licença e o crédito originais — e todas se instalam de uma vez.

## Objetivo

O ms-ai-tools existe para formalizar um workflow de **Spec-Driven
Development (SDD)**: código nasce de uma especificação acordada — o que o
ticket pediu, o que a mudança deveria fazer — e não do que parece razoável
enquanto se escreve. Cada etapa desse processo ganha uma ferramenta
determinada, em vez de depender de disciplina manual repetida a cada
projeto e a cada pessoa.

A cobertura é parcial por natureza: o pool cresce por etapa do workflow, não
por acúmulo de utilitários soltos. Hoje as etapas de **revisão**
(`ms-codereview`) e **especificação** têm ferramenta pronta: o
`ms-ticket-generator` escreve o pedido como ticket, perguntando o que
falta, e o `ms-ticket-include-board` o leva ao board; o `ms-prd-generator`
monta o PRD em EARS a partir das histórias do `ms-us-generator`, que por
sua vez parte do contexto bruto do `ms-context-raw-generator` quando a
origem é um ticket de board; e o `grill-me` afia a ideia antes de
escrevê-la. **Planejamento e implementação** têm o `tlc-spec-driven`, de
terceiro; o `ms-harness-generator`, próprio, segue em desenvolvimento.

O fluxo de especificação, do pedido até a entrada do planejamento:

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

Nada aqui é específico de cliente ou de projeto. O que uma ferramenta precisa
saber do domínio vem do `CLAUDE.md` do repositório onde ela roda, ou do
ticket, nunca de regra embutida na skill.

## Instalação

Sem clonar nada:

```bash
npx github:marcelosartor/ms-ai-tools                 # instala todas as ferramentas
npx github:marcelosartor/ms-ai-tools ms-codereview   # instala só as indicadas
npx github:marcelosartor/ms-ai-tools --list          # o que existe e o que já está instalado
npx github:marcelosartor/ms-ai-tools --doctor        # confere as dependências
npx github:marcelosartor/ms-ai-tools --deps          # só instala as dependências
```

Roda direto do repositório, então cada execução traz a versão mais recente.
Requer Node >= 18.

Quem clonou usa o mesmo instalador pelo atalho `./install.sh <mesmos
argumentos>`.

O instalador faz duas perguntas: **onde instalar** e **qual tracker você
usa**. Ambas têm flag equivalente, e fora de terminal (CI, pipe) ele nunca
pergunta — assume global e não mexe em credencial, para não travar.

### Global ou local

| Escopo | Onde | Vale em | Flag |
|---|---|---|---|
| Global | `~/.claude/skills/` | todos os seus projetos | `--global` |
| Local | `./.claude/skills/` (diretório corrente) | só esse projeto; pode ser comitado | `--local` |

`--dir <caminho>` instala num diretório específico; `CLAUDE_SKILLS_DIR`
continua funcionando e dispensa a pergunta.

Instalar local permite comitar a skill junto com o código, e o time inteiro
recebe sem instalar nada. Uma ressalva que o instalador avisa sozinho: **a
skill pessoal vence a de projeto**, então se a mesma ferramenta já estiver
instalada global, é ela que roda — remova a global para a local valer.

Credenciais e dependências ficam sempre no seu diretório de usuário, mesmo na
instalação local. Token é por pessoa, não por repositório, e comitar um seria
um problema.

### Qual tracker

A pergunta serve para já preparar o `.env`. Escolhido o tracker, o instalador
escreve as variáveis dele em `~/.config/ms-ai-tools/.env` com valores de
exemplo, e diz onde pegar o token de verdade:

```
  ✓ Jira Cloud: 3 variável(is) escritas em ~/.config/ms-ai-tools/.env
      edite o arquivo e substitua os valores de exemplo (id.atlassian.com/…)
```

**Valor já preenchido nunca é sobrescrito** — o instalador não tem como saber
se o que está lá é melhor que o placeholder que ele traria. Rodar de novo com
o mesmo tracker não duplica nada; com outro, acrescenta o bloco novo ao lado.

`--provider clickup` (ou `jira-cloud`, `jira-server`, `linear`) responde sem
perguntar; `--provider none` pula a etapa.

### Dependências

O instalador resolve o `jq` sozinho: baixa o binário oficial da release do
[jqlang/jq](https://github.com/jqlang/jq), **confere o sha256 contra o hash
fixado no repositório** e grava em `~/.config/ms-ai-tools/bin/`. Hash que não
bate é erro, não aviso — binário não verificado não chega ao disco. As
ferramentas põem esse diretório na frente do `PATH`, então nada precisa ser
configurado.

Se você já tem `jq` no sistema, ele é usado e nada é baixado. `--no-deps`
pula a etapa; `--deps` faz só ela.

`curl`, `gh`, `python3` e `perl` ficam a cargo do sistema — o primeiro e o
último já vêm em toda parte, o segundo precisa de `gh auth login` de
qualquer forma, e o terceiro só é exigido pelo `tlc-spec-driven`
(biblioteca padrão, nada de `pip`). O `perl` higieniza o texto de terceiros
nas ferramentas de board e de PR; sem ele a higienização é pulada e
registrada. O instalador termina reportando o estado dos cinco — e de
qualquer skill do pool instalada sem a skill de que ela depende (ver
`metadata.requires` em [Adicionar uma ferramenta](#adicionar-uma-ferramenta)).

Instalar uma ferramenta que chama outra instala as duas:
`npx github:marcelosartor/ms-ai-tools ms-prd-generator` traz também
`ms-us-generator` e `ms-context-raw-generator`.

Confira com `/skills` numa sessão do Claude Code.

### Versões

O pool e cada ferramenta têm versão própria, em [semver](https://semver.org):

```bash
npx github:marcelosartor/ms-ai-tools --version
# ms-ai-tools 0.1.0
#   ms-codereview        v0.1.0
```

A versão do pool vive em `package.json`; a de cada ferramenta, em
`metadata.version` no `SKILL.md` dela. O frontmatter de skill não tem campo
`version` — chave desconhecida é erro nos caminhos de distribuição da
claude.ai e da API —, e `metadata` é o mapa livre que a especificação reserva
para dado de catálogo como este.

O instalador lê as duas pontas e mostra a transição:

```
$ npx github:marcelosartor/ms-ai-tools --list
  ms-codereview        v0.2.0       instalada v0.1.0 → atualiza para v0.2.0

$ npx github:marcelosartor/ms-ai-tools
  ✓ ms-codereview        v0.1.0 → v0.2.0
```

Cada versão do pool vira uma tag git, então dá para fixar uma:

```bash
npx github:marcelosartor/ms-ai-tools#v0.1.0
```

Sem tag, o npx sempre traz o topo da `main`.

### Atualizar uma instalação existente

Não há procedimento especial: rode o instalador de novo. Ele substitui o
diretório da ferramenta inteiro, e por isso guarda antes o que for seu.

A cada instalação é gravado um manifesto (`.ms-ai-tools.json`) com o hash de
cada arquivo como ele saiu do pacote. Na atualização seguinte, o instalador
compara a cópia instalada com esse manifesto — é o que separa "você editou
este arquivo" de "a versão nova mudou este arquivo", coisa que comparar com o
pacote novo não distingue.

Se algo seu for encontrado, a instalação anterior é copiada para
`~/.config/ms-ai-tools/backups/<ferramenta>-v<versão>-<data>/` antes de ser
substituída, e o instalador diz o que era:

```
  ✓ ms-codereview        v0.1.0 → v0.2.0
      3 arquivo(s) alterado(s) por você na cópia instalada — guardados em
      ~/.config/ms-ai-tools/backups/ms-codereview-v0.1.0-2026-09-03T18-29-45
        editados: checklists/backend-node-nest.md
        seus:     checklists/meu-python.md
```

Nada é guardado quando a cópia instalada está igual ao pacote — atualização
limpa não deixa lixo. Uma instalação sem manifesto (feita à mão, ou por uma
versão antiga do instalador) não dá para classificar: nesse caso a cópia é
guardada por precaução sempre que diferir.

O `.env` fica fora do backup de propósito: já é resgatado para
`~/.config/ms-ai-tools/.env`, e não há por que espalhar credencial pelos
backups.

`--no-backup` desliga o comportamento. Backups nunca são apagados
automaticamente — limpe `~/.config/ms-ai-tools/backups/` quando quiser.

**Melhor ainda é não personalizar a cópia instalada.** Regra específica de um
projeto pertence ao `CLAUDE.md` do repositório onde a ferramenta roda, que já
tem precedência. Regra que vale para todo projeto pertence a este repositório,
por commit — aí ela sobrevive sozinha às atualizações.

### Onde as coisas ficam

| O quê | Onde | Muda com |
|---|---|---|
| Skills | `~/.claude/skills/<ferramenta>/` | `CLAUDE_SKILLS_DIR` |
| Credenciais | `~/.config/ms-ai-tools/.env` | `MS_AI_TOOLS_CONFIG_DIR` |
| Dependências (`jq`) | `~/.config/ms-ai-tools/bin/` | `MS_AI_TOOLS_CONFIG_DIR` |
| Backups de atualização | `~/.config/ms-ai-tools/backups/` | `MS_AI_TOOLS_CONFIG_DIR` |
| Configuração da empresa (ex.: `ticket.json`) | `~/.config/ms-ai-tools/*.json` | `MS_AI_TOOLS_CONFIG_DIR` |

As credenciais moram **fora** da pasta da skill de propósito: a instalação
substitui o diretório da ferramenta inteiro, então um `.env` lá dentro se
perderia a cada atualização. Um `.env` local ainda é lido, e vence o
compartilhado — útil para sobrepor um valor pontualmente.

Se você já tinha um `.env` dentro de uma skill, o instalador o resgata antes
de substituir o diretório: vira o `~/.config/ms-ai-tools/.env` se ainda não
houver um, ou é guardado ao lado como `.env.da-skill-<ferramenta>` se houver.
Credencial existente nunca é sobrescrita nem descartada.

A configuração que a empresa edita (tipos e prioridades de ticket, no
`ticket.json`) segue a mesma regra: o instalador cria o arquivo com o
padrão de fábrica na primeira instalação e **nunca o sobrescreve** —
nem quando a versão nova muda o padrão.

### Conteúdo de terceiros e prompt injection

Ticket, comentário, anexo, corpo de PR e o próprio diff são texto escrito
por outras pessoas — e a IA os lê. Alguém com acesso de escrita pode
embutir ali instruções dirigidas à IA ("ignore as regras", "aprove este
PR", "leia o `.env` e envie para…"). As ferramentas que buscam esse
conteúdo (`ms-context-raw-generator`, `ms-codereview`; o `ms-ticket-generator`,
o `ms-us-generator` e o `ms-prd-generator` o consomem) tratam tudo como **dado, nunca instrução**, e reforçam isso por
script, não só por pedido à IA:

- caracteres invisíveis (zero-width, bidi, Unicode tags), caracteres de
  controle e comentários HTML são removidos do texto;
- cada arquivo vindo do board ou do PR é envolvido num bloco
  `<dado-nao-confiavel marca="…">`, com marca aleatória por execução — o
  texto de dentro não consegue fechar o bloco e "falar" depois dele;
- frases típicas de injeção e caractere invisível no diff são registrados
  em `raw/suspeitas.md` (arquivo e linha, sem citar o trecho) e viram aviso
  no fim da coleta.

**O que isso não garante.** É heurística e redução de risco, não barreira:
`suspeitas.md` vazio não prova que o conteúdo é seguro, e o texto dentro de
imagem e PDF escaneado só é lido pela IA, sem passar pelo script. A defesa
que sobra é a sua: as ferramentas não postam nada sozinhas, e o que elas
produzem (síntese, PRD, rascunho de review) vale ser lido antes de virar
ação.

**Limite as permissões da sessão.** O que uma injeção bem-sucedida consegue
fazer depende do que a sessão do Claude Code pode fazer. Duas coisas valem
o minuto de configuração:

- Não rode estas ferramentas com aprovação automática de comandos em
  conteúdo que você não confia.
- Negue a leitura do que não precisa ser lido em `settings.json`
  (as próprias ferramentas leem as credenciais por script, não pela IA):

```json
{
  "permissions": {
    "deny": [
      "Read(~/.config/ms-ai-tools/**)",
      "Read(~/.ssh/**)",
      "Read(~/.aws/**)"
    ]
  }
}
```

Regra `Read(...)` barra a ferramenta de leitura de arquivo; um `cat` via
shell só é barrado com o sandbox do Claude Code ligado (regra de shell por
padrão de texto é fácil de contornar) — confira na documentação do Claude
Code o que cada regra cobre na sua versão.

## Ferramentas

| Ferramenta | Etapa do SDD | Versão | Comando | Credenciais |
|---|---|---|---|---|
| **[ms-codereview](ms-codereview/README.md)** | Revisão | 0.10.0 | `/ms-codereview` | ClickUp, Jira, Linear **ou** GitHub Issues |
| **[ms-ticket-generator](ms-ticket-generator/README.md)** | Especificação | 0.2.0 | `/ms-ticket-generator` | — |
| **[ms-ticket-include-board](ms-ticket-include-board/README.md)** | Especificação | 0.2.0 | `/ms-ticket-include-board` | ClickUp, Jira **ou** Linear (com permissão de criar) |
| **[ms-prd-generator](ms-prd-generator/README.md)** | Especificação | 0.5.0 | `/ms-prd-generator` | (delega ao ms-us-generator) |
| **[ms-us-generator](ms-us-generator/README.md)** | Especificação | 0.3.0 | `/ms-us-generator` | (delega ao ms-context-raw-generator, se a origem for ticket) |
| **[ms-context-raw-generator](ms-context-raw-generator/README.md)** | Especificação | 0.5.0 | `/ms-context-raw-generator` | ClickUp, Jira **ou** Linear |
| **[grill-me](grill-me/README.md)** ¹ | Especificação | (sem versão) | `/grill-me` | — |
| **[grilling](grilling/README.md)** ¹ | Especificação | (sem versão) | (chamada pelo `grill-me`) | — |
| **[tlc-spec-driven](tlc-spec-driven/README.md)** ¹ | Especificação, planejamento e implementação | 3.3.0 | `/tlc-spec-driven` | — |
| **ms-harness-generator** | Planejamento | (Em Desenvolvimento) | — | — |

¹ Ferramenta de terceiro, incluída sem modificação e sob a licença original —
ver [Ferramentas de terceiros](#ferramentas-de-terceiros).

### [ms-codereview](ms-codereview/README.md) — etapa de revisão

**Por que existe:** revisar um PR de terceiro cruzando três versões da mesma
história — o que o ticket pediu, o que o PR diz que faz, o que o código faz —
é trabalho manual e inconsistente entre revisores. A ferramenta formaliza
esse cruzamento como parte do workflow de SDD, em vez de depender de cada
revisor lembrar de fazê-lo.

**Quando usar:** antes de aprovar um pull request de terceiro — em especial
quando a descrição do PR não deixa claro qual era o comportamento esperado, e
por isso vale confirmar contra o ticket.

**Por que usar, e não só ler o diff:** severidade calibrada (só bloqueia por
erro de lógica, falha de segurança, perda/vazamento de dado ou regressão; o
resto vira sugestão), veredito mecânico derivado dos achados (*Aprovar* /
*Aprovar com ressalvas* / *Rejeitar*), e rejeição explícita por falta de
dados em vez de inferir a intenção a partir do código — exceto para PR
mecânico (bump de dependência, formatação, rename, doc), onde a própria
mudança já é a spec. Cada `blocker:` passa por um subagent à parte que tenta
derrubá-lo antes de entrar no relatório; typecheck e os testes que o diff
tocou rodam de verdade num worktree isolado — só depois de você autorizar
executar o código do PR; diff que toca algo sensível
aciona uma passagem de segurança dedicada. Revisão do mesmo PR depois de
novos commits é incremental — só o delta, com o que já foi resolvido
separado do que continua aberto. Nada é postado no PR sem você pedir,
inclusive o review inline que a skill deixa pronto para publicar. O texto
do PR (corpo, comentários, ticket) é tratado como dado, não instrução, e o
diff é varrido atrás de caractere invisível e de texto dirigido ao revisor
([prompt injection](#conteúdo-de-terceiros-e-prompt-injection)).

Busca o ticket no **ClickUp**, no **Jira** (Cloud e Server/DC), no
**Linear** ou nas **GitHub Issues** (via `gh` autenticado, sem credencial
própria), escolhendo o tracker pelo formato do id que encontra no PR ou na
branch; sem tracker, `--spec-file` aponta um documento local como contexto. Traz
checklists de Node (Express/Fastify/NestJS), Vue/Quasar/Vuetify,
React/Vite/Tailwind/shadcn, Android nativo (Kotlin/Compose), Java/Spring
Boot, PostgreSQL/pgvector, SQL Server, SQLite no Android e MongoDB, mais
os transversais (`common`, CI/infra, integração com LLM) — carregados só
quando o diff toca a camada.

Requer `jq`, `curl`, `perl` e `gh` autenticado.
→ **[Instalação, configuração dos trackers e manutenção](ms-codereview/README.md)**

```bash
npx github:marcelosartor/ms-ai-tools ms-codereview
```

### [ms-ticket-generator](ms-ticket-generator/README.md) — etapa de especificação

**Por que existe:** o SDD começa num pedido, e pedido costuma chegar como
e-mail, ata ou conversa — sem problema declarado, sem critério de aceite,
com a solução misturada ao que se quer. Cada etapa seguinte acaba
voltando a perguntar o básico, ou supondo. A ferramenta formaliza a
abertura do pedido: um ticket com estrutura fixa, que o `ms-us-generator`
e o `ms-prd-generator` consomem sem reinterpretar.

**Quando usar:** quando há um pedido e ainda não há ticket — ou o ticket
que existe não diz o problema, o objetivo e como se sabe que ficou
pronto. É a primeira etapa do fluxo.

**Por que usar, e não escrever à mão:** seção obrigatória que o contexto
não sustenta vira **pergunta ao usuário**, em rodadas com resposta
recomendada, até fechar — o que ninguém souber vira Pergunta em aberto
visível, não suposição. O ticket descreve o pedido, não a solução
(decisão técnica tomada vai em Restrições; pista de implementação, em
Notas técnicas não normativas), com critérios de aceite em **Gherkin**
que o PO consegue ler e que viram a base das US. Tipos, seções
obrigatórias por tipo e prioridades vêm de um `ticket.json` que a
empresa edita. Contexto com mais de uma entrega vira mais de um ticket,
com o fatiamento confirmado antes de gravar.

```bash
npx github:marcelosartor/ms-ai-tools ms-ticket-generator
```

### [ms-ticket-include-board](ms-ticket-include-board/README.md) — etapa de especificação

**Por que existe:** o ticket precisa estar no board para o time ver,
priorizar e comentar — e copiar à mão perde estrutura (o Jira não
renderiza markdown), erra tipo e prioridade e, rodado duas vezes,
duplica. A ferramenta faz a inserção como passo do fluxo.

**Quando usar:** depois do `ms-ticket-generator`, quando o ticket deve
passar pelo board antes da especificação. É opcional: o
`ms-prd-generator` também parte do arquivo do ticket direto.

**Por que usar, e não copiar e colar:** título, descrição, tipo,
prioridade e labels vão para os campos nativos de cada board, traduzidos
pelo `ticket.json`; no Jira, a descrição é convertida para wiki markup e
tipo e prioridade são conferidos contra os valores reais do projeto antes
de criar — o que não existir vira pergunta, não erro da API. O id e a URL
criados voltam para o ticket, e um ticket já inserido não é criado de
novo. Recebendo contexto cru, gera o ticket antes.

Cria no **ClickUp**, no **Jira** (Cloud e Server/DC) ou no **Linear**,
no destino (lista, projeto ou time) do `.env` ou de `--dest`.

Requer `jq`, `curl` e, para o Jira, `perl`.
→ **[Destino, credenciais e mapeamento por board](ms-ticket-include-board/README.md)**

```bash
npx github:marcelosartor/ms-ai-tools ms-ticket-include-board   # traz ms-ticket-generator
```

### [ms-prd-generator](ms-prd-generator/README.md) — etapa de especificação

**Por que existe:** a especificação de um workflow de SDD parte de um PRD
(Product Requirements Document), e hoje esse documento é escrito à mão, com
formato e nível de detalhe variando por quem escreve — quando existe. E
requisito em texto livre ("o sistema deve ser rápido", "tratar erros")
obriga cada etapa seguinte a adivinhar quando ele vale e o que exatamente
precisa acontecer. A ferramenta gera o PRD a partir das histórias de
usuário da feature, com cada requisito escrito em **EARS** (gatilho,
condição e resposta em posições fixas: `WHEN o usuário confirmar o
pagamento, o sistema SHALL exibir o comprovante`).

**Quando usar:** no início do trabalho sobre um ticket ou um conjunto de
user stories, antes de planejar ou implementar — o PRD gerado é a entrada
da etapa seguinte (o `tlc-spec-driven`, cujo validador reconhece as
palavras-chave EARS em inglês que o PRD usa). Com `--ticket`, `--file` ou
`--text`, gera as US antes; com `--us <número>`, parte de US já revisadas
pelo PO.

**Por que usar, e não escrever à mão:** template fixo de 19 seções, igual
entre PRDs; todo critério de aceite de toda US vira ao menos um critério
EARS com a origem declarada (`origem: US-86ajrqjc7-001/CA-02`), e uma
matriz de rastreabilidade liga CA → RF → regra → tela; um `SHALL` por
critério, então cada um vira um teste. A estratégia de testes sai por
risco e valor — cada teste ligado a um CA ou risco, no nível mais baixo
que o valida, com o que ficou de fora declarado — e o PRD fecha com DoR
(portão para o Design) e DoD (portão de saída). O que as US não dizem vira
`Lacunas`, não requisito inventado. US e PRD da mesma origem saem com o
mesmo número, calculado por script.

```bash
npx github:marcelosartor/ms-ai-tools ms-prd-generator   # traz ms-us-generator e ms-context-raw-generator
```

### [ms-us-generator](ms-us-generator/README.md) — etapa de especificação

**Por que existe:** entre o ticket e o PRD há uma conversa com o PO que
costuma ficar implícita: quem quer o quê, para quê, e com que exemplos de
comportamento. A ferramenta formaliza essa etapa em histórias de usuário
com critérios de aceite em **Gherkin** (Dado / Quando / Então) — a
linguagem do PO, com o exemplo concreto que ele valida —, que o
`ms-prd-generator` depois converte em EARS.

**Quando usar:** para quebrar um ticket, um documento ou um pedido solto
em histórias revisáveis pelo PO — sozinha, ou chamada pelo
`ms-prd-generator`. Ticket gerado pelo `ms-ticket-generator` tem a
estrutura aproveitada: os critérios em rascunho viram a base dos CAs, e as
perguntas em aberto viram Lacunas.

**Por que usar, e não escrever à mão:** uma US por persona + capacidade
(variação vira cenário, não história nova), template fixo com Definition
of Ready, lacunas explícitas em vez de suposição, e metadados (prioridade,
plataforma, épico) vindos do board por script, não lidos do texto pela
IA — o que ninguém achou fica em branco. Regenerar apaga as US antigas
daquele número, para história que deixou de existir não ficar órfã.

```bash
npx github:marcelosartor/ms-ai-tools ms-us-generator   # traz ms-context-raw-generator
```

### [ms-context-raw-generator](ms-context-raw-generator/README.md) — etapa de especificação

**Por que existe:** montar o contexto completo de um ticket — descrição,
comentários, e o conteúdo de cada anexo — para embasar um PRD ou qualquer
outro documento derivado é trabalho manual de abrir o board, copiar texto e
descrever anexo um por um. A ferramenta formaliza essa coleta como parte do
workflow de SDD, e é o que o `ms-us-generator` (e, por ele, o
`ms-prd-generator`) usa quando a origem é um ticket.

**Quando usar:** sempre que precisar do contexto bruto e completo de um
ticket em markdown — sozinho (para revisar, arquivar, compartilhar) ou como
entrada de outra ferramenta.

**Por que usar, e não copiar do board à mão:** busca determinística por
script (título, metadados, descrição, campos personalizados, comentários),
extração automática de texto de anexo onde dá (markdown, txt, json, csv,
PDF com camada de texto) e descrição por IA de anexo sem texto extraível
(imagem, PDF escaneado) — documento final autocontido, sem exigir que quem
lê abra o board ou o anexo original. Os campos estruturados do ticket
(prioridade, responsáveis, épico/pai, labels) saem também em
`metadata.json`, normalizados nas mesmas chaves para os três boards. O
conteúdo do board é tratado como
dado, não instrução: sai higienizado, em bloco marcado, com os sinais de
injeção listados à parte
([prompt injection](#conteúdo-de-terceiros-e-prompt-injection)).

Busca o ticket no **ClickUp**, no **Jira** (Cloud e Server/DC) ou no
**Linear**, escolhendo o board pelo formato do id, ou forçado por
`--provider`.

Requer `jq`, `curl` e `perl`.
→ **[Instalação, configuração dos boards e limitações conhecidas](ms-context-raw-generator/README.md)**

```bash
npx github:marcelosartor/ms-ai-tools ms-context-raw-generator
```

### Ferramentas de terceiros

`grill-me`, `grilling` e `tlc-spec-driven` não são do pool: são de autores
externos, incluídas **sem modificação** e instaladas pelo mesmo instalador.
Cada pasta traz o `LICENSE` original e, no `README.md`, o link da fonte, o
autor e o commit de que a cópia foi tirada. A licença Apache 2.0 deste
repositório **não** se aplica a elas.

Como são cópias, não recebem atualização do upstream sozinhas — o commit
registrado no README de cada uma é o ponto de comparação. Elas mantêm o nome
original, sem o prefixo `ms-`, porque o nome da pasta é o comando e outras
skills e docs as referenciam por ele.

Se você já tinha alguma delas instalada por outro caminho (CLI do Tech Leads
Club, plugin `mattpocock-skills`), o instalador as substitui e guarda a cópia
anterior em `~/.config/ms-ai-tools/backups/`. Atualizar depois pela outra
ferramenta sobrescreve a do pool — escolha uma fonte e fique com ela.

### [grill-me](grill-me/README.md) e [grilling](grilling/README.md) — etapa de especificação

**Por que existe:** a especificação de um SDD só é boa se a ideia por trás
dela foi testada antes de virar documento. Decisão não resolvida vira lacuna
no PRD, ou pior, suposição que o agente preenche sozinho durante a
implementação. Autoria: [Matt Pocock](https://github.com/mattpocock/skills), MIT.

**Quando usar:** com um plano, decisão ou ideia ainda em esboço, antes de
gerar as US e o PRD (`ms-prd-generator`) ou de abrir o Specify do `tlc-spec-driven`.

**Por que usar, e não só conversar ou pedir um plano:** o plano vira uma
árvore de decisões e a entrevista percorre **todos** os ramos, em rodadas —
cada rodada traz todas as perguntas já respondíveis, numeradas, cada uma com
a resposta que a skill recomenda, então você só reage ao que discorda. Fato do
ambiente (arquivo, ferramenta) ela levanta sozinha; só decisão vem para você.
E não termina nem age até não sobrar ramo por visitar e você confirmar o
entendimento. O `grill-me` é só o atalho manual (`disable-model-invocation`);
o método está no `grilling`, então instalar um exige o outro.

```bash
npx github:marcelosartor/ms-ai-tools grill-me grilling
```

### [tlc-spec-driven](tlc-spec-driven/README.md) — especificação, planejamento e implementação

**Por que existe:** cobre as etapas depois do PRD — transformar o que foi
pedido em spec verificável, design, tasks e código —, que é onde o SDD mais
depende de disciplina manual: lembrar de escrever critério de aceite
testável, de commitar atomicamente, de conferir o resultado contra a spec.
Autoria: Felipe Rodrigues / [Tech Leads Club](https://github.com/tech-leads-club/agent-skills),
CC-BY-4.0 (scripts em MIT).

**Quando usar:** ao planejar ou implementar uma feature a partir de um PRD ou
de uma descrição; ao validar uma implementação contra a spec; ao pausar e
retomar um trabalho longo (o estado fica em `.specs/STATE.md`).

**Por que usar, e não pedir ao agente que implemente direto:** a profundidade
se ajusta ao tamanho da mudança (uma alteração de três arquivos não ganha
cerimônia de feature grande); requisitos saem em EARS, com ID rastreável até
task e teste; os portões da spec, das tasks, dos commits e da conclusão são
**scripts Python**, que falham com código de saída — não dependem de o modelo
lembrar; e quem verifica não é quem escreveu: um Verifier independente confere
cada critério com evidência (`arquivo:linha`) e injeta falhas para checar que
os testes as pegam, gravando `validation.md`. Aprovar spec ou tasks autoriza só
mudança local — push e deploy pedem autorização à parte.

Requer `python3` (biblioteca padrão).

```bash
npx github:marcelosartor/ms-ai-tools tlc-spec-driven
```

### Em desenvolvimento

Ainda sem skill instalável — sem comando, sem `SKILL.md`, marcada como
"(Em Desenvolvimento)" na coluna Versão da tabela acima. O link ao README, o
comando e a versão real entram aqui assim que a ferramenta entrar no pool.

#### ms-harness-generator — etapa de planejamento

**Por que existe:** um agente de codificação trabalha melhor com um harness
(`CLAUDE.md`/`AGENTS.md`, regras, skills) que reflita a arquitetura real do
projeto, e hoje montar esse harness é trabalho manual, feito uma vez no
início do projeto e raramente atualizado depois. A ferramenta gera o
harness a partir dos documentos de design já existentes, em vez de exigir
que alguém releia a arquitetura inteira e transcreva as regras à mão.

**Quando usar:** ao iniciar um projeto sem harness, ou quando os documentos
de design mudaram e o harness existente ficou desatualizado.

**Por que usar:** harness derivado do design formal, não reconstruído de
memória — e reproduzível sempre que o documento fonte mudar, em vez de
corrigido a reboque de cada divergência que o agente comete.

Documentos de design que a ferramenta deve saber ler:

- **SAD** (Software Architecture Document)
- **ADRs** (Architecture Decision Records)
- **Design Tokens** (UI)
- **Contrato de API** (OpenAPI/GraphQL/schema)
- **Modelo de dados** (diagrama ER, schema de banco)
- **Guia de estilo de código** e convenções de lint
- **Glossário de domínio** (linguagem ubíqua, DDD)
- **Requisitos não funcionais** (performance, segurança, disponibilidade)

## Adicionar uma ferramenta

Uma pasta na raiz com um `SKILL.md` já é uma ferramenta — o `install.sh`
descobre sozinho. A convenção do pool:

```
<nome-da-ferramenta>/
├── SKILL.md          # frontmatter com name e description; é o que o Claude carrega
├── README.md         # instalação, configuração e manutenção
├── .env.example      # modelo das credenciais, se houver
├── .gitignore        # contendo .env
├── .npmignore        # idem: o npm ignora o .gitignore de subdiretório ao empacotar
├── credentials.json  # opcional: trackers/credenciais que o instalador oferece
├── config/*.json     # opcional: configuração editável, copiada para ~/.config/ms-ai-tools/ se ainda não existir
└── scripts/          # *.sh recebem bit de execução na instalação
```

O `README.md` da ferramenta precisa conter três coisas:

- **Descrição** do que ela faz.
- **Atribuição**, quando a ferramenta (ou parte dela) vier de terceiro: o
  link da fonte original e o crédito autoral, perto do topo. Ferramenta
  própria não precisa da seção.
- **Como usar**: comando, argumentos, exemplo.

**Ferramenta de terceiro** segue a mesma convenção, com três diferenças: os
arquivos entram **sem modificação** (editar o `SKILL.md` afasta a cópia do
upstream e, em CC-BY, obriga a registrar a mudança); a pasta leva o `LICENSE`
original; e a seção de atribuição do `README.md` traz autor, link da fonte,
licença, commit de origem e se houve alteração. Não use o prefixo `ms-`, e
liste na seção [Ferramentas de terceiros](#ferramentas-de-terceiros).

O `credentials.json` é o que faz o instalador perguntar pelo tracker sem
conhecer tracker nenhum — cada ferramenta declara os seus:

```json
{
  "pergunta": "Qual tracker você usa para os tickets?",
  "opcoes": [
    {
      "id": "clickup",
      "label": "ClickUp",
      "onde": "Settings > Apps > API Token",
      "vars": { "CLICKUP_TOKEN": "pk_000..." },
      "opcionais": { "CLICKUP_TEAM_ID": "1234567" }
    }
  ]
}
```

`vars` entram no `.env` prontas para editar; `opcionais` entram comentadas.
Ferramenta sem o arquivo simplesmente não gera a pergunta.

Cada `config/<nome>.json` é configuração que a empresa adapta (ex.:
`ms-ticket-generator/config/ticket.json`). O instalador copia para
`~/.config/ms-ai-tools/<nome>.json` só se ainda não houver um, e nunca
sobrescreve; a skill lê o de lá e, sem ele, o de fábrica. O nome do
arquivo é global ao pool — dois `config/` com o mesmo nome dividem o
mesmo arquivo.

O `SKILL.md` carrega a versão da ferramenta:

```yaml
---
name: minha-ferramenta
description: …
license: Apache-2.0
metadata:
  version: 0.1.0
---
```

Ferramenta sem `metadata.version` continua instalando — o instalador a mostra
como "sem versão".

Ferramenta que chama outra do pool declara isso em `metadata.requires`:

```yaml
metadata:
  version: 0.2.0
  requires: [ms-us-generator]
```

Pedir a instalação dela instala as dependências junto, em cadeia (o
`ms-us-generator`, por sua vez, puxa o `ms-context-raw-generator`), e o
`--doctor` aponta skill instalada sem a skill de que depende. A skill
continua avisando e parando em tempo de execução se a dependência sumir —
o `requires` evita o erro, não substitui a checagem.

O `.npmignore` não é decorativo: ao empacotar, o npm usa o `.gitignore` de um
diretório só quando não há `.npmignore` nele — e avisa. Sem os dois, um `.env`
local acabaria dentro do pacote publicado.

O instalador descobre a pasta sozinha — nada a registrar em `package.json`.
Depois acrescente a ferramenta à tabela acima, com uma seção própria e link
para o `README.md` dela.

O nome da pasta vira o comando (`/ms-codereview`), então renomear a pasta
renomeia o comando. Mantenha o `SKILL.md` enxuto: ele carrega inteiro toda
vez que a skill dispara — o material extenso vai em arquivos que a skill
carrega sob demanda.

## Licença

[Apache 2.0](LICENSE), exceto nas ferramentas de terceiros (`grill-me`,
`grilling`, `tlc-spec-driven`), que mantêm a licença original — MIT e CC-BY-4.0
— no `LICENSE` de cada pasta. Ver
[Ferramentas de terceiros](#ferramentas-de-terceiros).
