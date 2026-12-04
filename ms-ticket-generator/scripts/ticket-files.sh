#!/usr/bin/env bash
#
# Arquivos de ticket de um <número>, em docs-dev/ticket/ (base = $SDD_BASE_DIR ou o
# diretório atual). Determinístico, para listar, apagar e nomear sempre do
# mesmo jeito — é assim que uma regeneração não deixa ticket órfão para trás.
#
#   scripts/ticket-files.sh list  <número>               # tickets existentes, um por linha
#   scripts/ticket-files.sh clean <número>               # apaga os mesmos arquivos, imprime o que apagou
#   scripts/ticket-files.sh name  <número> <seq> "<título>"
#                                                    # -> docs-dev/ticket/ticket-<número>-<seq>-<slug>.md
#
# `list` e `clean` casam só ticket-<número>-NNN-*.md: o NNN de três
# dígitos logo depois do número impede que o <número> "fix" pegue os
# tickets do <número> "fix-exemplo".
#
# Códigos de saída: 0 ok, 2 erro de uso.

set -euo pipefail

BASE_DIR="${SDD_BASE_DIR:-$PWD}"
TICKET_DIR="$BASE_DIR/docs-dev/ticket"

usage() {
  sed -n '7,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2
}

list_files() { # $1=número
  local f n="$1"
  [ -d "$TICKET_DIR" ] || return 0
  for f in "$TICKET_DIR"/ticket-"$n"-[0-9][0-9][0-9]-*.md; do
    [ -e "$f" ] && printf '%s\n' "$f"
  done
  return 0
}

# Título -> slug de nome de arquivo: minúsculas, sem acento, hífen no lugar
# de qualquer outra coisa, no máximo 60 caracteres.
slug() {
  local s
  s="$(printf '%s' "$1" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null || printf '%s' "$1")"
  printf '%s' "$s" | tr '[:upper:]' '[:lower:]' | tr -c 'a-z0-9' '-' \
    | sed 's/-\{2,\}/-/g; s/^-//; s/-$//' | cut -c1-60 | sed 's/-$//'
}

CMD="${1:-}"
case "$CMD" in
  list)
    [ -n "${2:-}" ] || { usage; exit 2; }
    list_files "$2"
    ;;
  clean)
    [ -n "${2:-}" ] || { usage; exit 2; }
    list_files "$2" | while IFS= read -r f; do
      rm -f "$f"
      printf 'apagado: %s\n' "$f"
    done
    ;;
  name)
    [ $# -eq 4 ] || { usage; exit 2; }
    printf '%s' "$3" | grep -qE '^[0-9]{3}$' || { echo "sequência deve ter 3 dígitos (ex.: 001)" >&2; exit 2; }
    s="$(slug "$4")"
    [ -n "$s" ] || { echo "título vazio depois de normalizado" >&2; exit 2; }
    printf '%s/ticket-%s-%s-%s.md\n' "$TICKET_DIR" "$2" "$3" "$s"
    ;;
  *)
    usage
    exit 2
    ;;
esac
