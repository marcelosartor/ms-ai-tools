#!/usr/bin/env bash
#
# Insere no board um ticket gerado pelo ms-ticket-generator e grava o id e
# a URL criados de volta no ticket (campo Board).
#
#   scripts/include-board.sh <ticket.md>
#   scripts/include-board.sh <ticket.md> --dest jira:ENG/Story
#   scripts/include-board.sh <ticket.md> --tipo-board Task --prioridade-board High
#   scripts/include-board.sh <ticket.md> --dry-run     # confere tudo, não cria
#
# Destino: --dest <board>:<alvo> > variável no .env > (a skill pergunta).
#   clickup:<list_id>   jira:<PROJETO>[/<tipo>]   linear:<time>[/<projeto>]
# Sem --dest, o board é o único com credencial no .env (ou, havendo vários,
# o único que também tem destino configurado).
#
# Tipo e prioridade vêm do ticket (labels do ticket.json) e são traduzidos
# pelo mapeamento `board` do ticket.json; --tipo-board/--prioridade-board
# passam o nome do board direto, quando o mapeado não existe no destino.
#
# Saída em linhas `chave: valor` (board, id, url, labels_ignoradas, motivo,
# opcoes, variavel). Não imprime credencial em nenhuma hipótese.
#
# Códigos de saída:
#   0  ticket criado (ou, com --dry-run, pronto para criar)
#   2  erro de uso
#   3  o arquivo não é um ticket do ms-ticket-generator
#   4  o ticket já está no board (campo Board preenchido)
#   5  nenhum board com credencial no .env
#   6  mais de um board possível: passe --dest            (opcoes: boards)
#   7  board sem destino configurado                       (variavel: nome no .env)
#   8  tipo ou prioridade sem correspondente no destino    (opcoes: valores reais)
#   9  a API do board recusou

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${MS_AI_TOOLS_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/ms-ai-tools}"
CRED_FILE="$CONFIG_DIR/.env"
if [ -d "$CONFIG_DIR/bin" ]; then PATH="$CONFIG_DIR/bin:$PATH"; fi

usage() {
  sed -n '6,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

TICKET=""
DEST_ARG=""
TYPE_OVERRIDE=""
PRIO_OVERRIDE=""
DRY_RUN=false
while [ $# -gt 0 ]; do
  case "$1" in
    --dest) DEST_ARG="${2:-}"; shift 2 ;;
    --tipo-board) TYPE_OVERRIDE="${2:-}"; shift 2 ;;
    --prioridade-board) PRIO_OVERRIDE="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN=true; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "opção desconhecida: $1" >&2; usage >&2; exit 2 ;;
    *) TICKET="$1"; shift ;;
  esac
done

[ -n "$TICKET" ] || { echo "informe o arquivo do ticket" >&2; usage >&2; exit 2; }
[ -f "$TICKET" ] || { echo "arquivo não encontrado: $TICKET" >&2; exit 2; }

for bin in jq curl; do
  command -v "$bin" >/dev/null 2>&1 || {
    echo "'$bin' não encontrado no PATH (npx github:marcelosartor/ms-ai-tools --deps)" >&2
    exit 2; }
done

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fim() { # $1 = código  $2 = motivo  [$3 = chave extra  $4 = valor]
  echo "motivo: $2"
  [ -z "${3:-}" ] || echo "$3: $4"
  exit "$1"
}

# ---------- ticket ----------
# Valor de uma linha da tabela de campos: | Campo | Valor |
campo() {
  awk -F'|' -v k="$1" '
    /^\|/ { c = $2; gsub(/^[ \t]+|[ \t]+$/, "", c)
            if (c == k) { v = $3; gsub(/^[ \t]+|[ \t]+$/, "", v); print v; exit } }' "$TICKET"
}

T_TITLE="$(sed -n '1{s/^# \{1,\}//p}' "$TICKET")"
if [ -z "$T_TITLE" ] || ! grep -qE '^\| *Tipo *\|' "$TICKET" || ! grep -qE '^\| *Board *\|' "$TICKET"; then
  fim 3 "$TICKET não tem a estrutura de ticket do ms-ticket-generator (título na 1ª linha e campos Tipo e Board)"
