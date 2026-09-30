#!/usr/bin/env bash
#
# Calcula, de forma determinística, o identificador (<número>) que amarra
# as US e o PRD de uma mesma origem, sem gravar nada:
#
#   temp/us/us-<número>-<seq>-<título>.md   (ms-us-generator)
#   temp/prd/prd-<número>.md                (ms-prd-generator)
#
#   scripts/id.sh --ticket 86ajrqjc7       # -> 86ajrqjc7
#   scripts/id.sh --file "Fix Exemplo.md"  # -> fix-exemplo
#   scripts/id.sh --text                   # -> seq001 (ou o próximo da sequência)
#
# Prioridade de identificador: ticket de board > nome de arquivo >
# sequencial. O sequencial olha temp/us/ e temp/prd/ juntos e usa o maior
# número já tomado em qualquer um dos dois — senão uma US avulsa e um PRD
# avulso andariam em sequências diferentes e o vínculo entre eles se
# perderia.
#
# Base do diretório temp/ é $SDD_BASE_DIR ou o diretório atual.
#
# Este script existe idêntico em ms-us-generator e ms-prd-generator (cada
# skill é instalada sozinha, então cada uma leva a sua cópia): ao mudar um,
# mudar o outro.

set -euo pipefail

BASE_DIR="${SDD_BASE_DIR:-$PWD}"

usage() {
  echo "uso: id.sh --ticket <id> | --file <caminho> | --text" >&2
}

MODE="${1:-}"
ARG="${2:-}"

case "$MODE" in
  --ticket)
    [ -n "$ARG" ] || { echo "informe o id do ticket" >&2; exit 2; }
    printf '%s\n' "$ARG" | tr -c 'A-Za-z0-9._\n-' '-' | sed 's/-\{2,\}/-/g; s/^-//; s/-$//'
    ;;
  --file)
    [ -n "$ARG" ] || { echo "informe o caminho do arquivo" >&2; exit 2; }
    base="$(basename "$ARG")"
    base="${base%.*}"
    printf '%s\n' "$base" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9._\n-' '-' | sed 's/-\{2,\}/-/g; s/^-//; s/-$//'
    ;;
  --text)
    last=0
    for f in "$BASE_DIR"/temp/prd/prd-seq*.md "$BASE_DIR"/temp/us/us-seq*; do
      [ -e "$f" ] || continue
      n="$(basename "$f")"
      n="${n#prd-seq}"
      n="${n#us-seq}"
      n="${n%%[!0-9]*}"
      [ -n "$n" ] || continue
      n=$((10#$n))
      [ "$n" -le "$last" ] || last="$n"
    done
    printf 'seq%03d\n' "$((last + 1))"
    ;;
  *)
    usage
    exit 2
    ;;
esac
