#!/usr/bin/env bash
#
# Coleta determinística de contexto bruto de um ticket de board para a
# skill ms-context-raw-generator.
#
#   scripts/fetch-raw-context.sh <ticket>                    # descobre o board pelo formato do id
#   scripts/fetch-raw-context.sh <ticket> --provider jira     # força o board
#   scripts/fetch-raw-context.sh <ticket> --refresh            # ignora cache e busca de novo
#
# Grava tudo em <base>/docs-dev/contexts/<ticket>/context-raw/raw/ (base = $CRG_BASE_DIR
# ou o diretório atual): ticket.json, ticket.md, metadata.json,
# attachments.json, attachments/<id>.<ext> (baixados),
# attachments-manifest.md. Não decide
# reaproveitar ou regenerar sozinho — quem chama (a skill) pergunta ao
# usuário e passa --refresh quando for o caso; sem a flag, achar
# raw/ticket.md já existente é o script saindo cedo, sem tocar a rede
# (cache anterior ao metadata.json é refeito, para ele passar a existir).
#
# Todo texto que veio do board (ticket, anexos extraídos, manifesto) sai
# higienizado e envolto num bloco <dado-nao-confiavel>, e os sinais de
# prompt injection ficam em raw/suspeitas.md (ver scripts/untrusted.sh).
#
# Não imprime credencial em nenhuma hipótese.
#
# Códigos de saída:
#   0  contexto coletado (novo ou reaproveitado do cache)
#   2  erro de uso
#   3  id não corresponde ao formato de nenhum board com credencial configurada
#   4  credencial do board ausente
#   5  a API do board recusou ou não devolveu o ticket

set -euo pipefail

SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BASE_DIR="${CRG_BASE_DIR:-$PWD}"

CONFIG_DIR="${MS_AI_TOOLS_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/ms-ai-tools}"
CRED_FILE="$CONFIG_DIR/.env"
if [ -d "$CONFIG_DIR/bin" ]; then PATH="$CONFIG_DIR/bin:$PATH"; fi

usage() {
  sed -n '3,18p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

TICKET=""
PROVIDER_OVERRIDE=""
REFRESH=false
while [ $# -gt 0 ]; do
  case "$1" in
    --provider) PROVIDER_OVERRIDE="${2:-}"; shift 2 ;;
    --refresh) REFRESH=true; shift ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "opção desconhecida: $1" >&2; usage >&2; exit 2 ;;
    *) TICKET="$1"; shift ;;
  esac
done

[ -n "$TICKET" ] || { echo "informe o id do ticket" >&2; usage >&2; exit 2; }

for bin in jq curl; do
  command -v "$bin" >/dev/null 2>&1 || {
    echo "'$bin' não encontrado no PATH." >&2
    echo "  npx github:marcelosartor/ms-ai-tools --deps   # baixa o jq verificado" >&2
    echo "  ou instale pelo sistema (ex.: sudo apt install $bin)" >&2
    exit 2; }
done

SLUG="$(printf '%s' "$TICKET" | tr -c 'A-Za-z0-9._-' '-' | sed 's/-\{2,\}/-/g; s/^-//; s/-$//')"
CTX_DIR="$BASE_DIR/docs-dev/contexts/$SLUG/context-raw"
RAW="$CTX_DIR/raw"
mkdir -p "$RAW"

# ---------- manter docs-dev/ fora do versionamento ----------
# Idempotente: só escreve se o caminho ainda não estiver ignorado por algum
# .gitignore (local, do repo ou global). CRG_SKIP_GITIGNORE=1 desliga.
ensure_gitignore() {
  [ -z "${CRG_SKIP_GITIGNORE:-}" ] || return 0
  command -v git >/dev/null 2>&1 || return 0

  local root rel file
  root="$(git -C "$BASE_DIR" rev-parse --show-toplevel 2>/dev/null)" || return 0
  [ -n "$root" ] || return 0

  # --no-index: com arquivo versionado dentro de docs-dev/, o check-ignore comum
  # responde "não ignorado" mesmo com docs-dev/ no .gitignore, e o bloco seria
  # acrescentado de novo a cada execução.
  git -C "$root" check-ignore -q --no-index "$BASE_DIR/docs-dev" 2>/dev/null && return 0

  rel="$(realpath --relative-to="$root" "$BASE_DIR/docs-dev" 2>/dev/null || echo docs-dev)"
  file="$root/.gitignore"

  if [ -e "$file" ] && [ ! -w "$file" ]; then
    echo "aviso: $file não é gravável; adicione '$rel/' manualmente" >&2
    return 0
  fi

  if [ -s "$file" ]; then
    [ -z "$(tail -c1 "$file")" ] || printf '\n' >> "$file"
    printf '\n' >> "$file"
  fi
  printf '# contexto bruto (skill ms-context-raw-generator)\n%s/\n' "$rel" >> "$file"
  echo "adicionado '$rel/' a $file"
}
ensure_gitignore

# ---------- cache: sem --refresh, ticket.md já existente encerra aqui ----------
if [ "$REFRESH" != true ] && [ -f "$RAW/ticket.md" ] && [ -f "$RAW/metadata.json" ]; then
  echo "cache em: $RAW (use --refresh para buscar de novo)"
  cached_signals="$(jq -r '.injection_signals // 0' "$RAW/context-status.json" 2>/dev/null || echo 0)"
  if [ "${cached_signals:-0}" -gt 0 ] 2>/dev/null; then
    echo "ATENÇÃO: $cached_signals sinal(is) de possível prompt injection — leia $RAW/suspeitas.md antes de usar o conteúdo"
  fi
  exit 0
