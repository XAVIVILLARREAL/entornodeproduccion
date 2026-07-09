"""
NEXUS ERP - EBAY PLAYWRIGHT SCRAPER v4.0
Bot puro con Playwright, sin Selenium.
Anti-detección: add_init_script + CDP directo
"""

import os, sys, time, json, re, random, hashlib, requests, base64
from datetime import datetime, timedelta
from pathlib import Path
from playwright.sync_api import sync_playwright, TimeoutError as PwTimeout

# ====== IMPORT BOT LOGIC FROM ORIGINAL ======
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
# We import the shared functions from the original module
import ebay_stealth_scraper as bot

# ====== MODO DE OPERACION ======
# TEST_MODE=true (por defecto): 1 pagina, 1 orden. false: extraccion completa
TEST_MODE = os.environ.get('TEST_MODE', 'true').lower() == 'true'
MAX_PAGINAS = 1 if TEST_MODE else 3

# ====== HELPERS ======
def log(tag, msg):
    bot.log(tag, msg)

def human_delay(a, b):
    bot.human_delay(a, b)

# ====== STEALTH AVANZADO (anti-deteccion total) ======
def apply_stealth(page):
    js = '''
// ====== 1. PATCH: navigator.webdriver (CRITICO) ======
Object.defineProperty(navigator, 'webdriver', {get: () => undefined});
Object.defineProperty(Navigator.prototype, 'webdriver', {get: () => undefined});

// ====== 2. PATCH: navigator.plugins realistas ======
Object.defineProperty(navigator, 'plugins', {
    get: () => [
        {name:'Chrome PDF Plugin', filename:'internal-pdf-viewer', description:'Portable Document Format', length:1},
        {name:'Chrome PDF Viewer', filename:'mhjfbmdgcfjbbpaeojofohoefgiehjai', description:'', length:1},
        {name:'Widevine Content Decryption Module', filename:'widevinecdm', description:'Enables Widevine licenses', length:1}
    ]
});
Object.defineProperty(navigator.plugins, 'refresh', {value: () => {}, writable: false});

// ====== 3. PATCH: navigator.mimeTypes ======
if (!navigator.mimeTypes || navigator.mimeTypes.length === 0) {
    Object.defineProperty(navigator, 'mimeTypes', {
        get: () => {
            const mt = new MimeTypeArray();
            const mime = new MimeType();
            mime.type = 'application/pdf';
            mime.suffixes = 'pdf';
            mime.description = 'Portable Document Format';
            mt[0] = mime;
            mt.length = 1;
            return mt;
        }
    });
}

// ====== 4. PATCH: navigator.languages y language ======
Object.defineProperty(navigator, 'languages', {get: () => ['es-MX', 'es', 'en-US', 'en']});
Object.defineProperty(navigator, 'language', {get: () => 'es-MX'});

// ====== 5. PATCH: platform (evitar Linux) ======
Object.defineProperty(navigator, 'platform', {get: () => 'Win32'});

// ====== 6. PATCH: hardware ======
Object.defineProperty(navigator, 'hardwareConcurrency', {get: () => 8});
Object.defineProperty(navigator, 'deviceMemory', {get: () => 8});
Object.defineProperty(navigator, 'maxTouchPoints', {get: () => 0});

// ====== 7. PATCH: connection (evitar "unknown") ======
if (navigator.connection) {
    Object.defineProperty(navigator.connection, 'effectiveType', {get: () => '4g'});
    Object.defineProperty(navigator.connection, 'rtt', {get: () => 50});
    Object.defineProperty(navigator.connection, 'downlink', {get: () => 10});
    Object.defineProperty(navigator.connection, 'saveData', {get: () => false});
}

// ====== 8. PATCH: chrome.runtime, loadTimes, csi, app ======
window.chrome = {
    runtime: {
        id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        connect: function(){return{postMessage:function(){},onMessage:{addListener:function(){}}}},
        sendMessage: function(){},
        onMessage: {addListener: function(){}, removeListener: function(){}},
        onConnect: {addListener: function(){}},
        lastError: undefined
    },
    loadTimes: function() {
        return {
            requestTime: 0,
            startLoadTime: 0,
            commitLoadTime: 0,
            finishDocumentLoadTime: 0,
            finishLoadTime: 0,
            firstPaintTime: 0,
            firstPaintAfterLoadTime: 0,
            navigationType: 'BackForward',
            wasFetchedViaSpdy: false,
            wasNpnNegotiated: false,
            npnNegotiatedProtocol: 'http/1.1',
            wasAlternateProtocolAvailable: false,
            connectionInfo: 'http/1.1'
        };
    },
    csi: function() {return {startE: 0, onloadT: 0, pageT: 0, tran: 0};},
    app: {
        isInstalled: false,
        InstallState: {DISABLED:'disabled', INSTALLED:'installed', NOT_INSTALLED:'not_installed'},
        RunningState: {CANNOT_RUN:'cannot_run', READY_TO_RUN:'ready_to_run', RUNNING:'running'}
    }
};

// ====== 9. PATCH: WebGL (ocultar GPU virtualizada) ======
try {
    const getParam = WebGLRenderingContext.prototype.getParameter;
    WebGLRenderingContext.prototype.getParameter = function(p) {
        if (p === 37445) return 'Intel Inc.';
        if (p === 37446) return 'Intel Iris OpenGL Engine';
        if (p === 7936 || p === 7937) return 'WebKit WebGL';
        if (typeof p === 'number' && (p === 35724 || p === 37444)) return '';
        return getParam.call(this, p);
    };
} catch(e){}

try {
    const getParam2 = WebGL2RenderingContext.prototype.getParameter;
    WebGL2RenderingContext.prototype.getParameter = function(p) {
        if (p === 37445) return 'Intel Inc.';
        if (p === 37446) return 'Intel Iris OpenGL Engine';
        return getParam2.call(this, p);
    };
} catch(e){}

// ====== 10. PATCH: navigator.permissions (no revelar automation) ======
try {
    const origQuery = navigator.permissions.query;
    navigator.permissions.query = function(p) {
        if (p.name === 'notifications') return Promise.resolve({state: 'prompt', onchange: null});
        if (p.name === 'clipboard-read' || p.name === 'clipboard-write') return Promise.resolve({state: 'granted', onchange: null});
        return origQuery.call(navigator.permissions, p);
    };
} catch(e){}

// ====== 11. PATCH: navigator.credentials ======
try {
    if (navigator.credentials) {
        const origGet = navigator.credentials.get;
        navigator.credentials.get = function() { return Promise.resolve(null); };
    }
} catch(e){}

// ====== 12. PATCH: navigator.mediaDevices ======
try {
    if (navigator.mediaDevices && navigator.mediaDevices.enumerateDevices) {
        const origEnum = navigator.mediaDevices.enumerateDevices;
        navigator.mediaDevices.enumerateDevices = function() {
            return origEnum.call(navigator.mediaDevices).then(function(devices) {
                return devices.filter(function(d) { return d.kind !== 'audioinput'; });
            });
        };
    }
} catch(e){}

// ====== 13. PATCH: screen (resolucion comun) ======
try {
    if (screen.width === 0 || screen.height === 0) {
        Object.defineProperty(screen, 'width', {get: () => window.innerWidth || 1920});
        Object.defineProperty(screen, 'height', {get: () => window.innerHeight || 1080});
    }
    Object.defineProperty(screen, 'availWidth', {get: () => 1920});
    Object.defineProperty(screen, 'availHeight', {get: () => 1040});
    Object.defineProperty(screen, 'colorDepth', {get: () => 24});
    Object.defineProperty(screen, 'pixelDepth', {get: () => 24});
} catch(e){}

// ====== 14. PATCH: navigator.getBattery ======
try {
    navigator.getBattery = function() {
        return Promise.resolve({
            charging: true,
            chargingTime: 0,
            dischargingTime: Infinity,
            level: 0.85,
            onchargingchange: null,
            onchargingtimechange: null,
            ondischargingtimechange: null,
            onlevelchange: null
        });
    };
} catch(e){}

// ====== 15. PATCH: MutationObserver (prevenir deteccion por DOM) ======
try {
    const origObserve = MutationObserver.prototype.observe;
    MutationObserver.prototype.observe = function(target, options) {
        if (target === document.documentElement || target === document.body) {
            if (options && options.attributes) {
                if (options.attributeFilter && options.attributeFilter.length === 0) {
                    return;
                }
            }
        }
        return origObserve.call(this, target, options);
    };
} catch(e){}

// ====== 16. PATCH: navigator.hardwareConcurrency backup ======
Object.defineProperty(navigator, 'hardwareConcurrency', {get: () => 8});

// ====== 17. PATCH: navigator.userAgentData (si existe) ======
if (navigator.userAgentData) {
    Object.defineProperty(navigator.userAgentData, 'platform', {get: () => 'Windows'});
    Object.defineProperty(navigator.userAgentData, 'mobile', {get: () => false});
}

// ====== 18. PATCH: navigator.pdfViewerEnabled ======
Object.defineProperty(navigator, 'pdfViewerEnabled', {get: () => true});

// ====== 19. PATCH: navigator.cookieEnabled ======
Object.defineProperty(navigator, 'cookieEnabled', {get: () => true});

// ====== 20. PATCH: Error.stack (no revelar stack traces raros) ======
try {
    const origPrepareStackTrace = Error.prepareStackTrace;
    Error.prepareStackTrace = function(err, stack) {
        return origPrepareStackTrace ? origPrepareStackTrace(err, stack) : err.stack;
    };
} catch(e){}

// ====== 21. PATCH: Canvas fingerprint (anadir ruido sutil) ======
try {
    const origGetImageData = CanvasRenderingContext2D.prototype.getImageData;
    CanvasRenderingContext2D.prototype.getImageData = function(x, y, w, h) {
        const imageData = origGetImageData.call(this, x, y, w, h);
        const pixels = imageData.data;
        for (let i = 0; i < pixels.length; i += 4) {
            pixels[i] = pixels[i] ^ 1;
            if (i % 64 === 0) { pixels[i] = pixels[i] ^ 1; }
        }
        return imageData;
    };
} catch(e){}

// ====== 22. PATCH: AudioContext fingerprint ======
try {
    const origGetChannelData = AudioBuffer.prototype.getChannelData;
    AudioBuffer.prototype.getChannelData = function(channel) {
        const samples = origGetChannelData.call(this, channel);
        const length = samples.length;
        for (let i = 0; i < length; i += 128) {
            if (i + 1 < length) samples[i] = samples[i] + (samples[i+1] - samples[i]) * 0.0001;
        }
        return samples;
    };
} catch(e){}

// ====== 23. PATCH: performance.now() menos precisa ======
try {
    const origNow = performance.now.bind(performance);
    const origTimeOrigin = performance.timeOrigin;
    let drift = Math.random() * 20;
    performance.now = function() {
        return origNow() + (Math.random() - 0.5) * 0.1 + drift;
    };
} catch(e){}
    '''
    page.add_init_script(js)
    log("STEALTH", "✅ Anti-deteccion avanzada (23 capas) inyectado")

