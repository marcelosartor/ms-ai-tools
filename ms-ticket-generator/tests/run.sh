#!/usr/bin/env bash
#
# Harness de testes da skill ms-ticket-generator. Bash puro, no mesmo
# estilo dos demais harness do pool.
#
#   bash ms-ticket-generator/tests/run.sh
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

echo "=== ms-ticket-generator: tests/run.sh ==="

echo "-- id.sh --"
# cópias idênticas: é o mesmo número que amarra ticket, US e PRD
for other in ms-us-generator ms-prd-generator; do
  o="$SKILL_DIR/../$other/scripts/id.sh"
  if [ -f "$o" ]; then
    assert_eq "id.sh idêntico ao do $other" "" "$(diff "$SKILL_DIR/scripts/id.sh" "$o")"
  else
    ok "id.sh do $other ausente (skill instalada sozinha) — comparação pulada"
  fi
done
ID="$SKILL_DIR/scripts/id.sh"
mkdir -p "$WORK/docs-dev/ticket"; touch "$WORK/docs-dev/ticket/ticket-seq004-001-x.md"
assert_eq "texto continua a sequência dos tickets" "seq005" "$(SDD_BASE_DIR="$WORK" "$ID" --text)"
assert_eq "arquivo de ticket do pool vira <número>-<seq>" "seq004-001" "$("$ID" --file docs-dev/ticket/ticket-seq004-001-cancelar-pedido.md)"
assert_eq "arquivo comum continua em slug" "ticket-avulso" "$("$ID" --file "Ticket Avulso.md")"

echo "-- ticket-files.sh --"
TF="$SKILL_DIR/scripts/ticket-files.sh"
assert_eq "nome com slug sem acento" "$WORK/docs-dev/ticket/ticket-fix-002-cancelar-pedido-nao-pago.md" \
  "$(SDD_BASE_DIR="$WORK" "$TF" name fix 002 "Cancelar pedido não pago")"
touch "$WORK/docs-dev/ticket/ticket-fix-001-a.md" "$WORK/docs-dev/ticket/ticket-fix-exemplo-001-b.md"
assert_eq "list não pega número que só começa igual" "ticket-fix-001-a.md" \
  "$(SDD_BASE_DIR="$WORK" "$TF" list fix | xargs -n1 basename)"
SDD_BASE_DIR="$WORK" "$TF" clean fix >/dev/null
assert_eq "clean apaga só o número pedido" "ticket-fix-exemplo-001-b.md ticket-seq004-001-x.md" \
  "$(ls "$WORK/docs-dev/ticket" | tr '\n' ' ' | sed 's/ $//')"
SDD_BASE_DIR="$WORK" "$TF" name fix 1 "x" >/dev/null 2>&1
assert_eq "sequência sem 3 dígitos é erro" "2" "$?"

echo "-- config.sh --"
CS="$SKILL_DIR/scripts/config.sh"
CFG_DIR="$WORK/config"; mkdir -p "$CFG_DIR"
[ -n "$(command -v jq)" ] && mkdir -p "$CFG_DIR/bin" && ln -s "$(command -v jq)" "$CFG_DIR/bin/jq"
cs() { MS_AI_TOOLS_CONFIG_DIR="$CFG_DIR" "$CS" "$@"; }
assert_eq "sem ticket.json da empresa, usa o de fábrica" "$SKILL_DIR/config/ticket.json" "$(cs path)"
assert_eq "tipos padrão" "Feature Melhoria Bug" "$(cs tipos | cut -f2 | tr '\n' ' ' | sed 's/ $//')"
assert_eq "prioridades padrão" "Urgente Alta Normal Baixa" "$(cs prioridades | cut -f2 | tr '\n' ' ' | sed 's/ $//')"
assert_eq "Bug exige Reprodução" "Reprodução" "$(cs obrigatorias bug | grep -x 'Reprodução')"
assert_eq "tipo aceito pelo label, sem diferenciar maiúsculas" "Reprodução" "$(cs extras BUG)"
cs obrigatorias spike >/dev/null 2>&1
assert_eq "tipo desconhecido sai 4" "4" "$?"
echo '{"tipos":[{"id":"historia","label":"História","obrigatorias":["Contexto"]}],"prioridades":[]}' > "$CFG_DIR/ticket.json"
assert_eq "ticket.json da empresa vence o de fábrica" "História" "$(cs tipos | cut -f2)"
echo '{"tipos":[]}' > "$CFG_DIR/ticket.json"
cs tipos >/dev/null 2>&1
assert_eq "configuração inválida sai 3" "3" "$?"
rm -f "$CFG_DIR/ticket.json"

echo "-- templates/ticket.md --"
T="$SKILL_DIR/templates/ticket.md"
headings="$(sed -n 's/^## //p' "$T")"
faltando=""
while IFS= read -r s; do
  printf '%s\n' "$headings" | grep -qE "^$s( \(|$)" || faltando="$faltando [$s]"
done < <(jq -r '.tipos[] | (.obrigatorias + (.secoes_extras // []))[]' "$SKILL_DIR/config/ticket.json" | sort -u)
assert_eq "toda seção obrigatória/extra do ticket.json existe no template" "" "$faltando"
assert_eq "título na primeira linha" "1" "$(head -1 "$T" | grep -c '^# ')"
assert_eq "campos Tipo e Board na tabela (o include-board depende deles)" "2" "$(grep -cE '^\| *(Tipo|Board) *\|' "$T")"
assert_eq "critérios em Gherkin, não EARS" "0" "$(grep -cE '\bSHALL\b' "$T")"

echo
echo "$PASS ok, $FAIL falhas"
[ "$FAIL" -eq 0 ]
