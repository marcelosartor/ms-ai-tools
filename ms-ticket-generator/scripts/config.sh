#!/usr/bin/env bash
#
# Lê a configuração de tipos e prioridades de ticket (ticket.json), para a
# skill perguntar ao usuário só o que a empresa definiu.
#
#   scripts/config.sh path                  # arquivo em uso
#   scripts/config.sh tipos                 # id<TAB>label<TAB>descrição, um por linha
#   scripts/config.sh prioridades           # id<TAB>label, um por linha
#   scripts/config.sh obrigatorias <tipo>   # seções obrigatórias do tipo, uma por linha
#   scripts/config.sh extras <tipo>         # seções que só este tipo tem, uma por linha
#
# <tipo> é o id ou o label (sem diferenciar maiúsculas). O arquivo em uso é
# o da empresa, em $MS_AI_TOOLS_CONFIG_DIR/ticket.json (padrão
# ~/.config/ms-ai-tools/ticket.json), que o instalador cria a partir de
# config/ticket.json e nunca sobrescreve; sem ele, vale o de fábrica.
#
# Códigos de saída: 0 ok, 2 erro de uso, 3 configuração inválida, 4 tipo
# desconhecido.

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${MS_AI_TOOLS_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/ms-ai-tools}"
if [ -d "$CONFIG_DIR/bin" ]; then PATH="$CONFIG_DIR/bin:$PATH"; fi

usage() {
  sed -n '6,10p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2
}

command -v jq >/dev/null 2>&1 || {
  echo "'jq' não encontrado no PATH (npx github:marcelosartor/ms-ai-tools --deps)" >&2
  exit 2
}

CFG="$CONFIG_DIR/ticket.json"
[ -f "$CFG" ] || CFG="$SKILL_DIR/config/ticket.json"

# Mínimo para a skill funcionar: tipo com id, label e obrigatorias; prioridade
# com id e label. O mapeamento para o board é conferido por quem insere.
jq -e '
  (.tipos | type == "array" and length > 0)
  and all(.tipos[]; (.id | type == "string") and (.label | type == "string") and (.obrigatorias | type == "array"))
  and (.prioridades | type == "array")
  and all(.prioridades[]; (.id | type == "string") and (.label | type == "string"))
' "$CFG" >/dev/null 2>&1 || {
  echo "configuração inválida: $CFG (tipos precisam de id, label e obrigatorias; prioridades, de id e label)" >&2
  exit 3
}

tipo() { # $1 = id ou label -> objeto do tipo, ou sai 4
  local t
  t="$(jq -c --arg t "$1" '.tipos[] | select((.id | ascii_downcase) == ($t | ascii_downcase) or (.label | ascii_downcase) == ($t | ascii_downcase))' "$CFG" | head -1)"
  [ -n "$t" ] || { echo "tipo desconhecido: $1 (use: $(jq -r '[.tipos[].label] | join(", ")' "$CFG"))" >&2; exit 4; }
  printf '%s\n' "$t"
}

case "${1:-}" in
  path)        echo "$CFG" ;;
  tipos)       jq -r '.tipos[] | [.id, .label, (.descricao // "")] | @tsv' "$CFG" ;;
  prioridades) jq -r '.prioridades[] | [.id, .label] | @tsv' "$CFG" ;;
  obrigatorias)
    [ -n "${2:-}" ] || { usage; exit 2; }
    tipo "$2" | jq -r '.obrigatorias[]'
    ;;
  extras)
    [ -n "${2:-}" ] || { usage; exit 2; }
    tipo "$2" | jq -r '(.secoes_extras // [])[]'
    ;;
  *) usage; exit 2 ;;
esac
