#!/usr/bin/env bash
#
# Cria o esqueleto de docs-dev/us/us-<número>-meta.json (base = $SDD_BASE_DIR
# ou o diretório atual): os metadados das US que dá para preencher sem IA.
# A skill depois completa só o que ficou null, e só com o que o contexto
# diz explicitamente.
#
#   scripts/meta-init.sh <número> --origem ticket|file|text [--ref <id|caminho>]
#                        [--board-metadata <raw/metadata.json>]
#
# Fontes determinísticas, nesta ordem:
#   status      sempre "Rascunho"
#   prioridade  prioridade do board, mapeada para Must/Should/Could
#               (urgent/highest/high/critical -> Must, normal/medium -> Should,
#               low/lowest -> Could; outro valor -> null)
#   plataforma  labels do board, quando apontam uma plataforma só
#               (mobile/android/ios -> Mobile, web/frontend -> Web,
#               api/backend -> API; nenhuma ou mais de uma -> null)
#   epico       épico/pai do board
#   autor       git config user.name do projeto
#   atualizada  data de hoje
#
# Cada campo guarda {valor, fonte}; fonte null quer dizer "ninguém achou".
# Sobrescreve um meta.json existente — quem chama já decidiu regenerar.
#
# Códigos de saída: 0 ok, 2 erro de uso.

set -euo pipefail

BASE_DIR="${SDD_BASE_DIR:-$PWD}"
US_DIR="$BASE_DIR/docs-dev/us"

CONFIG_DIR="${MS_AI_TOOLS_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/ms-ai-tools}"
if [ -d "$CONFIG_DIR/bin" ]; then PATH="$CONFIG_DIR/bin:$PATH"; fi

usage() {
  sed -n '7,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2
}

NUMERO=""
ORIGEM=""
REF=""
BOARD_META=""
while [ $# -gt 0 ]; do
  case "$1" in
    --origem) ORIGEM="${2:-}"; shift 2 ;;
    --ref) REF="${2:-}"; shift 2 ;;
    --board-metadata) BOARD_META="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "opção desconhecida: $1" >&2; usage; exit 2 ;;
    *) NUMERO="$1"; shift ;;
  esac
done

[ -n "$NUMERO" ] || { echo "informe o número" >&2; usage; exit 2; }
case "$ORIGEM" in
  ticket|file|text) ;;
  *) echo "--origem deve ser ticket, file ou text" >&2; exit 2 ;;
esac
command -v jq >/dev/null 2>&1 || {
  echo "'jq' não encontrado no PATH." >&2
  echo "  npx github:marcelosartor/ms-ai-tools --deps   # baixa o jq verificado" >&2
  exit 2; }

board='null'
if [ -n "$BOARD_META" ]; then
  [ -f "$BOARD_META" ] || { echo "metadata do board não encontrado: $BOARD_META" >&2; exit 2; }
  board="$(jq -c . "$BOARD_META")"
fi

autor="$(git -C "$BASE_DIR" config user.name 2>/dev/null || true)"

mkdir -p "$US_DIR"
out="$US_DIR/us-$NUMERO-meta.json"

jq -n \
  --arg numero "$NUMERO" \
  --arg origem "$ORIGEM" \
  --arg ref "$REF" \
  --arg autor "$autor" \
  --arg hoje "$(date +%F)" \
  --argjson board "$board" '
  def campo($v; $f): {valor: $v, fonte: (if $v == null then null else $f end)};
  def prioridade:
    if . == null then null
    else (ascii_downcase) as $p
      | if   ($p | test("^(urgent|urgente|highest|high|alta|critical|critica|crítica)$")) then "Must"
        elif ($p | test("^(normal|medium|media|média)$")) then "Should"
        elif ($p | test("^(low|lowest|baixa)$")) then "Could"
        else null end
    end;
  def plataforma:
    [ (. // [])[] | ascii_downcase
      | if   test("^(mobile|android|ios|app)$") then "Mobile"
        elif test("^(web|frontend|front-end)$") then "Web"
        elif test("^(api|backend|back-end)$") then "API"
        else empty end ] | unique
    | if length == 1 then .[0] else null end;
  {
    numero: $numero,
    origem: {tipo: $origem, ref: (if $ref == "" then null else $ref end)},
    gerado_em: $hoje,
    board: $board,
    campos: {
      status:     campo("Rascunho"; "padrao"),
      prioridade: campo($board.prioridade | prioridade; "board"),
      plataforma: campo($board.labels | plataforma; "board"),
      epico:      campo($board.epico; "board"),
      autor:      campo(if $autor == "" then null else $autor end; "git"),
      atualizada: campo($hoje; "data")
    },
    us: []
  }' > "$out"

printf '%s\n' "$out"
