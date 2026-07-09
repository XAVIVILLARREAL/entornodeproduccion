"""
NEXUS ERP - EBAY SCRAPER v3.5 "FIXED SELECTORS"
- Selectores actualizados para eBay 2024-2026
- Comportamiento ultra-humano para evitar detección
- Schedule: Cada 2 días
- Extrae: TODOS los productos de cada orden, TODOS los trackings
"""
import os
import time
import random
import json
import re
import base64
import requests
import schedule
from datetime import datetime
from pathlib import Path
from playwright.sync_api import sync_playwright

SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "javi.rios.acisum@gmail.com")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "Produccion1520-")
BASE_DIR = Path(__file__).parent
COOKIES_FILE = BASE_DIR / "cookies_ebay.json"

HUMAN_CONFIG = {
    "min_action_delay": 2.0,
    "max_action_delay": 6.0,
    "min_scroll_pause": 1.5,
    "max_scroll_pause": 3.5,
    "min_page_load": 4.0,
    "max_page_load": 8.0,
    "page_reading_time": True,
    "random_mouse_moves": 3,
    "click_jitter": 5,
}

def supabase_headers():
    return {"apikey": SUPABASE_KEY, "Authorization": f"Bearer {SUPABASE_KEY}", "Content-Type": "application/json"}

def supabase_upsert(table, data):
    return requests.post(f"{SUPABASE_URL}/{table}", headers=supabase_headers(), json=data)

def supabase_select(table, filters=None, select="*", limit=100):
    params = [f"select={select}", f"limit={limit}"]
    if filters:
        params.extend([f"{k}=eq.{v}" for k, v in filters.items()])
    return requests.get(f"{SUPABASE_URL}/{table}?{'&'.join(params)}", headers=supabase_headers())

def log(tag, msg):
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{tag}] [{timestamp}] {msg}", flush=True)

def human_delay(key=None):
    cfg = HUMAN_CONFIG
    if key == "action":
        min_d, max_d = cfg["min_action_delay"], cfg["max_action_delay"]
    elif key == "scroll":
        min_d, max_d = cfg["min_scroll_pause"], cfg["max_scroll_pause"]
    elif key == "page":
        min_d, max_d = cfg["min_page_load"], cfg["max_page_load"]
    else:
        min_d, max_d = 1.5, 4.0
    delay = random.uniform(min_d, max_d)
    time.sleep(delay)
    return delay

def human_mouse_move(page, times=None):
    if times is None:
        times = HUMAN_CONFIG["random_mouse_moves"]
    for _ in range(times):
        x = random.randint(100, 800)
        y = random.randint(200, 600)
        page.mouse.move(x, y)
        time.sleep(random.uniform(0.1, 0.3))

def scroll_like_human(page, pixels=300, steps=None):
    if steps is None:
        steps = random.randint(3, 6)
    per_step = pixels // steps
    for i in range(steps):
        page.evaluate(f"window.scrollBy(0, {per_step});")
        pause = random.uniform(HUMAN_CONFIG["min_scroll_pause"], HUMAN_CONFIG["max_scroll_pause"])
        time.sleep(pause)
        if random.random() < 0.3:
            human_mouse_move(page, 1)

def download_image(url, save_path):
    try:
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
            'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
            'Referer': 'https://www.ebay.com/'
        }
        response = requests.get(url, headers=headers, timeout=30)
        if response.status_code == 200:
            with open(save_path, 'wb') as f:
                f.write(response.content)
            return save_path
    except:
        pass
    return None

def upload_to_supabase_storage(local_path, orden_id, producto_index):
    try:
        filename = f"{orden_id}_prod{producto_index}_{datetime.now().strftime('%Y%m%d%H%M%S')}.jpg"
        with open(local_path, 'rb') as f:
            file_content = f.read()
        upload_url = f"{SUPABASE_URL}/storage/v1/object/compras-ebay/{filename}"
        response = requests.post(
            upload_url,
            headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "image/jpeg",
                "x-upsert": "true"
            },
            data=file_content
        )
        if response.status_code in [200, 201]:
            public_url = f"{SUPABASE_URL}/storage/v1/object/public/compras-ebay/{filename}"
            log("UPLOAD", f"Foto subida: {filename}")
            return public_url
    except Exception as e:
        log("UPLOAD", f"Error: {e}")
    return None

