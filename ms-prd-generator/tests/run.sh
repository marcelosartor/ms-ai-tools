#!/usr/bin/env bash
#
# Harness de testes da skill ms-prd-generator. Bash puro, no mesmo estilo
# dos demais harness do pool.
#
#   bash ms-prd-generator/tests/run.sh
#
# Sai 0 se tudo passou, 1 se algum caso falhou.

set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_DIR="$(cd "$TESTS_DIR/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS=0
FAIL=0
ok()   { PASS=$((PASS + 1)); printf '  ok   - %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL - %s\n' "$1"; [ -z "${2:-}" ] || printf '         %s\n' "$2"; }
assert_eq() { if [ "$2" = "$3" ]; then ok "$1"; else fail "$1" "esperado <$2> obtido <$3>"; fi; }

echo "=== ms-prd-generator: tests/run.sh ==="

echo "-- id.sh --"
# a cópia do ms-us-generator precisa ser idêntica: é ela que calcula o
# número das US que este PRD consome
US_ID="$SKILL_DIR/../ms-us-generator/scripts/id.sh"
if [ -f "$US_ID" ]; then
  assert_eq "id.sh idêntico ao do ms-us-generator" "" "$(diff "$SKILL_DIR/scripts/id.sh" "$US_ID")"
else
  ok "id.sh do ms-us-generator ausente (skill instalada sozinha) — comparação pulada"
fi
mkdir -p "$WORK/docs-dev/us"; touch "$WORK/docs-dev/us/us-seq002-001-x.md"
assert_eq "PRD de texto continua a sequência das US" "seq003" "$(SDD_BASE_DIR="$WORK" "$SKILL_DIR/scripts/id.sh" --text)"

echo "-- templates/prd.md --"
T="$SKILL_DIR/templates/prd.md"
assert_eq "sem palavra-chave EARS em português" "0" "$(grep -cE '\b(DEVE|ENQUANTO)\b|^[0-9]+\. (QUANDO|SE) ' "$T")"
assert_eq "sem HU (o pool usa US)" "0" "$(grep -cE '\bHUs?\b' "$T")"
assert_eq "todo critério de exemplo tem um SHALL só" "0" \
  "$(grep -E '^[0-9]+\. ' "$T" | awk '{ n = gsub(/SHALL/, "") } n != 1' | wc -l | tr -d ' ')"
assert_eq "seções numeradas de 1 a 19 em sequência" "$(seq 1 19 | tr '\n' ' ')" \
  "$(grep -oE '^## [0-9]+\.' "$T" | grep -oE '[0-9]+' | tr '\n' ' ')"
assert_eq "tem Estratégia de Testes, DoR e DoD" "3" \
  "$(grep -cE '^## [0-9]+\. (Estratégia de Testes|DoR — |DoD — )' "$T")"
assert_eq "DoR substituiu o Gate de Aprovação" "0" "$(grep -c 'Gate de Aprovação' "$T")"
assert_eq "tabela de testes com as 5 colunas" "1" \
  "$(grep -c '^| ID *| Nível *| CA/Risco *| O que valida *| Bug que previne *|$' "$T")"
assert_eq "resultado do DoR conta as caixas do DoR" "$(awk '/^## 17\./{f=1;next} /^## /{f=0} f && /^- \[ \]/' "$T" | wc -l | tr -d ' ')" \
  "$(grep -oE 'Resultado do DoR: __/[0-9]+' "$T" | grep -oE '[0-9]+$')"

echo
echo "$PASS ok, $FAIL falhas"
[ "$FAIL" -eq 0 ]
