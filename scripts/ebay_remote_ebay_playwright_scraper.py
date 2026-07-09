"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  NEXUS ERP - EBAY STEALTH SCRAPER v4.0                                        ║
║  Bot que se loguea como tú y extrae TODO tu historial de compras              ║
║  Anti-detección: undetected_chromedriver + delays human-like                  ║
║  Actualizado: 2026-05-06 (Corregido y mejorado)                               ║
╚══════════════════════════════════════════════════════════════════════════════╝

FLUJO:
1. Login stealth a eBay.com (Cookies persistentes)
2. Navegar a "My eBay > Purchase History"
3. Extraer TODAS las compras (últimos 90 días por defecto)
4. Para cada orden: extraer detalles, tracking, imágenes
5. Capturar comprobante (screenshot de Order Details) → Supabase Storage
6. Descargar imágenes → Supabase Storage
7. Upsert directo a tabla 'compras_ebay2'
8. Match automático con catálogo de inventario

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
SUPABASE_STORAGE_BUCKET = "compras-ebay"

# ==========================================
# 📧 CONFIGURACIÓN EBAY (TU CUENTA)
# ==========================================
EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "javi.rios.acisum@gmail.com")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "20_dic_93")

# ==========================================
# 📁 RUTAS Y ARCHIVOS
# ==========================================
BASE_DIR = Path(__file__).parent
COOKIE_FILE = BASE_DIR / "cookies_ebay.json"
SESSION_FILE = BASE_DIR / "session_ebay.json"
LOG_FILE = BASE_DIR / "logs" / "ebay_stealth.log"
SCREENSHOTS_DIR = BASE_DIR / "screenshots"

# ==========================================
# 📝 LOGGING
# ==========================================
def log(tag, msg):
    """Log a consola y archivo"""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    log_line = f"[{tag}] [{timestamp}] {msg}"
    print(log_line, flush=True)
    
    try:
        LOG_FILE.parent.mkdir(parents=True, exist_ok=True)
        with open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(log_line + "\n")
    except:
        pass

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
# 🖼️ UPLOAD A SUPABASE STORAGE (via API)
# ==========================================
def upload_to_supabase_storage(image_data: str, filename: str, folder: str = "productos") -> str:
    """Sube imagen base64 a Supabase Storage y retorna URL pública"""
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
        log("ERR-STORAGE", f"Error subiendo imagen: {e}")
    
    return ""

def upload_raw_to_supabase_storage(raw_data: bytes, filename: str, folder: str = "comprobantes") -> str:
    """Sube archivo binario (screenshot) a Supabase Storage usando endpoint directo"""
    try:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        hash_name = hashlib.md5(filename.encode()).hexdigest()[:8]
        full_filename = f"{folder}/{timestamp}_{hash_name}_{filename}"
        
        upload_url = f"{SUPABASE_URL}/storage/v1/object/{SUPABASE_STORAGE_BUCKET}/{full_filename}"
        resp = requests.post(
            upload_url,
            headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "image/png",
                "x-upsert": "true"
            },
            data=raw_data
        )
        
        if resp.status_code in [200, 201]:
            public_url = f"{SUPABASE_URL}/storage/v1/object/public/{SUPABASE_STORAGE_BUCKET}/{full_filename}"
            log("IMG", f"✅ Comprobante subido: {public_url[:80]}...")
            return public_url
        else:
            log("ERR-STORAGE", f"Error subiendo comprobante: HTTP {resp.status_code}")
            return ""
    except Exception as e:
        log("ERR-STORAGE", f"Error subiendo comprobante: {e}")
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
        log("LOGIN", "Procediendo con login manual...")
        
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
            code_input = WebDriverWait(driver, 10).until(EC.presence_of_element_located(
                (By.XPATH, "//input[contains(@placeholder, 'code') or contains(@placeholder, 'código')]")
            ))
            if code_input:
                log("LOGIN", "⚠️ 2FA detectado. Ingresa el código manualmente en 60 segundos...")
                time.sleep(60)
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
        driver.get("https://www.ebay.com/mye/buying")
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
        
        # Alternativa: ir directamente al historial de órdenes
        driver.get("https://www.ebay.com/mye/buying?Filter=ALL&sort=-orderPlacedDate")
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
            fecha_match = re.search(r'(\d{1,2}/\d{1,2}/\d{2,4}|\w+ \d{1,2},?\s+\d{4})', fecha_text)
            if fecha_match:
                compra['fecha_compra'] = fecha_match.group(1)
        except:
            compra['fecha_compra'] = datetime.now().strftime("%Y-%m-%d")
        
        # Producto
        try:
            producto_elem = orden_element.find_element(By.XPATH,
                ".//span[contains(@class, 'item-title')] | .//a[contains(@class, 'item-link')]"
            )
            compra['producto'] = producto_elem.text.strip()
        except:
            try:
                producto_elem = orden_element.find_element(By.XPATH, ".//a[contains(@class, 'item')]")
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
            link_elem = orden_element.find_element(By.XPATH, ".//a[contains(@class, 'item')]")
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
            img_elem = orden_element.find_element(By.XPATH, ".//img[contains(@class, 'item') or contains(@class, 'product')]")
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
# 🔍 OBTENER DETALLES DETALLADOS + COMPROBANTE
# ==========================================
def obtener_detalles_orden(driver, orden_url, orden_id):
    """Navega a la página de detalle para extraer tracking, más info, y tomar screenshot del comprobante"""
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
        
        # 🆕 CAPTURAR COMPROBANTE: Screenshot de la página de detalle
        comprobante_url = capturar_comprobante_orden(driver, orden_id)
        if comprobante_url:
            detalles['comprobante_url'] = comprobante_url
            log("IMG", f"  📸 Comprobante capturado para {orden_id}")
        
    except Exception as e:
        log("WARN", f"Error extrayendo detalles de {orden_id}: {e}")
    
    return detalles