# ====== MOUSE SIMULATION HUMANA ======
def human_move_mouse(page):
    """Mueve el mouse aleatoriamente"""
    try:
        vp = page.viewport_size
        if not vp: return
        for _ in range(random.randint(2, 5)):
            x = random.randint(50, vp['width'] - 50)
            y = random.randint(50, vp['height'] - 50)
            page.mouse.move(x, y, steps=random.randint(5, 12))
            time.sleep(random.uniform(0.05, 0.2))
    except: pass

def human_scroll_var(page):
    """Scroll con velocidad variable"""
    try:
        total = random.randint(200, 600)
        steps = random.randint(3, 7)
        for _ in range(steps):
            px = total // steps + random.randint(-30, 30)
            page.evaluate(f"window.scrollBy(0, {px})")
            time.sleep(random.uniform(0.3, 0.8))
    except: pass

# ====== LOGIN INTELIGENTE CON CUENTA GOOGLE ======
def pw_login_inteligente(page):
    """Sistema de login inteligente con 3 estrategias:
    1) Detectar sesion activa en eBay (cookies/session)
    2) Auto-login con cuenta Google (SSO de Chrome)
    3) Espera pasiva como fallback
    """
    log("LOGIN", "🚀 Iniciando login inteligente...")
    
    # ====== ESTRATEGIA 1: Navegar a PurchaseHistory por clics en UI ======
    log("LOGIN", "Estrategia 1: Navegando a PurchaseHistory via UI de eBay...")
    
    # Ir a eBay Home primero
    page.goto("https://www.ebay.com", timeout=30000)
    human_delay(4, 7)
    
    # Verificar si ya estamos logueados
    if verificar_sesion_ebay(page, check_url=True):
        log("LOGIN", "✅ Sesion activa en eBay Home")
        
        # Navegar por clics: My eBay > Purchase History
        log("LOGIN", "Haciendo clic en 'My eBay'...")
        human_move_mouse(page)
        for link_text in ["My eBay", "Mi eBay", "myeBay"]:
            try:
                myebay = page.locator(f"a:has-text('{link_text}')").first
                if myebay.is_visible(timeout=3000):
                    myebay.click()
                    human_delay(3, 5)
                    log("LOGIN", "✅ Click en My eBay exitoso")
                    break
            except: pass
        
        # Navegar por hover + click: My eBay dropdown > Purchase History
        for ph_text in ["Purchase history", "Historial de compras", "Purchase History", "purchase history", "purchase", "compras"]:
            try:
                ph = page.locator(f"a:has-text('{ph_text}')").first
                if ph.is_visible(timeout=3000):
                    human_move_mouse(page)
                    ph.hover()
                    human_delay(0.5, 1)
                    ph.click()
                    human_delay(4, 7)
                    log("LOGIN", f"✅ Click en '{ph_text}' exitoso")
                    if any(p in page.url.lower() for p in ['/myb/', '/mye/', '/purchase']):
                        log("LOGIN", "✅ En PurchaseHistory via UI")
                        return True
                    break
            except: pass
        
        # Fallback: teclear URL por keyboard (evita page.goto que activa CAPTCHA)
        log("LOGIN", "Purchase History no encontrado. Usando Ctrl+L+URL...")
        try:
            page.keyboard.press("Control+l")
            human_delay(0.3, 0.7)
            page.keyboard.type("https://www.ebay.com/mye/myebay/purchase")
            page.keyboard.press("Enter")
            human_delay(5, 8)
            url_tras_key = page.url.lower()
            log("LOGIN", f"URL tras keyboard: {url_tras_key[:80]}")
            if any(p in url_tras_key for p in ['/myb/', '/mye/', '/purchase']):
                log("LOGIN", "✅ En My eBay via keyboard. Buscando 'Purchase History'...")
                # Buscar Purchase History desde la pagina actual
                for ph2 in ["Compras", "Purchases", "Purchase history", "Historial de compras", "Purchase History", "purchase", "compras"]:
                    try:
                        ph2_el = page.locator(f"a:has-text('{ph2}')").first
                        if ph2_el.is_visible(timeout=3000):
                            human_move_mouse(page)
                            ph2_el.hover()
                            human_delay(0.3, 0.5)
                            ph2_el.click()
                            human_delay(4, 6)
                            log("LOGIN", f"✅ Click en '{ph2}'")
                            break
                    except: pass
                return True
        except Exception as e:
            log("LOGIN", f"Keyboard nav error: {e}")
        log("LOGIN", "⚠️ No se pudo navegar a PurchaseHistory, continuando con estrategias de login...")
        # NO retornar False - continuar a Google login si hace falta
    
    # No estamos logueados o no pudimos navegar
    # Verificar si necesitamos login
    url_actual = page.url.lower()
    if 'signin' in url_actual or 'login' in url_actual:
        log("LOGIN", "Redirigido a signin. Procediendo a login con Google...")
    
    # ====== ESTRATEGIA 2: Auto-login con cuenta Google ======
    log("LOGIN", "Estrategia 2: Intentando auto-login con cuenta Google...")
    
    page.goto("https://www.ebay.com/signin", timeout=30000)
    human_delay(3, 5)
    human_move_mouse(page)
    
    # Buscar boton "Sign in with Google" o "Continue with Google"
    google_login_exitoso = False
    for selector in [
        "button[data-testid*='google']",
        "button:has-text('Google')",
        "a:has-text('Google')",
        "div:has-text('Continue with Google')",
        "button:has-text('sign in with Google')",
        "[class*='google']:has-text('Google')",
        "button[aria-label*='Google']",
        "div[aria-label*='Google']"
    ]:
        try:
            btn = page.locator(selector).first
            if btn.is_visible(timeout=3000):
                log("LOGIN", f"Boton Google encontrado: {selector}")
                human_move_mouse(page)
                time.sleep(random.uniform(1, 2))
                btn.click()
                human_delay(4, 7)
                
                # Esperar a que Google auto-authentique
                for _ in range(20):
                    human_delay(1, 2)
                    if verificar_sesion_ebay(page, check_url=True):
                        log("LOGIN", "✅ Google auto-login exitoso")
                        google_login_exitoso = True
                        break
                    
                    # Detectar si Google pide seleccionar cuenta
                    if page.url.startswith("https://accounts.google.com"):
                        log("LOGIN", "Google pide seleccionar cuenta - intentando auto-seleccion")
                        for cuenta_btn in [
                            "div[data-identifier]:first-child",
                            "div[role='button']:first-child",
                            "[class*='account']:first-child"
                        ]:
                            try:
                                cb = page.locator(cuenta_btn).first
                                if cb.is_visible(timeout=2000):
                                    cb.click()
                                    human_delay(3, 5)
                                    if verificar_sesion_ebay(page, check_url=True):
                                        log("LOGIN", "✅ Google cuenta seleccionada automaticamente")
                                        google_login_exitoso = True
                                        break
                                    break
                            except:
                                pass
                        if google_login_exitoso:
                            break
                        # Si Google no puede auto-authenticar, salir
                        log("LOGIN", "⚠️ Google requiere verificacion manual")
                        break
                
                if google_login_exitoso:
                    break
                break
        except Exception as e:
            log("LOGIN", f"Google button error: {e}")
            continue
    
    if google_login_exitoso:
        return True
    
    # ====== ESTRATEGIA 3: Cookies guardadas ======
    cookie_file = Path(bot.BASE_DIR) / "ebay-bot-data" / "cookies_ebay.json"
    if cookie_file.exists() and not google_login_exitoso:
        log("LOGIN", "Estrategia 3: Restaurando cookies guardadas...")
        try:
            with open(cookie_file) as f:
                cookies = json.load(f)
            page.context.add_cookies(cookies)
            page.goto("https://www.ebay.com/myb/PurchaseHistory", timeout=30000)
            human_delay(3, 5)
            if verificar_sesion_ebay(page):
                log("LOGIN", "✅ Session restaurada con cookies")
                bot.enviar_alerta_whatsapp("✅ Bot eBay: sesion restaurada con cookies")
                return True
        except Exception as e:
            log("LOGIN", f"Error restaurando cookies: {e}")
    
    # ====== ESTRATEGIA 4: Espera pasiva (fallback) ======
    log("LOGIN", "Estrategia 4: Espera pasiva - entra al VNC y logueate")
    log("LOGIN", "Abre https://login-bot-ebay.xtremediagnostics.com/vnc.html")
    bot.enviar_alerta_whatsapp("⚠️ Bot eBay necesita login manual - entra al VNC")
    
    captcha_alerted = False
    intentos = 0
    while True:
        intentos += 1
        try:
            if verificar_sesion_ebay(page, check_url=True):
                log("LOGIN", "✅ Sesion detectada en espera pasiva")
                return True
            
            # CAPTCHA detection (una sola alerta)
            captcha = page.evaluate("""() => {
                const body = document.body?.innerText?.toLowerCase() || '';
                return /security measure|verify|hcaptcha|robot|captcha/i.test(body);
            }""")
            if captcha and not captcha_alerted:
                log("LOGIN", "⚠️ CAPTCHA detectado. Resuelvelo en VNC.")
                captcha_alerted = True
            
            if intentos % 8 == 0:
                log("LOGIN", f"Esperando login... ({intentos * 15}s)")
                
        except Exception as e:
            log("LOGIN", f"Check pasivo: {e}")
        
        time.sleep(15)


