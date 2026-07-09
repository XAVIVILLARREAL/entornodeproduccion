"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  NEXUS ERP - EBAY STEALTH SCRAPER v3.0                                        ║
║  Bot que se loguea como tú y extrae TODO tu historial de compras              ║
║  Anti-detección: undetected_chromedriver + delays human-like                  ║
║  Actualizado: 2026-04-29                                                      ║
╚══════════════════════════════════════════════════════════════════════════════╝

FLUJO:
1. Login stealth a eBay.com (Cookies persistentes)
2. Navegar a "My eBay > Purchase History"
3. Extraer TODAS las compras (últimos 90 días por defecto)
4. Para cada orden: extraer detalles, tracking, imágenes
5. Descargar imágenes → Supabase Storage
6. Upsert directo a tabla 'compras_ebay'
7. Match automático con catálogo de inventario

CONEXIÓN: https://full-supabase.xtremediagnostics.com
"""

import os
from dotenv import load_dotenv
import time
import random
import json
import re
import base64
import hashlib
import requests
import schedule
from datetime import datetime, timedelta
from pathlib import Path

# Playwright puro - anti-detección máxima, sin Selenium
from playwright.sync_api import sync_playwright, TimeoutError as PwTimeout

# ==========================================
# 🔗 CONFIGURACIÓN SUPABASE
# ==========================================
# Cargar variables de entorno del archivo .env.modo-dios o .env
_base_path = os.path.dirname(os.path.abspath(__file__))
if os.path.basename(_base_path) == "scripts":
    _base_path = os.path.dirname(_base_path)
_god_env = os.path.join(_base_path, ".env.modo-dios")
_normal_env = os.path.join(_base_path, ".env")
if os.path.exists(_god_env):
    load_dotenv(_god_env)
elif os.path.exists(_normal_env):
    load_dotenv(_normal_env)
else:
    load_dotenv()

SUPABASE_URL = os.environ.get("SUPABASE_URL", "https://full-supabase.xtremediagnostics.com")
SUPABASE_KEY = os.environ.get("SUPABASE_KEY", "")
TABLA_COMPRAS = os.environ.get("TABLA_COMPRAS", "compras_ebay")

# ==========================================
# 📧 CONFIGURACIÓN EBAY (TU CUENTA)
# ==========================================
EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "javi.rios.acisum@gmail.com")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "Produccion1520-")

# ==========================================
# 📁 RUTAS Y ARCHIVOS
# ==========================================
BASE_DIR = Path(__file__).parent
if BASE_DIR.name == "scripts":
    BASE_DIR = BASE_DIR.parent
PERSIST_DIR = BASE_DIR / "ebay-bot-data"
if not PERSIST_DIR.exists():
    PERSIST_DIR.mkdir(parents=True, exist_ok=True)
COOKIE_FILE = PERSIST_DIR / "cookies_ebay.json"
SESSION_FILE = PERSIST_DIR / "session_ebay.json"
LOG_FILE = BASE_DIR / "logs" / "ebay_stealth.log"

# ==========================================
# 🔧 HELPERS SUPABASE (DIRECTO)
# ==========================================
def supabase_headers():
    return {
        "apikey": SUPABASE_KEY,
        "Authorization": f"Bearer {SUPABASE_KEY}",
        "Content-Type": "application/json",
        "Prefer": "return=representation"
    }

def supabase_upsert(tabla, data):
    """Upsert real con resolution=merge-duplicates"""
    url = f"{SUPABASE_URL}/{tabla}"
    headers = supabase_headers()
    headers['Prefer'] = 'resolution=merge-duplicates'
    response = requests.post(url, headers=headers, json=data)
    return response

def supabase_update(tabla, filtros, data):
    """Update directo a Supabase"""
    condiciones = "&".join([f"{k}=eq.{v}" for k, v in filtros.items()])
    url = f"{SUPABASE_URL}/{tabla}?{condiciones}"
    response = requests.patch(url, headers=supabase_headers(), json=data)
    return response

def supabase_select(tabla, filtros=None, select="*", limit=100, order=None):
    """Select directo a Supabase"""
    params = [f"select={select}", f"limit={limit}"]
    if filtros:
        params.extend([f"{k}=eq.{v}" for k, v in filtros.items()])
    if order:
        params.append(f"order={order}")
    url = f"{SUPABASE_URL}/{tabla}?{'&'.join(params)}"
    response = requests.get(url, headers=supabase_headers())
    return response

def supabase_rpc(funcion, params):
    """Llamar función RPC de Supabase"""
    url = f"{SUPABASE_URL}/rpc/{funcion}"
    response = requests.post(url, headers=supabase_headers(), json=params)
    return response

# ==========================================
# 🖼️ UPLOAD A SUPABASE STORAGE
# ==========================================
def upload_to_supabase_storage(image_data: str, filename: str, folder: str = "receipts") -> str:
    """Sube imagen: MinIO si esta configurado, sino usa endpoint remoto"""
    
    # --- ESTRATEGIA 1: MinIO local (si hay configuracion) ---
    minio_host = os.environ.get("MINIO_HOST", "")
    if minio_host:
        try:
            from minio import Minio
            from io import BytesIO
            import base64 as b64
            
            MINIO_ACCESS_KEY = os.environ.get("MINIO_ACCESS_KEY", "admin")
            MINIO_SECRET_KEY = os.environ.get("MINIO_SECRET_KEY", "Produccion1520-")
            MINIO_BUCKET = os.environ.get("MINIO_BUCKET", "compras-ebay")
            
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            hash_name = hashlib.md5(filename.encode()).hexdigest()[:8]
            object_name = f"{folder}/{timestamp}_{hash_name}_{filename}"
            
            if isinstance(image_data, str):
                try:
                    image_bytes = b64.b64decode(image_data)
                except Exception:
                    image_bytes = image_data.encode()
            else:
                image_bytes = image_data
            
            client = Minio(
                minio_host,
                access_key=MINIO_ACCESS_KEY,
                secret_key=MINIO_SECRET_KEY,
                secure=False
            )
            
            if not client.bucket_exists(MINIO_BUCKET):
                client.make_bucket(MINIO_BUCKET)
                log("MINIO", f"Bucket {MINIO_BUCKET} creado")
            
            content_type = "image/jpeg"
            if filename.endswith(".png"):
                content_type = "image/png"
            elif filename.endswith(".gif"):
                content_type = "image/gif"
            elif filename.endswith(".webp"):
                content_type = "image/webp"
            
            client.put_object(
                MINIO_BUCKET, object_name,
                BytesIO(image_bytes), length=len(image_bytes),
                content_type=content_type
            )
            
            url = f"http://{minio_host}/{MINIO_BUCKET}/{object_name}"
            log("MINIO", f"Imagen subida: {object_name}")
            return url
        except ImportError:
            log("ERR-STORAGE", "minio library no instalada, intentando endpoint remoto...")
        except Exception as e:
            log("ERR-STORAGE", f"MinIO fallo ({e}), intentando endpoint remoto...")
    
    # --- ESTRATEGIA 2: Endpoint remoto (fallback / servidor produccion) ---
    try:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        hash_name = hashlib.md5(filename.encode()).hexdigest()[:8]
        full_filename = f"{folder}/{timestamp}_{hash_name}_{filename}"
        
        url = "https://codigo.xtremediagnostics.com/api/storage/upload"
        response = requests.post(url, json={
            "base64": image_data,
            "filename": full_filename,
            "bucket": "nexus-images",
            "folder": folder
        })
        if response.ok:
            data = response.json()
            return data.get("url", "")
    except Exception as e:
        log("ERR-STORAGE", f"Error subiendo a endpoint remoto: {e}")
    
    return ""

# ==========================================
# 🔍 HELPERS DE SCRAPING - ANTI DETECCION AVANZADA
# ==========================================
def apply_stealth_playwright(page):
    """Inyecta anti-deteccion via add_init_script (Playwright puro, sin Selenium)"""
    try:
        stealth_js = '''
        // === Playwright PURO: Sin Selenium, sin ChromeDriver ===
        // navigator.webdriver ya es undefined por defecto en CDP
        
        // === NIVEL 1: Perfil realista ===
        Object.defineProperty(navigator, 'plugins', {
            get: () => [
                { name: 'Chrome PDF Plugin', filename: 'internal-pdf-viewer' },
                { name: 'Chrome PDF Viewer', filename: 'mhjfbmdgcfjbbpaeojofohoefgiehjai' },
                { name: 'Native Client', filename: 'internal-nacl-plugin' }
            ]
        });
        Object.defineProperty(navigator, 'languages', { get: () => ['es-MX', 'es', 'en-US', 'en'] });
        Object.defineProperty(navigator, 'maxTouchPoints', { get: () => 5 });
        Object.defineProperty(navigator, 'hardwareConcurrency', { get: () => 8 });
        Object.defineProperty(navigator, 'deviceMemory', { get: () => 8 });
        Object.defineProperty(navigator, 'platform', { get: () => 'Win32' });
        
        // === NIVEL 2: Chrome runtime ===
        window.chrome = {
            runtime: { id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' },
            loadTimes: function() { return {}; },
            csi: function() { return {}; },
            app: { isInstalled: false,
                InstallState: { DISABLED: 'disabled', INSTALLED: 'installed', NOT_INSTALLED: 'not_installed' },
                RunningState: { CANNOT_RUN: 'cannot_run', READY_TO_RUN: 'ready_to_run', RUNNING: 'running' }
            }
        };
        
        // === NIVEL 3: WebGL spoofing ===
        try {
            const gp = WebGLRenderingContext.prototype.getParameter;
            WebGLRenderingContext.prototype.getParameter = function(p) {
                if (p === 37445) return 'Intel Inc.';
                if (p === 37446) return 'Intel Iris OpenGL Engine';
                return gp.call(this, p);
            };
        } catch(e) {}
        
        // === NIVEL 4: Permissions ===
        try {
            const oq = navigator.permissions.query;
            navigator.permissions.query = p => p.name === 'notifications'
                ? Promise.resolve({ state: 'prompt' })
                : oq.call(navigator.permissions, p);
        } catch(e) {}
        '''
        page.add_init_script(stealth_js)
        log("STEALTH", "Anti-deteccion Playwright inyectado (init_script)")
        return True
    except Exception as e:
        log("WARN", f"Error inyectando stealth: {e}")
        return False

def apply_chrome_options(options):
    """Agrega opciones anti-deteccion a Chrome (compatibles con Chrome 148+)"""
    options.add_argument('--disable-blink-features=AutomationControlled')
    # options experimentales: ignorar si fallan en Chrome 148+
    for opt_name, opt_val in [('excludeSwitches', ['enable-automation']),
                               ('useAutomationExtension', False)]:
        try:
            options.add_experimental_option(opt_name, opt_val)
        except:
            pass
    options.add_argument('--disable-component-update')
    options.add_argument('--disable-default-apps')
    options.add_argument('--disable-sync')
    options.add_argument('--disable-features=IsolateOrigins,site-per-process')
    options.add_argument('--no-first-run')
    options.add_argument('--disable-background-networking')
    return options

def natural_scroll(driver, total_pixels=500, steps=3):
    """Scroll natural con aceleracion/deceleracion"""
    for i in range(steps):
        step = total_pixels // steps
        # Variar velocidad: mas rapido al inicio, mas lento al final
        delay = random.uniform(0.3, 0.8) * (1 + i * 0.3)
        driver.execute_script(f"window.scrollBy(0, {step});")
        time.sleep(delay)

def random_mouse_move_chains(driver):
    """Movimiento de mouse real usando ActionChains"""
    try:
        from selenium.webdriver.common.action_chains import ActionChains
        actions = ActionChains(driver)
        # Movimiento natural con curva
        for _ in range(random.randint(2, 5)):
            x = random.randint(100, 1000)
            y = random.randint(100, 700)
            actions.move_by_offset(x, y)
            time.sleep(random.uniform(0.1, 0.3))
        actions.perform()
    except:
        pass

def human_delay(min_sec=1.5, max_sec=4.0):
    """Delay con distribución Gaussian para simular comportamiento humano real"""
    mean = (min_sec + max_sec) / 2
    std = (max_sec - min_sec) / 4
    delay = random.gauss(mean, std)
    delay = max(min_sec * 0.7, min(delay, max_sec * 1.3))
    time.sleep(delay)

def scroll_slowly(driver, pixels=300):
    """Scroll gradual para parecer humano"""
    driver.execute_script(f"window.scrollBy(0, {pixels});")
    time.sleep(random.uniform(0.5, 1.5))

def random_mouse_move(driver):
    """Simular movimiento de mouse"""
    try:
        driver.execute_script(f"""
            var event = new MouseEvent('mousemove', {{
                'view': window,
                'bubbles': true,
                'cancelable': true,
                'clientX': {random.randint(100, 800)},
                'clientY': {random.randint(200, 600)}
            }});
            document.dispatchEvent(event);
        """)
    except:
        pass

# ==========================================
# 💾 LOGGING
# ==========================================
def log(tag, msg):
    """Log a consola y archivo"""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    log_line = f"[{tag}] [{timestamp}] {msg}"
    print(log_line, flush=True)
    
    # Guardar en archivo
    try:
        LOG_FILE.parent.mkdir(exist_ok=True)
        with open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(log_line + "\n")
    except:
        pass

# ==========================================
# 🔐 LOGIN STEALTH A EBAY
# ==========================================
def enviar_alerta_whatsapp(mensaje):
    try:
        import urllib.request
        url = "https://api-evolution.xtremediagnostics.com/message/sendText/xtreme"
        payload = json.dumps({
            "number": "528123483030",
            "text": mensaje,
            "delay": 0
        }).encode("utf-8")
        req = urllib.request.Request(
            url,
            data=payload,
            headers={
                "apiKey": "Xtreme_Secret_Key_2026",
                "Content-Type": "application/json"
            }
        )
        with urllib.request.urlopen(req, timeout=15) as resp:
            log("LOGIN", f"Alerta de WhatsApp enviada: {resp.status}")
    except Exception as e:
        log("WARN", f"Error enviando alerta de WhatsApp: {e}")

def esperar_resolucion_captcha(driver, timeout_seconds=3600):
    log("LOGIN", "⚠️ CAPTCHA o medida de seguridad detectada. Esperando resolución...")
    enviar_alerta_whatsapp(
        "⚠️ CAPTCHA DETECTADO EN EBAY\n"
        "El bot de eBay encontró una pantalla de verificación de seguridad.\n"
        "Por favor resuelve el CAPTCHA en:\nLocal: http://localhost:7900/ (pass: secret)\nRemoto: https://login-bot-ebay.xtremediagnostics.com/\n"
        "El bot esperará hasta 10 minutos para continuar."
    )
    
    start_time = time.time()
    while time.time() - start_time < timeout_seconds:
        try:
            current_url = driver.current_url.lower()
            page_text = driver.page_source.lower()
            
            # Si ya no está en la página de signin/security, y estamos en el historial o my ebay, asumimos que se resolvió
            if "signin" not in current_url and "login" not in current_url and "identity" not in current_url:
                if "purchase history" in page_text or "historial de compras" in page_text or "buying" in current_url:
                    log("LOGIN", "✅ CAPTCHA resuelto por el usuario. Continuando...")
                    return True
                    
            # Si el usuario ya inició sesión pero está en la página principal, también vale
            if "ebay.com" in current_url and "signin" not in current_url and "login" not in current_url:
                signin_link = driver.find_elements(By.XPATH, "//a[contains(text(), 'Sign in') or contains(text(), 'Inicia sesión')]")
                if not signin_link and ("my ebay" in page_text or "hi " in page_text or "hola " in page_text):
                    log("LOGIN", "✅ Sesión iniciada detectada. Continuando...")
                    return True
        except Exception as e:
            log("WARN", f"Error en bucle de espera de CAPTCHA: {e}")
            
        time.sleep(10)
        
    log("LOGIN", "❌ Tiempo de espera agotado. El CAPTCHA no fue resuelto.")
    return False

def login_ebay(page):
    """Login a eBay via Playwright con manejo de CAPTCHA"""
    log("LOGIN", "Iniciando sesión en eBay...")
    
    def _pw_url_ok(url):
        url = url.lower()
        return not any(x in url for x in ['signin', 'login', 'identity'])
    
    def _pw_has_captcha(p):
        try:
            title = p.title.lower() if p.title else ""
            content = p.content().lower()
            return any(x in title or x in content for x in 
                      ['security measure', 'verify', 'hcaptcha', 'please verify yourself'])
        except:
            return False
    
    try:
        # Verificar si ya está logueado
        try:
            log("LOGIN", "Comprobando estado de sesión...")
            page.goto("https://www.ebay.com/myb/PurchaseHistory", wait_until='domcontentloaded', timeout=30000)
            human_delay(3, 5)
            if _pw_url_ok(page.url):
                content = page.content().lower()
                if "purchase history" in content or "historial de compras" in content:
                    log("LOGIN", f"✅ Sesión activa. URL: {page.url}")
                    return True
            log("LOGIN", "Sesión no activa.")
        except Exception as e:
            log("LOGIN", f"Error verificando sesión: {e}")
        
        # Cargar cookies guardadas
        if COOKIE_FILE.exists():
            log("LOGIN", "Cargando cookies guardadas...")
            page.goto("https://www.ebay.com/", wait_until='domcontentloaded', timeout=30000)
            human_delay(2, 3)
            try:
                with open(COOKIE_FILE, "r") as f:
                    cookies_data = json.load(f)
                    for c in cookies_data:
                        if "sameSite" in c and c["sameSite"] not in ["Strict", "Lax", "None"]:
                            c["sameSite"] = "Lax"
                        if "httpOnly" in c:
                            c["httpOnly"] = bool(c["httpOnly"])
                        if "secure" in c:
                            c["secure"] = bool(c["secure"])
                    page.context.add_cookies(cookies_data)
                page.goto("https://www.ebay.com/myb/PurchaseHistory", wait_until='domcontentloaded', timeout=30000)
                human_delay(3, 5)
                if _pw_url_ok(page.url):
                    log("LOGIN", "✅ Login exitoso con cookies")
                    return True
            except Exception as e:
                log("WARN", f"Error cargando cookies: {e}")
        
        log("LOGIN", "Solicitando credenciales...")
        
        # Verificar CAPTCHA
        if _pw_has_captcha(page):
            if esperar_resolucion_captcha(page):
                return True
            else:
                return False
        
        # LOGIN MANUAL VIA PLAYWRIGHT
        if _pw_url_ok(page.url):
            log("LOGIN", "Ya en página de login, continuando...")
        else:
            log("LOGIN", "Navegando a signin...")
            page.goto("https://www.ebay.com/signin", wait_until='domcontentloaded', timeout=30000)
            human_delay(3, 5)
        
        # Email
        try:
            email_input = page.locator("input[type='email'], input#userid, input[placeholder*='email']").first
            email_input.wait_for(timeout=15000)
            email_input.click()
            page.keyboard.type(EBAY_EMAIL, delay=random.uniform(50, 150))
            human_delay(0.5, 1)
            
            # Botón Continuar
            continue_btn = page.locator("button[type='submit']:has-text('Continue'), button[type='submit']:has-text('Siguiente')").first
            if continue_btn.is_visible():
                continue_btn.click()
                human_delay(2, 4)
            
            # Password
            password_input = page.locator("input[type='password'], input#pass").first
            password_input.wait_for(timeout=10000)
            password_input.click()
            page.keyboard.type(EBAY_PASSWORD, delay=random.uniform(50, 150))
            human_delay(0.5, 1)
            
            # Sign in
            signin_btn = page.locator("button[type='submit']:has-text('Sign in'), button[type='submit']:has-text('Iniciar')").first
            signin_btn.click()
            human_delay(3, 5)
            
            # 2FA check
            try:
                code_input = page.locator("input[placeholder*='code'], input[placeholder*='código']").first
                if code_input.is_visible(timeout=8000):
                    log("LOGIN", "⚠️ 2FA detectado. 60s para ingresar código...")
                    code_input.wait_for(timeout=65000)
            except:
                pass
            
            # Guardar cookies
            log("LOGIN", "Guardando cookies...")
            try:
                cookies = page.context.cookies()
                cookies_serializable = []
                for c in cookies:
                    sc = dict(c)
                    for k in ['sameSite', 'same_site']:
                        if k in sc and sc[k] not in ['Strict', 'Lax', 'None']:
                            sc[k] = 'Lax'
                    cookies_serializable.append(sc)
                with open(COOKIE_FILE, "w") as f:
                    json.dump(cookies_serializable, f)
                log("LOGIN", "Cookies guardadas")
            except Exception as e:
                log("WARN", f"Error guardando cookies: {e}")
            
            # Verificar login
            page.goto("https://www.ebay.com/myaccount", wait_until='domcontentloaded', timeout=30000)
            human_delay(2, 3)
            if _pw_url_ok(page.url):
                log("LOGIN", "✅ Login exitoso")
                return True
            else:
                log("LOGIN", "❌ Login falló")
                return False
        except Exception as e:
            log("ERR-LOGIN", f"Error en login: {e}")
            try:
                os.makedirs(str(LOG_FILE.parent), exist_ok=True)
                page.screenshot(path=str(LOG_FILE.parent / "login_error.png"))
                with open(str(LOG_FILE.parent / "login_error.html"), "w", encoding="utf-8") as f:
                    f.write(page.content())
            except:
                pass
            return False
    except Exception as e:
        log("ERR-LOGIN", f"Error general login: {e}")
        return False

# ==========================================
# 📦 SCRAPING HISTORIAL DE COMPRAS
# ==========================================
def scrape_purchase_history(page):
    """Extrae compras usando Playwright (delegado al nuevo bot)"""
    # Usamos el nuevo scraper Playwright
    import sys
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    try:
        from ebay_playwright_scraper import pw_scrape_orders
        return pw_scrape_orders(page)
    except Exception as e:
        log("SCRAPE", f"Error en Playwright scrape: {e}")
        return []
    
    return []

def clean_seller(text):
    if not text:
        return "Desconocido"
    # Remove "user ID" or similar suffix
    text = re.sub(r'\s*user\s*ID.*', '', text, flags=re.I)
    return text.strip()

def extraer_datos_orden(orden_element, driver):
    """Extrae todos los datos de una orden individual"""
    compra = {}
    
    try:
        card_text = orden_element.text
        
        # 1. ID de orden
        orden_id = None
        # Match pattern XX-XXXXX-XXXXX
        order_id_match = re.search(r'(\d{2}-\d{5}-\d{5})', card_text)
        if order_id_match:
            orden_id = order_id_match.group(1)
        else:
            try:
                order_details_elem = orden_element.find_element(By.XPATH, ".//a[contains(@href, '/ord/show')]")
                details_url = order_details_elem.get_attribute("href")
                url_match = re.search(r'orderId=([\w-]+)', details_url)
                if url_match:
                    orden_id = url_match.group(1)
            except:
                pass
                
        if not orden_id:
            orden_id = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}-{random.randint(1000, 9999)}"
        compra['orden_id'] = orden_id
        
        # 2. Fecha de compra
        try:
            fecha_text = ""
            date_match = re.search(r'Order date:\s*([\w\s,]+?)(?:\n|Order total|$)', card_text, re.I)
            if date_match:
                fecha_text = date_match.group(1).strip()
            if fecha_text:
                compra['fecha_compra'] = fecha_text
            else:
                fecha_elem = orden_element.find_element(By.XPATH, 
                    ".//span[contains(@class, 'date') or contains(text(), 'Purchased') or contains(text(), 'Bought')]"
                )
                fecha_text = fecha_elem.text
                fecha_match = re.search(r'(\d{1,2}/\d{1,2}/\d{2,4}|\w+ \d{1,2},?\s+\d{4})', fecha_text)
                if fecha_match:
                    compra['fecha_compra'] = fecha_match.group(1)
                else:
                    compra['fecha_compra'] = datetime.now().strftime("%Y-%m-%d")
        except:
            compra['fecha_compra'] = datetime.now().strftime("%Y-%m-%d")
            
        # 3. Producto & Enlace al item
        producto = "Producto sin nombre"
        enlace_item = ""
        try:
            item_links = orden_element.find_elements(By.XPATH, ".//a[contains(@href, '/itm/')]")
            for link in item_links:
                title_text = link.text.strip()
                if title_text:
                    producto = title_text
                    enlace_item = link.get_attribute("href")
                    break
            
            if producto == "Producto sin nombre" and item_links:
                # Fallback to image alt
                try:
                    img_elem = item_links[0].find_element(By.XPATH, ".//img")
                    alt_text = img_elem.get_attribute("alt")
                    if alt_text:
                        producto = alt_text.strip()
                    enlace_item = item_links[0].get_attribute("href")
                except:
                    pass
            
            if enlace_item:
                enlace_item = enlace_item.split('?')[0]
        except:
            pass
            
        compra['producto'] = producto
        compra['enlace_item'] = enlace_item
        
        # 4. Vendedor
        vendedor = "Desconocido"
        try:
            seller_link_elem = orden_element.find_element(By.XPATH, ".//a[contains(@href, '/usr/')]")
            vendedor = clean_seller(seller_link_elem.text)
        except:
            pass
        compra['vendedor'] = vendedor
        
        # 5. Precio total
        total_usd = 0.0
        try:
            total_match = re.search(r'US\s*\$\s*([\d\.,]+)', card_text)
            if total_match:
                total_usd = float(total_match.group(1).replace(',', ''))
        except:
            pass
        compra['total_usd'] = total_usd
        
        # 6. Estado de la orden
        estado = "Unknown"
        try:
            if "Delivered" in card_text or "Entregado" in card_text:
                estado = "Delivered"
            elif "Shipped" in card_text or "Enviado" in card_text:
                estado = "Shipped"
            elif "Paid" in card_text or "Pagado" in card_text:
                estado = "Paid"
            else:
                estado_elem = orden_element.find_element(By.XPATH,
                    ".//span[contains(@class, 'status') or contains(@class, 'order-status')]"
                )
                estado = estado_elem.text.strip()
        except:
            pass
        compra['estado'] = estado
        
        # 7. Imagen del producto (thumbnail)
        imagen_producto_url = ""
        try:
            img_elem = orden_element.find_element(By.XPATH, ".//img")
            imagen_producto_url = img_elem.get_attribute("src")
            if "s_1x2.gif" in imagen_producto_url or not imagen_producto_url:
                lazy_url = img_elem.get_attribute("data-imgurl")
                if lazy_url:
                    imagen_producto_url = lazy_url
        except:
            pass
        compra['imagen_producto_url'] = imagen_producto_url
        
        # 8. Extraer cantidad inteligente
        try:
            cantidad = extraer_cantidad_inteligente(
                orden_element=orden_element,
                producto_titulo=compra.get('producto', ''),
                texto_orden=card_text
            )
            compra['cantidad'] = cantidad
            if cantidad > 1:
                log("QTY", f"  -> Cantidad detectada: {cantidad} unidades")
        except:
            compra['cantidad'] = 1
            
        # 9. URL de detalle de la orden (para navegar a la pagina correcta)
        try:
            order_details_elem = orden_element.find_element(By.XPATH, ".//a[contains(@href, '/ord/show')]")
            details_url = order_details_elem.get_attribute("href")
            if details_url:
                compra['link_accion'] = details_url.split('?')[0]
        except:
            pass
        
        # 10. Metodo de pago desde el texto de la orden
        try:
            payment_match = re.search(r'(?:Visa|Mastercard|Amex|Discover|PayPal|Apple Pay|Google Pay|credit card|debit card)[^\n]*?(?:ending in|ending|****|\*\*\*\*)\s*(\d{4})', card_text, re.I)
            if payment_match:
                compra['metodo_pago'] = f"{payment_match.group(0).strip()}"
        except:
            pass
        
        compra['extraido_el'] = datetime.now().isoformat()
        
    except Exception as e:
        log("WARN", f"Error extrayendo datos de orden: {e}")
        return None
    
    return compra

# ==========================================
# 🔍 OBTENER DETALLES DETALLADOS
# ==========================================
def obtener_detalles_orden(driver, orden_url, orden_id):
    """Navega a la página de detalle para extraer tracking y más info
    
    Flujo mejorado:
    1. Intenta navegar via click desde PurchaseHistory (mas natural)
    2. WebDriverWait para verificar que el contenido cargo
    3. Comportamiento humano antes del screenshot
    """
    detalles = {}
    
    try:
        # --- DETECCION DE CAPTCHA / SEGURIDAD ---
        current_title = driver.title.lower() if driver.title else ""
        current_source = driver.page_source.lower()
        if "security measure" in current_title or "verify" in current_title or "hcaptcha" in current_source:
            log("SEC", f"⚠️ Captcha detectado antes de navegar a orden {orden_id}")
            driver.get("https://www.ebay.com/myb/PurchaseHistory")
            human_delay(5, 8)
            return detalles
        
        # --- NAVEGACION PROGRESIVA ---
        # Opcion A: Intentar click desde PurchaseHistory
        clicked_through = False
        try:
            log("NAV", f"Navegando a orden {orden_id} desde PurchaseHistory...")
            # Ir a PurchaseHistory primero
            if 'PurchaseHistory' not in driver.current_url:
                driver.get("https://www.ebay.com/myb/PurchaseHistory")
                human_delay(2, 4)
            
            # Buscar el link "View order details" para esta orden
            order_links = driver.find_elements(By.XPATH,
                f"//a[contains(@href, '/ord/show') and contains(text(), '{orden_id}')]"
            )
            if not order_links:
                # Fallback: buscar cualquier link de /ord/show
                order_links = driver.find_elements(By.XPATH,
                    "//a[contains(@href, '/ord/show')]"
                )
            
            if order_links:
                link = order_links[0]
                # Scroll al link para que sea visible
                driver.execute_script("arguments[0].scrollIntoView({behavior: 'smooth', block: 'center'});", link)
                human_delay(1, 2)
                
                # Click real con ActionChains
                from selenium.webdriver.common.action_chains import ActionChains
                actions = ActionChains(driver)
                actions.move_to_element(link).pause(random.uniform(0.3, 0.8))
                actions.click().perform()
                human_delay(3, 5)
                clicked_through = True
                log("NAV", "✅ Click desde PurchaseHistory exitoso")
            else:
                log("NAV", "No se encontró link /ord/show en PurchaseHistory, usando navegacion directa")
        except Exception as e:
            log("NAV", f"No se pudo hacer click desde PurchaseHistory ({e}), usando navegacion directa")
        
        # Opcion B: Navegacion directa via CDP (fallback — menos detectable que driver.get)
        if not clicked_through:
            try:
                # Usar CDP en vez de driver.get() — NO activa deteccion de Selenium
                driver.execute_cdp_cmd("Page.navigate", {"url": orden_url})
                log("NAV", "Navegacion via CDP (sin Selenium detection)")
            except:
                # Fallback a driver.get() tradicional
                driver.get(orden_url)
            human_delay(4, 7)
        
        # --- VERIFICAR QUE LA PAGINA NO SEA UN CAPTCHA ---
        page_text = driver.page_source.lower()
        if "security measure" in page_text or "verify your identity" in page_text or "hcaptcha" in page_text:
            log("SEC", f"⚠️ Captcha detectado en pagina de orden {orden_id}")
            detalles['screenshot_detalles'] = "CAPTCHA_BLOCKED"
            return detalles
        
        # --- DETECTAR "NO SE ENCONTRO" / ORDER NOT FOUND (eBay bloquea la orden) ---
        bloqueado = False
        for keyword in ["no se encontr", "order not found", "no encontrado", "we couldn't find",
                         "this order is no longer available", "no se pudo encontrar",
                         "lo sentimos", "sorry, we couldn't", "no disponible",
                         "error al cargar", "something went wrong"]:
            if keyword in page_text:
                log("SEC", f"⚠️ eBay bloqueó la orden {orden_id} — detectado: '{keyword}'")
                detalles['screenshot_detalles'] = "ORDER_BLOCKED"
                detalles['bloqueado'] = True
                bloqueado = True
                break
        
        if bloqueado:
            # Tomar screenshot igual para debug, pero no procesar mas
            try:
                screenshot_png = driver.get_screenshot_as_png()
                from minio import Minio
                from io import BytesIO
                import hashlib as hl
                minio_host = os.environ.get("MINIO_HOST", "erp-minio:9000")
                minio_key = os.environ.get("MINIO_ACCESS_KEY", "admin")
                minio_secret = os.environ.get("MINIO_SECRET_KEY", "Produccion1520-")
                minio_bucket = os.environ.get("MINIO_BUCKET", "compras-ebay")
                timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
                hash_name = hl.md5(str(orden_id).encode()).hexdigest()[:8]
                object_name = f"blocked/{timestamp}_{hash_name}_{orden_id}_blocked.png"
                client = Minio(minio_host, access_key=minio_key, secret_key=minio_secret, secure=False)
                if not client.bucket_exists(minio_bucket):
                    client.make_bucket(minio_bucket)
                client.put_object(minio_bucket, object_name, BytesIO(screenshot_png), 
                                 length=len(screenshot_png), content_type="image/png")
                log("SEC", f"Screenshot de bloqueo guardado: {object_name}")
            except:
                pass
            return detalles
        
        # --- ESPERAR A QUE EL CONTENIDO CARGUE (WebDriverWait) ---
        try:
            WebDriverWait(driver, 15).until(
                EC.presence_of_element_located((By.XPATH, 
                    "//*[contains(@class, 'order-details') or contains(@class, 'item-details') or contains(@data-testid, 'ORDER_DETAILS') or contains(@class, 'order-info')]"
                ))
            )
            log("NAV", "Contenido de la orden cargado correctamente")
        except:
            log("NAV", "Timeout esperando contenido de orden, continuando de todas formas...")
        
        # --- COMPORTAMIENTO HUMANO: scroll natural ---
        natural_scroll(driver, total_pixels=600, steps=4)
        human_delay(1, 2)
        
        # Mouse movement aleatorio (simular lectura)
        try:
            random_mouse_move_chains(driver)
        except:
            pass
        human_delay(2, 4)
        
        # Scroll adicional simulando que leemos la pagina
        natural_scroll(driver, total_pixels=300, steps=2)
        human_delay(1, 3)
        
        # Extraer tracking number
        body_text = driver.page_source
        
        # Buscar patrones de tracking conocidos
        tracking_patterns = [
            r'1Z[A-Z0-9]{16}',  # UPS
            r'\d{12,22}',       # Generic tracking
            r'TR\d{10,}',       # Estafeta
            r'EB\d{12}',        # eBay
        ]
        
        for pattern in tracking_patterns:
            match = re.search(pattern, body_text, re.I)
            if match:
                detalles['tracking'] = match.group(0)
                break
        
        if 'tracking' not in detalles:
            # Buscar por texto "Tracking Number"
            try:
                tracking_label = driver.find_element(By.XPATH, 
                    "//span[contains(text(), 'Tracking') or contains(text(), 'Tracking number')]"
                )
                tracking_text = tracking_label.find_element(By.XPATH, "..").text
                tracking_match = re.search(r'([A-Z0-9]{10,})', tracking_text)
                if tracking_match:
                    detalles['tracking'] = tracking_match.group(1)
            except:
                detalles['tracking'] = "Pendiente"
        
        # Extraer carrier
        if 'tracking' in detalles:
            tracking = detalles['tracking']
            if '1Z' in tracking:
                detalles['carrier'] = 'UPS'
            elif tracking.startswith('T'):
                detalles['carrier'] = 'Estafeta'
            elif len(tracking) > 20:
                detalles['carrier'] = 'FedEx'
            else:
                detalles['carrier'] = 'USPS'
        
        # Extraer fecha de envío
        try:
            fecha_envio_elem = driver.find_element(By.XPATH,
                "//span[contains(text(), 'Shipped') or contains(text(), 'Sent') or contains(text(), 'Enviado')]"
            )
            fecha_envio_text = fecha_envio_elem.text
            fecha_match = re.search(r'(\d{1,2}/\d{1,2}/\d{2,4})', fecha_envio_text)
            if fecha_match:
                detalles['fecha_envio'] = fecha_match.group(1)
        except:
            detalles['fecha_envio'] = ""
        
        # --- EXTRAER DIRECCIÓN DE ENVÍO ---
        try:
            dir_text = driver.page_source
            dir_match = re.search(r'(?:Ship to|Deliver to|Enviar a|Dirección|Shipping address)[^<]*?(?:<[^>]*>)*([^<]*?\d{5}[^<]{0,100})', dir_text, re.I)
            if dir_match:
                dir_clean = re.sub(r'<[^>]+>', '', dir_match.group(0)).strip()
                dir_clean = re.sub(r'\s+', ' ', dir_clean)
                if len(dir_clean) > 10:
                    detalles['direccion_envio'] = dir_clean[:200]
                    log("NAV", f"Dirección extraída: {dir_clean[:50]}...")
        except:
            pass
        
        # --- EXTRAER MÉTODO DE PAGO DEL DETALLE ---
        try:
            pay_text = driver.page_source
            pay_match = re.search(r'(?:Paid with|Payment|Pago con)[^<]*?(?:<[^>]*>)*([^<]{10,80})', pay_text, re.I)
            if pay_match:
                pay_clean = re.sub(r'<[^>]+>', '', pay_match.group(0)).strip()
                detalles['metodo_pago'] = pay_clean[:100]
                log("NAV", f"Pago extraído: {pay_clean[:40]}...")
        except:
            pass
        
        # --- EXTRAER FECHA DE ENTREGA ---
        try:
            deliv_text = driver.page_source
            deliv_match = re.search(r'Delivered\s*(?:on|el)?\s*(\w+\s+\d{1,2},?\s*\d{4})', deliv_text, re.I)
            if deliv_match:
                detalles['fecha_entrega'] = deliv_match.group(1)
        except:
            pass
        
        # Descargar imagen del producto en alta resolución
        try:
            img_elem = driver.find_element(By.XPATH, "//img[@class='ux-image-magnify__image']")
            img_url = img_elem.get_attribute('src')
            if img_url and img_url.startswith('http'):
                detalles['imagen_producto_url'] = img_url
        except:
            pass
        
        # Verificar si requiere firma
        if 'signature' in body_text.lower():
            detalles['requiere_firma'] = True
        
        # Extraer dirección de entrega (multiples formatos de eBay)
        try:
            for xpath in [
                "//div[contains(@class, 'address') or contains(text(), 'Ship to')]",
                "//span[contains(text(), 'Ship to')]/following-sibling::*",
                "//div[contains(text(), 'Shipping address')]/following-sibling::*",
                "//*[contains(@class, 'shipping-address')]",
                "//*[contains(@class, 'ship-address')]",
                "//div[contains(@class, 'address-display')]",
                "//*[contains(text(), 'Deliver to')]/parent::*",
                "//div[contains(@class, 'address')]"
            ]:
                try:
                    addr = driver.find_element(By.XPATH, xpath)
                    text = addr.text.strip()
                    if text and len(text) > 10:
                        detalles['direccion_envio'] = text
                        log("ADDR", f"Direccion extraida: {text[:40]}...")
                        break
                except:
                    continue
        except:
            pass
        
        # --- COMPORTAMIENTO HUMANO antes del screenshot ---
        # Simular que el usuario esta viendo la pagina
        human_delay(3, 6)
        natural_scroll(driver, total_pixels=200, steps=2)
        human_delay(1, 2)
        
        # Tomar screenshot de la pagina de detalle de la orden
        try:
            # Tomar screenshot como PNG
            screenshot_png = driver.get_screenshot_as_png()
            
            # Subir directo a MinIO
            from minio import Minio
            from io import BytesIO
            import hashlib as hl
            
            minio_host = os.environ.get("MINIO_HOST", "erp-minio:9000")
            minio_key = os.environ.get("MINIO_ACCESS_KEY", "admin")
            minio_secret = os.environ.get("MINIO_SECRET_KEY", "Produccion1520-")
            minio_bucket = os.environ.get("MINIO_BUCKET", "compras-ebay")
            
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            hash_name = hl.md5(str(orden_id).encode()).hexdigest()[:8]
            object_name = f"screenshots/{timestamp}_{hash_name}_{orden_id}_screenshot.png"
            
            client = Minio(minio_host, access_key=minio_key, secret_key=minio_secret, secure=False)
            if not client.bucket_exists(minio_bucket):
                client.make_bucket(minio_bucket)
            
            client.put_object(
                minio_bucket, object_name,
                BytesIO(screenshot_png), length=len(screenshot_png),
                content_type="image/png"
            )
            
            screenshot_url = f"http://{minio_host}/{minio_bucket}/{object_name}"
            detalles['screenshot_detalles'] = screenshot_url
            log("IMG", f"Screenshot guardado en MinIO: {object_name}")
        except ImportError:
            # Fallback: guardar screenshot como base64
            try:
                import base64 as b64
                screenshot_b64 = driver.get_screenshot_as_base64()
                detalles['screenshot_detalles'] = f"data:image/png;base64,{screenshot_b64}"
                log("IMG", "Screenshot guardado como base64 (fallback)")
            except Exception as e2:
                log("WARN", f"No se pudo tomar screenshot: {e2}")
        except Exception as e:
            log("WARN", f"No se pudo tomar screenshot: {e}")
        
    except Exception as e:
        log("WARN", f"Error extrayendo detalles de {orden_id}: {e}")
    
    return detalles

# ==========================================
# 🖼️ DESCARGAR Y SUBIR IMAGEN
# ==========================================
def descargar_y_subir_imagen(img_url, orden_id, tipo="producto"):
    """Descarga imagen y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        return ""
    
    try:
        log("IMG", f"Descargando imagen para {orden_id} ({tipo})...")
        
        # Descargar imagen
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        response = requests.get(img_url, headers=headers, timeout=15)
        
        if response.status_code != 200:
            log("WARN", f"Error descargando imagen: HTTP {response.status_code}")
            return ""
        
        # Convertir a base64
        img_base64 = base64.b64encode(response.content).decode('utf-8')
        
        # Extraer extensión del content-type
        content_type = response.headers.get('content-type', 'image/jpeg')
        ext = content_type.split('/')[-1].split(';')[0]
        if ext not in ['jpg', 'jpeg', 'png', 'gif', 'webp']:
            ext = 'jpg'
        
        filename = f"{orden_id}_{tipo}.{ext}"
        
        # Subir a Supabase Storage
        folder = "productos" if tipo == "producto" else "receipts"
        url = upload_to_supabase_storage(img_base64, filename, folder)
        
        log("IMG", f"✅ Imagen subida: {url[:60]}...")
        return url
        
    except Exception as e:
        log("ERR-IMG", f"Error procesando imagen: {e}")
        return ""