def capturar_comprobante_orden(driver, orden_id):
    """Toma screenshot de la página de detalle de la orden y lo sube a Supabase Storage"""
    try:
        log("IMG", f"  Capturando comprobante para orden {orden_id}...")
        
        # Crear directorio temporal si no existe
        SCREENSHOTS_DIR.mkdir(parents=True, exist_ok=True)
        
        # Tomar screenshot
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        screenshot_filename = f"{orden_id}_comprobante_{timestamp}.png"
        screenshot_path = SCREENSHOTS_DIR / screenshot_filename
        
        driver.save_screenshot(str(screenshot_path))
        
        # Leer el screenshot y subirlo
        with open(screenshot_path, "rb") as f:
            screenshot_data = f.read()
        
        # Limpiar archivo temporal
        try:
            screenshot_path.unlink()
        except:
            pass
        
        # Subir a Supabase Storage
        if len(screenshot_data) > 5000:  # Verificar que sea una imagen válida
            filename = f"{orden_id}_comprobante.png"
            url = upload_raw_to_supabase_storage(screenshot_data, filename, "comprobantes")
            return url
        
    except Exception as e:
        log("ERR-IMG", f"Error capturando comprobante para {orden_id}: {e}")
    
    return ""

# ==========================================
# 🖼️ DESCARGAR Y SUBIR IMAGEN DE PRODUCTO
# ==========================================
def descargar_y_subir_imagen(img_url, orden_id, tipo="producto"):
    """Descarga imagen de producto y la sube a Supabase Storage"""
    if not img_url or not img_url.startswith('http'):
        return ""
    
    try:
        log("IMG", f"Descargando imagen de {tipo} para {orden_id}...")
        
        # Descargar imagen
        headers = {
            'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        }
        response = requests.get(img_url, headers=headers, timeout=30)
        
        if response.status_code != 200:
            log("WARN", f"Error descargando imagen: HTTP {response.status_code}")
            return ""
        
        if len(response.content) < 1000:
            log("WARN", f"Imagen demasiado pequeña ({len(response.content)} bytes), probablemente no válida")
            return ""
        
        # Extraer extensión del content-type
        content_type = response.headers.get('content-type', 'image/jpeg')
        ext = content_type.split('/')[-1].split(';')[0]
        if ext not in ['jpg', 'jpeg', 'png', 'gif', 'webp']:
            ext = 'jpg'
        
        filename = f"{orden_id}_{tipo}.{ext}"
        
        # Subir a Supabase Storage
        folder = "productos" if tipo == "producto" else "receipts"
        url = upload_to_supabase_storage_with_raw(response.content, filename, folder)
        
        log("IMG", f"✅ Imagen subida: {url[:60] if url else 'falló'}...")
        return url
        
    except Exception as e:
        log("ERR-IMG", f"Error descargando/subiendo imagen: {e}")
        return ""

def upload_to_supabase_storage_with_raw(raw_data: bytes, filename: str, folder: str = "productos") -> str:
    """Sube archivo binario a Supabase Storage usando endpoint REST directo"""
    try:
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
        hash_name = hashlib.md5(filename.encode()).hexdigest()[:8]
        full_filename = f"{folder}/{timestamp}_{hash_name}_{filename}"
        
        upload_url = f"{SUPABASE_URL}/storage/v1/object/{SUPABASE_STORAGE_BUCKET}/{full_filename}"
        resp = requests.post(
            upload_url,
            headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "image/jpeg",
                "x-upsert": "true"
            },
            data=raw_data
        )
        
        if resp.status_code in [200, 201]:
            return f"{SUPABASE_URL}/storage/v1/object/public/{SUPABASE_STORAGE_BUCKET}/{full_filename}"
    except Exception as e:
        log("ERR-STORAGE", f"Error subiendo imagen raw: {e}")
    
    return ""

