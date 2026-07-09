#!/bin/bash
# =============================================================================
# SCRIPT DE SINCRONIZACIÓN CLINE - Laptop ↔ Servidor
# =============================================================================
# Uso: 
#   ./sync_cline_remote.sh push    → Sube cambios locales al servidor
#   ./sync_cline_remote.sh pull    → Descarga cambios del servidor
#   ./sync_cline_remote.sh sync    → Sincronización bidireccional (merging manual)
# =============================================================================

REMOTE_USER="root"
REMOTE_HOST="tu-servidor.com"      # ← CAMBIAR por IP o hostname del servidor
REMOTE_PATH="/root/.cline"          # ← Ajustar según el usuario en el servidor
LOCAL_PATH="$HOME/.cline"

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
echo_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
echo_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# Verificar dependencias
check_deps() {
    local missing=()
    command -v rsync &>/dev/null || missing+=("rsync")
    command -v ssh &>/dev/null || missing+=("ssh")
    
    if [ ${#missing[@]} -gt 0 ]; then
        echo_error "Dependencias faltantes: ${missing[*]}"
        echo_info "En Windows usa WSL2 o Git Bash para rsync"
        exit 1
    fi
}

# Opciones rsync comunes
RSYNC_OPTS="-avz --progress --delete"

# -----------------------------------------------------------------------------
# PUSH: Subir configuración local al servidor
# -----------------------------------------------------------------------------
push_changes() {
    echo_info "Subiendo configuración de Cline al servidor..."
    
    rsync $RSYNC_OPTS \
        "$LOCAL_PATH/" \
        "$REMOTE_USER@$REMOTE_HOST:$REMOTE_PATH/"
    
    if [ $? -eq 0 ]; then
        echo_info "✓ Sincronización completada (local → remoto)"
    else
        echo_error "✗ Error en la sincronización"
        exit 1
    fi
}

# -----------------------------------------------------------------------------
# PULL: Descargar configuración del servidor
# -----------------------------------------------------------------------------
pull_changes() {
    echo_info "Descargando configuración de Cline desde el servidor..."
    
    rsync $RSYNC_OPTS \
        "$REMOTE_USER@$REMOTE_HOST:$REMOTE_PATH/" \
        "$LOCAL_PATH/"
    
    if [ $? -eq 0 ]; then
        echo_info "✓ Sincronización completada (remoto → local)"
    else
        echo_error "✗ Error en la sincronización"
        exit 1
    fi
}

# -----------------------------------------------------------------------------
# SYNC: Sincronización manual (requiere revisión)
# -----------------------------------------------------------------------------
manual_sync() {
    echo_warn "Sincronización bidireccional requiere resolución manual de conflictos"
    echo ""
    echo "Opciones:"
    echo "  1) Push (local sobrescribe remoto)"
    echo "  2) Pull (remoto sobrescribe local)"
    echo "  3) Ver diferencias primero"
    read -p "Elige opción (1/2/3): " choice
    
    case $choice in
        1) push_changes ;;
        2) pull_changes ;;
        3) 
            echo_info "Comparando archivos..."
            rsync -avzc --dry-run \
                "$LOCAL_PATH/" \
                "$REMOTE_USER@$REMOTE_HOST:$REMOTE_PATH/"
            ;;
        *) echo_error "Opción inválida" ;;
    esac
}

# =============================================================================
# MENÚ PRINCIPAL
# =============================================================================
main() {
    check_deps
    
    case "${1:-}" in
        push)  push_changes ;;
        pull)  pull_changes ;;
        sync)  manual_sync ;;
        help|--help|-h)
            echo "Uso: $0 [push|pull|sync|help]"
            echo ""
            echo "  push    - Subir cambios locales al servidor"
            echo "  pull    - Descargar cambios del servidor"
            echo "  sync    - Sincronización con intervención manual"
            echo "  help    - Mostrar esta ayuda"
            ;;
        *)
            echo_error "Uso: $0 [push|pull|sync|help]"
            exit 1
            ;;
    esac
}

main "$@"