# ==========================================
# 🔄 MATCH CON CATÁLOGO
# ==========================================
def match_con_catalogo(producto_nombre):
    """Busca match en el catálogo de inventario"""
    try:
        # Obtener productos del catálogo
        res = supabase_select("catalogo_inventario", 
            filtros={"status": "eq.active"},
            select="producto_servicio, nexus_id"
        )
        
        if res.status_code != 200:
            return None
        
        catalogo = res.json()
        
        # Similitud simple con keywords
        producto_lower = producto_nombre.lower()
        keywords = set(producto_lower.split())
        
        best_match = None
        best_score = 0
        
        for item in catalogo:
            item_nombre = item.get('producto_servicio', '').lower()
            item_keywords = set(item_nombre.split())
            
            # Calcular intersección
            common = keywords & item_keywords
            if len(common) > 0:
                score = len(common) / max(len(keywords), 1)
                if score > best_score and score > 0.3:
                    best_score = score
                    best_match = item
        
        return best_match
        
    except Exception as e:
        log("WARN", f"Error match catálogo: {e}")
        return None

# ==========================================
# 🔎 DETECCIÓN INTELIGENTE DE CANTIDAD
# ==========================================
def extraer_cantidad_inteligente(orden_element=None, producto_titulo="", texto_orden=""):
    """
    Determina cuántas UNIDADES individuales vienen en esta compra.
    
    Estrategias en orden de prioridad:
    1. Buscar elemento 'Qty' o 'Cantidad' en el DOM de la orden
    2. Buscar 'Quantity:' o similar en el texto del detalle
    3. Parsear el título del producto: "Lot of 3", "Qty 5", "2 Pack", "x2", "Lote de 4"
    4. Fallback: 1
    
    Returns:
        int: Cantidad de unidades (siempre >= 1)
    """
    # --- ESTRATEGIA 1: DOM de eBay (elemento cantidad visible) ---
    if orden_element is not None:
        try:
            qty_selectores = [
                ".//span[contains(@class, 'qty') or contains(@class, 'quantity')]",
                ".//span[contains(text(), 'Qty') or contains(text(), 'Quantity')]",
                ".//div[contains(@class, 'qty')]",
                ".//span[contains(text(), 'Cantidad')]",
                ".//span[contains(@data-test-id, 'qty')]",
                ".//span[starts-with(text(), 'Qty:') or starts-with(text(), 'Qty ')]",
                ".//span[starts-with(text(), 'Quantity:') or starts-with(text(), 'Quantity ')]",
                ".//span[starts-with(text(), 'Cantidad:') or starts-with(text(), 'Cantidad ')]",
            ]
            for selector in qty_selectores:
                try:
                    qty_elem = orden_element.find_element(By.XPATH, selector)
                    qty_text = qty_elem.text.strip()
                    nums = re.findall(r'(\d+)', qty_text)
                    if nums:
                        qty = int(nums[0])
                        if qty > 0 and qty <= 100:
                            log("QTY", f"E1-DOM: cantidad={qty}")
                            return qty
                except:
                    continue
        except Exception as e:
            log("QTY-DEBUG", f"E1 error: {e}")
    
    # --- ESTRATEGIA 2: Texto completo de la orden ---
    if texto_orden:
        patrones_cantidad = [
            r'(?:Qty|Quantity|Cantidad|Cant|QTY)\s*[:\s]\s*(\d+)',
            r'(\d+)\s*(?:unit|unidad|pieza|item|pc|pcs)\b',
            r'(?:compraste|ordered|bought)\s*(\d+)\s',
        ]
        for pat in patrones_cantidad:
            m = re.search(pat, texto_orden, re.IGNORECASE)
            if m:
                qty = int(m.group(1))
                if qty > 0 and qty <= 100:
                    log("QTY", f"E2-texto: cantidad={qty}")
                    return qty
    
    # --- ESTRATEGIA 3: Título del producto (lotes, packs, etc.) ---
    if producto_titulo:
        titulo = producto_titulo.strip()
        patrones_titulo = [
            (r'(?:Lot|Lote)\s*(?:of|de|#)?\s*(\d+)', 1.0),
            (r'(?:Qty|Quantity|Cantidad)\s*[:\s]*(\d+)', 1.0),
            (r'(\d+)\s*[-]?\s*(?:Pack|Paquete|Unit|Unidad)', 1.0),
            (r'(?:x|\*|×)\s*(\d+)\b', 0.9),
            (r'\((\d+)\)\s*$', 0.8),
            (r'(\d+)\s+(?:laptop|notebook|computer|equipo|sistema|piece|unit|pcs)\b', 0.9),
            (r'(?:Set|Kit)\s*(?:of|de)?\s*(\d+)', 1.0),
        ]
        for pat, confianza in patrones_titulo:
            m = re.search(pat, titulo, re.IGNORECASE)
            if m:
                qty = int(m.group(1))
                if qty > 0 and qty <= 100:
                    log("QTY", f"E3-titulo: cantidad={qty} (patron={pat})")
                    return qty
        
        palabras_multi = ['multi lot', 'multiple', 'varios', 'lote variado', 'pallet',
                          'wholesale', 'mayoreo', 'massive', 'collection']
        for palabra in palabras_multi:
            if palabra in titulo.lower():
                log("QTY", f"E3-palabra clave: '{palabra}' -> cantidad=2")
                return 2
    
    return 1