def login_ebay(page):
    log("LOGIN", "Iniciando sesion...")
    try:
        page.goto("https://www.ebay.com/", wait_until="domcontentloaded")
        human_delay("page")
        human_mouse_move(page, 2)
        
        page.goto("https://www.ebay.com/signin", wait_until="domcontentloaded")
        human_delay("page")
        
        if not page.locator("a:has-text('Sign in')").count():
            log("LOGIN", "Sesion activa")
            return True
        
        if COOKIES_FILE.exists():
            try:
                with open(COOKIES_FILE, "r") as f:
                    cookies_data = json.load(f)
                for cookie in cookies_data:
                    if "sameSite" in cookie:
                        del cookie["sameSite"]
                    try:
                        page.context.add_cookies([cookie])
                    except:
                        pass
                page.goto("https://www.ebay.com/")
                human_delay("page")
                if "sign in" not in page.content().lower():
                    log("LOGIN", "Login con cookies exitoso")
                    return True
            except:
                pass
        
        log("LOGIN", "Ingresando credenciales...")
        human_delay("action")
        email_input = page.locator("input[type='email']")
        if email_input.count():
            human_mouse_move(page, 1)
            email_input.click()
            human_delay("action")
            for char in EBAY_EMAIL:
                email_input.type(char)
                time.sleep(random.uniform(0.05, 0.15))
            human_delay("action")
        
        continue_btn = page.locator("button:has-text('Continue')")
        if continue_btn.count():
            continue_btn.click()
            human_delay("action")
        
        password_input = page.locator("input[type='password']")
        if password_input.count():
            human_delay("action")
            human_mouse_move(page, 1)
            password_input.click()
            human_delay("action")
            for char in EBAY_PASSWORD:
                password_input.type(char)
                time.sleep(random.uniform(0.05, 0.2))
            human_delay("action")
        
        signin_btn = page.locator("button:has-text('Sign in')")
        if signin_btn.count():
            signin_btn.click()
            human_delay("page")
        
        try:
            cookies = page.context.cookies()
            with open(COOKIES_FILE, "w") as f:
                json.dump(cookies, f)
        except:
            pass
        
        if "sign in" not in page.content().lower():
            log("LOGIN", "Login exitoso")
            return True
        log("LOGIN", "Login fallido")
        return False
    except Exception as e:
        log("ERR-LOGIN", f"Error: {e}")
        return False

def scrape_purchase_history(page, main_page):
    log("SCRAPE", "Navegando a historial de compras...")
    compras = []
    try:
        page.goto("https://www.ebay.com/order?filter=ALL&sort=-orderPlacedDate", wait_until="domcontentloaded")
        human_delay("page")
        human_mouse_move(page, 3)
        
        page_num = 1
        while page_num <= 10:
            log("SCRAPE", f"Pagina {page_num}...")
            human_delay("action")
            scroll_like_human(page, 600, steps=5)
            human_delay("action")
            
            # NUEVOS SELECTORES - Más robustos
            orders = None
            
            # Intentar selectores específicos de eBay
            selectors_to_try = [
                # Lista principal de órdenes
                ("ul", "li", "li"),
                # Secciones y artículos
                ("section", None, "section"),
                ("article", None, "article"),
                # Cualquier contenedor con clase que contenga 'order'
                (None, "div", "[class*='order']"),
                (None, "div", "[class*='item']"),
                # Contenedores genéricos
                (None, "div", "[class*='card']"),
                (None, "div", "[class*='product']"),
            ]
            
            for container_sel, child_sel, order_class in selectors_to_try:
                try:
                    if container_sel:
                        container = page.locator(container_sel).first
                        if container.count():
                            if child_sel:
                                items = container.locator(child_sel)
                            else:
                                items = container
                        else:
                            continue
                    else:
                        items = page.locator(order_class)
                    
                    count = items.count()
                    if count > 0 and count < 100:  # Sensible - no más de 100 items por página
                        orders = items
                        log("SCRAPE", f"  Selector exitoso: {order_class} ({count} items)")
                        break
                except:
                    continue
            
            # Fallback: buscar cualquier lista
            if not orders or not orders.count():
                # Buscar por texto específico de órdenes
                all_items = page.locator("li")
                if all_items.count() > 0:
                    orders = all_items
                    log("SCRAPE", f"  Usando li genérico ({orders.count()} items)")
            
            count = orders.count() if orders else 0
            log("SCRAPE", f"  Encontradas {count} ordenes")
            
            for i in range(count):
                order = orders.nth(i)
                try:
                    if i % 5 == 0:
                        human_mouse_move(page, 1)
                        scroll_like_human(page, 200, steps=2)
                    
                    # Extraer ID de orden
                    orden_id = None
                    try:
                        order_id_elem = order.locator("span, a, div").filter(has=page.locator("text=/Order|#/i"))
                        if order_id_elem.count():
                            order_id_text = order_id_elem.first.text_content()
                            order_match = re.search(r'#?(\w{8,20})', order_id_text)
                            orden_id = order_match.group(1) if order_match else f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}"
                    except:
                        orden_id = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}"
                    
                    # Intentar obtener link
                    orden_link = order.locator("a").first
                    if orden_link.count():
                        link = orden_link.get_attribute('href')
                        if link and ('order' in link.lower() or 'item' in link.lower()):
                            log("SCRAPE", f"  Entrando a detalle de {orden_id}...")
                            main_page.goto(link, wait_until="domcontentloaded")
                            human_delay("page")
                            
                            datos_detalle = extract_order_details(main_page, orden_id)
                            
                            # Volver a la lista
                            page.goto("https://www.ebay.com/order?filter=ALL&sort=-orderPlacedDate", wait_until="domcontentloaded")
                            human_delay("page")
                            scroll_like_human(page, 600, steps=3)
                            human_delay("action")
                            
                            if datos_detalle:
                                datos_detalle['orden_id'] = orden_id
                                compras.append(datos_detalle)
                            else:
                                compra = extract_data_order(order)
                                if compra:
                                    compra['orden_id'] = orden_id
                                    compras.append(compra)
                        else:
                            compra = extract_data_order(order)
                            if compra:
                                compra['orden_id'] = orden_id
                                compras.append(compra)
                    else:
                        compra = extract_data_order(order)
                        if compra:
                            compra['orden_id'] = orden_id
                            compras.append(compra)
                    
                    human_delay("action")
                except Exception as e:
                    log("WARN", f"Error orden {i}: {e}")
                    continue
            
            next_btn = page.locator("a:has-text('Next'), a[aria-label*='Next']")
            if next_btn.count() and next_btn.is_enabled():
                log("SCRAPE", "  Siguiente pagina...")
                human_mouse_move(page, 2)
                next_btn.click()
                human_delay("page")
                page_num += 1
            else:
                log("SCRAPE", "  No hay mas paginas")
                break
        
        log("SCRAPE", f"Total extraido: {len(compras)} ordenes")
    except Exception as e:
        log("ERR-SCRAPE", f"Error: {e}")
    return compras

