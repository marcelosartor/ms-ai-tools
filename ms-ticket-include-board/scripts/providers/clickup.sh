#!/usr/bin/env bash
#
# Provider ClickUp para include-board.sh. Mesmo contrato de credenciais dos
# providers do pool (ms-codereview, ms-context-raw-generator), mais o lado
# de escrita:
#
#   <p>_credentials        0 se dá para autenticar; senão define REASON e devolve 1
#   <p>_dest_env           imprime o destino configurado no .env (vazio se não houver)
#   <p>_check              confere tipo e prioridade no destino; divergência define
#                          REASON + OPTIONS e devolve 2; falha de API devolve 1
#   <p>_create             cria o ticket; define CREATED_ID e CREATED_URL, ou REASON e 1
#
# Entradas comuns (definidas por include-board.sh): DEST, T_TITLE, T_BODY
# (arquivo com o markdown), T_LABELS (uma por linha), BOARD_TYPE,
# BOARD_PRIORITY, WORK (diretório temporário).
#
# ClickUp: destino é uma lista (CLICKUP_LIST_ID). Tipo não existe como
# campo nativo, vira tag; prioridade é fixa (1 urgent … 4 low), sem o que
# conferir. Tag que não existe no space é criada pelo próprio ClickUp.
#
# Credenciais (do .env compartilhado do pool):
#   CLICKUP_TOKEN    token pessoal (Settings > Apps > API Token)
#   CLICKUP_LIST_ID  lista onde os tickets são criados

CLICKUP_API="${CLICKUP_API_URL:-https://api.clickup.com/api/v2}"

clickup_credentials() {
  local token="${CLICKUP_TOKEN:-${CLICKUP_API_TOKEN:-}}"
  if [ -z "$token" ]; then
    REASON="CLICKUP_TOKEN ausente em $CRED_FILE"
    return 1
  fi
  AUTH_HEADER="$token"
}

clickup_dest_env() { printf '%s' "${CLICKUP_LIST_ID:-}"; }

clickup_check() {
  case "${BOARD_PRIORITY:-}" in
    ''|1|2|3|4) return 0 ;;
    *)
      REASON="prioridade '$BOARD_PRIORITY' não existe no ClickUp"
      OPTIONS="1 (urgent), 2 (high), 3 (normal), 4 (low)"
      return 2
      ;;
  esac
}

clickup_create() {
  local code
  jq -n --arg name "$T_TITLE" --rawfile md "$T_BODY" --arg type "${BOARD_TYPE:-}" \
    --arg prio "${BOARD_PRIORITY:-}" --rawfile labels "$WORK/labels.txt" '
    {
      name: $name,
      markdown_content: $md,
      description: $md,
      tags: ([$labels | split("\n")[] | select(. != "")] + (if $type == "" then [] else [$type] end) | unique)
    }
    + (if $prio == "" then {} else {priority: ($prio | tonumber)} end)' > "$WORK/body.json"

  code="$(http_post "$CLICKUP_API/list/$DEST/task" "$WORK/body.json" "$WORK/resp.json")"
  if [ "$code" != "200" ]; then
    REASON="ClickUp devolveu HTTP $code ao criar na lista $DEST: $(jq -r '.err // .message // empty' "$WORK/resp.json" 2>/dev/null)"
    return 1
  fi
  CREATED_ID="$(jq -r '.id' "$WORK/resp.json")"
  CREATED_URL="$(jq -r '.url // empty' "$WORK/resp.json")"
}
