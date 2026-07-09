"""
Puente de diagnóstico DOM para eBay PurchaseHistory.
Conecta al Chrome del ebay-bot, navega y muestra la estructura real de la página.
Uso: python scripts/ebay_dom_diagnostic.py [page_url]
Requiere: PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 pip install playwright
"""
import os, sys, json, time, re

# Config
CDP_URL = "http://localhost:9222"

def log(msg):
    print(f"[DIAG] {msg}", flush=True)

def main():
    # 1. Conectar al Chrome vía CDP
    import urllib.request
    try:
        resp = urllib.request.urlopen(f"{CDP_URL}/json/version")
        info = json.loads(resp.read())
        log(f"Chrome: {info.get('Browser', '?')}")
    except Exception as e:
        log(f"Error conectando a Chrome: {e}")
        sys.exit(1)
    
    # 2. Obtener tabs
    resp = urllib.request.urlopen(f"{CDP_URL}/json")
    tabs = json.loads(resp.read())
    log(f"Tabs: {len(tabs)}")
    
    target_url = "https://www.ebay.com/myb/PurchaseHistory"
    
    # Buscar tab con eBay
    ebay_tab = None
    for t in tabs:
        url = t.get('url', '')
        if 'ebay.com' in url and 'captcha' not in url:
            ebay_tab = t
            log(f"Tab eBay: {url[:100]}")
            break
    
    if not ebay_tab:
        # Crear nuevo tab con URL
        log("Creando nuevo tab...")
        req = urllib.request.Request(
            f"{CDP_URL}/json/new?url={target_url}",
            method='PUT'
        )
        resp = urllib.request.urlopen(req)
        ebay_tab = json.loads(resp.read())
        log(f"Tab creado: {ebay_tab.get('url', '?')}")
        time.sleep(5)
    
    # 3. Obtener info actualizada
    resp = urllib.request.urlopen(f"{CDP_URL}/json")
    tabs = json.loads(resp.read())
    
    for t in tabs:
        if t.get('id') == ebay_tab.get('id'):
            tab = t
            break
    else:
        tab = tabs[0]
    
    log(f"\n{'='*60}")
    log(f"URL: {tab.get('url','')}")
    log(f"Title: {tab.get('title','')}")
    log(f"{'='*60}")
    
    # 4. Usar WebSocket para obtener HTML (más completo)
    ws_url = tab.get('webSocketDebuggerUrl', '')
    if ws_url:
        log(f"\nWebSocket disponible: {ws_url[:50]}...")
        log("Para ver HTML completo, necesitas websocket client.")
        log("Ejecuta: python -c \"import websocket; ws=websocket.create_connect('WS_URL'); ws.send(json.dumps({'id':1,'method':'Runtime.evaluate','params':{'expression':'document.body.innerHTML'}})); print(ws.recv())\"")
    
    # 5. Analisis via pagina de texto (lo que ve el usuario)
    log(f"\n{'='*60}")
    log(f"Para ver texto visible de la pagina:")
    log(f"Usa Playwright para conectar y page.evaluate()")
    log(f"  from playwright.sync_api import sync_playwright")
    log(f"  p = sync_playwright().start()")
    log(f"  browser = p.chromium.connect_over_cdp('{CDP_URL}')")
    log(f"  page = browser.contexts[0].pages[0]")
    log(f"  print(page.evaluate('() => document.body.innerText'))")
    log(f"{'='*60}")
    
    # 6. Mostrar todos los tabs para referencia
    log(f"\nTABS DISPONIBLES:")
    for i, t in enumerate(tabs):
        log(f"  [{i}] {t.get('url','')[:80]}")
        log(f"      Title: {t.get('title','')[:60]}")

if __name__ == "__main__":
    main()
