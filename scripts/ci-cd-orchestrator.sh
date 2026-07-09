#!/bin/bash
# 🚀 NEXUS CI/CD ORCHESTRATOR v4.0
# Valida localmente, genera commit semántico desde el contexto de cambios,
# detecta worktrees, y dispara el pipeline en la rama correcta.
#
# Uso:
#   ./scripts/ci-cd-orchestrator.sh                # Modo interactivo
#   ./scripts/ci-cd-orchestrator.sh "contexto AI"  # AI proporciona contexto
#   DEPLOY_BRANCH=staging ./scripts/ci-cd-orchestrator.sh  # Rama específica

AI_CONTEXT="${1:-}"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🛡️  NEXUS ATOMIC CI/CD — ORCHESTRATOR v4"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# ────────────────────────────────────────────────
# Paso 0: Preflight — secretos
# ────────────────────────────────────────────────
echo ""
echo "🔍 Paso 0: Preflight de seguridad..."
if [ -f ".env" ] && git status --porcelain | grep -q ".env"; then
  echo "❌ ERROR: .env modificado y pendiente de commit."
  echo "   Los secretos nunca deben subirse al repositorio."
  exit 1
fi
echo "✅ Preflight OK"

# ────────────────────────────────────────────────
# Paso 1: Limpieza + TypeScript + Build
# ────────────────────────────────────────────────
echo "🧹 Limpiando builds anteriores..."
rm -rf dist

echo ""
echo "🔍 Paso 1: Verificando TypeScript..."
NODE_OPTIONS="--max-old-space-size=4096" npm run lint || { echo "❌ Errores de tipos — abortando"; exit 1; }
echo "✅ TypeScript OK"

echo ""
echo "📦 Paso 2: Compilando producción..."
NODE_OPTIONS="--max-old-space-size=4096" npm run build || { echo "❌ Build falló — abortando"; exit 1; }
echo "✅ Build OK"

# ────────────────────────────────────────────────
# Paso 3: Detectar cambios
# ────────────────────────────────────────────────
if [ -z "$(git status --porcelain)" ]; then
    echo "ℹ️  No hay cambios pendientes."
    exit 0
fi

# ────────────────────────────────────────────────
# Paso 4: Worktree detection + rama destino
# ────────────────────────────────────────────────
GIT_DIR=$(git rev-parse --git-dir 2>/dev/null)
CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD)

if echo "$GIT_DIR" | grep -q "/worktrees/"; then
    # Linked worktree — usar la rama del worktree
    PUSH_BRANCH="$CURRENT_BRANCH"
    echo ""
    echo "🔀 Linked worktree detectado"
    echo "   Rama local: $CURRENT_BRANCH"
    echo "   Se hará push a origin/$PUSH_BRANCH"
else
    # Repositorio principal — default main, sobreescribible
    PUSH_BRANCH="${DEPLOY_BRANCH:-main}"
    [ -n "$DEPLOY_BRANCH" ] && echo "⚙️  DEPLOY_BRANCH=$DEPLOY_BRANCH"
    echo ""
    echo "📌 Repositorio principal"
    echo "   Rama actual: $CURRENT_BRANCH"
    echo "   Push a: origin/$PUSH_BRANCH"
fi

# ────────────────────────────────────────────────
# Paso 5: Generar mensaje de commit semántico
# ────────────────────────────────────────────────
CHANGED_FILES=$(git diff --name-only --cached 2>/dev/null; git diff --name-only 2>/dev/null | head -40)
CHANGED_COUNT=$(echo "$CHANGED_FILES" | grep -c .)
SUMMARY=$(git diff --stat 2>/dev/null | tail -1)

# Detectar tipo de commit convencional según los archivos tocados
detect_commit_type() {
    local files="$1"
    local type="chore"

    # Prioridad: feat > fix > refactor > docs > chore
    if echo "$files" | grep -qiE "^(src/.*\.(ts|tsx|js|jsx))"; then
        # Nuevos archivos = feat, modificaciones = fix
        if git status --short | grep -q "^[A?]"; then
            type="feat"
        else
            type="fix"
        fi
    fi
    if echo "$files" | grep -qiE "^(ai_system|docs/|AGENTS\.md|README)"; then
        type="docs"
    fi
    if echo "$files" | grep -qiE "^\.github|docker-compose|Dockerfile|scripts/"; then
        type="chore"
    fi
    echo "$type"
}

# Detectar scope
detect_scope() {
    local files="$1"
    local first_file=$(echo "$files" | head -1)
    local dir=$(dirname "$first_file" 2>/dev/null | cut -d'/' -f1-2)
    [ -z "$dir" ] && dir="general"
    echo "$dir" | tr '/' '-'
}

COMMIT_TYPE=$(detect_commit_type "$CHANGED_FILES")
COMMIT_SCOPE=$(detect_scope "$CHANGED_FILES")

# Construir mensaje con o sin contexto AI
if [ -n "$AI_CONTEXT" ]; then
    COMMIT_MSG="$COMMIT_TYPE($COMMIT_SCOPE): $AI_CONTEXT"
else
    # Extraer resumen legible de los cambios
    TOP_FILES=$(echo "$CHANGED_FILES" | head -5 | tr '\n' ' ')
    COMMIT_MSG="$COMMIT_TYPE($COMMIT_SCOPE): $SUMMARY — $TOP_FILES"
    # Acortar si es muy largo (>100 caracteres)
    if [ ${#COMMIT_MSG} -gt 100 ]; then
        COMMIT_MSG="$COMMIT_TYPE($COMMIT_SCOPE): ${SUMMARY:-actualización}"
    fi
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "⬆️  Paso 3: Commit semántico"
echo ""
echo "Cambios detectados ($CHANGED_COUNT archivos):"
git status --short
echo ""
echo "Resumen: $SUMMARY"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Tipo detectado:  $COMMIT_TYPE"
echo "Scope:           $COMMIT_SCOPE"
echo "Rama destino:    $PUSH_BRANCH"
echo "Mensaje:         $COMMIT_MSG"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Modo interactivo: preguntar por mensaje
if [ -t 0 ]; then
    echo ""
    echo "¿Usar este mensaje? [Enter=si / e=editar / c=cancelar]"
    read -r confirm
    case "$confirm" in
        e|E|editar|edit)
            echo "Escribe el mensaje del commit:"
            read -r COMMIT_MSG
            ;;
        c|C|cancelar|cancel)
            echo "❌ Cancelado por el usuario."
            exit 1
            ;;
        *)
            # Usar mensaje generado
            ;;
    esac
else
    # No interactivo (agente/AI) — usar el mensaje generado
    :
fi

# ────────────────────────────────────────────────
# Paso 6: Commit + Push
# ────────────────────────────────────────────────
echo ""
echo "⬆️  Subiendo a origin/$PUSH_BRANCH..."
git add -A
git commit -m "$COMMIT_MSG"
git push origin "$PUSH_BRANCH"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ PROCESO COMPLETADO"
echo ""
echo "📎 Commit:  $COMMIT_MSG"
echo "📎 Rama:    $PUSH_BRANCH"
echo "📎 Repo:    $(git remote get-url origin 2>/dev/null || echo 'N/A')"
echo ""
echo "🌐 GitHub Actions se activará automáticamente"
echo "   Monitorea: https://github.com/$(git remote get-url origin 2>/dev/null | sed 's/.*:\(.*\)\.git/\1/')/actions"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