def extract_order_details(page, orden_id):
    datos = {
        'productos_json': '[]',
        'trackings_json': '[]',
        'screenshot_detalle': '',
        'detalle_json': '{}'
    }
    
    try:
        productos = []
        # Buscar productos en la página de detalle
        item_selectors = [
            "[class*='item']",
            "[class*='product']",
            "[class*='card']",
            "li",
            "article"
        ]
        
        for sel in item_selectors:
            items = page.locator(sel)
            if items.count() > 0 and items.count() < 50:
                for i in range(items.count()):
                    item = items.nth(i)
                    try:
                        nombre_elem = item.locator("a, h3, h2, span")
                        if nombre_elem.count():
                            nombre = nombre_elem.first.text_content().strip()[:500]
                            if nombre and len(nombre) > 3:
                                productos.append({
                                    'nombre': nombre,
                                    'precio': 0.0,
                                    'imagen_original': '',
                                    'imagen_url': '',
                                    'link': item.locator("a").first.get_attribute('href') or ''
                                })
                    except:
                        pass
                if productos:
                    break
        
        datos['productos_json'] = json.dumps(productos[:10])  # Max 10 productos
        log("DETAIL", f"  {len(productos)} productos encontrados")
        
        # Buscar trackings
        trackings = []
        page_text = page.content()
        tracking_patterns = [
            r'([A-Z]{2}\d{9,20})',  # UPS, FedEx format
            r'(\d{20,30})',  # USPS
            r'([A-Z]\d{9,15}[A-Z])',  # DHL
        ]
        for pattern in tracking_patterns:
            matches = re.findall(pattern, page_text)
            for match in matches:
                if match not in [t['numero'] for t in trackings]:
                    trackings.append({
                        'numero': match,
                        'carrier': 'Detectar',
                        'texto_original': ''
                    })
        
        datos['trackings_json'] = json.dumps(trackings)
        log("DETAIL", f"  {len(trackings)} trackings encontrados")
        
    except Exception as e:
        log("ERR-DETAIL", f"Error extrayendo detalles: {e}")
    
    return datos