def verificar_sesion_ebay(page, check_url=False):
    """Verifica si hay sesion activa en eBay por URL y contenido"""
    try:
        url = page.url.lower()
        title = page.title().lower()
        
        # Por URL
        if check_url:
            if 'ebay.com' in url and not any(x in url for x in ['signin', 'login', 'identity', 'auth']):
                return True
        
        # Por contenido de la pagina
        body = page.evaluate("""() => {
            const text = document.body?.innerText || '';
            return text.substring(0, 3000);
        }""")
        
        indicators = [
            'sign in', 'signin', 'hello,', 'hi,', 'welcome back',
            'my ebay', 'my ebay', 'purchase history', 'account',
            'signed in', 'your account', 'view cart'
        ]
        
        body_lower = body.lower()
        
        # Si esta en eBay y NO hay formulario de login -> sesion activa
        if 'ebay.com' in url:
            if not any(x in body_lower for x in ['sign in', 'signin', 'register', 'create account']):
                return True
        
        # Indicadores de sesion activa
        active_count = sum(1 for ind in indicators if ind in body_lower)
        if active_count >= 2:
            return True
        
        return False
    except:
        return False

def obtener_ordenes_existentes():
    """Consulta DB para saber que orden_ids ya existen y evitar re-extraer"""
    try:
        # Usar el mismo SUPABASE_URL y KEY que el modulo bot
        import requests as _req
        url = f"{bot.SUPABASE_URL.rstrip('/')}/compras_ebay"
        headers = bot.supabase_headers()
        headers["Accept"] = "application/json"
        res = _req.get(f"{url}?select=orden_id,nexus_id,created_at&order=created_at.desc&limit=5000",
                       headers=headers, timeout=30)
        if res.status_code == 200:
            data = res.json()
            existentes = set()
            for r in data:
                oid = r.get('orden_id', '')
                if oid:
                    existentes.add(oid)
            log("DB", f"📊 DB tiene {len(data)} registros, {len(existentes)} ordenes unicas")
            return existentes
        log("DB", f"No se pudo consultar DB ({res.status_code}) - extrayendo todo")
        return set()
    except Exception as e:
        log("DB", f"Error consultando DB existente: {e} - extrayendo todo")
        return set()

