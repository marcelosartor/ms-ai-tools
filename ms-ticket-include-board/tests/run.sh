#!/usr/bin/env bash
#
# Harness de testes da skill ms-ticket-include-board. Bash puro, no mesmo
# estilo dos demais harness do pool: roda o script real com um `curl` falso
# no PATH, que responde como ClickUp, Jira e Linear e guarda o corpo de
# cada requisição para as afirmações.
#
#   bash ms-ticket-include-board/tests/run.sh
#
# Sai 0 se tudo passou, 1 se algum caso falhou.

set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd "$TESTS_DIR/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if ! command -v jq >/dev/null 2>&1; then
  POOL_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/ms-ai-tools"
  [ -x "$POOL_CONFIG/bin/jq" ] && export PATH="$POOL_CONFIG/bin:$PATH"
fi

PASS=0
FAIL=0
ok()   { PASS=$((PASS + 1)); printf '  ok   - %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL - %s\n' "$1"; [ -z "${2:-}" ] || printf '         %s\n' "$2"; }
assert_eq() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "esperado <$2> obtido <$3>"; fi; }
assert_has() { if printf '%s' "$3" | grep -qF -- "$2"; then ok "$1"; else fail "$1" "<$2> não encontrado em: $3"; fi; }

echo "=== ms-ticket-include-board: tests/run.sh ==="

# ---------- fixtures ----------
FIX="$WORK/fix"; LOG="$WORK/log"; mkdir -p "$FIX" "$LOG" "$WORK/bin" "$WORK/config"
echo '{"id":"86new01","url":"https://app.clickup.com/t/86new01"}' > "$FIX/clickup-created.json"
echo '{"values":[{"name":"Story"},{"name":"Bug"},{"name":"Subtarefa","subtask":true}]}' > "$FIX/jira-types.json"
echo '[{"name":"Highest"},{"name":"High"},{"name":"Medium"},{"name":"Low"}]' > "$FIX/jira-priorities.json"
echo '{"key":"ENG-42"}' > "$FIX/jira-created.json"
echo '{"data":{"teams":{"nodes":[{"id":"t-uuid","key":"ENG"}]}}}' > "$FIX/linear-teams.json"
echo '{"data":{"issueLabels":{"nodes":[{"id":"l1","name":"backend","team":null},{"id":"l2","name":"Feature","team":{"id":"t-uuid"}}]}}}' > "$FIX/linear-labels.json"
echo '{"data":{"issueCreate":{"success":true,"issue":{"identifier":"ENG-7","url":"https://linear.app/x/issue/ENG-7"}}}}' > "$FIX/linear-created.json"

cat > "$WORK/bin/curl" <<'CURLSHIM'
#!/usr/bin/env bash
cfg="$(cat)"
url="$(sed -n 's/^url = "\(.*\)"$/\1/p' <<<"$cfg")"
out="$(sed -n 's/^output = "\(.*\)"$/\1/p' <<<"$cfg")"
body="$(sed -n 's/^data-binary = "@\(.*\)"$/\1/p' <<<"$cfg")"
n=$(( $(ls "$LOG" | wc -l) + 1 ))
printf '%s\n' "$url" > "$LOG/$n.url"
[ -z "$body" ] || cp "$body" "$LOG/$n.body"
code=200
case "$url" in
  */list/*/task)                cp "$FIXTURES/clickup-created.json" "$out" ;;
  */createmeta/*/issuetypes)    cp "$FIXTURES/jira-types.json" "$out" ;;
  */rest/api/2/priority)        cp "$FIXTURES/jira-priorities.json" "$out" ;;
  */rest/api/2/issue)           cp "$FIXTURES/jira-created.json" "$out"; code=201 ;;
  */graphql)
    if   grep -q 'teams(' "$body"; then cp "$FIXTURES/linear-teams.json" "$out"
    elif grep -q 'issueLabels' "$body"; then cp "$FIXTURES/linear-labels.json" "$out"
    else cp "$FIXTURES/linear-created.json" "$out"; fi ;;
  *) echo '{}' > "$out"; code=404 ;;
