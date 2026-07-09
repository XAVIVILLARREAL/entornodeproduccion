#!/usr/bin/env python3
"""
Nexus Estafeta Bot v3 - MCP Server Directo
Usa curl hacia MCP server para ejecutar docker exec en el servidor
"""

import time
import subprocess
import schedule
from datetime import datetime
from playwright.sync_api import sync_playwright

# ============== CONFIG ==============
ESTAFETA_URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
ESTAFETA_URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"

# MCP Server credentials
MCP_SERVER = "https://mcp-server.xtremediagnostics.com"
MCP_KEY = "xtreme-god-v3-8f2d9a1b4c"

DB_CONTAINER = "supabase-full-db-motor"
DB_USER = "postgres"
DB_NAME = "postgres"

# ============== LOG ==============
def log(msg):
    print(datetime.now().strftime("%Y-%m-%d %H:%M:%S") + " " + msg, flush=True)

# ============== MCP SERVER CALL ==============
def mcp_exec(sql):
    """Ejecuta SQL via MCP server usando curl"""
    # Escape las comillas para el shell
    sql_escaped = sql.replace("'", "'\"'\"'")
    
    # Construir comando curl
    cmd = [
        "curl", "-k", "-s",
        f"{MCP_SERVER}/shell/exec?cmd=docker%20exec%20{DB_CONTAINER}%20psql%20-U%20{DB_USER}%20-d%20{DB_NAME}%20-c%20%22{sql_escaped}%22",
        "-H", f"X-API-Key: {MCP_KEY}"
    ]
    
    try:
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
        return result.returncode == 0, result.stdout, result.stderr
    except Exception as e:
        return False, "", str(e)

def db_insert_estafeta(guia, estatus, fecha_raw, precio_raw):
    """Inserta o actualiza registro de Estafeta"""
    guia_escaped = guia.replace("'", "''")
    estatus_escaped = estatus.replace("'", "''")
    
    # Limpiar precio
    precio = 0.0
    try:
        precio_str = precio_raw.replace("$", "").replace(",", "").strip()
        precio = float(precio_str)
    except:
        pass

    # Intentar extraer fecha si fecha_raw no es un precio
    fecha_escaped = ""
    if "$" not in fecha_raw:
        fecha_escaped = fecha_raw.replace("'", "''")
    
    # Update includes precio
    sql = f"UPDATE public.estafeta_mirror SET estatus = '{estatus_escaped}', precio = {precio}, updated_at = NOW()"
    if fecha_escaped:
        sql += f", fecha = '{fecha_escaped}'"
    sql += f" WHERE guia_usa = '{guia_escaped}';"
    
    ok, out, err = mcp_exec(sql)
    if ok and "UPDATE 1" in out:
        log(f"Actualizado: {guia[:20]} | ${precio}")
        return True
    
    # Si no existía, inserta
    cols = "guia_usa, estatus, precio, confirmacion, created_at, updated_at"
    vals = f"'{guia_escaped}', '{estatus_escaped}', {precio}, 'SI', NOW(), NOW()"
    if fecha_escaped:
        cols += ", fecha"
        vals += f", '{fecha_escaped}'"
        
    sql = f"INSERT INTO public.estafeta_mirror ({cols}) VALUES ({vals}) ON CONFLICT (guia_usa) DO UPDATE SET estatus = EXCLUDED.estatus, precio = EXCLUDED.precio, updated_at = NOW();"
    
    ok, out, err = mcp_exec(sql)
    if ok:
        log(f"Insertado: {guia[:20]} | ${precio}")
    else:
        log(f"DB Error: {err[:100] if err else out[:100]}")
    
    return ok

# ============== SCRAPER ==============
def scrape_estafeta():
    """Scraping de Estafeta con Playwright"""
    log("=== INICIANDO SCRAPING ESTAFETA ===")
    
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            page = browser.new_page()
            
            # Login
            page.goto(ESTAFETA_URL_LOGIN, timeout=60000)
            time.sleep(2)
            
            # Llenar login
            page.fill("input[type='password']", "Javier2019")
            for inp in page.query_selector_all("input[type='text']"):
                if inp.is_visible():
                    inp.fill("javi.rios.acisum@gmail.com")
                    break
            
            page.click("input[type='submit']")
            time.sleep(5)
            
            # Ir a tabla
            page.goto(ESTAFETA_URL_TABLA, timeout=60000, wait_until="networkidle")
            time.sleep(3)
            
            # Parsear tabla
            rows = page.query_selector_all("table tr")
            count = 0
            errors = 0
            
            for row in rows:
                cells = row.query_selector_all("td")
                if len(cells) >= 6:
                    guia = cells[1].inner_text().strip()
                    # Columna 4 suele ser precio en Estafeta Members
                    precio_raw = cells[4].inner_text().strip()
                    # Columna 3 suele ser destinatario o fecha
                    fecha_raw = cells[3].inner_text().strip()
                    estatus = cells[5].inner_text().strip().replace("\n", " ")
                    
                    if guia and len(guia) > 5:
                        try:
                            db_insert_estafeta(guia, estatus, fecha_raw, precio_raw)
                            count += 1
                        except Exception as e:
                            errors += 1
                            log(f"Error paquete {guia}: {e}")
            
            browser.close()
            log(f"=== ESTAFETA COMPLETADO: {count} OK, {errors} errores ===")
            return count
            
    except Exception as e:
        log(f"Error scraper: {e}")
        return 0

# ============== MAIN ==============
def run():
    log("=== RUN ESTAFETA ===")
    scrape_estafeta()

if __name__ == "__main__":
    log("Nexus Estafeta Bot v3 - MCP Server Directo")
    
    # Schedule cada 2 horas
    for h in ["08:00", "10:00", "12:00", "14:00", "16:00", "18:00", "20:00"]:
        schedule.every().day.at(h).do(run)
    
    # Run inicial
    run()
    
    # Loop
    while True:
        schedule.run_pending()
        time.sleep(60)