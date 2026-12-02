#!/usr/bin/env sh
# Lance la tache recurrente de publication du blog avec Claude Code.
# Le jeton BLOG_PUBLISH_TOKEN est lu dans l'environnement ou dans
# ~/.config/portfolio-hermann/blog.env (jamais dans le depot).
# Les taches planifiees de l'app Claude remplacent ce wrapper (voir CLAUDE.md).
set -eu
cd "$(dirname "$0")/.."

if ! command -v claude >/dev/null 2>&1; then
  echo "CLI claude introuvable dans le PATH." >&2
  exit 127
fi

TOKEN_FILE="${BLOG_TOKEN_FILE:-$HOME/.config/portfolio-hermann/blog.env}"
if [ -z "${BLOG_PUBLISH_TOKEN:-}" ] && ! grep -qs '^BLOG_PUBLISH_TOKEN=' "$TOKEN_FILE"; then
  echo "BLOG_PUBLISH_TOKEN introuvable (environnement ou $TOKEN_FILE)." >&2
  exit 2
fi

PERMISSION_MODE="${CLAUDE_PERMISSION_MODE:-acceptEdits}"
# shellcheck disable=SC2086
exec claude --permission-mode "$PERMISSION_MODE" ${CLAUDE_EXTRA_ARGS:-} -p "$(cat docs/tasks/redaction.md)"
