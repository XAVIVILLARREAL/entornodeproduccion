#!/bin/bash
# 🚀 SKILL COMMIT — auto add, commit y push
# Uso: ./scripts/git-commit.sh "mensaje del commit"
#      ./scripts/git-commit.sh  (abre editor para mensaje)

set -e
cd "$(dirname "$0")/.."

MSG="${1:-}"

if [ -z "$MSG" ]; then
  echo "✏️  Escribe el mensaje del commit:"
  read -r MSG
fi

echo "📦 git add -A ..."
git add -A

echo "📝 git commit -m \"$MSG\" ..."
git commit -m "$MSG"

echo "⬆️  git push ..."
git push

echo ""
echo "✅ Commit y push exitoso: $MSG"
echo "📎 Repo: $(git remote get-url origin 2>/dev/null || echo 'N/A')"
echo "📎 Rama: $(git branch --show-current)"
