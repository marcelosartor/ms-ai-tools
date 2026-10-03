#!/usr/bin/env bash
#
# Provider Linear para include-board.sh. Mesmo contrato do clickup.sh.
#
# Destino: time (LINEAR_TEAM_ID — a chave, ex.: ENG, ou o id) e, opcional,
# projeto (LINEAR_PROJECT_ID — nome ou id), ou --dest linear:<time>[/<projeto>].
# A API é só GraphQL (http_post); erro de GraphQL volta com HTTP 200 e
# `errors`, por isso a checagem olha os dois.
#
# Prioridade é fixa (1 Urgent … 4 Low). Tipo não existe como campo nativo,
# vira label. Labels são entidades no Linear (criar exigiria permissão de
# admin do time): só entram as que já existem no time ou no workspace; as
# desconhecidas são avisadas em IGNORED_LABELS e ficam de fora.
#
# Credenciais (do .env compartilhado do pool):
#   LINEAR_API_KEY     personal API key (Settings > Security & access > API)
#   LINEAR_TEAM_ID     time onde os tickets são criados
#   LINEAR_PROJECT_ID  projeto do time (opcional)

LINEAR_API="${LINEAR_API_URL:-https://api.linear.app/graphql}"

linear_credentials() {
  local token="${LINEAR_API_KEY:-}"
  if [ -z "$token" ]; then
    REASON="LINEAR_API_KEY ausente em $CRED_FILE"
    return 1
  fi
  AUTH_HEADER="$token"
}

linear_dest_env() {
  [ -n "${LINEAR_TEAM_ID:-}" ] || return 0
  printf '%s' "$LINEAR_TEAM_ID${LINEAR_PROJECT_ID:+/$LINEAR_PROJECT_ID}"
}

_linear_uuid() { printf '%s' "$1" | grep -qiE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'; }

# $1 = query  $2 = variables (JSON) -> resposta em $WORK/gql.json; 1 em erro
_linear_gql() {
  local code
  jq -n --arg q "$1" --argjson v "$2" '{query: $q, variables: $v}' > "$WORK/gql-body.json"
  code="$(http_post "$LINEAR_API" "$WORK/gql-body.json" "$WORK/gql.json")"
  if [ "$code" != "200" ] || jq -e '(.errors // []) | length > 0' "$WORK/gql.json" >/dev/null 2>&1; then
    REASON="Linear devolveu HTTP $code: $(jq -r '[(.errors // [])[].message] | join("; ")' "$WORK/gql.json" 2>/dev/null)"
    return 1
  fi
}

linear_check() {
  local team="${DEST%%/*}" project=""
  case "$DEST" in */*) project="${DEST#*/}" ;; esac

  case "${BOARD_PRIORITY:-}" in
    ''|0|1|2|3|4) ;;
    *)
      REASON="prioridade '$BOARD_PRIORITY' não existe no Linear"
      OPTIONS="1 (Urgent), 2 (High), 3 (Medium), 4 (Low)"
      return 2
      ;;
  esac

  if _linear_uuid "$team"; then
    LINEAR_TEAM_UUID="$team"
  else
    _linear_gql 'query($k: String!) { teams(filter: {key: {eqIgnoreCase: $k}}) { nodes { id key } } }' \
      "$(jq -n --arg k "$team" '{k: $k}')" || return 1
    LINEAR_TEAM_UUID="$(jq -r '.data.teams.nodes[0].id // empty' "$WORK/gql.json")"
    if [ -z "$LINEAR_TEAM_UUID" ]; then
      _linear_gql 'query { teams { nodes { key } } }' '{}' || return 1
      REASON="time '$team' não encontrado no Linear"
      OPTIONS="$(jq -r '[.data.teams.nodes[].key] | join(", ")' "$WORK/gql.json")"
      return 2
    fi
  fi

  LINEAR_PROJECT_UUID=""
  if [ -n "$project" ]; then
    if _linear_uuid "$project"; then
      LINEAR_PROJECT_UUID="$project"
    else
      _linear_gql 'query($n: String!) { projects(filter: {name: {eqIgnoreCase: $n}}) { nodes { id } } }' \
        "$(jq -n --arg n "$project" '{n: $n}')" || return 1
      LINEAR_PROJECT_UUID="$(jq -r '.data.projects.nodes[0].id // empty' "$WORK/gql.json")"
      if [ -z "$LINEAR_PROJECT_UUID" ]; then
        REASON="projeto '$project' não encontrado no Linear"
        OPTIONS=""
        return 2
      fi
    fi
  fi
}

linear_create() {
  local names ids
  names="$(jq -cn --rawfile l "$WORK/labels.txt" --arg type "${BOARD_TYPE:-}" \
    '[$l | split("\n")[] | select(. != "")] + (if $type == "" then [] else [$type] end) | unique')"

  ids="[]"
  IGNORED_LABELS=""
  if [ "$names" != "[]" ]; then
    _linear_gql 'query($n: [String!]) { issueLabels(filter: {name: {in: $n}}, first: 250) { nodes { id name team { id } } } }' \
      "$(jq -n --argjson n "$names" '{n: $n}')" || return 1
    ids="$(jq -c --arg t "$LINEAR_TEAM_UUID" '[.data.issueLabels.nodes[] | select(.team == null or .team.id == $t) | .id] | unique' "$WORK/gql.json")"
    IGNORED_LABELS="$(jq -r --argjson n "$names" --arg t "$LINEAR_TEAM_UUID" \
      '[.data.issueLabels.nodes[] | select(.team == null or .team.id == $t) | .name] as $ok | [$n[] | select(. as $x | $ok | index($x) | not)] | join(", ")' "$WORK/gql.json")"
  fi

  _linear_gql 'mutation($i: IssueCreateInput!) { issueCreate(input: $i) { success issue { identifier url } } }' \
    "$(jq -n --arg team "$LINEAR_TEAM_UUID" --arg project "${LINEAR_PROJECT_UUID:-}" --arg title "$T_TITLE" \
        --rawfile desc "$T_BODY" --arg prio "${BOARD_PRIORITY:-}" --argjson labels "$ids" '
      {i: (
        {teamId: $team, title: $title, description: $desc, labelIds: $labels}
        + (if $prio == "" then {} else {priority: ($prio | tonumber)} end)
        + (if $project == "" then {} else {projectId: $project} end)
      )}')" || return 1

  if ! jq -e '.data.issueCreate.success == true' "$WORK/gql.json" >/dev/null; then
    REASON="Linear não confirmou a criação da issue"
    return 1
  fi
  CREATED_ID="$(jq -r '.data.issueCreate.issue.identifier' "$WORK/gql.json")"
  CREATED_URL="$(jq -r '.data.issueCreate.issue.url' "$WORK/gql.json")"
}
