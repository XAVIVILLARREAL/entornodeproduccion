import time, re, json
import requests
from datetime import datetime
from playwright.sync_api import sync_playwright

URL = "https://full-supabase.xtremediagnostics.com"
KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjIwOTM1NDEyNjl9.ru0dohD7q8CszirK2BPrMOF7E-R-RDw7la4RbBl6vk8"

URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USER = "javi.rios.acisum@gmail.com"
PASS = "Javier2019"
TARGET_GUIA = "1ZW8X8690374391459"

def log(m):
    print(f"[{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] {m}", flush=True)

def hdr():
    return {
        "apikey": KEY,
        "Authorization": f"Bearer {KEY}",
        "Content-Type": "application/json",
        "Prefer": "resolution=merge-duplicates"
    }

log("Iniciando busqueda forzada sin networkidle...")
try:
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        page = browser.new_page()
        
        log("Accediendo a login...")
        page.goto(URL_LOGIN, timeout=60000)
        page.fill("input[type=password]", PASS)
        for i in page.query_selector_all("input[type=text]"):
            if i.is_visible(): i.fill(USER); break
        page.click("input[type=submit]")
        
        time.sleep(5)
        log("Cargando tabla...")
        page.goto(URL_TABLA, timeout=60000)
        time.sleep(5)
        
        # Search
        log("Llenando busqueda...")
        try:
            search_input = page.query_selector("input[type='text']")
            if search_input:
                search_input.fill(TARGET_GUIA)
                page.keyboard.press("Enter")
                time.sleep(5)
        except Exception as e:
            log(f"No se pudo buscar: {e}")
            
        rows = page.query_selector_all("table tr")
        log(f"Filas detectadas: {len(rows)}")
        for r in rows:
            cols = r.query_selector_all("td")
            if len(cols) >= 6 and TARGET_GUIA in cols[1].inner_text():
                estatus = cols[5].inner_text().strip().replace("\n", " ")
                log(f"Encontrado: {TARGET_GUIA} - {estatus}")
                link = cols[5].query_selector("a")
                if link:
                    log("Accediendo a detalles...")
                    link.click()
                    time.sleep(5)
                    text = page.inner_text("body")
                    
                    cantidad_productos = None
                    
                    # Logic from main_v4.py
                    lines = text.split("\n")
                    in_items = False
                    qty = 0
                    for l in lines:
                        lu = l.upper()
                        if "CANTIDAD\t" in lu or "CANTIDAD " in lu:
                            in_items = True
                            continue
                        if in_items:
                            if "Total costo" in l or "Costos" in l or "Handling" in l:
                                break
                            parts = l.split("\t")
                            if len(parts) > 0 and parts[0].strip().isdigit():
                                qty += int(parts[0].strip())
                    if qty > 0:
                        cantidad_productos = qty
                        log(f"CANTIDAD EXTRAIDA EXITOSAMENTE: {cantidad_productos}")
                        
                        # Guardar en DB
                        payload = {
                            "guia_usa": TARGET_GUIA,
                            "cantidad_productos": cantidad_productos,
                            "updated_at": datetime.now().isoformat()
                        }
                        r = requests.post(f"{URL}/estafeta_mirror", headers=hdr(), json=payload)
                        log(f"DB Update status: {r.status_code}")
                    else:
                        log("No se pudo extraer la cantidad de los detalles.")
                        log(f"Primeras 200 letras del body: {text[:200]}")
                else:
                    log("No hay link 'a' en la fila. Buscando span...")
                    span = cols[5].query_selector("span[onclick]")
                    if span:
                        log("Span onClick encontrado. Haciendo click...")
                        span.click()
                        time.sleep(5)
                        text = page.inner_text("body")
                        lines = text.split("\n")
                        in_items = False
                        qty = 0
                        for l in lines:
                            lu = l.upper()
                            if "CANTIDAD\t" in lu or "CANTIDAD " in lu:
                                in_items = True
                                continue
                            if in_items:
                                if "Total costo" in l or "Costos" in l or "Handling" in l:
                                    break
                                parts = l.split("\t")
                                if len(parts) > 0 and parts[0].strip().isdigit():
                                    qty += int(parts[0].strip())
                        if qty > 0:
                            cantidad_productos = qty
                            log(f"CANTIDAD EXTRAIDA (SPAN) EXITOSAMENTE: {cantidad_productos}")
                        else:
                            log("Fallo span.")
                    else:
                        log("No hay link ni span interactivo.")
                break
        else:
            log("No se encontro la guia en la tabla actual.")
        browser.close()
except Exception as e:
    log(f"Error fatal: {e}")
