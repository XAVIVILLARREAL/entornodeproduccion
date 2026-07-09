import time, re, schedule, json
import requests
from datetime import datetime
from playwright.sync_api import sync_playwright

URL = "https://full-supabase.xtremediagnostics.com"
KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjIwOTM1NDEyNjl9.ru0dohD7q8CszirK2BPrMOF7E-R-RDw7la4RbBl6vk8"

URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USER = "javi.rios.acisum@gmail.com"
PASS = "Javier2019"

def log(m):
    print(f"[{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] {m}", flush=True)

def hdr():
    return {
        "apikey": KEY,
        "Authorization": f"Bearer {KEY}",
        "Content-Type": "application/json",
        "Prefer": "resolution=merge-duplicates"
    }

def upsert(d):
    try:
        log(f"Upserting to Supabase: {d['guia_usa']}")
        r = requests.post(f"{URL}/estafeta_mirror", headers=hdr(), json=d)
        if r.status_code not in [200, 201, 204]:
            log(f"FALLA UPSERT: {d['guia_usa']} ({r.status_code}) -> {r.text}")
        return r
    except Exception as e:
        log(f"Upsert error: {e}")
        return None

def run_scraper():
    log("Iniciando Estafeta Scraper v4.6 (Qty Parse Fix)")
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            context = browser.new_context(user_agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) Safari/537.36")
            page = context.new_page()
            
            log("Accediendo a login...")
            page.goto(URL_LOGIN, timeout=60000)
            page.fill("input[type=password]", PASS)
            for i in page.query_selector_all("input[type=text]"):
                if i.is_visible(): i.fill(USER); break
            page.click("input[type=submit]")
            
            log("Cargando tabla de envios...")
            page.goto(URL_TABLA, timeout=60000, wait_until="networkidle")
            
            page.wait_for_selector("table tr")
            rows = page.query_selector_all("table tr")
            num_rows = len(rows)
            log(f"Filas detectadas: {num_rows}")
            
            scraped_data = []
            
            for i in range(1, num_rows):
                try:
                    rows = page.query_selector_all("table tr")
                    if i >= len(rows): break
                    
                    cols = rows[i].query_selector_all("td")
                    if len(cols) < 6: continue
                    
                    num_paquete = cols[0].inner_text().strip()
                    guia = cols[1].inner_text().strip()
                    if not guia or len(guia) < 5: continue
                    
                    estatus = cols[5].inner_text().strip().replace("\n", " ")
                    log(f"[{i}/{num_rows-1}] Procesando: {guia} (#{num_paquete}) - {estatus}")
                    
                    fecha_raw = cols[4].inner_text().strip()
                    precio = None
                    if "Entregado a Estafeta" in estatus and "$" in fecha_raw:
                        try: precio = float(fecha_raw.replace("$", "").replace(",", ""))
                        except: pass
                    
                    cantidad_productos = None
                    if "factura" in estatus.lower():
                        log("  Accediendo a detalles para extraer cantidad...")
                        link = cols[5].query_selector("a")
                        if link:
                            try:
                                link.click()
                                page.wait_for_load_state("networkidle", timeout=15000)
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
                                    log(f"  Cantidad extraida: {cantidad_productos}")
                                page.goto(URL_TABLA, wait_until="networkidle")
                            except Exception as e:
                                log(f"  Error en detalles: {e}")
                                page.goto(URL_TABLA, wait_until="networkidle")
                    
                    item_data = {
                        "guia_usa": guia,
                        "numero_paquete": num_paquete,
                        "estatus": estatus,
                        "fecha": fecha_raw,
                        "precio": precio,
                        "cantidad_productos": cantidad_productos,
                        "detalles": f"{cols[2].inner_text().strip()} | {cols[3].inner_text().strip()}",
                        "confirmacion": "SI",
                        "updated_at": datetime.now().isoformat()
                    }
                    scraped_data.append(item_data)
                except Exception as e:
                    log(f"Error procesando fila {i}: {e}")
            
            browser.close()
            
        if scraped_data:
            log(f"Sincronizando {len(scraped_data)} paquetes...")
            for item in scraped_data:
                upsert(item)
            log("Sincronizacion FINALIZADA.")
        else:
            log("No se extrajeron datos.")
            
    except Exception as e:
        log(f"Falla critica: {e}")

if __name__ == "__main__":
    run_scraper()
    schedule.every(2).hours.do(run_scraper)
    while True:
        schedule.run_pending()
        time.sleep(60)
