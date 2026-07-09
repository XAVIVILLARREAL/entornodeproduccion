"""
Script que crea un parche para ebay_stealth_scraper.py
Cambia de undetected_chromedriver a Playwright
"""
import base64

# Contenido mínimo que necesita el nuevo script
NEW_IMPORTS = '''# Playwright para scraping
from playwright.sync_api import sync_playwright
'''

NEW_MAIN = '''def ejecutar_scraper():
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
            
            browser = p.chromium.launch(headless=True)
            context = browser.new_context(
                viewport={"width": 1920, "height": 1080},
                user_agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
            )
            page = context.new_page()
            
            if not login_ebay(page):
                log("MAIN", "❌ Login falló")
                browser.close()
                return
            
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
'''

# Guardar como base64 para enviar al contenedor
patch_b64 = base64.b64encode(b"from playwright.sync_api import sync_playwright\n").decode()
print(f"Patch base64 (import): {patch_b64}")

# Guardar script Python que hace el cambio
script = f'''
import re

# Leer archivo actual
with open("/app/ebay_stealth_scraper.py", "r") as f:
    content = f.read()

# Reemplazar imports de selenium por playwright
content = re.sub(
    r"# Selenium con anti-detecci[^\n]*\nimport undetected_chromedriver[^\n]*\nfrom selenium[^\n]*\nfrom selenium[^\n]*\nfrom selenium[^\n]*\nfrom selenium[^\n]*\n",
    "# Playwright para scraping\\nfrom playwright.sync_api import sync_playwright\\n",
    content
)

# Reemplazar configuración del driver
content = re.sub(
    r"driver = uc\.Chrome\([^)]+\)",
    "# Playwright se configura diferente",
    content
)

# Guardar
with open("/app/ebay_stealth_scraper.py", "w") as f:
    f.write(content)

print("Parche aplicado")
'''

patch_script_b64 = base64.b64encode(script.encode()).decode()
print(f"Script patch base64 length: {len(patch_script_b64)}")