def procesar_foto_recibo(img_url, orden_id):
    """Procesa y sube foto de recibo si existe una URL de imagen"""
    if not img_url or img_url == "Error Img":
        return None
    try:
        headers = {"User-Agent": "Mozilla/5.0", "Referer": "https://www.ebay.com/"}
        response = requests.get(img_url, headers=headers, timeout=30)
        if response.status_code == 200 and len(response.content) > 1000:
            filename = f"{orden_id}_recibo.jpg"
            upload_url = f"{SUPABASE_URL}/storage/v1/object/compras-ebay/{filename}"
            resp = requests.post(upload_url, headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "image/jpeg",
                "x-upsert": "true"
            }, data=response.content)
            if resp.status_code in [200, 201]:
                return f"{SUPABASE_URL}/storage/v1/object/public/compras-ebay/{filename}"
    except:
        pass
    return None

# ==========================================
# 🔄 MATCH CON CATÁLOGO
# ==========================================
def parse_producto(titulo):
    """Analiza el título del producto para extraer tipo, marca, specs"""
    result = {"tipo": None, "marca": None, "modelo": None, "procesador": None, "ram": None, "disco": None, "categoria": None}
    tl = titulo.lower()
    if any(w in tl for w in ["laptop", "notebook", "portatil"]):
        result["tipo"] = "laptop"
    elif any(w in tl for w in ["desktop", "pc", "torre", "all-in-one"]):
        result["tipo"] = "desktop"
    elif any(w in tl for w in ["cpu", "procesador", "ryzen", "intel"]):
        result["tipo"] = "componente"; result["categoria"] = "cpu"
    elif any(w in tl for w in ["ram", "memoria", "ddr4", "ddr5"]):
        result["tipo"] = "componente"; result["categoria"] = "ram"
    elif any(w in tl for w in ["ssd", "hdd", "nvme", "disco"]):
        result["tipo"] = "componente"; result["categoria"] = "storage"
    elif any(w in tl for w in ["gpu", "grafica", "rtx", "gtx"]):
        result["tipo"] = "componente"; result["categoria"] = "gpu"
    marcas = ["dell", "hp", "lenovo", "asus", "acer", "apple", "macbook", "msi"]
    for m in marcas:
        if m in tl:
            result["marca"] = m.title()
            break
    if "i9" in tl: result["procesador"] = "Intel i9"
    elif "i7" in tl: result["procesador"] = "Intel i7"
    elif "i5" in tl: result["procesador"] = "Intel i5"
    elif "i3" in tl: result["procesador"] = "Intel i3"
    elif "ryzen 9" in tl or "r9" in tl: result["procesador"] = "AMD Ryzen 9"
    elif "ryzen 7" in tl or "r7" in tl: result["procesador"] = "AMD Ryzen 7"
    elif "ryzen 5" in tl or "r5" in tl: result["procesador"] = "AMD Ryzen 5"
    m = re.search(r"(\d{1,2})\s*gb", tl)
    if m: result["ram"] = m.group(1) + "GB"
    m = re.search(r"(\d)\s*tb", tl)
    if m and "tb" in tl: result["disco"] = m.group(1) + "TB"
    else:
        m = re.search(r"(\d{3,4})\s*(gb|g)", tl)
        if m and ("ssd" in tl or "nvme" in tl): result["disco"] = m.group(1) + "GB SSD"
    return result

def mejorado_match(nombre, catalogo):
    """Busca el mejor match en el catálogo usando parsing avanzado"""
    parsed = parse_producto(nombre)
    pl = nombre.lower()
    best, best_score = None, 0
    for item in catalogo:
        il = item.get("producto_servicio", "").lower()
        score = 0
        if parsed.get("tipo") and parsed["tipo"] in il: score += 30
        if parsed.get("marca") and parsed["marca"].lower() in il: score += 25
        if parsed.get("procesador") and parsed["procesador"].lower() in il: score += 20
        if parsed.get("ram") and parsed["ram"].lower() in il: score += 15
        common = set(pl.split()) & set(il.split())
        score += (len(common) / max(len(set(pl.split())), 1)) * 10
        if score > best_score and score >= 25:
            best_score = score
            best = item
    return best, parsed

