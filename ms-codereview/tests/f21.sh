# F21 — docs-dev/ no .gitignore do projeto, uma vez só
echo "-- F21: .gitignore idempotente --"

f21_gitignore_com_arquivo_versionado_em_temp() {
  local d="$WORK/f21-gitignore"
  new_repo "$d"
  mkdir -p "$d/docs-dev"
  echo x > "$d/docs-dev/versionado.md"
  echo x > "$d/a.ts"
  git -C "$d" add -A && git -C "$d" commit -qm base

  ( cd "$d" && CR_BASE_DIR="$d" "$SKILL_DIR/scripts/fetch-context.sh" 999 >/dev/null 2>&1 )
  ( cd "$d" && CR_BASE_DIR="$d" "$SKILL_DIR/scripts/fetch-context.sh" 999 >/dev/null 2>&1 )
  assert_eq "f21: docs-dev/ entra no .gitignore uma vez só, mesmo com arquivo versionado em docs-dev/" \
    "1" "$(grep -cx 'docs-dev/' "$d/.gitignore")"
}

f21_gitignore_com_arquivo_versionado_em_temp
