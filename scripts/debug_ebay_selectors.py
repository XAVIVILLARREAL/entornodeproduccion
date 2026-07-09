"""
Debug script para identificar los selectores correctos de eBay
"""
import os
import time
import json
from pathlib import Path
from playwright.sync_api import sync_playwright

EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "javi.rios.acisum@gmail.com")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "Produccion1520-")

DEBUG_DIR = Path("/app/debug")
DEBUG_DIR.mkdir(exist_ok=True)

def human_delay(min_d=2.0, max_d=6.0):
    time.sleep(time.uniform(min_d, max_d))

def login_and_debug():
    with sync_playwright() as p:
        browser = p.chromium.launch(
            headless=True,
            args=['--no-sandbox', '--disable-dev-shm-usage']
        )
        context = browser.new_context(
            viewport={'width': 1366, 'height': 768},
            user_agent='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
        )
        page = context.new_page()
        
        # Login
        print("🔐 Login...")
        page.goto("https://www.ebay.com/signin", wait_until="domcontentloaded")
        human_delay(4, 8)
        
        # Ingresar email
        email_input = page.locator("input[type='email']")
        if email_input.count():
            email_input.click()
            human_delay()
            for char in EBAY_EMAIL:
                email_input.type(char)
                time.sleep(0.1)
            human_delay()
            
            # Click continue
            continue_btn = page.locator("button:has-text('Continue')")
            if continue_btn.count():
                continue_btn.click()
                human_delay(4, 8)
        
        # Ingresar password
        password_input = page.locator("input[type='password']")
        if password_input.count():
            password_input.click()
            human_delay()
            for char in EBAY_PASSWORD:
                password_input.type(char)
                time.sleep(0.15)
            human_delay()
            
            # Click sign in
            signin_btn = page.locator("button:has-text('Sign in')")
            if signin_btn.count():
                signin_btn.click()
                human_delay(6, 10)
        
        # Navegar a historial
        print("📦 Navegando a historial...")
        page.goto("https://www.ebay.com/order?filter=ALL&sort=-orderPlacedDate", wait_until="domcontentloaded")
        human_delay(8, 12)
        
        # Tomar screenshot
        screenshot_path = DEBUG_DIR / "historial_ebay.png"
        page.screenshot(path=str(screenshot_path), full_page=True)
        print(f"📸 Screenshot guardado: {screenshot_path}")
        
        # Guardar HTML para análisis
        html_path = DEBUG_DIR / "historial_ebay.html"
        with open(html_path, "w", encoding="utf-8") as f:
            f.write(page.content())
        print(f"📄 HTML guardado: {html_path}")
        
        # Intentar múltiples selectores y reportar resultados
        print("\n🔍 BUSCANDO ÓRDENES CON SELECTORES:\n")
        
        selectors_to_try = [
            # Selectores actuales del código
            "div[data-test-id^='order']",
            "div.order-item",
            "li[itemtype='http://schema.org/Order']",
            ".order-item",
            ".order-card",
            "div[class*='order-item']",
            "div[data-order-id]",
            
            # Selectores alternativos comunes
            "section[data-test-id='order-card']",
            "div[data-test-id='order-items-container']",
            "ul li[class*='order']",
            "div[role='listitem']",
            "[data-test-id='order-item']",
            
            # Selectores genéricos para eBay
            ".order",
            "article",
            "div[itemtype*='Order']",
            "[class*='order-item']",
            
            # Buscar por texto
            "text=Order",
            "text=Item",
        ]
        
        results = []
        for sel in selectors_to_try:
            try:
                count = page.locator(sel).count()
                results.append({"selector": sel, "count": count})
                print(f"  {sel}: {count} elementos")
            except Exception as e:
                print(f"  {sel}: ERROR - {e}")
        
        # Guardar resultados
        results_path = DEBUG_DIR / "selector_results.json"
        with open(results_path, "w") as f:
            json.dump(results, f, indent=2)
        print(f"\n✅ Resultados guardados: {results_path}")
        
        browser.close()

if __name__ == "__main__":
    login_and_debug()