fi

T_BOARD="$(campo Board)"
[ -z "$T_BOARD" ] || fim 4 "o ticket já está no board: $T_BOARD"

T_TYPE="$(campo Tipo)"
T_PRIORITY="$(campo Prioridade)"

# Labels: entre crases (`a`, `b`) ou separadas por vírgula
labels_raw="$(campo Labels)"
if printf '%s' "$labels_raw" | grep -q '`'; then
  printf '%s' "$labels_raw" | grep -oE '`[^`]+`' | tr -d '`' > "$WORK/labels.txt" || true
else
  printf '%s' "$labels_raw" | tr ',' '\n' | sed 's/^ *//; s/ *$//' | sed '/^$/d' > "$WORK/labels.txt" || true
fi

# Descrição: o ticket sem o título (vai no campo próprio) e sem a linha Board
T_BODY="$WORK/body.md"
sed '1d' "$TICKET" | grep -vE '^\| *Board *\|' | sed '/./,$!d' > "$T_BODY"

# ---------- credenciais e board ----------
for envfile in "$CRED_FILE" "$SKILL_DIR/.env"; do
  [ -f "$envfile" ] || continue
  set -a
  # shellcheck disable=SC1090
  . "$envfile"
  set +a
done

AUTH_HEADER=""
http_get() { # $1 = url  $2 = arquivo de saída -> imprime o http_code
  {
    printf 'silent\nshow-error\nlocation\n'
    printf 'header = "Accept: application/json"\n'
    [ -z "$AUTH_HEADER" ] || printf 'header = "Authorization: %s"\n' "$AUTH_HEADER"
    printf 'url = "%s"\n' "$1"
    printf 'output = "%s"\n' "$2"
    printf 'write-out = "%%{http_code}"\n'
  } | curl --config - 2>>"$WORK/http-error.log" || echo "000"
}

http_post() { # $1 = url  $2 = arquivo com o corpo  $3 = arquivo de saída -> imprime o http_code
  {
    printf 'silent\nshow-error\nlocation\n'
    printf 'header = "Accept: application/json"\n'
    printf 'header = "Content-Type: application/json"\n'
    [ -z "$AUTH_HEADER" ] || printf 'header = "Authorization: %s"\n' "$AUTH_HEADER"
    printf 'url = "%s"\n' "$1"
    printf 'data-binary = "@%s"\n' "$2"
    printf 'output = "%s"\n' "$3"
    printf 'write-out = "%%{http_code}"\n'
  } | curl --config - 2>>"$WORK/http-error.log" || echo "000"
}

# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/providers/clickup.sh"
# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/providers/jira.sh"
# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/providers/linear.sh"

PROVIDERS="clickup jira linear"
dest_var() {
  case "$1" in clickup) echo CLICKUP_LIST_ID ;; jira) echo JIRA_PROJECT_KEY ;; linear) echo LINEAR_TEAM_ID ;; esac
}

PROVIDER=""
DEST=""
if [ -n "$DEST_ARG" ]; then
  PROVIDER="${DEST_ARG%%:*}"
  DEST="${DEST_ARG#*:}"
  case " $PROVIDERS " in *" $PROVIDER "*) ;; *) echo "board desconhecido em --dest: $PROVIDER (use: $PROVIDERS)" >&2; exit 2 ;; esac
  [ "$DEST" != "$DEST_ARG" ] && [ -n "$DEST" ] || { echo "--dest no formato <board>:<alvo>" >&2; exit 2; }
else
  com_cred=""
  for p in $PROVIDERS; do
    if ( "${p}_credentials" ) >/dev/null 2>&1; then com_cred="$com_cred $p"; fi
  done
  com_cred="${com_cred# }"
  [ -n "$com_cred" ] || fim 5 "nenhum board com credencial em $CRED_FILE"

  candidatos="$com_cred"
  if [ "$(wc -w <<<"$com_cred")" -gt 1 ]; then
    com_dest=""
    for p in $com_cred; do [ -z "$("${p}_dest_env")" ] || com_dest="$com_dest $p"; done
    com_dest="${com_dest# }"
    [ "$(wc -w <<<"$com_dest")" -eq 1 ] || fim 6 "mais de um board com credencial; escolha o destino com --dest" opcoes "$(tr ' ' ',' <<<"$com_cred" | sed 's/,/, /g')"
    candidatos="$com_dest"
  fi
  PROVIDER="$candidatos"
  DEST="$("${PROVIDER}_dest_env")"
  [ -n "$DEST" ] || fim 7 "$PROVIDER sem destino configurado" variavel "$(dest_var "$PROVIDER")"