def extract_data_order(order_element):
    compra = {}
    try:
        compra['orden_id'] = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}"
        
        try:
            producto_elem = order_element.locator("a, h3, h2, span")
            if producto_elem.count():
                compra['producto'] = producto_elem.first.text_content().strip()[:500]
            else:
                compra['producto'] = "Producto sin nombre"
        except:
            compra['producto'] = "Producto sin nombre"
        
        compra['vendedor'] = "eBay"
        
        try:
            precio_elem = order_element.locator("[class*='price'], [class*='amount'], span")
            if precio_elem.count():
                precio_text = precio_elem.first.text_content()
                precio_match = re.search(r'[\$]?([\d,\.]+)', precio_text)
                compra['total_usd'] = float(precio_match.group(1).replace(',', '')) if precio_match else 0.0
            else:
                compra['total_usd'] = 0.0
        except:
            compra['total_usd'] = 0.0
        
        try:
            link_elem = order_element.locator("a").first
            compra['enlace_item'] = link_elem.get_attribute('href') or ""
        except:
            compra['enlace_item'] = ""
        
        compra['estatus'] = "Procesando"
        compra['tracking'] = "Pendiente"
        compra['fecha'] = datetime.now().strftime("%d/%m/%Y %H:%M:%S")
        compra['productos_json'] = '[]'
        compra['trackings_json'] = '[]'
        compra['screenshot_detalle'] = ''
        compra['detalle_json'] = '{}'
        
    except Exception as e:
        log("WARN", f"Error extrayendo datos: {e}")
        return None
    return compra

def guardar_compra_en_supabase(compra):
    try:
        orden_id = compra.get('orden_id', f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}")
        
        res_check = supabase_select("compras_ebay", filters={"orden_id": orden_id}, select="*")
        
        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                tiene_nexus = existente[0].get('nexus_id') and existente[0].get('nexus_id') != ''
                log("DB", f"  Saltado (ya existe): {compra.get('producto', '')[:40]}... [nexus_id={'si' if tiene_nexus else 'no'}]")
                return False
        
        payload = {
            "orden_id": orden_id,
            "producto": compra.get('producto', ''),
            "vendedor": compra.get('vendedor', ''),
            "total_usd": compra.get('total_usd', 0),
            "estatus": compra.get('estatus', 'Pendiente'),
            "tracking": compra.get('tracking', 'Pendiente'),
            "enlace_item": compra.get('enlace_item', ''),
            "fecha": compra.get('fecha', datetime.now().strftime("%d/%m/%Y %H:%M:%S")),
            "productos_json": compra.get('productos_json', '[]'),
            "trackings_json": compra.get('trackings_json', '[]'),
            "detalle_json": compra.get('detalle_json', '{}')
        }
        
        supabase_upsert("compras_ebay", payload)
        log("DB", f"  Nuevo: {compra.get('producto', '')[:50]}")
        return True
    except Exception as e:
        log("ERR-DB", f"Error: {e}")
        return False

def ejecutar_scraper():
    log("MAIN", "=" * 60)
    log("MAIN", "EBAY SCRAPER v3.5 - FIXED SELECTORS")
    log("MAIN", "=" * 60)
    
    os.makedirs("/app/fotos", exist_ok=True)
    os.makedirs("/app/screenshots", exist_ok=True)
    
    with sync_playwright() as p:
        browser = p.chromium.launch(
            headless=True, 
            args=[
                '--no-sandbox',
                '--disable-dev-shm-usage',
                '--disable-blink-features=AutomationControlled'
            ]
        )
        context = browser.new_context(
            viewport={'width': 1366, 'height': 768},
            user_agent='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
        )
        list_page = context.new_page()
        detail_page = context.new_page()
        
        if not login_ebay(list_page):
            log("MAIN", "Login fallido, abortando")
            list_page.close()
            detail_page.close()
            return
        
        compras = scrape_purchase_history(list_page, detail_page)
        log("MAIN", f"Procesando {len(compras)} compras...")
        
        nuevos = 0
        omitidos = 0
        for i, compra in enumerate(compras):
            producto = compra.get('producto', '')[:50]
            orden_id = compra.get('orden_id', 'N/A')
            log("MAIN", f"[{i+1}/{len(compras)}] {orden_id} - {producto}...")
            if guardar_compra_en_supabase(compra):
                nuevos += 1
            else:
                omitidos += 1
            human_delay("action")
        
        log("MAIN", f"SCRAPING COMPLETADO: {nuevos} nuevos, {omitidos} ya existentes")
        list_page.close()
        detail_page.close()

def inicializar_scheduler():
    log("SCHED", "=" * 60)
    log("SCHED", "SCHEDULER ACTIVO - Ejecucion cada 2 dias")
    log("SCHED", "=" * 60)
    
    ejecutar_scraper()
    schedule.every(48).hours.do(ejecutar_scraper)
    
    log("SCHED", "Proxima ejecucion en 48 horas...")
    while True:
        schedule.run_pending()
        time.sleep(3600)

if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "--daemon":
        inicializar_scheduler()
    else:
        ejecutar_scraper()