def pw_scrape_orders(page, ordenes_existentes=None):
    if ordenes_existentes is None:
        ordenes_existentes = set()
    compras = []
    saltadas = 0
    _test_mode = TEST_MODE
    
    # Verificar CAPTCHA
    url_check = page.url.lower()
    if 'captcha' in url_check or '/splashui/captcha' in url_check:
        log("SCRAPE", "⚠️ CAPTCHA detectado. Esperando resolucion...")
        bot.enviar_alerta_whatsapp("⚠️ eBay pide CAPTCHA - resuelve en VNC")
        for _ in range(240):
            time.sleep(30)
            if 'captcha' not in page.url.lower() and '/splashui/captcha' not in page.url.lower():
                log("SCRAPE", "✅ CAPTCHA resuelto")
                break
    
    # Forzar navegacion a /mye/myebay/purchase (unica URL correcta)
    for _ in range(3):
        url_check = page.url.lower()
        if '/mye/myebay/purchase' in url_check:
            break
        log("SCRAPE", f"Navegando a purchase desde {page.url[:60]}...")
        try:
            page.keyboard.press("Control+l")
            human_delay(0.3, 0.5)
            page.keyboard.type("https://www.ebay.com/mye/myebay/purchase")
            page.keyboard.press("Enter")
            human_delay(5, 8)
        except: pass
    log("SCRAPE", f"En: {page.url[:80]}")
    human_move_mouse(page)
    human_scroll_var(page)
    
    log("SCRAPE", f"Modo {'TEST' if TEST_MODE else 'PRODUCCION'}, max {MAX_PAGINAS} paginas")
    for pagina in range(1, MAX_PAGINAS + 1):
        log("SCRAPE", f"Página {pagina}/{MAX_PAGINAS}...")
        human_delay(3, 6)
        human_move_mouse(page)
        
        # EXPANDIR SECCIONES DE AÑO si existen ("Ver pedidos:2026")
        try:
            year_link = page.locator("a:has-text('Ver pedidos'), [class*='purchases'] a:has-text('pedidos')").first
            if year_link.is_visible(timeout=2000):
                year_link.click()
                human_delay(3, 5)
                log("SCRAPE", "Pedidos expandidos")
        except: pass
        
        # EXTRAER TEXTO COMPLETO Y DIVIDIR POR FECHA
        page_text = page.evaluate("() => document.body?.innerText || ''")
        log("DIAG", f"Page text: {page_text[:500]}")
        
        # Split por fecha (los order IDs no estan en el texto inicial)
        blocks = re.split(r'(?=Fecha del pedido:|Order date:)', page_text, flags=re.I)
        if len(blocks) <= 1:
            blocks = [page_text]
        log("SCRAPE", f"{len(blocks)} bloques encontrados")
        
        seen_ids = set()
        extracted = []
        
        # Obtener enlaces de producto y detalle de la pagina
        item_links_order = []
        order_detail_links = {}
        # MAPA: por cada enlace /itm/ guardar su imagen y texto
        itm_to_img = {}
        try:
            for il in page.locator("a[href*='/itm/']").all():
                if il.is_visible(timeout=100):
                    item_links_order.append(il)
                    try:
                        href = (il.get_attribute('href') or '').split('?')[0]
                        txt = il.inner_text().strip()
                        img = il.evaluate('el => { const i = el.querySelector("img"); return i ? (i.src || i.getAttribute("data-src") || "") : "" }')
                        if img and img.startswith('http') and len(txt) > 5:
                            itm_to_img[href] = {'img': img.split('?')[0], 'txt': txt}
                    except: pass
            log("SCRAPE", f"{len(item_links_order)} enlaces /itm/, {len(itm_to_img)} con imagen en pagina")
            for ol in page.locator("a[href*='/ord/'], a[href*='orderId'], a[href*='OrderDetails'], a[href*='/mye/myebay/order']").all():
                try:
                    href = (ol.get_attribute('href') or '').split('?')[0]
                    txt = ol.inner_text().strip() if ol.is_visible(timeout=100) else ""
                    if href and 'myebay' in href:
                        order_detail_links[href] = txt
                except: pass
            log("SCRAPE", f"{len(order_detail_links)} enlaces de detalle")
        except: pass
        
        for blk in blocks:
            blk = blk.strip()
            if not blk or len(blk) < 50:
                continue
            
            # Extraer datos por regex
            compra = {}
            
            # ID ORDEN: buscar patron XX-XXXXX-XXXXX
            orden_id = ""
            for m in re.finditer(r'(\d{2}-\d{5}-\d{5})', blk):
                orden_id = m.group(1)
                break
            if not orden_id:
                continue
            if orden_id in seen_ids:
                continue
            seen_ids.add(orden_id)
            
            compra['orden_id'] = orden_id
            compra['_ya_existe'] = orden_id in ordenes_existentes if ordenes_existentes else False
            
            # PRODUCTO: extraer del texto del bloque (NO de /itm/ links, esos solo para imagen)
            prod = ""
            lines = [l.strip() for l in blk.split('\n') if l.strip() and len(l.strip()) > 10]
            for line in lines:
                if re.match(r'^\d{2}-\d{5}-\d{5}|^Order date|^Fecha|^\d{1,2}\s+\w+\s+\d{4}|^\$|^US\s*\$|^Total|^Sold|^Vendido|^Qty|^Status|^Delivered|^Paid|^Shipped|^Item #|^Ver pedidos|^Ver datos|^Información|^Envío|^Enviado|^Entrega|^Pago|^Pagado|^Número de', line, re.I):
                    continue
                prod = line[:200]
                break
            if not prod:
                prod = "Producto sin nombre"
            compra['producto'] = prod
            
            # FECHA
            for pat in [r'Fecha del pedido:\s*([^\n]+)', r'Order date[:\s]+([A-Za-z]+\s+\d{1,2},?\s*\d{4})', r'(\w+\s+\d{1,2},?\s*\d{4})', r'(\d{1,2}/\d{1,2}/\d{4})']:
                m = re.search(pat, blk, re.I)
                if m: compra['fecha_compra'] = m.group(1).strip(); break
            if 'fecha_compra' not in compra:
                compra['fecha_compra'] = datetime.now().strftime("%Y-%m-%d")
            
            # VENDEDOR
            for m in re.finditer(r'(?:Sold by|Vendido por|From)[:\s]+([^\n]+)', blk, re.I):
                compra['vendedor'] = m.group(1).strip()[:50]; break
            if 'vendedor' not in compra:
                compra['vendedor'] = "Desconocido"
            
            # CANTIDAD (inteligente desde titulo o texto)
            cantidad = bot.extraer_cantidad_inteligente(
                producto_titulo=compra.get('producto', ''),
                texto_orden=blk
            )
            compra['cantidad'] = cantidad
            if cantidad > 1:
                log("QTY", f"  -> Cantidad: {cantidad} (prod={compra.get('producto','')[:30]})")
            
            # PRECIO
            for pat in [r'Total del pedido[:\s]*\$?([\d\.,]+)', r'US\s*\$\s*([\d\.,]+)', r'Total[:\s]*\$?([\d\.,]+)', r'\$([\d]+\.[\d]{2})']:
                m = re.search(pat, blk)
                if m:
                    try: compra['total_usd'] = float(m.group(1).replace(',','').replace('$','')); break
                    except: pass
            if 'total_usd' not in compra:
                compra['total_usd'] = 0.0
            
            # ESTADO
            for kw, st in [("Delivered","Delivered"),("Entregado","Delivered"),("Shipped","Shipped"),("Enviado","Shipped"),("Paid","Paid"),("Pagado","Paid")]:
                if kw.lower() in blk.lower(): compra['estado'] = st; break
            if 'estado' not in compra:
                compra['estado'] = "Unknown"
            
            # TRACKING
            for pat in [r'1Z[A-Z0-9]{16}', r'\b(\d{12,22})\b', r'TR\d{10,}', r'EB\d{12}']:
                m = re.search(pat, blk)
                if m: compra['tracking'] = m.group(0); break
            
            # IMAGEN DEL PRODUCTO (del thumbnail en la pagina de compras)
            try:
                for img in page.locator("img[src*='i.ebayimg.com'], img[src*='thumbs']").all():
                    src = img.get_attribute('src') or ''
                    if src.startswith('http') and 's-l' in src.lower():
                        compra['imagen_producto_subida'] = src.split('?')[0]
                        break
            except: pass
            
            extracted.append(compra)
        
        actualizadas = 0
        for c in extracted:
            if c.get('_ya_existe'):
                saltadas += 1
                prod_name = c.get('producto','')[:40]
                log("UPDATE", f"[{c['orden_id']}] Prod={prod_name} Fecha={c.get('fecha_compra','')} Vend={c.get('vendedor','')[:20]} ${c.get('total_usd',0)} Est={c.get('estado','')} Track={c.get('tracking','¿')}")
                # Buscar imagen correcta para esta orden por texto del producto
                img_url = c.get('imagen_producto_subida', '')
                if not img_url and itm_to_img:
                    # Buscar mejor match entre los /itm/ por texto
                    best_match = None
                    best_score = 0
                    prod_lower = prod_name.lower().strip()
                    for href, data in itm_to_img.items():
                        txt_lower = data['txt'].lower().strip()
                        # Puntaje: coincidencia de palabras claves
                        score = len(set(prod_lower.split()) & set(txt_lower.split()))
                        if score > best_score:
                            best_score = score
                            best_match = data['img']
                    if best_match and best_score >= 2:
                        img_url = best_match
                    elif itm_to_img:
                        # Si hay match parcial o hay datos, tomar el primero que tenga imagen
                        for href, data in itm_to_img.items():
                            if data['txt'] and len(data['txt']) > 10:
                                img_url = data['img']
                                break
                if img_url:
                    try:
                        _url = f"{bot.SUPABASE_URL.rstrip('/')}/compras_ebay"
                        _h = bot.supabase_headers()
                        _h['Content-Type'] = 'application/json'
                        _h['Prefer'] = 'resolution=merge-duplicates'
                        _req.patch(
                            f"{_url}?orden_id=eq.{c['orden_id']}",
                            json={"imagen_url": img_url, "foto_recibo": img_url},
                            headers=_h, timeout=15
                        )
                        log("UPDATE", f" img={img_url[:40]} para {c['orden_id']}")
                    except: pass
            else:
                compras.append(c)
        
        if saltadas > 0:
            log("SCRAPE", f"{len(compras)} nuevas, {saltadas} existentes")
        
        if _test_mode:
            break
        
        if pagina >= MAX_PAGINAS:
            break
        
        try:
            page.keyboard.press("Control+l")
            human_delay(0.3, 0.5)
            page.keyboard.type(f"https://www.ebay.com/mye/myebay/purchase?_pgn={pagina+1}")
            page.keyboard.press("Enter")
            human_delay(5, 8)
            if 'captcha' in page.url.lower():
                log("SCRAPE", "CAPTCHA detected, waiting...")
                for _ in range(240):
                    time.sleep(30)
                    if 'captcha' not in page.url.lower():
                        break
        except: break
        
        # Verificar si la página actual tiene órdenes
        current_url = page.url.lower()
        if '_pgn=' in current_url:
            current_pgn = int(re.search(r'_pgn=(\d+)', current_url).group(1))
            if current_pgn <= pagina:
                log("SCRAPE", "Fin de páginas (no avanzó)")
                break
        
        # Si no hay orders extraídas, puede ser CAPTCHA o fin real
        if len(extracted) == 0 and pagina == 1:
            # Verificar si es CAPTCHA
            try:
                url = page.url.lower()
                title = page.title().lower()
                content = page.content().lower()
                if 'captcha' in url or 'captcha' in content or 'medidas de seguridad' in title:
                    log("SCRAPE", "⚠️ eBay mostro CAPTCHA en pagina 1. Esperando resolucion manual...")
                    bot.enviar_alerta_whatsapp("⚠️ eBay pide CAPTCHA - entra al VNC a resolverlo")
                    # Esperar hasta que desaparezca
                    for _ in range(240):  # 2 horas maximo
                        time.sleep(30)
                        try:
                            u2 = page.url.lower()
                            if 'captcha' not in u2 and '/splashui/captcha' not in u2:
                                log("SCRAPE", "✅ CAPTCHA resuelto, continuando...")
                                # Re-intentar scraping desde pagina 1
                                pagina = 0  # se incrementa a 1 al inicio del loop
                                break
                        except: pass
                    continue
            except: pass
            log("SCRAPE", "Fin de páginas (sin resultados)")
            break
        elif len(extracted) == 0:
            log("SCRAPE", "Fin de páginas (sin resultados)")
            break
    
    log("SCRAPE", f"✅ {len(compras)} nuevas, {saltadas} existentes")
    return compras