def match_con_catalogo(producto_nombre):
    """Busca match en el catálogo de inventario"""
    try:
        res = supabase_select("catalogo_inventario",
            filtros={"status": "eq.active"},
            select="producto_servicio, nexus_id"
        )
        
        if res.status_code != 200:
            return None
        
        catalogo = res.json()
        
        producto_lower = producto_nombre.lower()
        keywords = set(producto_lower.split())
        
        best_match = None
        best_score = 0
        
        for item in catalogo:
            item_nombre = item.get('producto_servicio', '').lower()
            item_keywords = set(item_nombre.split())
            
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
# 💾 GUARDAR EN SUPABASE
# ==========================================
def guardar_compra_en_supabase(compra):
    """Guarda o actualiza una compra en Supabase"""
    try:
        orden_id = compra.get('orden_id', '')
        
        # Generar orden_id si no existe
        if not orden_id:
            orden_id = f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}-{random.randint(1000, 9999)}"
            compra['orden_id'] = orden_id
        
        log("DB", f"Guardando compra {orden_id}: {compra.get('producto', 'N/A')[:60]}...")
        
        # Match con catálogo
        cat_match = match_con_catalogo(compra.get('producto', ''))
        
        # Preparar datos para upsert
        data = {
            "orden_id": orden_id,
            "producto": compra.get('producto', ''),
            "vendedor": compra.get('vendedor', ''),
            "total_usd": compra.get('total_usd', 0.0),
            "fecha_compra": compra.get('fecha_compra', ''),
            "estado": mapear_estado(compra.get('estado', '')),
            "enlace_item": compra.get('enlace_item', ''),
            "imagen_producto_url": compra.get('imagen_producto_url', ''),
            "tracking": compra.get('tracking', ''),
            "carrier": compra.get('carrier', ''),
            "fecha_envio": compra.get('fecha_envio', ''),
            "comprobante_url": compra.get('comprobante_url', ''),
            "direccion_envio": compra.get('direccion_envio', ''),
            "imagen_url": compra.get('imagen_url', ''),
            "recibo_url": compra.get('recibo_url', ''),
            "requiere_firma": compra.get('requiere_firma', False),
            "nexus_id": cat_match.get('nexus_id') if cat_match else None,
            "catalogo_match": cat_match.get('producto_servicio') if cat_match else None,
            "updated_at": datetime.now().isoformat()
        }
        
        # Upsert a compras_ebay2
        res = supabase_upsert("compras_ebay2", data)
        
        if res.status_code in [200, 201]:
            log("DB", f"✅ Compra {orden_id} guardada exitosamente" + 
                (f" → Match: {cat_match['producto_servicio'][:40]}" if cat_match else ""))
        else:
            log("ERR-DB", f"Error guardando compra {orden_id}: HTTP {res.status_code}")
            # Intentar con el endpoint de compatibilidad v1
            res2 = requests.post(
                f"{SUPABASE_URL}/rest/v1/compras_ebay2",
                headers=supabase_headers(),
                json=data
            )
            if res2.status_code in [200, 201]:
                log("DB", f"✅ Compra {orden_id} guardada (v1 fallback)")
        
    except Exception as e:
        log("ERR-DB", f"Error guardando compra: {e}")