# ==========================================
# 💾 GUARDAR EN SUPABASE (v2 - DETERMINISTA)
# ==========================================
def obtener_tipo_cambio():
    """Obtiene TC USD/MXN de múltiples fuentes"""
    for api_url, parser in [
        ('https://api.dolarsi.com/api/api.php?type=valoresprincipales',
         lambda d: next(((float(v['casa']['compra'].replace(',','.')) + float(v['casa']['venta'].replace(',','.'))) / 2 
                        for v in d if 'Blue' in v.get('casa',{}).get('nombre','') or 'blue' in v.get('casa',{}).get('nombre','')), 20.0)),
        ('https://api.exchangerate-api.com/v4/latest/USD',
         lambda d: d.get('rates', {}).get('MXN', 20.0)),
    ]:
        try:
            import requests
            r = requests.get(api_url, timeout=10)
            if r.status_code == 200:
                tc = parser(r.json())
                if tc and tc > 1:
                    log("FX", f"TC: ${tc:.2f}")
                    return round(tc, 2)
        except: pass
    log("FX", "TC fallback: $20.50")
    return 20.50

def extraer_generacion_cpu(procesador):
    """Extrae la generación del CPU"""
    if not procesador: return ''
    gen_map = {
        'i9-14':'14th Gen','i7-14':'14th Gen','i5-14':'14th Gen','i3-14':'14th Gen',
        'i9-13':'13th Gen','i7-13':'13th Gen','i5-13':'13th Gen','i3-13':'13th Gen',
        'i9-12':'12th Gen','i7-12':'12th Gen','i5-12':'12th Gen','i3-12':'12th Gen',
        'i9-11':'11th Gen','i7-11':'11th Gen','i5-11':'11th Gen','i3-11':'11th Gen',
        'i9-10':'10th Gen','i7-10':'10th Gen','i5-10':'10th Gen','i3-10':'10th Gen',
        'i9-9':'9th Gen','i7-9':'9th Gen','i5-9':'9th Gen','i3-9':'9th Gen',
        'i9-8':'8th Gen','i7-8':'8th Gen','i5-8':'8th Gen','i3-8':'8th Gen',
        'i9-7':'7th Gen','i7-7':'7th Gen','i5-7':'7th Gen','i3-7':'7th Gen',
    }
    for k,v in gen_map.items():
        if k in procesador.lower(): return v
    m = re.search(r'(?:i[3579]|Intel)\s*(?:Gen|Generation)?\s*(\d+)', procesador, re.I)
    if m:
        n=int(m.group(1))
        if 1<=n<=14: return f'{n}th Gen'
    return procesador[:30] if procesador else ''