def pw_get_order_details(page, orden_id):
    """Obtiene tracking y detalles navegando directamente al detalle de la orden"""
    detalles = {}
    
    if not orden_id:
        return detalles
    
    log("NAV", f"Expandiendo detalles orden {orden_id}...")
    
    # Navegar directamente al URL de detalle de la orden
    bloqueado = False
    intentos = 0
    while intentos < 2:
        intentos += 1
        try:
            # Ir primero a la pagina de compras si no estamos ahi
            url = page.url
            if 'purchase' not in url:
                page.keyboard.press("Control+l")
                human_delay(0.3, 0.5)
                page.keyboard.type("https://www.ebay.com/mye/myebay/purchase")
                page.keyboard.press("Enter")
                human_delay(5, 8)
            
            # Navegar a la pagina de detalle de la orden via window.location
            page.evaluate(f"window.location.href = 'https://order.ebay.com/ord/show?orderId={orden_id}'")
            human_delay(5, 8)
            
            # Verificar contenido post-navegacion
            content = page.evaluate("() => document.body?.innerText || ''")
            content_lower = content.lower()
            
            # Si dice "no se encontró" esperar mas y reintentar
            if any(x in content_lower for x in ['no se encontr', 'page not found', 'doesn\'t exist']):
                if intentos < 2:
                    log("NAV", f"Reintento {intentos} para {orden_id}...")
                    human_delay(10, 15)
                    continue
                else:
                    log("SEC", f"⚠️ No se encontro pagina para {orden_id}")
                    return detalles
            
            log("NAV", f"✅ Pagina de detalle cargada para {orden_id}")
            break
        except Exception as e:
            if intentos < 2:
                log("NAV", f"Error navegando (intento {intentos}): {e}")
                human_delay(5, 10)
                continue
            else:
                log("NAV", f"Error navegando: {e}")
                return detalles
    
    bloqueado = False
    
    content_lower = page.evaluate("() => document.body?.innerText?.toLowerCase() || ''")
    content_html = page.content().lower()
    
    # Detectar bloqueo o CAPTCHA
    for kw in ["no se encontr", "order not found", "we couldn't find", "lo sentimos"]:
        if kw in content_lower or kw in content_html:
            log("SEC", f"⚠️ eBay bloqueo detectado para {orden_id}: '{kw}'")
            bloqueado = True
            # Tomar screenshot del bloqueo (a veces muestra info parcial)
            try:
                ss = page.screenshot()
                from minio import Minio
                from io import BytesIO
                mh = os.environ.get("MINIO_HOST","erp-minio:9000")
                mk = os.environ.get("MINIO_ACCESS_KEY","admin")
                ms = os.environ.get("MINIO_SECRET_KEY","Produccion1520-")
                mb = os.environ.get("MINIO_BUCKET","compras-ebay")
                ts = datetime.now().strftime("%Y%m%d_%H%M%S")
                hn = hashlib.md5(str(orden_id).encode()).hexdigest()[:8]
                obj = f"bloqueos/{ts}_{hn}_{orden_id}.png"
                client = Minio(mh, access_key=mk, secret_key=ms, secure=False)
                if not client.bucket_exists(mb): client.make_bucket(mb)
                client.put_object(mb, obj, BytesIO(ss), length=len(ss), content_type="image/png", metadata={"x-amz-acl": "public-read"})
                log("SEC", f"Screenshot bloqueo subido: {obj}")
            except Exception as e:
                log("SEC", f"Error screenshot bloqueo: {e}")
            detalles['bloqueado'] = True
            return detalles
    
    if any(x in content_lower for x in ['security measure', 'verify', 'hcaptcha']):
        log("SEC", f"⚠️ CAPTCHA en orden {orden_id}")
        return detalles
    
    # Scrollear suavemente para carga lazy
    for _ in range(3):
        page.evaluate(f"window.scrollBy(0, {random.randint(300, 600)})")
        human_delay(1, 2)
    page.evaluate("window.scrollTo(0, 0)")
    human_delay(1, 2)
    
    # Re-obtener contenido post-scroll (puede haber carga dinámica)
    content_lower = page.evaluate("() => document.body?.innerText?.toLowerCase() || ''")
    
    # Tracking number (varios formatos) - buscar en texto visible
    for pat in [r'1z[a-z0-9]{16}', r'\b(\d{12,22})\b', r'tr\d{10,}', r'eb\d{12}', r'[a-z]{2}\d{9}[a-z]{2}']:
        m = re.search(pat, content_lower, re.I)
        if m:
            detalles['tracking'] = m.group(1) if m.lastindex else m.group(0)
            break
    if 'tracking' not in detalles:
        for pat in [r'1Z[A-Z0-9]{16}', r'\b(\d{12,22})\b', r'TR\d{10,}', r'EB\d{12}', r'[A-Z]{2}\d{9}[A-Z]{2}']:
            m = re.search(pat, content_html, re.I)
            if m:
                detalles['tracking'] = m.group(1) if m.lastindex else m.group(0)
                break
    
    # Dirección de envío (texto visible, español)
    try:
        txt = page.evaluate("() => document.body?.innerText || ''")
        # Debug: mostrar lineas alrededor de "Dirección"
        for i, line in enumerate(txt.split('\n')):
            if 'direcci' in line.lower():
                ctx = '\n'.join(txt.split('\n')[max(0,i-1):i+5])
                log("NAV", f"Dir context:\n{ctx[:300]}")
                break
        # Buscar "Dirección de envío" + siguientes lineas no vacias
        for pat in [r'Dirección de envío.*?(?:\n([A-Za-zÁÉÍÓÚáéíóúÑñ].*?(?:\n[A-Za-zÁÉÍÓÚáéíóúÑñ].*?){1,4}))', r'Direccion de envio.*?(?:\n([A-Za-z].*?(?:\n[A-Za-z].*?){1,4}))']:
            m = re.search(pat, txt, re.I)
            if m:
                addr_lines = [l.strip() for l in m.group(1).split('\n') if l.strip() and 'Direcci' not in l and 'N/A' not in l]
                if addr_lines:
                    detalles['direccion_envio'] = '\n'.join(addr_lines)[:300]
                    break
        # Si no, buscar "Dirección" + texto siguiente en lineas separadas
        if 'direccion_envio' not in detalles:
            lines = txt.split('\n')
            for i, line in enumerate(lines):
                if 'dirección de envío' in line.lower():
                    addr = '\n'.join(lines[i+1:i+5])
                    addr = re.sub(r'^\s*$', '', addr, flags=re.M)
                    addr_lines = [l.strip() for l in addr.split('\n') if l.strip() and l.strip() not in ['', 'N/A']]
                    if addr_lines:
                        detalles['direccion_envio'] = '\n'.join(addr_lines)[:300]
                        break
    except: pass
    
    # Método de pago (texto visible, español)
    try:
        txt = page.evaluate("() => document.body?.innerText || ''")
        if 'metodo_pago' not in detalles:
            lines = txt.split('\n')
            for i, line in enumerate(lines):
                if 'información de pago' in line.lower() or 'informacion de pago' in line.lower():
                    pay = '\n'.join(lines[i+1:i+4])
                    pay_lines = [l.strip() for l in pay.split('\n') if l.strip() and 'Termina' not in l]
                    if pay_lines:
                        detalles['metodo_pago'] = ' '.join(pay_lines)[:150]
                        break
    except: pass
    
    # Fecha de envío
    try:
        for txt in ["Shipped", "Ship date"]:
            el = page.locator(f"text={txt}").first
            if el.is_visible(timeout=1000):
                parent = page.locator(f"text={txt} >> xpath=..").first
                if parent.is_visible():
                    m = re.search(r'(\d{1,2}/\d{1,2}/\d{2,4})', parent.inner_text())
                    if m: 
                        detalles['fecha_envio'] = m.group(1)
                        break
    except: pass
    
    # Subtotal / Total
    try:
        for txt in ["Order total", "Total", "Subtotal"]:
            m = re.search(rf'{txt}[:\s]*\$?([\d\.,]+)', content, re.I)
            if m:
                detalles['total'] = float(m.group(1).replace(',',''))
                break
    except: pass
    
    # IMAGEN DEL PRODUCTO - buscar primer img de producto (evitar iconos small)
    try:
        for il in page.locator("img[src*='i.ebayimg.com']").all():
            src = (il.get_attribute('src') or '').split('?')[0]
            if src.startswith('http') and '/s-l' in src:
                # Preferir imagenes grandes, pero aceptar cualquier thumbnail de producto
                if '/s-l64' not in src:  # saltar iconos tiny
                    detalles['imagen_url'] = src
                    if '/s-l96' in src:
                        continue  # seguir buscando una mas grande
                    break
    except: pass
    
    # SCREENSHOT DEL RECIBO (captura completa de la página)
    try:
        log("NAV", "Tomando screenshot del recibo...")
        ss = page.screenshot(full_page=False)
        from minio import Minio
        from io import BytesIO
        mh = os.environ.get("MINIO_HOST","erp-minio:9000")
        mk = os.environ.get("MINIO_ACCESS_KEY","admin")
        ms = os.environ.get("MINIO_SECRET_KEY","Produccion1520-")
        mb = os.environ.get("MINIO_BUCKET","compras-ebay")
        ts = datetime.now().strftime("%Y%m%d_%H%M%S")
        hn = hashlib.md5(str(orden_id).encode()).hexdigest()[:8]
        obj = f"recibos/{ts}_{hn}_{orden_id}.png"
        client = Minio(mh, access_key=mk, secret_key=ms, secure=False)
        if not client.bucket_exists(mb): client.make_bucket(mb)
        client.put_object(mb, obj, BytesIO(ss), length=len(ss), content_type="image/png", metadata={"x-amz-acl": "public-read"})
        detalles['screenshot_detalles'] = f"/api/s3/{mb}/{obj}"
        log("NAV", f"✅ Screenshot URL: /api/s3/{mb}/{obj}")
    except Exception as e:
        log("NAV", f"Screenshot error: {e}")
    
    return detalles


