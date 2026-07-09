# Corregido error de Unterminated String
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
    return { "apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json", "Prefer": "resolution=merge-duplicates" }

def upsert(d):
    try:
        r = requests.post(f"{URL}/rest/v1/estafeta_mirror", headers=hdr(), json=d)
        if r.status_code not in [200, 201, 204]:
            log(f"  -> FALLA UPSERT: {d.get('guia_usa','N/A')} ({r.status_code}) - {r.text}")
        return r
    except Exception as e:
        log(f"Upsert error: {e}")
        return None

def extract_qty(page):
    try:
        text = page.inner_text("body")
        lines = text.splitlines()
        in_items = False
        qty = 0
        for l in lines:
            lu = l.upper()
            if "CANTIDAD" in lu and ("DESCRIP" in lu or "COSTO" in lu):
                in_items = True
                continue
            if in_items:
                if "TOTAL COSTO" in lu or "COSTOS" in lu or "HANDLING" in lu: break
                parts = l.split("	")
                if len(parts) > 0 and parts[0].strip().isdigit():
                    qty += int(parts[0].strip())
        if qty > 0: return qty
        matches = re.findall(r"(?:Cantidad|Piezas|Qty)[:\s]*(\d+)", text, re.I)
        return sum(int(m) for m in matches) if matches else None
    except: return None

def run_scraper(max_pages=2):
    log(f"Iniciando Estafeta Scraper v5.4 (Final Loop Fix). Max paginas: {max_pages}")
    all_upserted_guids = []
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
            
            current_page = 1
            while current_page <= max_pages:
                log(f"--- PROCESANDO PAGINA {current_page} ---")
                page.wait_for_selector("table tr", timeout=20000)
                
                rows_snapshot = page.query_selector_all("table tr")
                trackings_on_page = []
                for i in range(1, len(rows_snapshot)):
                    cols = rows_snapshot[i].query_selector_all("td")
                    if len(cols) > 5 and (guia := cols[1].inner_text().strip()) and len(guia) > 5:
                        trackings_on_page.append(guia)
                
                log(f"Trackings en pagina {current_page}: {len(trackings_on_page)}")
                
                for target_guia in trackings_on_page:
                    try:
                        rows_refreshed = page.query_selector_all("table tr")
                        target_row = next((r for r in rows_refreshed if target_guia in r.inner_text()), None)
                        if not target_row: continue
                            
                        cols = target_row.query_selector_all("td")
                        estatus = cols[5].inner_text().strip().replace("
", " ")
                        
                        qty = None
                        if (link := cols[5].query_selector("a")):
                            try:
                                log(f"  -> Entrando a detalles de {target_guia}...")
                                link.click()
                                page.wait_for_load_state("networkidle", timeout=12000)
                                qty = extract_qty(page)
                                if qty: log(f"     Cantidad: {qty}")
                                page.goto(URL_TABLA, wait_until="networkidle")
                            except Exception as e:
                                log(f"Error en detalles de {target_guia}: {e}")
                                page.goto(URL_TABLA, wait_until="networkidle")
                        
                        precio = None
                        fecha_raw = cols[4].inner_text().strip()
                        if "$" in fecha_raw:
                            try: precio = float(fecha_raw.replace("$", "").replace(",", ""))
                            except: pass

                        item_data = {
                            "guia_usa": target_guia, "numero_paquete": cols[0].inner_text().strip(),
                            "estatus": estatus, "fecha": fecha_raw, "precio": precio, "cantidad_productos": qty,
                            "detalles": f"{cols[2].inner_text().strip()} | {cols[3].inner_text().strip()}",
                            "updated_at": datetime.now().isoformat()
                        }
                        upsert(item_data)
                        all_upserted_guids.append(target_guia)

                    except Exception as e:
                        log(f"  Error fatal procesando guia {target_guia}: {e}")
                        # Vuelve a cargar la pagina principal para no romper el ciclo
                        page.goto(URL_TABLA, wait_until="networkidle")

                # Siguiente pagina
                next_btn = page.query_selector("a.ListNavigation_Next")
                if next_btn and next_btn.is_enabled() and current_page < max_pages:
                    log("Navegando a la siguiente pagina...")
                    next_btn.click()
                    page.wait_for_load_state("networkidle")
                    current_page += 1
                else:
                    log("Fin de la paginacion.")
                    break
            
            browser.close()
            log(f"Sincronizacion TOTAL finalizada. {len(all_upserted_guids)} registros procesados.")
            
    except Exception as e:
        log(f"Falla CRITICAL en el bot: {e}")

if __name__ == "__main__":
    run_scraper(max_pages=10)
    schedule.every(2).hours.do(lambda: run_scraper(max_pages=2))
    while True:
        schedule.run_pending()
        time.sleep(60)
