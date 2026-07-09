"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  NEXUS ERP - EBAY SCRAPER v2.0                                              ║
║  Conecta directamente a Supabase (sin Google Sheets ni Apps Script)          ║
║  Actualizado: 2026-04-28                                                     ║
╚══════════════════════════════════════════════════════════════════════════════╝

FLUJO:
1. Scraping de eBay.com (usando undetected_chromedriver)
2. Extrae tracking number de la página del pedido
3. Upsert directo a Supabase tabla 'compras_ebay'
4. Screenshot guardado en Drive (opcional)
5. Genera recibo PNG (HCTI) y guarda en Drive

CONEXIÓN: https://full-supabase.xtremediagnostics.com
"""

import time
import random
import os
import json
import re
import base64
import requests
import schedule
from datetime import datetime
from datetime import timedelta
import undetected_chromedriver as uc
from selenium.webdriver.common.by import By
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC

# ==========================================
# 🔗 CONFIGURACIÓN SUPABASE (DIRECTO)
# ==========================================
SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# ==========================================
# 🖼️ CONFIGURACIÓN HCTI (Receipt PNG)
# ==========================================
HCTI_USER_ID = "01KGVMDXZFFBN93Y8JPA2T2XM2"
HCTI_API_KEY = "019c3746-f7ef-714a-990f-fa1e272fea5c"

# ==========================================
# 📁 CONFIGURACIÓN GOOGLE DRIVE (Opcional)
# ==========================================
DRIVE_FOLDER_ID = "1jFu_xqC9Jp1rvD1M81_jgvX91zHCUOvp"
COOKIE_FILE = "/app/cookies.json"

# ==========================================
# 📊 CONFIGURACIÓN EBAY
# ==========================================
EBAY_CHECK_INTERVAL = 600  # 10 minutos
HORAS_ESTAFETA = [10, 13, 18]  # Solo 3 veces al día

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
# 🔍 HELPERS TRACKING
# ==========================================
def extraer_tracking_ebay(driver):
    """Extraer número de tracking de la página de eBay"""
    tracking = "Pendiente"
    try:
        # Buscar por etiqueta "Número"
        labels = driver.find_elements(By.XPATH, "//*[text()='Número' or contains(text(), 'Número:')]")
        for label in labels:
            try:
                texto_bloque = label.find_element(By.XPATH, "..").text.strip()
                match = re.search(r'(\d{10,}|1Z[A-Z0-9]{15,})', texto_bloque, re.I)
                if match:
                    tracking = match.group(1)
                    break
            except:
                pass
        
        # Fallback: búsqueda global en el body
        if tracking == "Pendiente":
            body_text = driver.find_element(By.TAG_NAME, "body").text
            match_global = re.search(r'(\d{12,24}|1Z[A-Z0-9]{15,})', body_text, re.I)
            if match_global:
                tracking = match_global.group(1)
    except Exception as e:
        log("WARN", f"Error extrayendo tracking: {e}")
    return tracking

# ==========================================
# 🖼️ GENERAR RECEIPT PNG (HCTI)
# ==========================================
def generar_receipt_png(html_content, filename):
    """Generar imagen PNG del receipt usando HtmlCssToImage"""
    try:
        payload = {
            "html": html_content,
            "css": "",
            "google_fonts": "Roboto",
            "viewport_width": 400
        }
        options = {
            "method": "post",
            "contentType": "application/json",
            "headers": {
                "Authorization": "Basic " + base64.b64encode(f"{HCTI_USER_ID}:{HCTI_API_KEY}".encode()).decode()
            },
            "payload": json.dumps(payload)
        }
        response = requests.post('https://hcti.io/v1/image', options=options)
        if response.status_code == 200:
            json_response = response.json()
            return json_response.get('url')
    except Exception as e:
        log("ERR-HCTI", str(e))
    return None

# ==========================================
# 🔄 HELPERS ESTAFETA (Rastreo público)
# ==========================================
def rastrear_estafeta(driver, guia):
    """Rastrear guía en el portal público de Estafeta"""
    try:
        driver.get("https://www.estafeta.com/rastrear-envio")
        time.sleep(5)
        
        # Ingresar guía
        wait = WebDriverWait(driver, 10)
        input_box = wait.until(EC.visibility_of_element_located(
            (By.XPATH, "//input[contains(@placeholder, 'guía') or contains(@id, 'txtSearch')]")
        ))
        input_box.clear()
        input_box.send_keys(guia)
        
        # Clic en rastrear
        btn = driver.find_element(By.XPATH, "//button[contains(text(), 'Rastrear') or contains(@id, 'btnSearch')]")
        driver.execute_script("arguments[0].click();", btn)
        time.sleep(6)
        
        # Manejar popup "Continuar" si existe
        try:
            btn_cont = driver.find_elements(By.XPATH, "//button[contains(text(), 'Continuar')]")
            if btn_cont:
                driver.execute_script("arguments[0].click();", btn_cont[0])
                time.sleep(3)
        except:
            pass
        
        # Scroll
        driver.execute_script("window.scrollBy(0, 500);")
        time.sleep(2)
        
        # Extraer estatus
        cuerpo = driver.find_element(By.TAG_NAME, "body").text.upper()
        estatus = "EN TRANSITO"
        if "ENTREGADO" in cuerpo:
            estatus = "ENTREGADO"
        elif "REPARTO" in cuerpo:
            estatus = "EN REPARTO"
        
        # Extraer historial
        historial = "Sin detalles disponibles"
        selectores = ["//div[contains(@class, 'timeline')]", "//div[contains(@class, 'history')]", "//table"]
        for sel in selectores:
            elems = driver.find_elements(By.XPATH, sel)
            if elems and len(elems[0].text) > 20:
                historial = elems[0].text.replace("\n", " | ")
                break
        
        return estatus, historial
    except Exception as e:
        log("WARN", f"Error rastreo {guia}: {e}")
        return "ERROR", str(e)

# ==========================================
# 💾 LOGGING
# ==========================================
def log(tag, msg):
    """Log a consola"""
    print(f"[{tag}] [{datetime.now().strftime('%H:%M:%S')}] {msg}", flush=True)

# ==========================================
# 🔐 INYECTAR SESIÓN EBAY (Cookies)
# ==========================================
def inyectar_login_ebay(driver):
    """Inyectar cookies de sesión de eBay"""
    if not os.path.exists(COOKIE_FILE):
        log("EBAY", "No hay cookies guardadas. Sesión limpia.")
        return
    try:
        driver.get("https://www.ebay.com/404")
        time.sleep(2)
        with open(COOKIE_FILE, 'r') as f:
            cookies = json.load(f)
            for c in cookies:
                if 'sameSite' in c and c['sameSite'] not in ["Strict", "Lax", "None"]:
                    c['sameSite'] = "Lax"
                try:
                    driver.add_cookie(c)
                except:
                    pass
        driver.get("https://www.ebay.com")
        log("EBAY", "Sesión inyectada.")
    except Exception as e:
        log("WARN", f"Error inyectando cookies: {e}")

# ==========================================
# 🔄 MAIN: PROCESAR EBAY
# ==========================================
def procesar_ebay(driver):
    """Revisar órdenes pendientes y extraer tracking"""
    log("EBAY", "Revisando tareas pendientes...")
    
    try:
        # 1. Buscar órdenes sin tracking o con "Pendiente"
        res = supabase_select(
            "compras_ebay",
            filtros={"estatus": "eq.Pendiente"},
            select="nexus_id,orden_id,producto,enlace_item,tracking",
            limit=50
        )
        
        if res.status_code != 200:
            log("ERR", f"Error consultando Supabase: {res.status_code}")
            return
        
        compras = res.json()
        if not compras or len(compras) == 0:
            log("EBAY", "No hay órdenes pendientes por procesar.")
            return
        
        log("EBAY", f"Encontradas {len(compras)} órdenes pendientes.")
        
        procesados = 0
        for compra in compras:
            try:
                nexus_id = compra.get('nexus_id')
                orden_id = compra.get('orden_id')
                enlace_item = compra.get('enlace_item')
                
                if not enlace_item or len(enlace_item) < 5:
                    log("EBAY", f"Sin link para {orden_id}, saltando.")
                    continue
                
                log("EBAY", f"Procesando {orden_id} ({nexus_id})...")
                
                # Ir a la página del pedido
                driver.get(enlace_item)
                time.sleep(random.uniform(8, 12))
                
                # Scroll estable
                driver.execute_script("window.scrollBy(0, 225);")
                time.sleep(3)
                
                # Extraer tracking
                tracking = extraer_tracking_ebay(driver)
                
                # Generar screenshot (base64)
                screenshot_base64 = driver.get_screenshot_as_base64()
                
                # Enviar datos a Supabase
                updates = {
                    "tracking": tracking,
                    "estatus": "Procesado" if tracking != "Pendiente" else "Pendiente",
                    "foto_tracking": f"data:image/png;base64,{screenshot_base64}",
                    "updated_at": datetime.now().isoformat()
                }
                
                res_upd = supabase_update("compras_ebay", {"nexus_id": nexus_id}, updates)
                
                if res_upd.status_code in [200, 204]:
                    log("EBAY", f"✅ Actualizado {orden_id}: {tracking}")
                    
                    # Si tiene tracking, hacer log de trazabilidad
                    if tracking != "Pendiente":
                        log_trazabilidad = {
                            "nexus_id": nexus_id,
                            "estado_anterior": "Pendiente",
                            "estado_nuevo": "PROCESADO",
                            "origen": "ebay_scraper_v2",
                            "notas": f"Tracking extraído: {tracking}",
                            "metadata": {"orden_id": orden_id}
                        }
                        supabase_upsert("logs_trazabilidad", log_trazabilidad)
                    
                    procesados += 1
                else:
                    log("ERR", f"Error actualizando {orden_id}: {res_upd.status_code}")
                
                time.sleep(2)
                
            except Exception as e:
                log("ERR-EBAY", f"Error procesando {compra.get('orden_id')}: {e}")
        
        log("EBAY", f"Procesamiento completado: {procesados} órdenes actualizadas.")
        
    except Exception as e:
        log("ERR-EBAY-GLOBAL", str(e))

# ==========================================
# 🔄 MAIN: RASTREO ESTAFETA (Programado)
# ==========================================
ultima_hora_estafeta = -1

def sincronizar_estafeta(driver):
    """Rastrear guías de Estafeta en portal público"""
    global ultima_hora_estafeta
    
    h = datetime.now().hour
    if h not in HORAS_ESTAFETA or h == ultima_hora_estafeta:
        return
    
    log("ESTAFETA", "Iniciando ciclo de rastreo...")
    ultima_hora_estafeta = h
    
    try:
        # Buscar guías de Estafeta pendientes
        res = supabase_select(
            "compras_ebay",
            filtros={"estatus": "eq.Entregado USA"},
            select="nexus_id,orden_id,guia_estafeta",
            limit=50
        )
        
        if res.status_code != 200:
            return
        
        compras = res.json()
        
        for compra in compras:
            guia = compra.get('guia_estafeta')
            if not guia or len(guia) < 10:
                continue
            
            log("RASTREO", f"Consultando: {guia}")
            estatus, historial = rastrear_estafeta(driver, guia)
            
            # Actualizar en Supabase si hay cambio
            if estatus != "ERROR":
                res_upd = supabase_update("compras_ebay", {"nexus_id": compra['nexus_id']}, {
                    "estatus_estafeta": estatus,
                    "historial_estafeta": historial,
                    "updated_at": datetime.now().isoformat()
                })
                log("RASTREO", f"✅ {guia}: {estatus}")
            
            time.sleep(2)
        
        log("ESTAFETA", "Ciclo de rastreo completado.")
        
    except Exception as e:
        log("ERR-ESTAFETA", str(e))

# ==========================================
# 🚀 INICIALIZACIÓN
# ==========================================
if __name__ == "__main__":
    log("BOOT", "Nexus ERP - eBay Scraper v2.0")
    log("INFO", f"Supabase: {SUPABASE_URL}")
    log("INFO", f"Intervalo eBay: {EBAY_CHECK_INTERVAL}s")
    log("INFO", f"Horarios Estafeta: {HORAS_ESTAFETA}")
    
    options = uc.ChromeOptions()
    options.add_argument('--headless=new')
    options.add_argument('--no-sandbox')
    options.add_argument('--disable-dev-shm-usage')
    options.add_argument('--window-size=1920,1080')
    
    try:
        driver = uc.Chrome(options=options)
        inyectar_login_ebay(driver)
        
        # Loop principal
        while True:
            try:
                # Procesar órdenes eBay
                procesar_ebay(driver)
                
                # Rastrear Estafeta (según horario)
                sincronizar_estafeta(driver)
                
                time.sleep(EBAY_CHECK_INTERVAL)
                
            except Exception as e:
                log("LOOP-ERR", str(e))
                time.sleep(60)
                
    except Exception as e:
        log("FATAL", str(e))
        if 'driver' in dir():
            driver.quit()