def parse_specs_from_title(titulo):
    """Infiere especificaciones del titulo del producto"""
    specs = {}
    if not titulo:
        return specs
    # Modelo
    m = re.search(r'(Dell|HP|Lenovo|Apple|MacBook|Asus|Acer|Microsoft|Toshiba|MSI|Dynabook|Samsung|Compaq|Fujitsu)\s+\w+\s+\d+\w*', titulo, re.I)
    if m:
        specs['modelo'] = m.group(0)
    # Procesador
    m = re.search(r'(i[3579]-\d+|Ryzen\s+\d+|M[123]\s*(Pro|Max|Ultra)?|Xeon|CORE\s+i[3579]|Pentium|Celeron|Atom|EPYC)', titulo, re.I)
    if m:
        specs['procesador'] = m.group(0)
    # Generacion del CPU
    if specs.get('procesador'):
        specs['generacion'] = extraer_generacion_cpu(specs['procesador'])
    # RAM
    m = re.search(r'(\d+)\s*GB\s*RAM', titulo, re.I)
    if m:
        specs['ram'] = m.group(0)
    # Disco
    m = re.search(r'(\d+\s*(GB|TB))\s*(SSD|HDD)', titulo, re.I)
    if m:
        specs['disco_duro'] = m.group(0)
    # Pantalla
    m = re.search(r'(\d+\.?\d*)\s*["\u201d\u201c]', titulo)
    if m:
        specs['screen'] = m.group(0) + '"'
    # GPU
    m = re.search(r'(GTX|RTX|Quadro|Radeon|Iris\s*(Xe|Plus|Pro)?|UHD\s*Graphics|HD\s*Graphics|GeForce|Tesla|Arc|Adreno)\s*\w*', titulo, re.I)
    if m:
        specs['gpu'] = m.group(0)
    return specs


