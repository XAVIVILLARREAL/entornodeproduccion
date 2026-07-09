"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  NEXUS ERP - ESTAFETA SCRAPER v2.0                                          ║
║  Conecta directamente a Supabase (sin server.ts ni Google Sheets)           ║
║  Actualizado: 2026-04-28                                                     ║
╚══════════════════════════════════════════════════════════════════════════════╝

FLUJO:
1. Scraping del portal Estafeta Members (usando Playwright)
2. Upsert directo a Supabase tabla 'estafeta_mirror'
3. Match con 'compras_ebay' por tracking (últimos 6-7 dígitos)
4. Sync automático a 'catalogo_inventario' y 'logs_trazabilidad'

CONEXIÓN: https://full-supabase.xtremediagnostics.com
"""

import time
import requests
import json
import os
import schedule
from datetime import datetime
from playwright.sync_api import sync_playwright

# ==========================================
# 🔗 CONFIGURACIÓN SUPABASE (DIRECTO)
# ==========================================
SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

# ==========================================
# 🌐 CONFIGURACIÓN ESTAFETA
# ==========================================
URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA_FINAL = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USUARIO = "javi.rios.acisum@gmail.com"
PASSWORD = "Javier2019"

# ==========================================
# 📁 CONFIGURACIÓN LOCAL
# ==========================================
ARCHIVO_MEMORIA = "/app/ultima_tabla.json"
ARCHIVO_LOG = "/app/estafeta_scraper.log"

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
    """Upsert directo a Supabase - sin pasar por server.ts"""
    url = f"{SUPABASE_URL}/rest/v1/{tabla}"
    response = requests.post(url, headers=supabase_headers(), json=data)
    return response

def supabase_update(tabla, filtros, data):
    """Update directo a Supabase"""
    condiciones = "&".join([f"{k}=eq.{v}" for k, v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{condiciones}"
    response = requests.patch(url, headers=supabase_headers(), json=data)
    return response

def supabase_select(tabla, filtros=None, select="*", limit=100):
    """Select directo a Supabase"""
    params = [f"select={select}", f"limit={limit}"]
    if filtros:
        params.extend([f"{k}=eq.{v}" for k, v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{'&'.join(params)}"
    response = requests.get(url, headers=supabase_headers())
    return response

# ==========================================
# 🔍 HELPERS TRACKING (Últimos 6-7 dígitos)
# ==========================================
def extraer_sufijo_tracking(guia):
    """Extraer últimos 6-7 dígitos para match inteligente"""
    if not guia:
        return ""
    limpia = guia.replace(/[\s\-_]/g, '').upper()
    # Buscar últimos 6-7 dígitos numéricos
    match = limpia.match(r'(\d{6,7})$')
    return match.group(1) if match else limpia

def normalize_status(s):
    """Normalizar estatus de Estafeta al enum de Nexus"""
    if not s:
        return 'COMPRA_USA'
    s = s.upper().replace(/[\s_\-]+/g, '')
    if 'PORREVISAR' in s or 'REVISION' in s:
        return 'ADUANA_REVISION'
    if 'PENDIENTEFACTURA' in s or 'ESPERAFACTURA' in s:
        return 'ADUANA_FACTURA'
    if 'PENDIENTEPAGO' in s or 'FALTAPAGO' in s:
        return 'ADUANA_PAGO'
    if 'ENTREGADO' in s:
        return 'TRANSITO_MX'
    return 'COMPRA_USA'

# ==========================================
# 💾 MEMORIA LOCAL
# ==========================================
def cargar_memoria():
    if os.path.exists(ARCHIVO_MEMORIA):
        try:
            with open(ARCHIVO_MEMORIA, 'r') as f:
                return json.load(f)
        except:
            return []
    return []

def guardar_memoria(datos):
    with open(ARCHIVO_MEMORIA, 'w') as f:
        json.dump(datos, f)

def log(msg):
    """Log a archivo y consola"""
    timestamp = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    linea = f"[{timestamp}] {msg}"
    print(linea)
    try:
        with open(ARCHIVO_LOG, 'a') as f:
            f.write(linea + "\n")
    except:
        pass

# ==========================================
# 🔄 MAIN: TAREA DE SCRAPING
# ==========================================
def tarea_scraping():
    log("=" * 60)
    log("INICIANDO ESTAFETA SCRAPER v2.0")
    datos_nuevos = []
    
    try:
        # 1. Scraping con Playwright
        with sync_playwright() as p:
            args = ['--no-sandbox', '--disable-blink-features=AutomationControlled', '--start-maximized']
            browser = p.chromium.launch(headless=True, args=args)
            context = browser.new_context(
                viewport={'width': 1920, 'height': 1080},
                user_agent='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                ignore_https_errors=True
            )
            page = context.new_page()
            
            log("  Login en Estafeta...")
            page.goto(URL_LOGIN, timeout=60000)
            page.wait_for_selector("input[type='password']", timeout=20000)
            page.fill("input[type='password']", PASSWORD)
            
            inputs = page.query_selector_all("input[type='text'], input[type='email']")
            for i in inputs:
                if i.is_visible() and "buscar" not in (i.get_attribute("placeholder") or "").lower():
                    i.fill(USUARIO)
                    break
            
            page.click("input[type='submit'], button:has-text('Acceder'), button:has-text('Entrar')")
            time.sleep(8)
            
            log("  Saltando a Mis Envios...")
            page.goto(URL_TABLA_FINAL, timeout=60000, wait_until="networkidle")
            
            log("  Leyendo datos completos...")
            try:
                page.wait_for_selector("table", timeout=30000)
                filas_html = page.query_selector_all("table tr")
                for fila in filas_html:
                    celdas = fila.query_selector_all("td")
                    if len(celdas) > 5:
                        pkg = celdas[0].inner_text().strip()
                        guia_usa = celdas[1].inner_text().strip()
                        guia_est = celdas[2].inner_text().strip()
                        dest = celdas[3].inner_text().strip()
                        precio = celdas[4].inner_text().strip()
                        status = celdas[5].inner_text().strip().replace("\n", " ")
                        datos_nuevos.append([pkg, guia_usa, guia_est, dest, precio, status])
            except Exception as e:
                log(f"  No se encontro la tabla: {e}")
            
            browser.close()
        
        if not datos_nuevos:
            log("  Sin datos extraidos. Terminando.")
            return
        
        log(f"  {len(datos_nuevos)} paquetes extraidos.")
        
        # 2. Procesar y hacer upsert a Supabase (DIRECTO)
        procesados = 0
        errores = 0
        
        for d in datos_nuevos:
            try:
                pkg, guia_usa, guia_est, dest, precio, status = d
                estado_nexus = normalize_status(status)
                
                # Upsert a estafeta_mirror
                # Limpiar precio
                precio_val = 0.0
                try:
                    precio_val = float(precio.replace("$", "").replace(",", "").strip())
                except:
                    precio_val = 0.0

                payload_mirror = {
                    "guia_usa": guia_usa,
                    "no_paquete": pkg,
                    "guia_estafeta": guia_est,
                    "destinatario": dest,
                    "precio": precio_val,
                    "estatus": status,
                    "estado_nexus": estado_nexus,
                    "fecha_actualizacion": datetime.now().isoformat(),
                    "fuente": "SCRAPER_AUTO"
                }
                res = supabase_upsert("estafeta_mirror", payload_mirror)
                
                if res.status_code in [200, 201]:
                    log(f"  ✅ Upsert OK: {guia_usa}")
                    
                    # 3. Match con compras_ebay (por tracking)
                    sufijo = extraer_sufijo_tracking(guia_usa)
                    if sufijo and len(sufijo) >= 6:
                        # Buscar compra por sufijo de tracking
                        res_compras = supabase_select("compras_ebay", limit=100)
                        if res_compras.status_code == 200:
                            compras = res_compras.json()
                            for compra in compras:
                                if compra.get('tracking'):
                                    compra_suffix = extraer_sufijo_tracking(compra['tracking'])
                                    if compra_suffix == sufijo:
                                        # Match encontrado! Actualizar trazabilidad
                                        nexus_id = compra.get('nexus_id')
                                        if nexus_id:
                                            log(f"  🔗 Match con nexus_id: {nexus_id}")
                                            
                                            # Upsert log de trazabilidad
                                            log_trazabilidad = {
                                                "nexus_id": nexus_id,
                                                "estado_anterior": compra.get('estado_nexus', 'UNKNOWN'),
                                                "estado_nuevo": estado_nexus,
                                                "origen": "estafeta_scraper",
                                                "notas": f"Estafeta: {status}",
                                                "metadata": {
                                                    "guia_usa": guia_usa,
                                                    "guia_estafeta": guia_est,
                                                    "precio": precio
                                                }
                                            }
                                            supabase_upsert("logs_trazabilidad", log_trazabilidad)
                                        break
                    procesados += 1
                else:
                    log(f"  ❌ Error upsert: {res.status_code} - {res.text}")
                    errores += 1
                    
            except Exception as e:
                log(f"  ❌ Excepcion: {e}")
                errores += 1
        
        log(f"✅ SCRAPING COMPLETADO: {procesados} procesados, {errores} errores")
        guardar_memoria(datos_nuevos)
        
    except Exception as e:
        log(f"ERROR CRITICO: {e}")

# ==========================================
# 🚀 INICIALIZACIÓN
# ==========================================
if __name__ == "__main__":
    horas_de_trabajo = ["08:00", "10:00", "12:00", "14:00", "16:00", "18:00"]
    
    log("=" * 60)
    log("ROBOT INICIADO - ESTAFETA SCRAPER v2.0")
    log(f"Supabase: {SUPABASE_URL}")
    log(f"Horarios: {horas_de_trabajo}")
    log("=" * 60)
    
    # Programar ejecuciones
    for hora in horas_de_trabajo:
        schedule.every().day.at(hora).do(tarea_scraping)
    
    # Ejecución inicial
    log("Ejecutando prueba inicial...")
    tarea_scraping()
    
    # Loop principal
    while True:
        schedule.run_pending()
        time.sleep(60)