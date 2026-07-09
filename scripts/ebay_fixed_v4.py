"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  NEXUS ERP - EBAY SCRAPER v4.0 (FIXED)                                  ║
║  Usa Playwright en vez de undetected_chromedriver                          ║
║  Actualizado: 2026-05-01                                                 ║
╚══════════════════════════════════════════════════════════════════════════════╝

CONEXIÓN: https://full-supabase.xtremediagnostics.com
TABLA: compras_ebay2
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

# Playwright para scraping
from playwright.sync_api import sync_playwright

# ==========================================
# 🔗 CONFIGURACIÓN SUPABASE
# ==========================================
SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"
SUPABASE_TABLE = "compras_ebay2"

# ==========================================
# 📧 CONFIGURACIÓN EBAY (TU CUENTA)
# ==========================================
EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "")

# ==========================================
# 📁 RUTAS Y ARCHIVOS
# ==========================================
BASE_DIR = Path(__file__).parent
LOG_FILE = BASE_DIR / "logs" / "ebay_v4.log"

# ==========================================
# 🔧 HELPERS SUPABASE
# ==========================================
def supabase_headers():
    return {
        "apikey": SUPABASE_KEY,
        "Authorization": f"Bearer {SUPABASE_KEY}",
        "Content-Type": "application/json",
        "Prefer": "return=representation"
    }

def supabase_upsert(tabla, data):
    url = f"{SUPABASE_URL}/rest/v1/{tabla}"
    response = requests.post(url, headers=supabase_headers(), json=data)
    return response