# ====== MAIN ======
def ejecutar_scraper_pw():
    """Versión Playwright pura del scraper"""
    log("MAIN", "=" * 60)
    log("MAIN", "EBAY PLAYWRIGHT SCRAPER v4.0 - SIN SELENIUM")
    log("MAIN", "=" * 60)
    log("MAIN", f"Iniciando con Python {sys.version[:5]}")
    
    log("MAIN", "Conectando a Chrome persistente via CDP (localhost:9222)...")
    
    playwright = None
    browser = None
    context = None
    page = None
    
    try:
        playwright = sync_playwright().start()
        browser = playwright.chromium.connect_over_cdp("http://localhost:9222")
        
        contexts = browser.contexts
        if contexts:
            context = contexts[0]
        else:
            context = browser.new_context()
        
        pages = context.pages
        if pages:
            page = pages[0]
        else:
            page = context.new_page()
        
        log("MAIN", "✅ Conectado a Chrome persistente (perfil en ebay-bot-data)")
        
        # Stealth
        apply_stealth(page)
        
        # Login inteligente (Google SSO + cookies + fallback pasivo)
        if not pw_login_inteligente(page):
            log("MAIN", "❌ Login falló")
            return
        
        # Guardar cookies para proxima sesion
        try:
            cookies = page.context.cookies()
            cookie_file = Path(bot.BASE_DIR) / "ebay-bot-data" / "cookies_ebay.json"
            with open(cookie_file, 'w') as f:
                json.dump(cookies, f)
            log("LOGIN", "✅ Cookies guardadas para proxima sesion")
        except Exception as e:
            log("LOGIN", f"Error guardando cookies: {e}")
        
        # Consultar DB para saltar ordenes ya existentes (inteligencia)
        ordenes_existentes = obtener_ordenes_existentes()
        
        # Scrape orders (solo las nuevas)
        compras = pw_scrape_orders(page, ordenes_existentes)
        # BACKFILL INTELIGENTE: rellenar faltantes + actualizar no-entregados
        if not compras and not TEST_MODE:
            try:
                import requests as _req_bf
                h_bf = bot.supabase_headers()
                # 1) Ordenes sin imagen (traer producto para parsear specs)
                u1 = f"{bot.SUPABASE_URL.rstrip('/')}/compras_ebay?select=orden_id,producto,total_usd&or=(imagen_url.is.null%2Cimagen_url.eq.)&limit=500"
                r1 = _req_bf.get(u1, headers=h_bf, timeout=15)
                if r1.status_code == 200:
                    seen_ids = set()
                    for r in r1.json():
                        sid = r.get('orden_id')
                        if sid and sid not in seen_ids and sid not in [c.get('orden_id') for c in compras]:
                            seen_ids.add(sid)
                            _prod = r.get('producto', '')
                            _cant = bot.extraer_cantidad_inteligente(producto_titulo=_prod)
                            compras.append({'orden_id': sid, '_ya_existe': False, 'producto': _prod, 'total_usd': r.get('total_usd', 0), 'cantidad': _cant})
                    if seen_ids:
                        log("MAIN", f"{len(seen_ids)} sin imagen. Backfill {min(5, len(seen_ids))}...")
                if not compras:
                    # 2) Ordenes con tracking pendiente (no entregadas aun)
                    u2 = f"{bot.SUPABASE_URL.rstrip('/')}/compras_ebay?select=orden_id,producto,total_usd&or=(estatus.not.in.(Delivered,Entregado)%2Ctracking.is.null%2Ctracking.eq.Pendiente%2Ctracking.eq.)&limit=100"
                    r2 = _req_bf.get(u2, headers=h_bf, timeout=15)
                    if r2.status_code == 200:
                        seen_tk = set()
                        for r in r2.json():
                            sid = r.get('orden_id')
                            if sid and sid not in seen_tk and sid not in [c.get('orden_id') for c in compras]:
                                seen_tk.add(sid)
                                _prod = r.get('producto', '')
                                _cant = bot.extraer_cantidad_inteligente(producto_titulo=_prod)
                                compras.append({'orden_id': sid, '_ya_existe': False, 'producto': _prod, 'total_usd': r.get('total_usd', 0), 'cantidad': _cant})
                        if seen_tk:
                            log("MAIN", f"{len(seen_tk)} sin entregar. Tracking 5/ciclo...")
                        else:
                            log("MAIN", "✅ Todas entregadas. Sin actualizaciones.")
            except Exception as e:
                log("MAIN", f"Backfill error: {e}")
        
        if not compras:
            if ordenes_existentes:
                if TEST_MODE:
                    log("MAIN", "TEST: Buscando orden forzada...")
                    page_text = page.evaluate("() => document.body?.innerText || ''")
                    oid_test = ""
                    for m in re.finditer(r'(\d{2}-\d{5}-\d{5})', page_text):
                        oid_test = m.group(1)
                        break
                    if oid_test:
                        compras = [{'orden_id': oid_test, '_ya_existe': False}]
                        log("MAIN", f"Forzando orden {oid_test}")
                    else:
                        log("MAIN", "No se encontraron ordenes en pagina")
                        return 0
                else:
                    log("MAIN", "✅ Todo completo. Esperando 48h...")
                    return 0
            else:
                log("MAIN", "No se encontraron ordenes")
                return
        
        max_ord = min(len(compras), 3 if TEST_MODE else 10)
        log("MAIN", f"Procesando {max_ord} órdenes...")
        
        bloqueos = 0
        for i, compra in enumerate(compras[:max_ord]):
            if bloqueos >= 2:
                log("SEC", "🛑 Demasiados bloqueos. Parando.")
                break
            
            log("MAIN", f"[{i+1}/{max_ord}] {compra.get('producto','')[:40]}")
            
            # Pagina de detalle - obtener tracking y datos adicionales
            orden_id = compra.get('orden_id', '')
            if orden_id:
                detalles = pw_get_order_details(page, orden_id)
                log("MAIN", f"Tracking: {detalles.get('tracking','no encontrado')} Dir: {detalles.get('direccion_envio','no')[:40]}")
                compra.update(detalles)
                if detalles.get('bloqueado'):
                    bloqueos += 1
                    human_delay(10, 20)
                    continue
            
            # Guardar
            bot.guardar_compra_en_supabase(compra)
            human_delay(5, 12)
        
        log("MAIN", f"✅ Lote completado: {max_ord} órdenes")
        return 0  # Éxito
        
    except Exception as e:
        log("ERR", f"Error general: {e}")
        import traceback
        log("ERR", traceback.format_exc())
        bot.enviar_alerta_whatsapp("❌ Error en scraper eBay. Reintentando en 6h.")
        return 1  # Fallo
    finally:
        if playwright:
            try:
                playwright.stop()
            except:
                pass
        log("MAIN", "Conexion Playwright cerrada (Chrome persistente sigue corriendo)")


if __name__ == "__main__":
    exit_code = ejecutar_scraper_pw()
    sys.exit(exit_code or 0)