def build_detalle_json(compra, specs):
    """Construye el campo detalle_json para el frontend"""
    return json.dumps({
        "screen": specs.get('screen', ''),
        "gpu": specs.get('gpu', ''),
        "estado_scraping": "completado",
        "last_sync": datetime.now().isoformat(),
        "tracking_corto": (compra.get('tracking', '') or '')[-6:] if compra.get('tracking') else '',
        "vendedor": compra.get('vendedor', ''),
        "imagenes_adicionales": [],
        "precio_mxn": None,
        "comision_paypal": None,
        "fecha_envio": compra.get('fecha_envio', ''),
        "estado_envio": compra.get('estado', '')
    })




def mapear_estado(estado_ebay):
    """Mapea estado de eBay a estado interno"""
    estado_lower = estado_ebay.lower() if estado_ebay else ""
    
    if 'delivered' in estado_lower or 'entregado' in estado_lower:
        return 'Entregado'
    elif 'shipped' in estado_lower or 'enviado' in estado_lower:
        return 'Enviado'
    elif 'paid' in estado_lower or 'pagado' in estado_lower:
        return 'Pagado'
    elif 'processing' in estado_lower or 'procesando' in estado_lower:
        return 'Procesando'
    elif 'cancelled' in estado_lower or 'cancelado' in estado_lower:
        return 'Cancelado'
    else:
        return 'Pendiente'


