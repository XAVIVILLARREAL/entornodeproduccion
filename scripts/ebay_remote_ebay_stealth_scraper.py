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

# Selenium con anti-detección
import undetected_chromedriver as uc
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from selenium.common.exceptions import TimeoutException, NoSuchElementException

# ==========================================
# 🔗 CONFIGURACIÓN SUPABASE
# ==========================================
SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# ==========================================
# 📧 CONFIGURACIÓN EBAY (TU CUENTA)
# ==========================================
EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "tu_email@ejemplo.com")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "tu_password")

# ==========================================
# 📁 RUTAS Y ARCHIVOS
# ==========================================
BASE_DIR = Path(__file__).parent.parent
COOKIE_FILE = BASE_DIR / "cookies_ebay.json"
SESSION_FILE = BASE_DIR / "session_ebay.json"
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
    """Upsert directo a Supabase"""
    url = f"{SUPABASE_URL}/rest/v1/{tabla}"
    response = requests.post(url, headers=supabase_headers(), json=data)
    return response

def supabase_update(tabla, filtros, data):
    """Update directo a Supabase"""
    condiciones = "&".join([f"{k}=eq.{v}" for k, v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{condiciones}"
    response = requests.patch(url, headers=supabase_headers(), json=data)
    return response

def supabase_select(tabla, filtros=None, select="*", limit=100, order=None):
    """Select directo a Supabase"""
    params = [f"select={select}", f"limit={limit}"]
    if filtros:
        params.extend([f"{k}=eq.{v}" for k, v in filtros.items()])
    if order:
        params.append(f"order={order}")
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{'&'.join(params)}"
    response = requests.get(url, headers=supabase_headers())
    return response

def supabase_rpc(funcion, params):
    """Llamar función RPC de Supabase"""
    url = f"{SUPABASE_URL}/rest/v1/rpc/{funcion}"
    response = requests.post(url, headers=supabase_headers(), json=params)
    return response

# ==========================================
# 🖼️ UPLOAD A SUPABASE STORAGE
# ==========================================
def upload_to_supabase_storage(image_data: str, filename: str, folder: str = "receipts") -> str:
    """Sube imagen base64 a Supabase Storage y retorna URL pública"""
    try:
        # Generar nombre único basado en timestamp + hash
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        hash_name = hashlib.md5(filename.encode()).hexdigest()[:8]
        full_filename = f"{folder}/{timestamp}_{hash_name}_{filename}"
        
        # Endpoint del storage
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
        log("ERR-STORAGE", f"Error subiendo imagen: {e}")
    
    return ""

# ==========================================
# 🔍 HELPERS DE SCRAPING
# ==========================================
def human_delay(min_sec=1.5, max_sec=4.0):
    """Delay aleatorio para simular comportamiento humano"""
    time.sleep(random.uniform(min_sec, max_sec))

def scroll_slowly(driver, pixels=300):
    """Scroll gradual para parecer humano"""
    driver.execute_script(f"window.scrollBy(0, {pixels});")
    time.sleep(random.uniform(0.5, 1.5))

def random_mouse_move(driver):
    """Simular movimiento de mouse"""
    try:
        # Mover el mouse a una posición aleatoria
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
def login_ebay(driver):
    """Login a eBay con manejo de 2FA y CAPTCHA"""
    log("LOGIN", "Iniciando sesión en eBay...")
    
    try:
        # Ir a eBay
        driver.get("https://www.ebay.com/signin")
        human_delay(3, 5)
        
        # Verificar si ya está logueado (cookies válidas)
        driver.get("https://www.ebay.com/")
        human_delay(2, 3)
        
        # Buscar indicador de login exitoso
        try:
            signin_link = driver.find_elements(By.XPATH, "//a[contains(text(), 'Sign in')]")
            if signin_link:
                log("LOGIN", "No hay sesión activa, procediendo con login...")
            else:
                log("LOGIN", "Sesión activa detectada (ya estaba logueado)")
                return True
        except:
            pass
        
        # Intentar cargar cookies guardadas primero
        if COOKIE_FILE.exists():
            log("LOGIN", "Cargando cookies guardadas...")
            driver.get("https://www.ebay.com/")
            human_delay(2, 3)
            
            try:
                with open(COOKIE_FILE, "r") as f:
                    cookies_data = json.load(f)
                    for cookie in cookies_data:
                        if "sameSite" in cookie and cookie["sameSite"] not in ["Strict", "Lax", "None"]:
                            cookie["sameSite"] = "Lax"
                        try:
                            driver.add_cookie(cookie)
                        except:
                            pass
                
                driver.get("https://www.ebay.com/")
                human_delay(2, 3)
                
                # Verificar si el login funcionó con cookies
                page_text = driver.page_source.lower()
                if "sign in" not in page_text or "signin" not in driver.current_url:
                    log("LOGIN", "✅ Login exitoso con cookies guardadas")
                    return True
            except Exception as e:
                log("WARN", f"Error cargando cookies: {e}")
        
        # Login manual si no hay cookies
        log("LOGIN", "Solicitando credenciales...")
        
        # Buscar campo de email
        wait = WebDriverWait(driver, 15)
        email_input = wait.until(EC.presence_of_element_located(
            (By.XPATH, "//input[@type='email' or @id='userid' or contains(@placeholder, 'email')]")
        ))
        
        email_input.clear()
        for char in EBAY_EMAIL:
            email_input.send_keys(char)
            time.sleep(random.uniform(0.05, 0.15))
        
        human_delay(0.5, 1)
        
        # Clic en Continuar o siguiente
        continue_btn = driver.find_element(By.XPATH, 
            "//button[@type='submit' or contains(text(), 'Continue') or contains(text(), 'Siguiente')]"
        )
        continue_btn.click()
        human_delay(2, 4)
        
        # Ahora la contraseña
        password_input = wait.until(EC.presence_of_element_located(
            (By.XPATH, "//input[@type='password' or @id='pass' or contains(@placeholder, 'password')]")
        ))
        
        password_input.clear()
        for char in EBAY_PASSWORD:
            password_input.send_keys(char)
            time.sleep(random.uniform(0.05, 0.15))
        
        human_delay(0.5, 1)
        
        # Clic en Sign in
        signin_btn = driver.find_element(By.XPATH,
            "//button[@type='submit' and (contains(text(), 'Sign in') or contains(text(), 'Iniciar'))]"
        )
        signin_btn.click()
        human_delay(3, 5)
        
        # Manejar 2FA si lo hay
        try:
            # Buscar campo de código 2FA
            code_input = wait.until(EC.presence_of_element_located(
                (By.XPATH, "//input[contains(@placeholder, 'code') or contains(@placeholder, 'código')]", 10)
            ))
            if code_input:
                log("LOGIN", "⚠️ 2FA detectado. Ingresa el código manualmente en 60 segundos...")
                time.sleep(60)  # Esperar a que el usuario ingrese el código
        except:
            pass  # No hay 2FA
        
        # Guardar cookies para próxima vez
        log("LOGIN", "Guardando cookies...")
        try:
            cookies = driver.get_cookies()
            with open(COOKIE_FILE, "w") as f:
                json.dump(cookies, f)
            log("LOGIN", "Cookies guardadas exitosamente")
        except Exception as e:
            log("WARN", f"Error guardando cookies: {e}")
        
        # Verificar login exitoso
        driver.get("https://www.ebay.com/myaccount")
        human_delay(2, 3)
        
        page_text = driver.page_source.lower()
        if "sign in" not in page_text and "signin" not in driver.current_url:
            log("LOGIN", "✅ Login exitoso")
            return True
        else:
            log("LOGIN", "❌ Login falló")
            return False
            
    except Exception as e:
        log("ERR-LOGIN", f"Error en login: {e}")
        return False

# ==========================================
# 📦 SCRAPING HISTORIAL DE COMPRAS
# ==========================================
def scrape_purchase_history(driver):
    """Extrae todas las compras del historial de eBay"""
    log("SCRAPE", "Navegando a Historial de Compras...")
    
    compras = []
    
    try:
        # Ir al historial de compras
        driver.get("https://www.ebay.com/my阿里巴巴/buying")
        human_delay(3, 5)
        
        # Buscar enlace a "Purchase History" (historial completo)
        try:
            history_link = driver.find_element(By.XPATH, 
                "//a[contains(@href, 'OrderDetails') or contains(text(), 'Purchase history')]"
            )
            history_link.click()
            human_delay(3, 5)
        except:
            pass
        
        # Alternativa: ir directamente
        driver.get("https://www.ebay.com/my阿里巴巴/order? Filter=ALL&sort=-orderPlacedDate")
        human_delay(3, 5)
        
        # Paginar hasta obtener todas las compras (últimos 90 días)
        page_num = 1
        max_pages = 20  # Limitar a 20 páginas para evitar detección
        
        while page_num <= max_pages:
            log("SCRAPE", f"Extrayendo página {page_num}...")
            
            human_delay(2, 4)
            scroll_slowly(driver, 400)
            human_delay(1, 2)
            
            # Buscar cards de órdenes
            ordenes = driver.find_elements(By.XPATH, 
                "//div[contains(@class, 'order-item') or contains(@class, 'order-card') or contains(@data-test-id, 'order')]"
            )
            
            if not ordenes:
                # Intentar selectores alternativos
                ordenes = driver.find_elements(By.XPATH,
                    "//li[contains(@class, 'item-info') or contains(@class, 'order-item')]"
                )
            
            log("SCRAPE", f"Encontradas {len(ordenes)} órdenes en esta página")
            
            for orden in ordenes:
                try:
                    compra = extraer_datos_orden(orden, driver)
                    if compra:
                        compras.append(compra)
                except Exception as e:
                    log("WARN", f"Error extrayendo orden: {e}")
                    continue
            
            # Ir a siguiente página
            try:
                next_btn = driver.find_element(By.XPATH,
                    "//a[contains(text(), 'Next') or contains(text(), 'Siguiente') or contains(@aria-label, 'Next')]"
                )
                if next_btn.is_enabled():
                    next_btn.click()
                    human_delay(2, 4)
                    page_num += 1
                else:
                    break
            except:
                log("SCRAPE", "No hay más páginas")
                break
        
        log("SCRAPE", f"✅ Total de órdenes extraídas: {len(compras)}")
        
    except Exception as e:
        log("ERR-SCRAPE", f"Error scraping historial: {e}")
    
    return compras

def extraer_datos_orden(orden_element, driver):
    """Extrae todos los datos de una orden individual"""
    compra = {}
    
    try:
        # ID de orden
        try:
            orden_id_elem = orden_element.find_element(By.XPATH, ".//span[contains(@class, 'order-id') or contains(text(), 'Order')]")
            orden_id_text = orden_id_elem.text
            orden_match = re.search(r'#?(\d{8,12})', orden_id_text)
            if orden_match:
                compra['orden_id'] = orden_match.group(1)
            else:
                compra['orden_id'] = orden_id_text
        except:
            compra['orden_id'] = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}-{random.randint(1000, 9999)}"
        
        # Fecha de compra
        try:
            fecha_elem = orden_element.find_element(By.XPATH, 
                ".//span[contains(@class, 'date') or contains(text(), 'Purchased') or contains(text(), 'Bought')]"
            )
            fecha_text = fecha_elem.text
            # Parsear fecha
            fecha_match = re.search(r'(\d{1,2}/\d{1,2}/\d{2,4}|\w+ \d{1,2},?\s+\d{4})', fecha_text)
            if fecha_match:
                compra['fecha_compra'] = fecha_match.group(1)
        except:
            compra['fecha_compra'] = datetime.now().strftime("%Y-%m-%d")
        
        # Producto
        try:
            producto_elem = orden_element.find_element(By.XPATH,
                ".//span[contains(@class, 'item-title') or .//a[contains(@class, 'item-link')]]"
            )
            compra['producto'] = producto_elem.text.strip()
        except:
            try:
                producto_elem = orden_element.find_element(By.XPATH, ".//a[@class*='item']")
                compra['producto'] = producto_elem.text.strip()
            except:
                compra['producto'] = "Producto sin nombre"
        
        # Vendedor
        try:
            vendedor_elem = orden_element.find_element(By.XPATH,
                ".//span[contains(@class, 'seller') or contains(text(), 'Sold by')]"
            )
            vendedor_text = vendedor_elem.text.replace("Sold by", "").strip()
            compra['vendedor'] = vendedor_text
        except:
            compra['vendedor'] = "Desconocido"
        
        # Precio total
        try:
            precio_elem = orden_element.find_element(By.XPATH,
                ".//span[contains(@class, 'amount') or contains(@class, 'price')]"
            )
            precio_text = precio_elem.text
            precio_match = re.search(r'[\$]?([\d,]+\.?\d*)', precio_text)
            if precio_match:
                compra['total_usd'] = float(precio_match.group(1).replace(',', ''))
        except:
            compra['total_usd'] = 0.0
        
        # Enlace al item
        try:
            link_elem = orden_element.find_element(By.XPATH, ".//a[@class*='item']")
            compra['enlace_item'] = link_elem.get_attribute('href')
        except:
            compra['enlace_item'] = ""
        
        # Estado de la orden
        try:
            estado_elem = orden_element.find_element(By.XPATH,
                ".//span[contains(@class, 'status') or contains(@class, 'order-status')]"
            )
            compra['estado'] = estado_elem.text.strip()
        except:
            compra['estado'] = "Unknown"
        
        # Imagen del producto (thumbnail)
        try:
            img_elem = orden_element.find_element(By.XPATH, ".//img[@class*='item' or @class*='product']")
            img_src = img_elem.get_attribute('src')
            compra['imagen_producto_url'] = img_src
        except:
            compra['imagen_producto_url'] = ""
        
        # Guardar timestamp de extracción
        compra['extraido_el'] = datetime.now().isoformat()
        
    except Exception as e:
        log("WARN", f"Error extrayendo datos de orden: {e}")
        return None
    
    return compra

# ==========================================
# 🔍 OBTENER DETALLES DETALLADOS
# ==========================================
def obtener_detalles_orden(driver, orden_url, orden_id):
    """Navega a la página de detalle para extraer tracking y más info"""
    detalles = {}
    
    try:
        driver.get(orden_url)
        human_delay(3, 5)
        
        # Scroll para cargar todo
        scroll_slowly(driver, 500)
        human_delay(1, 2)
        scroll_slowly(driver, 500)
        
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
        
        # Descargar imagen del producto en alta resolución
        try:
            # Buscar imagen más grande
            img_elem = driver.find_element(By.XPATH, "//img[@class='ux-image-magnify__image']")
            img_url = img_elem.get_attribute('src')
            if img_url and img_url.startswith('http'):
                detalles['imagen_producto_url'] = img_url
        except:
            pass
        
        # Verificar si requiere firma
        if 'signature' in body_text.lower():
            detalles['requiere_firma'] = True
        
        # Verificar dirección de entrega
        try:
            address_elem = driver.find_element(By.XPATH, 
                "//div[contains(@class, 'address') or contains(text(), 'Ship to')]"
            )
            detalles['direccion_envio'] = address_elem.text.strip()
        except:
            pass
        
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
# 💾 GUARDAR EN SUPABASE
# ==========================================
def guardar_compra_en_supabase(compra):
    """Guarda o actualiza una compra en Supabase"""
    try:
        orden_id = compra.get('orden_id')
        
        # Generar fecha_unix para orden_id si no existe
        if not orden_id:
            orden_id = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}-{random.randint(1000, 9999)}"
        
        # Generar fecha_timestamp para nexus_id
        fecha_timestamp = datetime.now().strftime('%Y%m%d%H%M%S')
        nexus_id = f"{fecha_timestamp}-{random.randint(1000, 9999)}"
        
        # Preparar payload
        payload = {
            "orden_id": orden_id,
            "producto": compra.get('producto', ''),
            "vendedor": compra.get('vendedor', ''),
            "total_usd": compra.get('total_usd', 0),
            "enlace_item": compra.get('enlace_item', ''),
            "estatus": mapear_estado(compra.get('estado', '')),
            "tracking": compra.get('tracking', 'Pendiente'),
            "carrier": compra.get('carrier', ''),
            "fecha_compra": compra.get('fecha_compra', ''),
            "fecha_entrega": compra.get('fecha_envio', ''),
            "nexus_id": nexus_id,
            "extraido_el": datetime.now().isoformat(),
            "fuente": "ebay_stealth_scraper"
        }
        
        # Verificar si ya existe
        res_check = supabase_select("compras_ebay2", 
            filtros={"orden_id": orden_id},
            select="nexus_id"
        )
        
        if res_check.status_code == 200:
            existente = res_check.json()
            if existente and len(existente) > 0:
                # Update en vez de insert
                log("DB", f"Orden {orden_id} ya existe, actualizando...")
                res = supabase_update("compras_ebay2", {"orden_id": orden_id}, payload)
            else:
                # Nueva orden
                res = supabase_upsert("compras_ebay2", payload)
        else:
            res = supabase_upsert("compras_ebay2", payload)
        
        if res.status_code in [200, 201]:
            log("DB", f"✅ Guardado {orden_id}: {compra.get('producto', '')[:50]}")
            return True
        else:
            log("ERR-DB", f"Error guardando {orden_id}: {res.status_code}")
            return False
            
    except Exception as e:
        log("ERR-DB", f"Error guardando compra: {e}")
        return False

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

