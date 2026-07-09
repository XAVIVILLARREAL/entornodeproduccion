#!/bin/bash
# No usar set -e: si Python falla, debe dormir 6h, NO matar el contenedor

echo "[BOOT] === Iniciando eBay Bot Infrastructure ==="

# Cleanup locks de sesiones anteriores
rm -f /tmp/.X99-lock /tmp/.X11-unix/X99

# ====== 1. Xvfb (pantalla virtual) ======
echo "[BOOT] Iniciando Xvfb en display :99..."
Xvfb :99 -screen 0 1920x1080x24 -ac -nolisten tcp &
sleep 1

for i in $(seq 1 10); do
    if xdpyinfo -display :99 >/dev/null 2>&1; then
        echo "[BOOT] Xvfb :99 listo"
        break
    fi
    sleep 1
done

export DISPLAY=:99

# ====== 2. x11vnc (servidor VNC) ======
echo "[BOOT] Iniciando x11vnc en puerto 5900..."
x11vnc -display :99 -forever -shared -rfbport 5900 -nopw -quiet &
sleep 1

# ====== 3. noVNC (websockify) ======
NOVNC_DIR="/tmp/noVNC-stable/noVNC-1.5.0"
if [ ! -d "$NOVNC_DIR" ]; then
    echo "[BOOT] Descargando noVNC..."
    mkdir -p /tmp/noVNC-stable
    wget -qO- https://github.com/novnc/noVNC/archive/refs/tags/v1.5.0.tar.gz | tar xz -C /tmp/noVNC-stable
    echo "[BOOT] noVNC descargado"
fi
echo "[BOOT] Iniciando websockify/noVNC en puerto 6080..."
python3 -m websockify --web "$NOVNC_DIR" 6080 localhost:5900 &
sleep 1

# ====== 4. Chrome persistente 24/7 con CDP ======
CHROME_PROFILE="/app/ebay-bot-data/chrome-profile"
mkdir -p "$CHROME_PROFILE"

# Limpiar locks (son del contenedor anterior, PID no existe en este namespace)
rm -f "$CHROME_PROFILE"/Singleton* "$CHROME_PROFILE"/.com.google.Chrome* 2>/dev/null
echo "[BOOT] Locks de perfil limpios (contenedor nuevo)"

echo "[BOOT] Iniciando Chrome con perfil persistente en $CHROME_PROFILE..."
echo "[BOOT] (Sin URL explicita: Chrome restaurara la sesion anterior)"
google-chrome \
    --no-sandbox \
    --disable-blink-features=AutomationControlled \
    --disable-automation \
    --window-size=1920,1080 \
    --no-first-run \
    --disable-features=IsolateOrigins,site-per-process,ChromeWhatsNewUI,InterestFeedContentSuggestions \
    --disable-sync \
    --no-pings \
    --disable-breakpad \
    --remote-debugging-port=9222 \
    --user-data-dir="$CHROME_PROFILE" \
    --disable-gpu \
    --disable-software-rasterizer \
    --disable-dev-shm-usage \
    --disable-background-timer-throttling \
    --disable-renderer-backgrounding \
    --process-per-site \
    --restore-last-session \
    &>/tmp/chrome.log &

CHROME_PID=$!
echo "[BOOT] Chrome PID: $CHROME_PID"
sleep 3

for i in $(seq 1 15); do
    if curl -s http://localhost:9222/json/version >/dev/null 2>&1; then
        echo "[BOOT] Chrome listo en puerto 9222 (CDP)"
        break
    fi
    sleep 1
done

# ====== 5. Loop del bot ======
echo "[BOOT] Iniciando scheduler del scraper..."
while true; do
    echo "[BOOT] Ejecutando scraper..."
    python /app/scripts/ebay_playwright_scraper.py
    EXIT_CODE=$?
    
    if [ $EXIT_CODE -eq 0 ]; then
        echo "[BOOT] Scraper EXITO. Esperando 48h..."
        sleep 172800
    else
        echo "[BOOT] Scraper FALLO (codigo $EXIT_CODE). Reintentando en 6h..."
        sleep 21600
    fi
done
