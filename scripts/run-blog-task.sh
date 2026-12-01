#!/usr/bin/env sh
# Lance la tache recurrente de publication du blog avec Claude Code.
# Le jeton BLOG_PUBLISH_TOKEN doit etre present dans l'environnement (jamais ici).
set -eu
cd "$(dirname "$0")/.."

if ! command -v claude >/dev/null 2>&1; then
  echo "CLI claude introuvable dans le PATH." >&2
  exit 127
fi

if [ -z "${BLOG_PUBLISH_TOKEN:-}" ]; then
  echo "BLOG_PUBLISH_TOKEN absent de l'environnement : configurer le secret Fly et le coffre de secrets de la tache." >&2
  exit 2
fi

PERMISSION_MODE="${CLAUDE_PERMISSION_MODE:-acceptEdits}"
# shellcheck disable=SC2086
exec claude --permission-mode "$PERMISSION_MODE" ${CLAUDE_EXTRA_ARGS:-} -p "$(cat docs/claude-task.md)"