# ==========================================
# 🚀 MAIN: EJECUTAR SCRAPER
# ==========================================
def ejecutar_scraper():
    """Función principal del scraper"""
    log("MAIN", "=" * 60)
    log("MAIN", "INICIANDO EBAY STEALTH SCRAPER v3.0")
    log("MAIN", "=" * 60)
    
    opciones = uc.ChromeOptions()
    opciones.add_argument('--headless=new')
    opciones.add_argument('--no-sandbox')
    opciones.add_argument('--disable-dev-shm-usage')
    opciones.add_argument('--disable-blink-features=AutomationControlled')
    opciones.add_argument('--window-size=1920,1080')
    opciones.add_argument('--disable-web-security')
    opciones.add_argument('--disable-features=IsolateOrigins,site-per-process')
    
    driver = None
    
    try:
        log("MAIN", "Iniciando navegador Chrome...")
        driver = uc.Chrome(options=opciones, executable_path="/ms-playwright/chromium-1217/chrome-linux64/chrome")
        
        # Login
        if not login_ebay(driver):
            log("MAIN", "❌ Login falló. Abortando scraping.")
            return
        
        # Obtener historial de compras
        compras = scrape_purchase_history(driver)
        
        log("MAIN", f"Procesando {len(compras)} compras...")
        
        for i, compra in enumerate(compras):
            try:
                log("MAIN", f"[{i+1}/{len(compras)}] Procesando: {compra.get('producto', '')[:40]}...")
                
                # Obtener detalles adicionales si hay URL
                if compra.get('enlace_item'):
                    detalles = obtener_detalles_orden(driver, compra['enlace_item'], compra.get('orden_id'))
                    compra.update(detalles)
                    
                    # Descargar y subir imagen
                    if compra.get('imagen_producto_url'):
                        img_url = descargar_y_subir_imagen(
                            compra['imagen_producto_url'],
                            compra.get('orden_id', f"ORD_{i}"),
                            "producto"
                        )
                        if img_url:
                            compra['imagen_producto_subida'] = img_url
                
                # Match con catálogo
                match = match_con_catalogo(compra.get('producto', ''))
                if match:
                    compra['catalogo_match'] = match.get('nexus_id')
                    log("MAIN", f"  📦 Match con catálogo: {match.get('producto_servicio')}")
                
                # Guardar en Supabase
                guardar_compra_en_supabase(compra)
                
                # Delay entre órdenes (human-like)
                human_delay(3, 7)
                
            except Exception as e:
                log("ERR", f"Error procesando orden {i}: {e}")
                continue
        
        log("MAIN", "=" * 60)
        log("MAIN", f"✅ SCRAPING COMPLETADO: {len(compras)} órdenes procesadas")
        log("MAIN", "=" * 60)
        
        # Log de trazabilidad
        log_trazabilidad = {
            "nexus_id": f"SCRAPE-{datetime.now().strftime('%Y%m%d%H%M%S')}",
            "de": "system",
            "a": "compras_ebay",
            "usuario": "ebay_stealth_scraper",
            "notas": f"Se sincronizaron {len(compras)} órdenes del historial de eBay",
            "app_origen": "ebay_stealth_scraper"
        }
        supabase_upsert("logs_trazabilidad", log_trazabilidad)
        
    except Exception as e:
        log("ERR-MAIN", f"Error en scraping principal: {e}")
        
    finally:
        if driver:
            try:
                driver.quit()
            except:
                pass

# ==========================================
# ⏰ SCHEDULER (Ejecutar cada 6 horas)
# ==========================================
def iniciar_scheduler():
    """Inicia el scheduler para ejecución periódica"""
    log("SCHED", "Configurando scheduler...")
    
    # Ejecutar inmediatamente al iniciar
    ejecutar_scraper()
    
    # Luego cada 6 horas
    schedule.every(6).hours.do(ejecutar_scraper)
    
    # También ejecutar diariamente a las 8am
    schedule.every().day.at("08:00").do(ejecutar_scraper)
    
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