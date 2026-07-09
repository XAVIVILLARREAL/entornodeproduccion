#!/usr/bin/env python3
"""
Nexus eBay + Estafeta Bot v3 - Direct Database Connection
Usa docker exec para insertar directamente en la BD sin pasar por API REST
"""

import time
import re
import schedule
import requests
from datetime import datetime
from playwright.sync_api import sync_playwright

# ============== CONFIG ==============
EBAY_URL_LOGIN = "https://www.ebay.com/sh/acc"
EBAY_URL_ORDER = "https://www.ebay.com/sh/lst/0"

SUPABASE_URL = "https://full-supabase.xtremediagnostics.com"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjE3NzgwMjYyNTJ9.EuQKKgTEB6qepV3ojfaMbIAxled7Qq-w2n-ph0XTR3A"

ESTAFETA_URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
ESTAFETA_URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"

DB_CONTAINER = "supabase-full-db-motor"
DB_USER = "postgres"
DB_NAME = "postgres"
DB_PASSWORD = "postgres"  # Asume que esta es la password del postgres

# ============== LOG ==============
def log(msg):
    print(datetime.now().strftime("%Y-%m-%d %H:%M:%S") + " " + msg, flush=True)

# ============== API REST (BACKUP) ==============
def api_post(table, data):
    """Intenta insertar via REST API"""
    try:
        r = requests.post(
            f"{SUPABASE_URL}/rest/v1/{table}",
            headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "application/json",
                "Prefer": "return=representation"
            },
            json=data,
            timeout=10
        )
        return r.status_code, r.text
    except Exception as e:
        return 0, str(e)

def api_patch(table, filters, data):
    """Intenta actualizar via REST API"""
    try:
        filter_str = "&".join([f"{k}=eq.{v}" for k, v in filters.items()])
        r = requests.patch(
            f"{SUPABASE_URL}/rest/v1/{table}?{filter_str}",
            headers={
                "apikey": SUPABASE_KEY,
                "Authorization": f"Bearer {SUPABASE_KEY}",
                "Content-Type": "application/json",
                "Prefer": "return=representation"
            },
            json=data,
            timeout=10
        )
        return r.status_code, r.text
    except Exception as e:
        return 0, str(e)

# ============== DIRECT DB (PRIMARY) ==============
def db_exec(sql):
    """Ejecuta SQL directamente en el contenedor de la BD"""
    import subprocess
    try:
        # Crear comando para docker exec
        cmd = [
            "docker", "exec", DB_CONTAINER,
            "psql", "-U", DB_USER, "-d", DB_NAME, "-c", sql
        ]
        result = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
        return result.returncode == 0, result.stdout, result.stderr
    except Exception as e:
        return False, "", str(e)

def db_insert_estafeta(guia, estatus, fecha):
    """Inserta o actualiza registro de Estafeta"""
    # Primero intenta actualizar
    sql_update = f"""
    UPDATE estafeta_mirror 
    SET estatus = '{estatus}', fecha = '{fecha}', updated_at = NOW()
    WHERE guia_usa = '{guia}';
    """
    ok, out, err = db_exec(sql_update)
    
    if ok and "UPDATE 1" in out:
        log(f"Actualizado: {guia} -> {estatus}")
        return True
    
    # Si no existía, inserta
    sql_insert = f"""
    INSERT INTO estafeta_mirror (guia_usa, estatus, fecha, confirmacion, created_at, updated_at)
    VALUES ('{guia}', '{estatus}', '{fecha}', 'SI', NOW(), NOW())
    ON CONFLICT (guia_usa) DO UPDATE SET
    estatus = EXCLUDED.estatus,
    fecha = EXCLUDED.fecha,
    updated_at = NOW();
    """
    ok, out, err = db_exec(sql_insert)
    
    if ok:
        log(f"Insertado: {guia} -> {estatus}")
    else:
        log(f"DB Error {guia}: {err}")
    
    return ok

# ============== SCRAPERS ==============
def scrape_estafeta():
    """Scraping de Estafeta con Playwright"""
    log("Iniciando scraping Estafeta...")
    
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
            
            for row in rows:
                cells = row.query_selector_all("td")
                if len(cells) >= 6:
                    guia = cells[1].inner_text().strip()
                    fecha = cells[4].inner_text().strip()
                    estatus = cells[5].inner_text().strip().replace("\n", " ")
                    
                    if guia and len(guia) > 5:
                        db_insert_estafeta(guia, estatus, fecha)
                        count += 1
            
            browser.close()
            log(f"Estafeta: {count} paquetes procesados")
            return count
            
    except Exception as e:
        log(f"Error Estafeta: {e}")
        return 0

def scrape_ebay():
    """Scraping de eBay (placeholder - adaptar según necesidad)"""
    log("Scraping eBay (no implementado en v3)")
    return 0

# ============== MAIN ==============
def run_ebay():
    log("=== RUN EBAY ===")
    scrape_ebay()

def run_estafeta():
    log("=== RUN ESTAFETA ===")
    scrape_estafeta()

if __name__ == "__main__":
    log("Nexus Bot v3 - Direct DB Connection")
    
    # Schedule
    for h in ["08:00", "10:00", "12:00", "14:00", "16:00", "18:00"]:
        schedule.every().day.at(h).do(run_estafeta)
    
    # Run inicial
    run_estafeta()
    
    # Loop
    while True:
        schedule.run_pending()
        time.sleep(60)