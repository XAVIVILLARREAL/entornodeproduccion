#!/usr/bin/env python3
"""Parche mínimo para cambiar de undetected_chromedriver a Playwright"""
import re

# Leer archivo
with open("/app/ebay_stealth_scraper.py", "r") as f:
    content = f.read()

# Cambiar imports
old_imports = """# Selenium con anti-detecciÃ³n
import undetected_chromedriver as uc
from selenium.webdriver.common.by import By
from selenium.webdriver.common.keys import Keys
from selenium.webdriver.support.ui import WebDriverWait
from selenium.webdriver.support import expected_conditions as EC
from selenium.common.exceptions import TimeoutException, NoSuchElementException"""

new_imports = """# Playwright para scraping
from playwright.sync_api import sync_playwright"""

content = content.replace(old_imports, new_imports)

# Cambiar configuracion del driver en main
old_driver = """        log("MAIN", "Iniciando navegador Chrome...")
        driver = uc.Chrome(options=opciones, version_main=134)"""

new_driver = """        log("MAIN", "Iniciando navegador Playwright...")
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(
            viewport={"width": 1920, "height": 1080},
            user_agent="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
        )
        page = context.new_page()"""

content = content.replace(old_driver, new_driver)

# Guardar
with open("/app/ebay_stealth_scraper.py", "w") as f:
    f.write(content)

print("Parche aplicado exitosamente!")