fi

REASON=""
"${PROVIDER}_credentials" || fim 5 "$REASON"

# ---------- tipo e prioridade ----------
CFG="$CONFIG_DIR/ticket.json"
[ -f "$CFG" ] || CFG="$SKILL_DIR/../ms-ticket-generator/config/ticket.json"
[ -f "$CFG" ] || { echo "ticket.json não encontrado (instale o ms-ticket-generator)" >&2; exit 2; }

if [ -n "$TYPE_OVERRIDE" ]; then
  BOARD_TYPE="$TYPE_OVERRIDE"
else
  BOARD_TYPE="$(jq -r --arg t "$T_TYPE" --arg p "$PROVIDER" \
    '.tipos[] | select((.label | ascii_downcase) == ($t | ascii_downcase) or .id == ($t | ascii_downcase)) | .board[$p] // empty' "$CFG" | head -1)"
  if ! jq -e --arg t "$T_TYPE" '.tipos[] | select((.label | ascii_downcase) == ($t | ascii_downcase) or .id == ($t | ascii_downcase))' "$CFG" >/dev/null; then
    fim 8 "tipo '$T_TYPE' do ticket não está no $CFG" opcoes "$(jq -r '[.tipos[].label] | join(", ")' "$CFG")"
  fi
fi

BOARD_PRIORITY=""
if [ -n "$PRIO_OVERRIDE" ]; then
  BOARD_PRIORITY="$PRIO_OVERRIDE"
elif [ -n "$T_PRIORITY" ]; then
  BOARD_PRIORITY="$(jq -r --arg t "$T_PRIORITY" --arg p "$PROVIDER" \
    '.prioridades[] | select((.label | ascii_downcase) == ($t | ascii_downcase) or .id == ($t | ascii_downcase)) | .board[$p] // empty | tostring' "$CFG" | head -1)"
  [ -n "$BOARD_PRIORITY" ] || fim 8 "prioridade '$T_PRIORITY' sem mapeamento para $PROVIDER no $CFG" opcoes "$(jq -r '[.prioridades[].label] | join(", ")' "$CFG")"
fi

OPTIONS=""
rc=0
"${PROVIDER}_check" || rc=$?
case "$rc" in
  0) ;;
  2) fim 8 "$REASON" opcoes "$OPTIONS" ;;
  *) fim 9 "$REASON" ;;
esac

if [ "$DRY_RUN" = true ]; then
  echo "board: $PROVIDER"
  echo "destino: $DEST"
  echo "tipo: ${BOARD_TYPE:-}"
  echo "prioridade: ${BOARD_PRIORITY:-}"
  echo "titulo: $T_TITLE"
  exit 0
fi

CREATED_ID=""
CREATED_URL=""
IGNORED_LABELS=""
"${PROVIDER}_create" || fim 9 "$REASON"

# ---------- grava o board de volta no ticket ----------
label="$(case "$PROVIDER" in clickup) echo ClickUp ;; jira) echo Jira ;; linear) echo Linear ;; esac)"
valor="$label $CREATED_ID${CREATED_URL:+ — $CREATED_URL}"
awk -v v="$valor" '
  !feito && /^\| *Board *\|/ { n = split($0, c, "|"); printf "|%s| %s |\n", c[2], v; feito = 1; next }
  { print }' "$TICKET" > "$WORK/ticket.md"
cat "$WORK/ticket.md" > "$TICKET"

echo "board: $PROVIDER"
echo "id: $CREATED_ID"
[ -z "$CREATED_URL" ] || echo "url: $CREATED_URL"
[ -z "$IGNORED_LABELS" ] || echo "labels_ignoradas: $IGNORED_LABELS"
exit 0
