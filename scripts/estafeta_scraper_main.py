import time
import requests
import json
import os
import schedule
from datetime import datetime
from playwright.sync_api import sync_playwright

# --- CONFIGURACIÓN ---
# ANTIGUO (Google Sheets): https://script.google.com/macros/s/.../exec
# NUEVO (server.ts Nexus): https://codigo.xtremediagnostics.com/proxy/5000/api/estafeta/webhook
URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA_FINAL = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"

# >>> NUEVA URL - server.ts en cloudflare tunnel <<<
URL_WEBHOOK = "https://codigo.xtremediagnostics.com/proxy/5000/api/estafeta/webhook"

USUARIO = "javi.rios.acisum@gmail.com"
PASSWORD = "Javier2019"
ARCHIVO_MEMORIA = "/app/ultima_tabla.json"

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

def tarea_scraping():
    print(f"\n⏰ [{datetime.now().strftime('%H:%M:%S')}] INICIANDO EJECUCIÓN...")
    datos_nuevos = []

    try:
        with sync_playwright() as p:
            args = ['--no-sandbox', '--disable-blink-features=AutomationControlled', '--start-maximized']
            browser = p.chromium.launch(headless=True, args=args)
            context = browser.new_context(
                viewport={'width': 1920, 'height': 1080},
                user_agent='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                ignore_https_errors=True
            )
            page = context.new_page()

            # 1. LOGIN
            print("   🚀 Login en Estafeta...")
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

            # 2. SALTO A LA TABLA
            print(f"   🚀 Saltando a Mis Envíos...")
            page.goto(URL_TABLA_FINAL, timeout=60000, wait_until="networkidle")

            # 3. EXTRACCIÓN COMPLETA
            print("   ⏳ Leyendo datos completos...")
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
            except:
                print("   ⚠️ No se encontró la tabla.")

            browser.close()

            if not datos_nuevos:
                print("   ⚠️ Sin datos extraídos. Terminando.")
                return

            print(f"   ✅ {len(datos_nuevos)} paquetes extraídos.")

            # 4. ENVÍO A NEXUS (server.ts)
            print("   📢 Enviando a Nexus ERP (server.ts)...")
            payload = []
            for d in datos_nuevos:
                fila_para_enviar = d + ["ROBOT_AUTO"]
                payload.append(fila_para_enviar)

            try:
                r = requests.post(URL_WEBHOOK, json={"tipo": "tabla_completa", "filas": payload}, timeout=30)

                if r.status_code == 200:
                    print(f"   ✅ ¡ÉXITO! Nexus respondió: {r.text}")
                    guardar_memoria(datos_nuevos)
                else:
                    print(f"   ❌ ERROR HTTP {r.status_code}: {r.text}")
            except Exception as e:
                print(f"   ❌ Error de conexión a Nexus: {e}")

    except Exception as e:
        print(f"🔥 ERROR CRÍTICO: {e}")

# ==========================================
# 📅 PROGRAMACIÓN (CADA 2 HORAS)
# ==========================================
horas_de_trabajo = ["08:00", "10:00", "12:00", "14:00", "16:00", "18:00"]

print(f"🤖 ROBOT INICIADO - NEXUS ERP MODE. Horarios: {horas_de_trabajo}")
print(f"📡 Webhook: {URL_WEBHOOK}")

for hora in horas_de_trabajo:
    schedule.every().day.at(hora).do(tarea_scraping)

# EJECUCIÓN INMEDIATA DE PRUEBA
print("🚀 Ejecutando prueba inicial...")
tarea_scraping()

while True:
    schedule.run_pending()
    time.sleep(60)