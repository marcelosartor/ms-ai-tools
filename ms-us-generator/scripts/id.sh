#!/usr/bin/env bash
#
# Calcula, de forma determinística, o identificador (<número>) que amarra
# os tickets, as US e o PRD de uma mesma origem, sem gravar nada:
#
#   docs-dev/ticket/ticket-<número>-<seq>-<título>.md   (ms-ticket-generator)
#   docs-dev/us/us-<número>-<seq>-<título>.md           (ms-us-generator)
#   docs-dev/prd/prd-<número>.md                        (ms-prd-generator)
#
#   scripts/id.sh --ticket 86ajrqjc7       # -> 86ajrqjc7
#   scripts/id.sh --file "Fix Exemplo.md"  # -> fix-exemplo
#   scripts/id.sh --file docs-dev/ticket/ticket-seq001-002-cadastrar-pasta.md
#                                          # -> seq001-002 (ticket do pool)
#   scripts/id.sh --text                   # -> seq001 (ou o próximo da sequência)
#
# Prioridade de identificador: ticket de board > nome de arquivo >
# sequencial. Arquivo de ticket gerado pelo ms-ticket-generator mantém o
# número e a sequência dele, sem o prefixo e o título — as US e o PRD
# daquele ticket ficam ligados a ele pelo nome. O sequencial olha
# docs-dev/ticket/, docs-dev/us/ e docs-dev/prd/ juntos e usa o maior número já tomado
# em qualquer um deles — senão artefatos avulsos andariam em sequências
# diferentes e o vínculo entre eles se perderia.
#
# Base do diretório docs-dev/ é $SDD_BASE_DIR ou o diretório atual.
#
# Este script existe idêntico em ms-ticket-generator, ms-us-generator e
# ms-prd-generator (cada skill é instalada sozinha, então cada uma leva a
# sua cópia): ao mudar um, mudar os outros.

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
    # ticket do pool: ticket-<número>-<seq de 3 dígitos>-<título>
    if [[ "$base" =~ ^ticket-(.+-[0-9]{3})-[a-z0-9-]+$ ]]; then base="${BASH_REMATCH[1]}"; fi
    printf '%s\n' "$base" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9._\n-' '-' | sed 's/-\{2,\}/-/g; s/^-//; s/-$//'
    ;;
  --text)
    last=0
    for f in "$BASE_DIR"/docs-dev/prd/prd-seq*.md "$BASE_DIR"/docs-dev/us/us-seq* "$BASE_DIR"/docs-dev/ticket/ticket-seq*; do
      [ -e "$f" ] || continue
      n="$(basename "$f")"
      n="${n#prd-seq}"
      n="${n#us-seq}"
      n="${n#ticket-seq}"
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
