#!/bin/bash
# 🚀 Redeploy Chatwoot Worktree — Reconstrucción Inteligente v2
set -e
cd /opt/erp-chatwoot

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  🚀 REDEPLOY CHATWOOT WORKTREE"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

git pull origin feat/chatwoot-official

CHANGED=$(git diff --name-only HEAD~1 HEAD 2>/dev/null || echo "")
echo "Cambios: $CHANGED" | head -5

SERVICES=()
echo "$CHANGED" | grep -qE "Dockerfile.chatwoot|vueapp.html.erb|dist-erp-bridge|dist-sidecar" && SERVICES+=("chatwoot-web")
echo "$CHANGED" | grep -qE "^server.ts|^src/|^package.json|^package-lock.json" && SERVICES+=("erp-app")
echo "$CHANGED" | grep -qE "Dockerfile.ebay|scripts/ebay_" && SERVICES+=("ebay-bot")
echo "$CHANGED" | grep -qE "Dockerfile.nexus|nexus_scraper" && SERVICES+=("nexus-bot")
echo "$CHANGED" | grep -qE "Dockerfile.backup" && SERVICES+=("backup-manager")

DC="docker-compose -f docker-compose.yml -f docker-compose.chatwoot.yml --env-file .env --env-file .env.override"

if echo "$CHANGED" | grep -q "docker-compose"; then
  echo "⚠️  Cambio en compose — reconstruyendo TODO"
  $DC up -d --no-build 2>&1
else
  SERVICES=($(echo "${SERVICES[@]}" | tr ' ' '\n' | sort -u))
  if [ ${#SERVICES[@]} -eq 0 ]; then
    echo "ℹ️  Sin servicios que requieran rebuild"
  else
    for svc in "${SERVICES[@]}"; do
      echo "  🔨 Rebuild: $svc"
      case $svc in
        chatwoot-web) docker build -t erp-worktree-chatwoot-web:latest -f Dockerfile.chatwoot . ;;
        erp-app) docker build -t erp-worktree-erp-app:latest . ;;
        ebay-bot) docker build -t erp-worktree-ebay-bot:latest -f Dockerfile.ebay . ;;
        nexus-bot) docker build -t erp-worktree-nexus-bot:latest -f Dockerfile.nexus . ;;
        backup-manager) docker build -t erp-worktree-backup-manager:latest -f Dockerfile.backup . ;;
      esac
      $DC up -d --no-deps "$svc" 2>&1
    done
  fi
fi

sleep 3
echo ""
echo "✅ Health:"
curl -s -o /dev/null -w "ERP App: HTTP %{http_code}\n" http://localhost:5020/api/debug 2>/dev/null || echo "ERP App: ❌"
docker ps --format '{{.Names}}: {{.Status}}' | grep worktree
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
