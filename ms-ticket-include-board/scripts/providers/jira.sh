#!/usr/bin/env bash
#
# Provider Jira para include-board.sh. Mesmo contrato do clickup.sh.
#
# Destino: chave do projeto (JIRA_PROJECT_KEY, ou --dest jira:KEY[/Tipo]).
# Usa a API v2 nos dois sabores (Cloud e Server/DC): é a que aceita a
# descrição como texto em wiki markup — a v3 do Cloud exige ADF. O markdown
# do ticket é convertido por md2jira.sh.
#
# Tipo e prioridade variam por instância e por projeto, então são
# conferidos antes de criar:
#   tipos        GET /rest/api/2/issue/createmeta/<KEY>/issuetypes
#                (fallback: /rest/api/2/issue/createmeta?projectKeys=<KEY>)
#   prioridades  GET /rest/api/2/priority
# Nome que não existe no destino devolve 2 com as opções reais em OPTIONS,
# para a skill perguntar ao usuário qual usar.
#
# Labels do Jira não aceitam espaço: viram hífen.
#
# Credenciais (do .env compartilhado do pool):
#   JIRA_BASE_URL     https://empresa.atlassian.net  (ou o host do Server/DC)
#   JIRA_EMAIL        e-mail da conta            } Cloud: Basic
#   JIRA_API_TOKEN    token de id.atlassian.com  }
#   JIRA_TOKEN        Personal Access Token      -> Server/DC: Bearer
#   JIRA_PROJECT_KEY  projeto onde os tickets são criados

jira_credentials() {
  if [ -z "${JIRA_BASE_URL:-}" ]; then
    REASON="JIRA_BASE_URL ausente em $CRED_FILE"
    return 1
  fi
  JIRA_BASE_URL="${JIRA_BASE_URL%/}"

  if [ -n "${JIRA_EMAIL:-}" ] && [ -n "${JIRA_API_TOKEN:-}" ]; then
    AUTH_HEADER="Basic $(printf '%s:%s' "$JIRA_EMAIL" "$JIRA_API_TOKEN" | base64 | tr -d '\n')"
  elif [ -n "${JIRA_TOKEN:-}" ]; then
    AUTH_HEADER="Bearer $JIRA_TOKEN"
  else
    REASON="credencial do Jira ausente; defina JIRA_EMAIL + JIRA_API_TOKEN (Cloud) ou JIRA_TOKEN (Server/DC) em $CRED_FILE"
    return 1
  fi
}

jira_dest_env() { printf '%s' "${JIRA_PROJECT_KEY:-}"; }

# DEST = KEY ou KEY/Tipo; o tipo do --dest vence o do ticket.json
_jira_project() { printf '%s' "${DEST%%/*}"; }
_jira_type() {
  case "$DEST" in */*) printf '%s' "${DEST#*/}" ;; *) printf '%s' "${BOARD_TYPE:-}" ;; esac
}

_jira_has() { # $1 = nome  stdin = nomes, um por linha
  grep -qixF -- "$1"
}

jira_check() {
  local key type code names
  key="$(_jira_project)"
  type="$(_jira_type)"

  code="$(http_get "$JIRA_BASE_URL/rest/api/2/issue/createmeta/$key/issuetypes" "$WORK/types.json")"
  if [ "$code" = "200" ]; then
    names="$(jq -r '(.values // .issueTypes // [])[] | select(.subtask != true) | .name' "$WORK/types.json")"
  else
    code="$(http_get "$JIRA_BASE_URL/rest/api/2/issue/createmeta?projectKeys=$key" "$WORK/types.json")"
    if [ "$code" != "200" ]; then
      REASON="Jira devolveu HTTP $code ao listar os tipos do projeto $key"
      return 1
    fi
    names="$(jq -r '.projects[0].issuetypes // [] | .[] | select(.subtask != true) | .name' "$WORK/types.json")"
  fi
  if [ -z "$names" ]; then
    REASON="projeto $key não encontrado no Jira, ou sem permissão para criar issue nele"
    return 1
  fi
  if [ -z "$type" ] || ! printf '%s\n' "$names" | _jira_has "$type"; then
    REASON="issue type '${type:-(vazio)}' não existe no projeto $key"
    OPTIONS="$(printf '%s\n' "$names" | paste -sd, - | sed 's/,/, /g')"
    return 2
  fi

  [ -n "${BOARD_PRIORITY:-}" ] || return 0
  code="$(http_get "$JIRA_BASE_URL/rest/api/2/priority" "$WORK/priorities.json")"
  if [ "$code" != "200" ]; then
    REASON="Jira devolveu HTTP $code ao listar as prioridades"
    return 1
  fi
  names="$(jq -r '.[].name' "$WORK/priorities.json")"
  if ! printf '%s\n' "$names" | _jira_has "$BOARD_PRIORITY"; then
    REASON="prioridade '$BOARD_PRIORITY' não existe neste Jira"
    OPTIONS="$(printf '%s\n' "$names" | paste -sd, - | sed 's/,/, /g')"
    return 2
  fi
}

jira_create() {
  local code
  "$SKILL_DIR/scripts/md2jira.sh" < "$T_BODY" > "$WORK/body.jira"
  jq -n --arg key "$(_jira_project)" --arg summary "$T_TITLE" --rawfile desc "$WORK/body.jira" \
    --arg type "$(_jira_type)" --arg prio "${BOARD_PRIORITY:-}" --rawfile labels "$WORK/labels.txt" '
    {fields: (
      {
        project: {key: $key},
        summary: $summary,
        description: $desc,
        issuetype: {name: $type},
        labels: [$labels | split("\n")[] | select(. != "") | gsub("\\s+"; "-")] | unique
      }
      + (if $prio == "" then {} else {priority: {name: $prio}} end)
    )}' > "$WORK/body.json"

  code="$(http_post "$JIRA_BASE_URL/rest/api/2/issue" "$WORK/body.json" "$WORK/resp.json")"
  if [ "$code" != "201" ] && [ "$code" != "200" ]; then
    REASON="Jira devolveu HTTP $code ao criar no projeto $(_jira_project): $(jq -r '[(.errorMessages // [])[], ((.errors // {}) | to_entries[] | "\(.key): \(.value)")] | join("; ")' "$WORK/resp.json" 2>/dev/null)"
    return 1
  fi
  CREATED_ID="$(jq -r '.key' "$WORK/resp.json")"
  CREATED_URL="$JIRA_BASE_URL/browse/$CREATED_ID"
}
