import time, requests, json, os, schedule, re
from datetime import datetime
from playwright.sync_api import sync_playwright

SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA_FINAL = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USUARIO = "javi.rios.acisum@gmail.com"
PASSWORD = "Javier2019"

def log(msg):
    print(f"[{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] {msg}", flush=True)

def supabase_headers():
    return {
        "apikey": SUPABASE_KEY,
        "Authorization": f"Bearer {SUPABASE_KEY}",
        "Content-Type": "application/json"
    }

def supabase_upsert(tabla, data):
    url = f"{SUPABASE_URL}/rest/v1/{tabla}"
    return requests.post(url, headers=supabase_headers(), json=data)

def supabase_update(tabla, filtros, data):
    condiciones = "&&".join([f"{k}=eq.{v}" for k,v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?{condiciones}"
    return requests.patch(url, headers=supabase_headers(), json=data)

def supabase_select(tabla, filtros=None, select="*", limit=100):
    params = [f"select={select}", f"limit={limit}"]
    if filtros:
        params.extend([f"{k}=eq.{v}" for k,v in filtros.items()])
    url = f"{SUPABASE_URL}/rest/v1/{tabla}?" + "&".join(params)
    return requests.get(url, headers=supabase_headers())

def tarea_scraping():
    log("INICIANDO v2 - SUPABASE DIRECTO")
    datos_nuevos = []
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True, args=['--no-sandbox'])
            page = browser.new_page()
            page.goto(URL_LOGIN, timeout=60000)
            page.fill("input[type='password']", PASSWORD)
            inputs = page.query_selector_all("input[type='text'], input[type='email']")
            for i in inputs:
                if i.is_visible():
                    i.fill(USUARIO)
                    break
            page.click("input[type='submit']")
            page.goto(URL_TABLA_FINAL, timeout=60000, wait_until="networkidle")
            filas = page.query_selector_all("table tr")
            for fila in filas:
                celdas = fila.query_selector_all("td")
                if len(celdas) > 5:
                    datos_nuevos.append([
                        celdas[0].inner_text().strip(),
                        celdas[1].inner_text().strip(),
                        celdas[2].inner_text().strip(),
                        celdas[3].inner_text().strip(),
                        celdas[4].inner_text().strip(),
                        celdas[5].inner_text().strip().replace("\n", " ")
                    ])
            browser.close()
        if not datos_nuevos:
            log("Sin datos extraidos")
            return
        log(f"{len(datos_nuevos)} paquetes extraidos")
        for d in datos_nuevos:
            pkg, guia_usa, guia_est, dest, precio, status = d
            # Limpiar precio
            precio_val = 0.0
            try:
                precio_val = float(precio.replace("$", "").replace(",", "").strip())
            except:
                precio_val = 0.0

            payload = {
                "guia_usa": guia_usa,
                "no_paquete": pkg,
                "guia_estafeta": guia_est,
                "destinatario": dest,
                "precio": precio_val,
                "estatus": status,
                "fuente": "SCRAPER_AUTO_v2"
            }
            res = supabase_upsert("estafeta_mirror", payload)
            log(f"Upsert {res.status_code}: {guia_usa}")
        log(f"COMPLETADO: {len(datos_nuevos)} registros")
    except Exception as e:
        log(f"ERROR: {e}")

if __name__ == "__main__":
    log("Nexus v2 Estafeta Scraper - Supabase Directo")
    for hora in ["08:00", "10:00", "12:00", "14:00", "16:00", "18:00"]:
        schedule.every().day.at(hora).do(tarea_scraping)
    tarea_scraping()
    while True:
        schedule.run_pending()
        time.sleep(60)