def guardar_compra_en_supabase(compra):
    """
    Guarda una compra en Supabase, expandiendo en N registros
    si la cantidad es > 1 (ej: "Lot of 3 laptops" -> 3 nexus_ids).
    
    MEJORAS v2:
    - nexus_id DETERMINISTA: "{orden_id}-U{seq:02d}" (evita duplicados en re-ejecuciones)
    - Incluye TODOS los campos del frontend (direccion_envio, specs, detalle_json, etc.)
    - Usa UNIQUE(nexus_id) + resolution=merge-duplicates para upsert real
    """
    try:
        orden_id = compra.get('orden_id')
        if not orden_id:
            orden_id = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}-{random.randint(1000, 9999)}"
        
        cantidad = compra.get('cantidad', 1)
        if not isinstance(cantidad, (int, float)) or cantidad < 1:
            cantidad = 1
        cantidad = int(cantidad)
        
        titulo = compra.get('producto', '')
        
        # Precios
        total_usd = float(compra.get('total_usd', 0))
        unitario_usd = round(total_usd / cantidad, 2) if cantidad > 0 else total_usd
        
        # Producto base (sin "Lot of X")
        producto_base = re.sub(
            r'(?:,\\s*)?(?:Lot|Lote|Qty|Quantity|Pack)\\s*(?:of|de|#)?\\s*\d+\\s*',
            '', titulo, flags=re.IGNORECASE
        ).strip()
        if not producto_base:
            producto_base = titulo
        
        # Inferir specs del titulo
        specs = parse_specs_from_title(titulo)
        
        # --- DEDUP: Verificar cuantos registros existen para esta orden ---
        registros_existentes = 0
        try:
            res_exist = supabase_select(TABLA_COMPRAS,
                filtros={"orden_id": orden_id},
                select="nexus_id"
            )
            if res_exist.status_code == 200:
                existentes = res_exist.json()
                if existentes:
                    registros_existentes = len(existentes)
                    log("DB", f"Orden {orden_id} ya tiene {registros_existentes} registro(s)")
        except:
            pass
        
        # Si ya existe la cantidad correcta, solo actualizar estados/tracking
        if registros_existentes >= cantidad:
            log("DB", f"Orden {orden_id} ya tiene {registros_existentes} registros, actualizando datos...")
            # Actualizar cada registro existente con datos frescos (INCLUYENDO fotos y specs)
            try:
                res_exist = supabase_select(TABLA_COMPRAS,
                    filtros={"orden_id": orden_id},
                    select="id,nexus_id"
                )
                if res_exist.status_code == 200:
                    for reg in res_exist.json():
                        specs = parse_specs_from_title(titulo)
                        detalle = build_detalle_json(compra, specs)
                        tc = obtener_tipo_cambio()
                        update_payload = {}
                        _tracking = compra.get('tracking', '') or ''
                        if _tracking and _tracking not in ('Pendiente', ''):
                            update_payload["tracking"] = _tracking
                            update_payload["tracking_number"] = _tracking
                        if compra.get('fecha_envio'):
                            update_payload["fecha_envio"] = compra['fecha_envio']
                        if compra.get('fecha_entrega'):
                            update_payload["fecha_entrega"] = compra['fecha_entrega']
                        if compra.get('direccion_envio'):
                            update_payload["direccion_envio"] = compra['direccion_envio']
                        if compra.get('metodo_pago'):
                            update_payload["metodo_pago"] = compra['metodo_pago']
                        update_payload["cantidad"] = cantidad
                        update_payload["estatus"] = mapear_estado(compra.get('estado', ''))
                        update_payload["foto_recibo"] = compra.get('imagen_url', compra.get('imagen_producto_subida', ''))
                        update_payload["imagen_url"] = compra.get('imagen_url', compra.get('imagen_producto_subida', ''))
                        update_payload["screenshot_detalles"] = compra.get('screenshot_detalles', '')
                        update_payload["modelo"] = specs.get('modelo', '')
                        update_payload["procesador"] = specs.get('procesador', '')
                        update_payload["cpu"] = specs.get('procesador', '')
                        update_payload["generacion"] = specs.get('generacion', '')
                        update_payload["ram"] = specs.get('ram', '')
                        update_payload["disco_duro"] = specs.get('disco_duro', '')
                        update_payload["catalogo"] = compra.get('catalogo_match', '')
                        update_payload["tc"] = tc
                        _total_usd = float(compra.get('total_usd', compra.get('total', compra.get('precio', 0))) or 0)
                        _unitario_usd = round(_total_usd / cantidad, 2) if cantidad > 0 else _total_usd
                        update_payload["precio_mxn"] = round(_total_usd * tc, 2)
                        update_payload["unitario_mxn"] = round(_unitario_usd * tc, 2)
                        update_payload["dias_entrega"] = compra.get('dias_entrega', None)
                        update_payload["detalle_json"] = detalle
                        update_payload["updated_at"] = datetime.now().isoformat()
                        supabase_update(TABLA_COMPRAS, {"id": reg['id']}, update_payload)
            except Exception as e:
                log("ERR-DB", f"Error actualizando registros existentes: {e}")
            return True
        
        # --- Crear o completar registros ---
        start_idx = registros_existentes + 1 if registros_existentes > 0 else 1
        creados = 0
        
        for i in range(start_idx, cantidad + 1):
            # nexus_id DETERMINISTA: basado en orden_id + numero de unidad
            # Asi, si el scraper se re-ejecuta, genera el MISMO nexus_id
            # y UNIQUE(nexus_id) + merge-duplicates hace UPDATE en lugar de INSERT
            unidad_id = f"{orden_id}-U{i:02d}"
            
            # Nombre del producto para esta unidad
            if cantidad > 1:
                nombre_unidad = f"{producto_base} (Unidad {i}/{cantidad})"
            else:
                nombre_unidad = producto_base
            
            # Construir detalle_json
            detalle = build_detalle_json(compra, specs)
            
            # TC y conversión MXN
            tc = obtener_tipo_cambio()
            unitario_mxn = round(unitario_usd * tc, 2)
            precio_mxn = round(total_usd * tc, 2)
            
            # Payload COMPLETO con todos los campos del frontend
            payload = {
                "nexus_id": unidad_id,
                "orden_id": orden_id,
                "producto": nombre_unidad,
                "vendedor": compra.get('vendedor', ''),
                "total_usd": unitario_usd,
                "unitario_usd": unitario_usd,
                "tc": tc,
                "unitario_mxn": unitario_mxn,
                "precio_mxn": precio_mxn,
                "cantidad": cantidad,
                "enlace_item": compra.get('enlace_item', ''),
                "estatus": mapear_estado(compra.get('estado', '')),
                "tracking": compra.get('tracking', 'Pendiente'),
                "tracking_number": compra.get('tracking', ''),
                "fecha": compra.get('fecha_compra', ''),
                "fecha_compra": compra.get('fecha_compra', ''),
                "fecha_envio": compra.get('fecha_envio', ''),
                "fecha_entrega": compra.get('fecha_entrega', ''),
                "direccion_envio": compra.get('direccion_envio', ''),
                "metodo_pago": compra.get('metodo_pago', ''),
                "foto_recibo": compra.get('imagen_url', compra.get('imagen_producto_subida', '')),
                "imagen_url": compra.get('imagen_url', compra.get('imagen_producto_subida', '')),
                "screenshot_detalles": compra.get('screenshot_detalles', ''),
                "modelo": specs.get('modelo', ''),
                "procesador": specs.get('procesador', ''),
                "cpu": specs.get('procesador', ''),
                "generacion": specs.get('generacion', ''),
                "ram": specs.get('ram', ''),
                "disco_duro": specs.get('disco_duro', ''),
                "catalogo": compra.get('catalogo_match', ''),
                "dias_entrega": compra.get('dias_entrega', None),
                "detalle_json": detalle,
                "updated_at": datetime.now().isoformat()
            }
            
            # Upsert: UNIQUE(nexus_id) + resolution=merge-duplicates
            # Si el nexus_id ya existe -> UPDATE
            # Si no existe -> INSERT
            try:
                res = supabase_upsert(TABLA_COMPRAS, payload)
                if res.status_code in [200, 201, 204]:
                    creados += 1
                    log("DB", f"[{i}/{cantidad}] {unidad_id}: {nombre_unidad[:40]}")
                else:
                    log("ERR-DB", f"[{i}/{cantidad}] Error {res.status_code}: {res.text[:100]}")
            except Exception as e:
                log("ERR-DB", f"[{i}/{cantidad}] Error: {e}")
        
        if creados > 0:
            log("DB", f"Total: {creados}/{cantidad - registros_existentes} unidades creadas para orden {orden_id}")
        
        return creados > 0
        
    except Exception as e:
        log("ERR-DB", f"Error guardando compra: {e}")
        import traceback
        log("ERR-DB", traceback.format_exc())
        return False