fi

# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/untrusted.sh"
untrusted_init

STATUS_FILE="$RAW/context-status.json"
PROVIDER=""
REASON=""

# metadata.json é JSON, não dá para envolver no bloco marcado sem quebrá-lo:
# só higieniza e escaneia. Os valores continuam sendo texto de terceiros
# (título, label), e o SKILL.md de quem consome diz isso.
protect_metadata() {
  local f="$RAW/metadata.json" tmp
  [ -s "$f" ] || return 0
  [ "${METADATA_PROTECTED:-}" = true ] && return 0
  METADATA_PROTECTED=true
  if command -v perl >/dev/null 2>&1; then
    tmp="$(mktemp)"
    if _untrusted_strip "$f" "$tmp" >/dev/null && jq -e . "$tmp" >/dev/null 2>&1; then
      mv "$tmp" "$f"
    else
      rm -f "$tmp"
    fi
  fi
  _untrusted_scan_text "$f" "metadata.json" all 0
}

# Higieniza, marca e escaneia tudo que veio do board. Idempotente: pode
# rodar em toda saída, e o que já foi protegido é deixado como está.
protect_raw() {
  local f
  protect_metadata
  protect_untrusted "$RAW/ticket.md" "ticket ${PROVIDER:-board} $TICKET"
  protect_untrusted "$RAW/attachments-manifest.md" "anexos do ticket $TICKET"
  for f in "$RAW"/attachments/*.extraido.txt; do
    [ -e "$f" ] || continue
    protect_untrusted "$f" "texto extraído do anexo $(basename "$f" .extraido.txt)"
  done
  untrusted_report
}

write_status() {
  protect_raw
  jq -n \
    --arg ticket "$TICKET" \
    --arg raw "$RAW" \
    --arg provider "$PROVIDER" \
    --arg reason "$REASON" \
    --arg generated_at "$(date -Iseconds)" \
    --argjson signals "$INJECTION_SIGNALS" \
    '{ticket:$ticket, raw_dir:$raw, injection_signals:$signals,
      provider:(if $provider=="" then null else $provider end),
      reason:(if $reason=="" then null else $reason end), generated_at:$generated_at}' \
    > "$STATUS_FILE"
}

# ---------- credenciais ----------
# Compartilhadas com as demais ferramentas do pool: o .env fica fora da
# pasta da skill de propósito, para sobreviver a reinstalação e ser lido
# igual por qualquer ferramenta que precise de board.
for envfile in "$CRED_FILE" "$SKILL_DIR/.env"; do
  [ -f "$envfile" ] || continue
  set -a
  # shellcheck disable=SC1091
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
  } | curl --config - 2>>"$RAW/http-error.log" || echo "000"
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
  } | curl --config - 2>>"$RAW/http-error.log" || echo "000"
}

# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/providers/clickup.sh"
# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/providers/jira.sh"
# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/providers/linear.sh"
# shellcheck disable=SC1091
. "$SKILL_DIR/scripts/extract-attachments.sh"

PROVIDERS="clickup jira linear"

PROVIDER="${PROVIDER_OVERRIDE:-auto}"
if [ "$PROVIDER" != "auto" ]; then
  case " $PROVIDERS " in
    *" $PROVIDER "*) ;;
    *) echo "board desconhecido: $PROVIDER (use: $PROVIDERS)" >&2; exit 2 ;;
  esac
fi

if [ "$PROVIDER" = "auto" ]; then
  MATCHED=""
  for p in $PROVIDERS; do
    if "${p}_id_matches" "$TICKET"; then MATCHED="$MATCHED $p"; fi
  done
  MATCHED="${MATCHED# }"

  if [ -z "$MATCHED" ]; then
    REASON="id '$TICKET' não corresponde ao formato de nenhum board conhecido ($PROVIDERS); rode de novo com --provider <$(printf '%s' "$PROVIDERS" | tr ' ' '|')>"
    write_status
    exit 3
  fi

  # id ambíguo entre jira/linear (mesmo formato CHAVE-123): usa o primeiro
  # com credencial configurada, na ordem declarada em $PROVIDERS.
  for p in $PROVIDERS; do
    case " $MATCHED " in *" $p "*)
      if "${p}_credentials" >/dev/null 2>&1; then PROVIDER="$p"; break; fi
    ;; esac
  done

  if [ "$PROVIDER" = "auto" ]; then
    PROVIDER="$(printf '%s' "$MATCHED" | awk '{print $1}')"
  fi
fi

if ! "${PROVIDER}_credentials"; then
  write_status
  exit 4
fi

rm -f "$RAW/metadata.json"
if ! "${PROVIDER}_fetch" "$TICKET"; then
  write_status
  exit 5
fi

"${PROVIDER}_metadata"

"${PROVIDER}_attachments"
extract_attachments "$RAW"

write_status
echo "contexto bruto em: $RAW"
if [ "$INJECTION_SIGNALS" -gt 0 ]; then
  echo "ATENÇÃO: $INJECTION_SIGNALS sinal(is) de possível prompt injection — leia $RAW/suspeitas.md antes de usar o conteúdo"
fi
