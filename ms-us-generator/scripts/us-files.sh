#!/usr/bin/env bash
#
# Arquivos de US de um <número>, em docs-dev/us/ (base = $SDD_BASE_DIR ou o
# diretório atual). Determinístico, para listar, apagar e nomear sempre do
# mesmo jeito — é assim que uma regeneração não deixa US órfã para trás.
#
#   scripts/us-files.sh list  <número>               # US + meta.json existentes, um por linha
#   scripts/us-files.sh clean <número>               # apaga os mesmos arquivos, imprime o que apagou
#   scripts/us-files.sh name  <número> <seq> "<título>"
#                                                    # -> docs-dev/us/us-<número>-<seq>-<slug>.md
#
# `list` e `clean` casam só us-<número>-NNN-*.md e us-<número>-meta.json:
# o NNN de três dígitos logo depois do número impede que o <número> "fix"
# pegue as US do <número> "fix-exemplo". Pelo mesmo motivo, US do número
# de um ticket do pool ("seq001-002", ver id.sh) não entram no "seq001":
# arquivo com um segundo NNN- depois do primeiro é de outro número.
#
# Códigos de saída: 0 ok, 2 erro de uso.

set -euo pipefail

BASE_DIR="${SDD_BASE_DIR:-$PWD}"
US_DIR="$BASE_DIR/docs-dev/us"

usage() {
  sed -n '7,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2
}

list_files() { # $1=número
  local f n="$1"
  [ -d "$US_DIR" ] || return 0
  for f in "$US_DIR"/us-"$n"-[0-9][0-9][0-9]-*.md "$US_DIR/us-$n-meta.json"; do
    [ -e "$f" ] || continue
    case "$(basename "$f")" in "us-$n"-[0-9][0-9][0-9]-[0-9][0-9][0-9]-*) continue ;; esac
    printf '%s\n' "$f"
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
    printf '%s/us-%s-%s-%s.md\n' "$US_DIR" "$2" "$3" "$s"
    ;;
  *)
    usage
    exit 2
    ;;
esac