# ==========================================
# 🚀 MAIN: EJECUTAR SCRAPER
# ==========================================
def iniciar_xvfb():
    """Asegura que Xvfb y x11vnc esten corriendo para VNC"""
    import subprocess, os, time
    os.environ.setdefault('DISPLAY', ':99')
    try:
        check = subprocess.run(['pgrep', '-x', 'Xvfb'], capture_output=True, timeout=5)
        if check.returncode != 0:
            subprocess.Popen(['/usr/bin/Xvfb', ':99', '-screen', '0', '1920x1080x24', '-ac'],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(2)
            log("VNC", "Xvfb iniciado en :99")
        else:
            log("VNC", "Xvfb ya activo")
    except: pass
    try:
        check = subprocess.run(['pgrep', '-x', 'x11vnc'], capture_output=True, timeout=5)
        if check.returncode != 0:
            subprocess.Popen(['/usr/bin/x11vnc', '-display', ':99', '-forever', '-shared', 
                            '-rfbport', '7900', '-nopw', '-quiet'],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(1)
            log("VNC", "x11vnc iniciado en puerto 7900")
    except: pass

def ejecutar_scraper():
    """Función principal del scraper"""
    log("MAIN", "=" * 60)
    log("MAIN", "INICIANDO EBAY STEALTH SCRAPER v4.0 - Playwright CDP")
    log("MAIN", "=" * 60)
    
    # Variables de conexion
    driver = None
    connected_via_debugger = False
    skip_login = False

    # ========== MODO 1: uc.Chrome local con VNC ==========
    try:
        log("MAIN", "Modo 1: uc.Chrome con anti-deteccion y VNC...")
        iniciar_xvfb()
        
        import undetected_chromedriver as _uc
        
        # Parche: evitar que uc.ChromeOptions agregue excludeSwitches
        original_add = _uc.ChromeOptions.add_experimental_option
        def patched_add(self, name, value):
            if name in ('excludeSwitches', 'useAutomationExtension'):
                return
            return original_add(self, name, value)
        _uc.ChromeOptions.add_experimental_option = patched_add
        
        opciones = _uc.ChromeOptions()
        opciones.add_argument('--no-sandbox')
        opciones.add_argument('--disable-dev-shm-usage')
        opciones.add_argument('--window-size=1920,1080')
        opciones.add_argument('--disable-features=IsolateOrigins,site-per-process')
        opciones.add_argument('--disable-blink-features=AutomationControlled')
        opciones = apply_chrome_options(opciones)
        
        driver = _uc.Chrome(options=opciones, version_main=148)
        apply_stealth_js(driver)
        connected_via_debugger = False
        skip_login = False
        log("MAIN", "✅ uc.Chrome iniciado con anti-deteccion")
    except Exception as e:
        log("MAIN", f"Modo 1 fallo: {e}")
        if driver:
            try: driver.quit()
            except: pass
        driver = None
        
        # ========== MODO 2: Fallback Selenium Remote ==========
        log("MAIN", "Modo 2: Selenium Remote (chrome-browser)...")
        try:
            from selenium import webdriver
            from selenium.webdriver.chrome.options import Options
            import urllib.request, json
            
            selenium_host = os.environ.get("CHROME_HOST", "chrome-browser")
            selenium_port = os.environ.get("CHROME_PORT", "4444")
            selenium_url = f"http://{selenium_host}:{selenium_port}/wd/hub"
            
            # Intentar reutilizar sesion existente
            try:
                r = urllib.request.urlopen(f'http://{selenium_host}:{selenium_port}/wd/hub/status', timeout=5)
                status_data = json.loads(r.read())
                existing_session_id = None
                for node in status_data['value'].get('nodes', []):
                    for slot in node.get('slots', []):
                        caps = slot.get('session', {}).get('capabilities', {})
                        cdp_url = caps.get('se:cdp', '')
                        if '/session/' in cdp_url:
                            existing_session_id = cdp_url.split('/session/')[1].split('/')[0]
                            break
                
                if existing_session_id:
                    req = urllib.request.Request(
                        f'http://{selenium_host}:{selenium_port}/wd/hub/session/{existing_session_id}/url',
                        method='GET'
                    )
                    resp = urllib.request.urlopen(req, timeout=5)
                    url_data = json.loads(resp.read())
                    current_url = url_data.get('value', '')
                    
                    if 'ebay.com' in current_url or 'ebay' in current_url:
                        original_start = webdriver.remote.webdriver.WebDriver.start_session
                        def _noop_start(self, capabilities, browser_profile=None): pass
                        webdriver.remote.webdriver.WebDriver.start_session = _noop_start
                        driver = webdriver.Remote(command_executor=selenium_url, options=Options())
                        driver.session_id = existing_session_id
                        apply_stealth_js(driver)
                        webdriver.remote.webdriver.WebDriver.start_session = original_start
                        connected_via_debugger = True
                        
                        if 'PurchaseHistory' in current_url or 'myebay/purchase' in current_url:
                            skip_login = True
                            log("MAIN", "Ya esta en PurchaseHistory. Saltando navegacion...")
                        else:
                            skip_login = True
                            log("MAIN", f"Esta en eBay pero no en historial. URL actual: {current_url[:60]}...")
            except:
                pass
            
            if not driver:
                chrome_options = Options()
                chrome_options.add_argument('--no-sandbox')
                chrome_options.add_argument('--disable-dev-shm-usage')
                chrome_options.add_argument('--disable-blink-features=AutomationControlled')
                chrome_options.add_argument('--window-size=1920,1080')
                driver = webdriver.Remote(command_executor=selenium_url, options=chrome_options)
                apply_stealth_js(driver)
                connected_via_debugger = True
                skip_login = False
                log("MAIN", "✅ Nueva sesion creada en chrome-browser")
        except Exception as e2:
            log("MAIN", f"Modo 2 tambien fallo: {e2}")
            driver = None
            skip_login = False
    
    # ========== MODO 3: Fallback a uc.Chrome local ==========
    if not driver:
        try:
            log("MAIN", "Modo 3: Iniciando uc.Chrome local...")
            opciones = uc.ChromeOptions()
            opciones = apply_chrome_options(opciones)
            driver = uc.Chrome(options=opciones, version_main=148)
            apply_stealth_js(driver)
            connected_via_debugger = False
            skip_login = False
            log("MAIN", "✅ uc.Chrome local iniciado")
        except Exception as e3:
            log("MAIN", f"Modo 3 fallo: {e3}")
            if driver:
                try: driver.quit()
                except: pass
                driver = None
    
    # ========== VERIFICAR QUE EL DRIVER ESTE LISTO ==========
    if not driver:
        log("MAIN", "❌ Todos los modos de conexion fallaron. Abortando.")
        return
    
    # ========== CONTINUAR CON LA SESION ACTIVA ==========
    try:
        # Cambiar al tab de eBay si existe
        if connected_via_debugger:
            ebay_handle = None
            try:
                for handle in driver.window_handles:
                    try:
                        driver.switch_to.window(handle)
                        if "ebay.com" in driver.current_url:
                            ebay_handle = handle
                            break
                    except: pass
            except: pass
            
            if ebay_handle:
                driver.switch_to.window(ebay_handle)
                log("MAIN", f"Cambiado a eBay: {driver.current_url[:60]}")
            else:
                log("MAIN", "Navegando a PurchaseHistory...")
                try:
                    driver.get("https://www.ebay.com/myb/PurchaseHistory")
                    human_delay(3, 5)
                except: pass
        
        # Login
        if 'skip_login' in dir() and skip_login:
            log("MAIN", "✅ Usando sesion existente, saltando login...")
        elif not login_ebay(driver):
            log("MAIN", "❌ Login fallo. Abortando.")
            return
        
        # Scrapeo
        compras = scrape_purchase_history(driver)
        max_ordenes = min(len(compras), 10)
        compras = compras[:max_ordenes]
        log("MAIN", f"Procesando {len(compras)} ordenes (max 10)")
        
        ordenes_bloqueadas = 0
        max_bloqueos = 2
        
        for i, compra in enumerate(compras):
            try:
                if ordenes_bloqueadas >= max_bloqueos:
                    log("SEC", f"🛑 Demasiados bloqueos. Parando lote.")
                    break
                
                log("MAIN", f"[{i+1}/{len(compras)}] {compra.get('producto','')[:40]}")
                
                # Detectar captcha
                try:
                    pt = driver.title.lower() if driver.title else ""
                    ps = driver.page_source.lower()
                    if "security" in pt or "verify" in pt or "hcaptcha" in ps:
                        log("SEC", "⚠️ Captcha detectado. Parando.")
                        break
                except: pass
                
                detail_url = compra.get('link_accion') or compra.get('enlace_item')
                if detail_url:
                    detalles = obtener_detalles_orden(driver, detail_url, compra.get('orden_id'))
                    compra.update(detalles)
                    if detalles.get('bloqueado'):
                        ordenes_bloqueadas += 1
                        log("SEC", f"🔴 BLOQUEADA ({ordenes_bloqueadas}/{max_bloqueos})")
                        human_delay(10, 20)
                        continue
                    if compra.get('imagen_producto_url'):
                        img_url = descargar_y_subir_imagen(
                            compra['imagen_producto_url'],
                            compra.get('orden_id', f"ORD_{i}"), "producto"
                        )
                        if img_url: compra['imagen_producto_subida'] = img_url
                
                match = match_con_catalogo(compra.get('producto', ''))
                if match: compra['catalogo_match'] = match.get('nexus_id')
                guardar_compra_en_supabase(compra)
                human_delay(5, 12)
            except Exception as e:
                log("ERR", f"Error orden {i}: {e}")
                continue
        
        log("MAIN", f"✅ SCRAPING: {len(compras)} ordenes")
        supabase_upsert("logs_trazabilidad", {
            "nexus_id": f"SCRAPE-{datetime.now().strftime('%Y%m%d%H%M%S')}",
            "de": "system", "a": TABLA_COMPRAS,
            "usuario": "ebay_stealth_scraper",
            "notas": f"{len(compras)} ordenes sincronizadas"
        })
    except Exception as e:
        log("ERR-MAIN", f"Error: {e}")
    finally:
        if driver:
            try:
                if connected_via_debugger:
                    log("MAIN", "Desconectando (sin cerrar navegador)...")
                else:
                    log("MAIN", "Cerrando navegador...")
                    driver.quit()
            except: pass

# ==========================================
# ⏰ SCHEDULER
# ==========================================
def iniciar_scheduler():
    """Inicia el scheduler para ejecución periódica"""
    log("SCHED", "Configurando scheduler...")
    
    # Ejecutar inmediatamente al iniciar
    ejecutar_scraper()
    
    # Luego cada 2 días con jitter (±8h) para evitar patrones fijos
    schedule.every(2).days.do(ejecutar_scraper)
    
    # También ejecutar diariamente con hora aleatoria (entre 6am-10am)
    hora_aleatoria = f"{random.randint(6, 10):02d}:{random.randint(0, 59):02d}"
    schedule.every().day.at(hora_aleatoria).do(ejecutar_scraper)
    log("SCHED", f"Ejecucion diaria programada a las {hora_aleatoria} (hora variable)")
    
    log("SCHED", "Scheduler activo. Presiona Ctrl+C para salir.")
    
    while True:
        schedule.run_pending()
        time.sleep(60)

# ==========================================
# 🎯 ENTRY POINT
# ==========================================
if __name__ == "__main__":
    import sys
    
    if len(sys.argv) > 1 and sys.argv[1] == "--once":
        # Ejecutar una sola vez
        log("BOOT", "Ejecutando scraping único...")
        ejecutar_scraper()
    elif len(sys.argv) > 1 and sys.argv[1] == "--daemon":
        # Ejecutar como daemon con scheduler
        log("BOOT", "Iniciando modo daemon...")
        iniciar_scheduler()
    else:
        # Default: ejecutar una vez
        log("BOOT", "Nexus ERP - eBay Stealth Scraper v3.0")
        log("INFO", f"Supabase: {SUPABASE_URL}")
        log("INFO", "Uso: python ebay_stealth_scraper.py --once (una vez)")
        log("INFO", "       python ebay_stealth_scraper.py --daemon (modo continuo)")
        ejecutar_scraper()