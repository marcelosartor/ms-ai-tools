#!/usr/bin/env bash
#
# Harness de testes dos scripts da skill ms-us-generator. Bash puro, no
# mesmo estilo dos demais harness do pool: monta um projeto em diretório
# temporário e afirma o que os scripts calculam e gravam.
#
#   bash ms-us-generator/tests/run.sh
#
# Sai 0 se tudo passou, 1 se algum caso falhou.

set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd "$TESTS_DIR/.." && pwd)"
S="$SKILL_DIR/scripts"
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

echo "=== ms-us-generator: tests/run.sh ==="

P="$WORK/proj"; mkdir -p "$P"; git init -q "$P"; git -C "$P" config user.name "Pessoa Teste"
export SDD_BASE_DIR="$P"

echo "-- id.sh --"
assert_eq "ticket vira o próprio id" "86ajrqjc7" "$("$S/id.sh" --ticket 86ajrqjc7)"
assert_eq "arquivo vira slug" "fix-exemplo" "$("$S/id.sh" --file "/a/b/Fix Exemplo.md")"
assert_eq "texto sem nada começa em seq001" "seq001" "$("$S/id.sh" --text)"
mkdir -p "$P/docs-dev/us" "$P/docs-dev/prd"
touch "$P/docs-dev/us/us-seq003-001-fazer-algo.md" "$P/docs-dev/prd/prd-seq001.md"
assert_eq "sequencial olha docs-dev/us/ também" "seq004" "$("$S/id.sh" --text)"
touch "$P/docs-dev/prd/prd-seq007.md"
assert_eq "sequencial usa o maior dos dois" "seq008" "$("$S/id.sh" --text)"
assert_eq "sem flag é erro de uso" "2" "$("$S/id.sh" >/dev/null 2>&1; echo $?)"
mkdir -p "$P/docs-dev/ticket"; touch "$P/docs-dev/ticket/ticket-seq009-001-x.md"
assert_eq "sequencial olha docs-dev/ticket/ também" "seq010" "$("$S/id.sh" --text)"
assert_eq "arquivo de ticket do pool vira <número>-<seq>" "seq009-001" "$("$S/id.sh" --file "$P/docs-dev/ticket/ticket-seq009-001-x.md")"

echo "-- us-files.sh --"
assert_eq "nome com slug sem acento" "$P/docs-dev/us/us-fix-001-cancelar-pedido-nao-pago.md" \
  "$("$S/us-files.sh" name fix 001 "Cancelar pedido não pago")"
assert_eq "sequência sem 3 dígitos é erro" "2" "$("$S/us-files.sh" name fix 1 x >/dev/null 2>&1; echo $?)"
touch "$P/docs-dev/us/us-fix-001-a.md" "$P/docs-dev/us/us-fix-002-b.md" "$P/docs-dev/us/us-fix-meta.json" \
      "$P/docs-dev/us/us-fix-exemplo-001-c.md" "$P/docs-dev/us/us-fix-exemplo-meta.json"
assert_eq "list pega só o número exato" "3" "$("$S/us-files.sh" list fix | wc -l | tr -d ' ')"
out="$("$S/us-files.sh" clean fix)"
assert_eq "clean diz o que apagou" "3" "$(grep -c '^apagado: ' <<<"$out")"
assert_eq "clean não toca outro número" "2" "$(ls "$P/docs-dev/us" | grep -c '^us-fix-exemplo-')"
assert_eq "list vazio depois do clean" "" "$("$S/us-files.sh" list fix)"
touch "$P/docs-dev/us/us-seq009-001-a.md" "$P/docs-dev/us/us-seq009-001-001-b.md"
assert_eq "US do número de um ticket (seq009-001) não entram no seq009" "us-seq009-001-a.md" \
  "$("$S/us-files.sh" list seq009 | xargs -n1 basename)"
assert_eq "e são listadas no número delas" "us-seq009-001-001-b.md" \
  "$("$S/us-files.sh" list seq009-001 | xargs -n1 basename)"

echo "-- meta-init.sh --"
cat > "$WORK/metadata.json" <<'JSON'
{"board":"clickup","id":"86x","prioridade":"urgent","labels":["Mobile","bug"],"epico":"86pai"}
JSON
m="$("$S/meta-init.sh" 86x --origem ticket --ref 86x --board-metadata "$WORK/metadata.json")"
assert_eq "grava em docs-dev/us/" "$P/docs-dev/us/us-86x-meta.json" "$m"
assert_eq "status padrão" "Rascunho" "$(jq -r .campos.status.valor "$m")"
assert_eq "urgent -> Must" "Must" "$(jq -r .campos.prioridade.valor "$m")"
assert_eq "fonte da prioridade" "board" "$(jq -r .campos.prioridade.fonte "$m")"
assert_eq "label Mobile -> plataforma" "Mobile" "$(jq -r .campos.plataforma.valor "$m")"
assert_eq "épico do board" "86pai" "$(jq -r .campos.epico.valor "$m")"
assert_eq "autor do git" "Pessoa Teste" "$(jq -r .campos.autor.valor "$m")"
assert_eq "board copiado" "86x" "$(jq -r .board.id "$m")"

echo '{"prioridade":"Medium","labels":["web","api"],"epico":null}' > "$WORK/metadata.json"
m="$("$S/meta-init.sh" 86y --origem ticket --board-metadata "$WORK/metadata.json")"
assert_eq "Medium -> Should" "Should" "$(jq -r .campos.prioridade.valor "$m")"
assert_eq "duas plataformas -> null" "null" "$(jq -r .campos.plataforma.valor "$m")"
assert_eq "campo null tem fonte null" "null" "$(jq -r .campos.epico.fonte "$m")"

m="$("$S/meta-init.sh" seq009 --origem text)"
assert_eq "texto: sem board" "null" "$(jq -r .board "$m")"
assert_eq "texto: prioridade null" "null" "$(jq -r .campos.prioridade.valor "$m")"
assert_eq "origem inválida é erro" "2" "$("$S/meta-init.sh" x --origem foo >/dev/null 2>&1; echo $?)"

echo
echo "$PASS ok, $FAIL falhas"
[ "$FAIL" -eq 0 ]