# ==========================================
# 🚀 ORQUESTADOR PRINCIPAL
# ==========================================
def procesar_todas_compras():
    """Flujo principal: login → scrape → detalles → guardar"""
    driver = None
    
    try:
        log("INICIO", "=" * 60)
        log("INICIO", "🚀 INICIANDO BOT DE EBAY v4.0")
        log("INICIO", f"⏰ {datetime.now().isoformat()}")
        log("INICIO", "=" * 60)
        
        # Configurar Chrome anti-detección
        options = uc.ChromeOptions()
        options.add_argument("--no-sandbox")
        options.add_argument("--disable-dev-shm-usage")
        options.add_argument("--disable-blink-features=AutomationControlled")
        options.add_argument("--window-size=1280,900")
        options.add_argument("--user-agent=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0.0.0 Safari/537.36")
        
        # Directorio de datos para persistencia de cookies
        user_data_dir = BASE_DIR / "chrome_data"
        options.add_argument(f"--user-data-dir={user_data_dir}")
        
        # Inicializar driver
        log("DRIVER", "Iniciando Chrome anti-detección...")
        driver = uc.Chrome(options=options)
        
        # 1. LOGIN
        if not login_ebay(driver):
            log("ERR", "Login falló, abortando ejecución")
            return
        
        # 2. SCRAPE HISTORIAL
        compras = scrape_purchase_history(driver)
        
        if not compras:
            log("WARN", "No se encontraron compras, verificando si hay sesión activa...")
            return
        
        # 3. OBTENER DETALLES DE CADA ORDEN
        log("PROCESO", f"Procesando {len(compras)} órdenes para detalles...")
        
        for compra in compras:
            try:
                enlace = compra.get('enlace_item', '')
                orden_id = compra.get('orden_id', '')
                
                if enlace and orden_id:
                    # Construir URL de detalle: myebay → OrderDetails
                    detalles_url = f"https://www.ebay.com/mye/myebay/orderdetails?orderId={orden_id}"
                    
                    log("PROCESO", f"Obteniendo detalles de {orden_id}: {compra.get('producto', 'N/A')[:50]}...")
                    detalles = obtener_detalles_orden(driver, detalles_url, orden_id)
                    
                    # Merge de datos
                    compra.update(detalles)
                
                # Procesar imagen si hay URL
                if compra.get('imagen_producto_url'):
                    img_url = descargar_y_subir_imagen(compra['imagen_producto_url'], orden_id, "producto")
                    if img_url:
                        compra['imagen_url'] = img_url
                
            except Exception as e:
                log("WARN", f"Error procesando detalles de {orden_id}: {e}")
                continue
        
        # 4. GUARDAR EN SUPABASE
        total_guardadas = 0
        for compra in compras:
            try:
                guardar_compra_en_supabase(compra)
                total_guardadas += 1
                human_delay(0.5, 1.0)
            except Exception as e:
                log("ERR", f"Error guardando {compra.get('orden_id')}: {e}")
        
        log("FIN", "=" * 60)
        log("FIN", f"✅ EJECUCIÓN COMPLETADA: {total_guardadas}/{len(compras)} compras guardadas")
        log("FIN", f"⏰ Finalizado: {datetime.now().isoformat()}")
        log("FIN", "=" * 60)
        
    except Exception as e:
        log("ERR-CRIT", f"Error crítico en ejecución: {e}")
        import traceback
        log("ERR-TRACE", traceback.format_exc())
    
    finally:
        if driver:
            try:
                driver.quit()
                log("DRIVER", "Chrome cerrado correctamente")
            except:
                pass

# ==========================================
# ⏱️ SCHEDULER CADA 48 HORAS
# ==========================================
def run_scheduler():
    """Ejecuta el bot cada 48 horas"""
    log("SCHEDULER", "⏰ Configurando ejecución cada 48 horas")
    
    # Programar cada 48 horas
    schedule.every(48).hours.do(procesar_todas_compras)
    
    # Ejecutar inmediatamente la primera vez
    log("SCHEDULER", "🚀 Primera ejecución inmediata...")
    procesar_todas_compras()
    
    # Mantener el scheduler corriendo
    log("SCHEDULER", "Scheduler iniciado. Próxima ejecución en 48 horas.")
    while True:
        schedule.run_pending()
        time.sleep(60)  # Verificar cada minuto

# ==========================================
# 📡 PING DE SALUD (para monitoreo)
# ==========================================
def health_ping():
    """Envía un ping de salud a Supabase para monitoreo"""
    try:
        res = supabase_rpc("log_event", {
            "event": "ebay_scraper_health",
            "data": {"status": "running", "timestamp": datetime.now().isoformat()}
        })
        log("HEALTH", f"Ping enviado: {res.status_code}")
    except Exception as e:
        log("WARN", f"Error enviando health ping: {e}")

# ==========================================
# 🎮 PUNTO DE ENTRADA
# ==========================================
if __name__ == "__main__":
    import sys
    
    log("BOOT", "Ebay Stealth Scraper v4.0 iniciando...")
    
    if len(sys.argv) > 1 and sys.argv[1] == "--once":
        # Ejecución única
        log("BOOT", "Modo: ejecución única (--once)")
        procesar_todas_compras()
    elif len(sys.argv) > 1 and sys.argv[1] == "--now":
        # Ejecución inmediata sin scheduler
        log("BOOT", "Modo: ejecución inmediata (--now)")
        procesar_todas_compras()
    else:
        # Scheduler cada 48 horas
        log("BOOT", "Modo: scheduler cada 48 horas")
        log("BOOT", "Flags disponibles: --once (una vez), --now (inmediato)")
        run_scheduler()