esac
printf '%s' "$code"
CURLSHIM
chmod +x "$WORK/bin/curl"

ticket() { # $1 = caminho  [$2 = valor do Board]
  cat > "$1" <<EOF
# Cancelar pedido não pago

| Campo           | Valor                  |
|-----------------|------------------------|
| Tipo            | Feature                |
| Prioridade      | Alta                   |
| Labels          | \`backend\`, \`app mobile\` |
| Board           | ${2:-} |

## Contexto
O cliente não consegue **cancelar** um pedido.

## Critérios de aceite (rascunho, em Gherkin)
\`\`\`gherkin
Cenário: cancelar
  Dado um pedido pendente
\`\`\`
EOF
}

run() { # $1 = conteúdo do .env  -- resto = args
  local env="$1"; shift
  printf '%s\n' "$env" > "$WORK/config/.env"
  rm -f "$LOG"/*
  OUT="$(PATH="$WORK/bin:$PATH" FIXTURES="$FIX" LOG="$LOG" MS_AI_TOOLS_CONFIG_DIR="$WORK/config" \
    "$SKILL_DIR/scripts/include-board.sh" "$@" 2>&1)"
  RC=$?
}
last_body() { local f; f="$(ls "$LOG"/*.body 2>/dev/null | sort -V | tail -1)"; [ -n "$f" ] && cat "$f"; }

T="$WORK/ticket-seq001-001-cancelar-pedido-nao-pago.md"

echo "-- validação do ticket --"
printf '# Qualquer coisa\n\ntexto solto\n' > "$WORK/solto.md"
run 'CLICKUP_TOKEN=pk' "$WORK/solto.md"
assert_eq "arquivo que não é ticket sai 3" "3" "$RC"
ticket "$T" "Jira ENG-1"
run 'CLICKUP_TOKEN=pk' "$T"
assert_eq "ticket com Board preenchido sai 4" "4" "$RC"

echo "-- escolha do board --"
ticket "$T"
run '' "$T"
assert_eq "sem credencial sai 5" "5" "$RC"
run 'CLICKUP_TOKEN=pk' "$T"
assert_eq "board sem destino sai 7" "7" "$RC"
assert_has "diz qual variável falta" "variavel: CLICKUP_LIST_ID" "$OUT"
run "$(printf 'CLICKUP_TOKEN=pk\nLINEAR_API_KEY=lk')" "$T"
assert_eq "dois boards sem destino sai 6" "6" "$RC"
assert_has "lista os boards possíveis" "opcoes: clickup, linear" "$OUT"
run "$(printf 'CLICKUP_TOKEN=pk\nLINEAR_API_KEY=lk\nLINEAR_TEAM_ID=ENG')" "$T" --dry-run
assert_eq "dois boards, um com destino: usa esse" "board: linear" "$(head -1 <<<"$OUT")"

echo "-- ClickUp --"
ticket "$T"
run "$(printf 'CLICKUP_TOKEN=pk\nCLICKUP_LIST_ID=900')" "$T"
assert_eq "cria e sai 0" "0" "$RC"
assert_has "imprime o id" "id: 86new01" "$OUT"
b="$(last_body)"
assert_eq "prioridade Alta -> 2" "2" "$(jq -r .priority <<<"$b")"
assert_eq "tags = labels + tipo" '["app mobile","backend","feature"]' "$(jq -c '.tags | sort' <<<"$b")"
assert_eq "título no campo próprio, fora da descrição" "Cancelar pedido não pago|false" \
  "$(jq -r '.name + "|" + (.markdown_content | test("^# "; "m") | tostring)' <<<"$b")"
assert_eq "linha Board fora da descrição" "false" "$(jq -r '.markdown_content | test("\\| *Board") | tostring' <<<"$b")"
assert_has "grava o board de volta no ticket" "| Board           | ClickUp 86new01 — https://app.clickup.com/t/86new01 |" "$(cat "$T")"
run "$(printf 'CLICKUP_TOKEN=pk\nCLICKUP_LIST_ID=900')" "$T"
assert_eq "segunda inserção do mesmo ticket sai 4" "4" "$RC"

echo "-- Jira --"
JENV="$(printf 'JIRA_BASE_URL=https://x.atlassian.net\nJIRA_EMAIL=a@b\nJIRA_API_TOKEN=t')"
ticket "$T"
run "$JENV" "$T" --dest jira:ENG
assert_eq "sem JIRA_PROJECT_KEY, --dest basta" "0" "$RC"
b="$(last_body)"
assert_eq "issue type e prioridade mapeados" "Story|High" "$(jq -r '.fields.issuetype.name + "|" + .fields.priority.name' <<<"$b")"
assert_eq "label com espaço vira hífen" '["app-mobile","backend"]' "$(jq -c '.fields.labels' <<<"$b")"
assert_has "descrição em wiki markup" "h2. Contexto" "$(jq -r .fields.description <<<"$b")"
assert_has "negrito convertido" "*cancelar*" "$(jq -r .fields.description <<<"$b")"
assert_has "gherkin vira {code} sem linguagem" "{code}" "$(jq -r .fields.description <<<"$b")"
assert_has "url do Jira" "url: https://x.atlassian.net/browse/ENG-42" "$OUT"

ticket "$T"
run "$JENV" "$T" --dest jira:ENG/Epic
assert_eq "issue type inexistente no projeto sai 8" "8" "$RC"
assert_has "lista os tipos reais, sem subtarefa" "opcoes: Story, Bug" "$OUT"
run "$JENV" "$T" --dest jira:ENG --prioridade-board Urgentíssima
assert_eq "prioridade inexistente sai 8" "8" "$RC"
assert_has "lista as prioridades reais" "opcoes: Highest, High, Medium, Low" "$OUT"

echo "-- Linear --"
ticket "$T"
run "$(printf 'LINEAR_API_KEY=lk\nLINEAR_TEAM_ID=ENG')" "$T"
assert_eq "cria e sai 0" "0" "$RC"
b="$(last_body)"
assert_eq "time resolvido pela chave, prioridade 2" "t-uuid|2" "$(jq -r '.variables.i.teamId + "|" + (.variables.i.priority | tostring)' <<<"$b")"
assert_eq "só labels existentes (backend + tipo)" '["l1","l2"]' "$(jq -c '.variables.i.labelIds | sort' <<<"$b")"
assert_has "avisa a label ignorada" "labels_ignoradas: app mobile" "$OUT"

echo "-- configuração --"
ticket "$T"
sed -i 's/| Tipo            | Feature /| Tipo            | Spike   /' "$T"
run "$(printf 'CLICKUP_TOKEN=pk\nCLICKUP_LIST_ID=900')" "$T"
assert_eq "tipo fora do ticket.json sai 8" "8" "$RC"
assert_has "oferece os tipos do ticket.json" "opcoes: Feature, Melhoria, Bug" "$OUT"
cp "$SKILL_DIR/../ms-ticket-generator/config/ticket.json" "$WORK/config/ticket.json"
jq '.tipos += [{"id":"spike","label":"Spike","obrigatorias":[],"board":{"clickup":"spike"}}]' "$WORK/config/ticket.json" > "$WORK/c.json" && mv "$WORK/c.json" "$WORK/config/ticket.json"
run "$(printf 'CLICKUP_TOKEN=pk\nCLICKUP_LIST_ID=900')" "$T"
assert_eq "ticket.json da empresa vence o de fábrica" "0" "$RC"
rm -f "$WORK/config/ticket.json"

echo
echo "$PASS ok, $FAIL falhas"
[ "$FAIL" -eq 0 ]