def supabase_select(tabla, filtros=None, select="*", limit=100):
    params = [f"select={select}", f"limit={limit}"]
    if filtros:
        params.extend([f"{k}=eq.{v}" for k, v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{'&'.join(params)}"
    response = requests.get(url, headers=supabase_headers())
    return response

# ==========================================
# 📋 LOGGING
# ==========================================
def log(tag, msg):
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    log_line = f"[{tag}] [{timestamp}] {msg}"
    print(log_line, flush=True)
    try:
        LOG_FILE.parent.mkdir(exist_ok=True)
        with open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(log_line + "\n")
    except:
        pass

# ==========================================
# 🤖 HELPERS DE BROWSER
# ==========================================
def human_delay(min_sec=2.0, max_sec=5.0):
    time.sleep(random.uniform(min_sec, max_sec))

# ==========================================
# 🔐 LOGIN A EBAY
# ==========================================
def login_ebay(page):
    """Login a eBay usando Playwright"""
    log("LOGIN", "Iniciando sesión en eBay...")
    
    try:
        # Ir a eBay
        page.goto("https://www.ebay.com/signin", wait_until="networkidle")
        human_delay(3, 5)
        
        # Si ya está logueado, detectar
        if "signin" not in page.url.lower():
            log("LOGIN", "Ya hay sesión activa")
            return True
        
        # Llenar email
        log("LOGIN", "Ingresando email...")
        page.fill("input[name='userid']", EBAY_EMAIL)
        human_delay(1, 2)
        page.click("button[type='submit']#sgnBtn")
        human_delay(2, 4)
        
        # Llenar password
        log("LOGIN", "Ingresando password...")
        page.fill("input[name='pass']", EBAY_PASSWORD)
        human_delay(1, 2)
        page.click("button[type='submit']#sgnBtn")
        human_delay(3, 6)
        
        log("LOGIN", "✅ Sesión iniciada")
        return True
        
    except Exception as e:
        log("ERR-LOGIN", f"Error en login: {e}")
        return False

# ==========================================
# 🔍 EXTRAER HISTORIAL DE COMPRAS
# ==========================================
def scrape_purchase_history(page):
    """Extrae historial de compras usando Playwright"""
    compras = []
    
    try:
        log("SCRAPE", "Navegando a Historial de Compras...")
        
        # Ir directamente al historial (URL CORRECTA)
        page.goto("https://www.ebay.com/mye/rps?filter=ALL&sort=-orderPlacedDate", wait_until="networkidle")
        human_delay(3, 5)
        
        # Alternativa: ir a My eBay > Purchase History
        page.goto("https://www.ebay.com/my/buying/purchase_history", wait_until="networkidle")
        human_delay(3, 5)
        
        page_num = 1
        max_pages = 5
        
        while page_num <= max_pages:
            log("SCRAPE", f"Página {page_num}...")
            
            human_delay(2, 4)
            page.evaluate("window.scrollBy(0, 400)")
            human_delay(1, 2)
            
            # Buscar órdenes con múltiples selectores
            ordenes = page.query_selector_all(
                "div[data-test-id='order-card'], "
                "li.order-item, "
                "div.order-item, "
                "section[data-test-id='order-card'], "
                "div[class*='order-item'], "
                "li[class*='item-info']"
            )
            
            log("SCRAPE", f"Encontradas {len(ordenes)} órdenes")
            
            if not ordenes:
                # Tomar screenshot para debug
                page.screenshot(path=str(BASE_DIR / "debug" / f"page_{page_num}.png"))
                log("SCRAPE", f"Screenshot guardado: debug/page_{page_num}.png")
                
                # Guardar HTML para analizar
                with open(BASE_DIR / "debug" / f"html_{page_num}.html", "w") as f:
                    f.write(page.content())
                
                break
            
            for orden in ordenes:
                try:
                    compra = extraer_datos_orden(orden, page)
                    if compra:
                        compras.append(compra)
                except Exception as e:
                    log("WARN", f"Error orden: {e}")
                    continue
            
            # Ir a siguiente página
            try:
                next_btn = page.query_selector(
                    "a[data-test-id='pagination-next'], "
                    "a[aria-label='go to next page'], "
                    "a:has-text('Next')"
                )
                
                if next_btn and next_btn.is_enabled():
                    next_btn.click()
                    human_delay(2, 4)
                    page_num += 1
                else:
                    break
            except:
                break
        
        log("SCRAPE", f"✅ Total: {len(compras)} órdenes")
        
    except Exception as e:
        log("ERR-SCRAPE", f"Error: {e}")
    
    return compras

# ==========================================
# 📦 EXTRAER DATOS DE ORDEN
# ==========================================
def extraer_datos_orden(orden_element, page):
    """Extrae datos de una orden"""
    compra = {}
    
    try:
        # Buscar ID de orden
        order_id_elem = orden_element.query_selector(
            "span[data-test-id='order-id'], "
            "span[class*='order-id'], "
            "a[href*='/order/']"
        )
        if order_id_elem:
            compra['orden_id'] = order_id_elem.inner_text().strip()
        
        # Buscar nombre de producto
        producto_elem = orden_element.query_selector(
            "span[data-test-id='item-title'], "
            "div[class*='item-title'], "
            "a[data-test-id='item-description']"
        )
        if producto_elem:
            compra['producto'] = producto_elem.inner_text().strip()
        
        # Buscar precio
        precio_elem = orden_element.query_selector(
            "span[data-test-id='amount'], "
            "span[class*='price'], "
            "span[class*='amount']"
        )
        if precio_elem:
            texto = precio_elem.inner_text()
            match = re.search(r'[\d,]+\.?\d*', texto.replace(',', ''))
            if match:
                compra['total_usd'] = float(match.group().replace(',', ''))
        
        # Buscar fecha
        fecha_elem = orden_element.query_selector(
            "span[data-test-id='order-date'], "
            "span[class*='date']"
        )
        if fecha_elem:
            compra['fecha'] = fecha_elem.inner_text().strip()
        
        # Buscar vendedor
        vendedor_elem = orden_element.query_selector(
            "span[data-test-id='seller-name'], "
            "span[class*='seller']"
        )
        if vendedor_elem:
            compra['vendedor'] = vendedor_elem.inner_text().strip()
        
        # Buscar estatus
        estatus_elem = orden_element.query_selector(
            "span[data-test-id='status'], "
            "span[class*='status']"
        )
        if estatus_elem:
            compra['estatus'] = estatus_elem.inner_text().strip()
        
        # Buscar tracking
        tracking_elem = orden_element.query_selector(
            "span[data-test-id='tracking'], "
            "a[href*='tracking']"
        )
        if tracking_elem:
            texto = tracking_elem.inner_text()
            match = re.search(r'[\d\w]{10,}', texto)
            if match:
                compra['tracking'] = match.group()
        
        # Link al item
        link_elem = orden_element.query_selector("a[href*='/itm/']")
        if link_elem:
            href = link_elem.get_attribute('href')
            compra['enlace_item'] = href.split('?')[0] if href else ''
        
    except Exception as e:
        log("WARN", f"Error extrayendo datos: {e}")
    
    return compra if compra.get('orden_id') else None

# ==========================================
# 💾 GUARDAR EN SUPABASE
# ==========================================
def guardar_compra_en_supabase(compra):
    """Guarda compra en compras_ebay2"""
    try:
        orden_id = compra.get('orden_id', f"ORD-{datetime.now().strftime('%Y%m%d%H%M%S')}")
        
        payload = {
            "orden_id": orden_id,
            "producto": compra.get('producto', ''),
            "vendedor": compra.get('vendedor', ''),
            "total_usd": compra.get('total_usd', 0),
            "unitario_usd": compra.get('total_usd', 0),
            "enlace_item": compra.get('enlace_item', ''),
            "estatus": compra.get('estatus', 'Pendiente'),
            "tracking": compra.get('tracking', 'Pendiente'),
            "fecha": compra.get('fecha', datetime.now().strftime('%d/%m/%Y %H:%M:%S')),
            "metodo_pago": compra.get('metodo_pago', ''),
            "productos_json": json.dumps([{"nombre": compra.get('producto', ''), "precio_usd": compra.get('total_usd', 0)}]),
            "trackings_json": json.dumps([{"numero": compra.get('tracking', ''), "carrier": "Estafeta"}]),
            "detalle_json": json.dumps({})
        }
        
        res = supabase_upsert(SUPABASE_TABLE, payload)
        
        if res.status_code in [200, 201]:
            log("DB", f"✅ Guardado: {orden_id}")
            return True
        else:
            log("ERR-DB", f"Error: {res.status_code} - {res.text[:100]}")
            return False
            
    except Exception as e:
        log("ERR-DB", f"Error: {e}")
        return False

# ==========================================
# 🚀 MAIN
# ==========================================
def ejecutar_scraper():
    """Ejecuta el scraper una vez"""
    log("MAIN", "=" * 60)
    log("MAIN", "INICIANDO EBAY SCRAPER v4.0 (Playwright)")
    log("MAIN", "=" * 60)
    
    if not EBAY_EMAIL or not EBAY_PASSWORD:
        log("MAIN", "❌ Faltan credenciales EBAY_EMAIL / EBAY_PASSWORD")
        return
    
    try:
        with sync_playwright() as p:
            log("MAIN", "Iniciando navegador...")
            
            # Lanzar browser
            browser = p.chromium.launch(headless=True)
            context = browser.new_context(
                viewport={"width": 1920, "height": 1080},
                user_agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
            )
            page = context.new_page()
            
            # Login
            if not login_ebay(page):
                log("MAIN", "❌ Login falló")
                browser.close()
                return
            
            # Obtener historial
            compras = scrape_purchase_history(page)
            
            log("MAIN", f"Procesando {len(compras)} compras...")
            
            for i, compra in enumerate(compras):
                try:
                    log("MAIN", f"[{i+1}/{len(compras)}] {compra.get('producto', '')[:40]}...")
                    guardar_compra_en_supabase(compra)
                    human_delay(1, 3)
                except Exception as e:
                    log("WARN", f"Error: {e}")
            
            browser.close()
            
            log("MAIN", "=" * 60)
            log("MAIN", f"✅ COMPLETADO: {len(compras)} órdenes procesadas")
            log("MAIN", "=" * 60)
            
    except Exception as e:
        log("ERR-MAIN", f"Error: {e}")

# ==========================================
# 🎯 ENTRY POINT
# ==========================================
if __name__ == "__main__":
    import sys
    if "--once" in sys.argv:
        ejecutar_scraper()
    else:
        log("SCHED", "Ejecutando cada 48 horas")
        schedule.every(48).hours.do(ejecutar_scraper)
        while True:
            schedule.run_pending()
            time.sleep(60)