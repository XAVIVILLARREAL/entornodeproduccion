"""
╔══════════════════════════════════════════════════════════════════════════════╗
║  EBAY STEALTH SCRAPER - TEST DE LOGIN                                        ║
║  Prueba la conexión y extrae datos de ejemplo (sin guardar en BD)            ║
╚══════════════════════════════════════════════════════════════════════════════╝

Uso:
    python ebay_test_login.py

Este script:
1. Abre navegador con tus credenciales
2. Verifica si el login funciona
3. Extrae las primeras 5 órdenes como prueba
4. Muestra qué datos se extraerían
5. NO guarda nada en Supabase (solo diagnóstico)
"""

import os
import sys
import time
import random

# ==========================================
# 📧 TUS CREDENCIALES (puedes hardcodearlas aquí para test)
# ==========================================
# Descomenta y pon tus credenciales reales para probar:
# EBAY_EMAIL = "tu_email@gmail.com"
# EBAY_PASSWORD = "tu_password"

# O desde variables de entorno:
EBAY_EMAIL = os.environ.get("EBAY_EMAIL", "javi.rios.acisum@gmail.com")
EBAY_PASSWORD = os.environ.get("EBAY_PASSWORD", "Produccion1520-")

print("=" * 70)
print("🔐 EBAY STEALTH SCRAPER - TEST DE LOGIN")
print("=" * 70)
print(f"📧 Email: {EBAY_EMAIL[:5]}...{EBAY_EMAIL[-5:]}")  # Solo mostrar primeros y últimos 5 chars
print()

def log(msg):
    """Log simple"""
    print(f"[{time.strftime('%H:%M:%S')}] {msg}")

def human_delay(min_sec=1.5, max_sec=3.0):
    """Delay aleatorio para simular comportamiento humano"""
    time.sleep(random.uniform(min_sec, max_sec))

try:
    import undetected_chromedriver as uc
    from selenium.webdriver.common.by import By
    from selenium.webdriver.support.ui import WebDriverWait
    from selenium.webdriver.support import expected_conditions as EC
except ImportError as e:
    print("❌ ERROR: Faltan dependencias")
    print("   Instala con: pip install undetected-chromedriver selenium")
    print()
    print(f"   Error: {e}")
    sys.exit(1)

def test_login():
    """Prueba el login a eBay"""
    log("🚀 Iniciando navegador Chrome (stealth mode)...")
    
    opciones = uc.ChromeOptions()
    opciones.add_argument('--headless=new')
    opciones.add_argument('--no-sandbox')
    opciones.add_argument('--disable-dev-shm-usage')
    opciones.add_argument('--window-size=1920,1080')
    
    driver = None
    
    try:
        log("⏳ Abriendo Chrome...")
        driver = uc.Chrome(options=opciones, version_main=134)
        
        # Ir a eBay
        log("🌐 Navegando a eBay.com...")
        driver.get("https://www.ebay.com/signin")
        human_delay(3, 5)
        
        # Buscar campo de email
        log("🔍 Buscando campo de email...")
        wait = WebDriverWait(driver, 15)
        
        try:
            email_input = wait.until(EC.presence_of_element_located(
                (By.XPATH, "//input[@type='email' or @id='userid' or contains(@placeholder, 'email') or contains(@placeholder, 'email')]")
            ))
            log("✅ Campo de email encontrado")
        except:
            log("❌ No se encontró campo de email")
            # Guardar screenshot para debugging
            try:
                driver.save_screenshot("debug_signin.png")
                log("📸 Screenshot guardado: debug_signin.png")
            except:
                pass
            
            # Verificar si ya está logueado
            driver.get("https://www.ebay.com/")
            human_delay(2, 3)
            if "sign in" not in driver.page_source.lower():
                log("✅ YA ESTÁS LOGUEADO (sesión activa detectada)")
                return True
            return False
        
        # Escribir email letra por letra
        log(f"📝 Escribiendo email...")
        email_input.clear()
        for char in EBAY_EMAIL:
            email_input.send_keys(char)
            time.sleep(random.uniform(0.03, 0.1))
        
        human_delay(0.5, 1)
        
        # Clic en Continuar
        try:
            continue_btn = driver.find_element(By.XPATH, 
                "//button[@type='submit' or contains(text(), 'Continue') or contains(text(), 'Siguiente')]"
            )
            log("✅ Botón 'Continuar' encontrado")
            continue_btn.click()
            human_delay(2, 4)
        except Exception as e:
            log(f"⚠️ No se encontró botón Continuar: {e}")
        
        # Buscar campo de contraseña
        log("🔍 Buscando campo de contraseña...")
        try:
            password_input = wait.until(EC.presence_of_element_located(
                (By.XPATH, "//input[@type='password' or @id='pass' or contains(@placeholder, 'password')]")
            ))
            log("✅ Campo de contraseña encontrado")
        except:
            log("⚠️ No se encontró campo de contraseña")
            # Podría haber 2FA o CAPCHA
            driver.save_screenshot("debug_password.png")
            log("📸 Screenshot guardado: debug_password.png")
            return False
        
        # Escribir password letra por letra
        log(f"📝 Escribiendo contraseña...")
        password_input.clear()
        for char in EBAY_PASSWORD:
            password_input.send_keys(char)
            time.sleep(random.uniform(0.03, 0.1))
        
        human_delay(0.5, 1)
        
        # Clic en Sign in
        try:
            signin_btn = driver.find_element(By.XPATH,
                "//button[@type='submit' and (contains(text(), 'Sign in') or contains(text(), 'Iniciar'))]"
            )
            log("✅ Botón 'Sign in' encontrado")
            signin_btn.click()
            human_delay(3, 5)
        except Exception as e:
            log(f"⚠️ No se encontró botón Sign in: {e}")
        
        # Manejar 2FA si lo hay
        try:
            code_input = wait.until(EC.presence_of_element_located(
                (By.XPATH, "//input[contains(@placeholder, 'code') or contains(@placeholder, 'código')]", 5)
            ))
            if code_input:
                log("⚠️⚠️⚠️ 2FA REQUERIDO ⚠️⚠️⚠️")
                log("   El navegador se PAUSÓ por 90 segundos")
                log("   Abre el navegador y escribe el código de verificación")
                log("   Después de verificar, presiona ENTER aquí...")
                input("   → Presiona ENTER cuando hayas completado el 2FA: ")
                human_delay(2, 3)
        except:
            pass
        
        # Verificar login exitoso
        log("🔍 Verificando login...")
        driver.get("https://www.ebay.com/myaccount")
        human_delay(2, 3)
        
        page_text = driver.page_source.lower()
        if "sign in" not in page_text and "signin" not in driver.current_url:
            log("✅✅✅ LOGIN EXITOSO ✅✅✅")
            
            # Guardar cookies para próxima vez
            try:
                cookies = driver.get_cookies()
                import json
                with open("cookies_ebay.json", "w") as f:
                    json.dump(cookies, f)
                log("💾 Cookies guardadas en cookies_ebay.json")
            except:
                pass
            
            # Ahora probar extracción de historial
            log("")
            log("🎯 PROBANDO EXTRACCIÓN DE HISTORIAL...")
            log("-" * 50)
            
            driver.get("https://www.ebay.com/my阿里巴巴/order")
            human_delay(3, 5)
            
            # Buscar órdenes
            try:
                ordenes = driver.find_elements(By.XPATH, 
                    "//div[contains(@class, 'order-item') or contains(@class, 'order-card')]"
                )
                
                if ordenes:
                    log(f"📦 Encontradas {len(ordenes)} órdenes en la primera página")
                    
                    # Mostrar primeras 5 como ejemplo
                    print()
                    for i, orden in enumerate(ordenes[:5]):
                        try:
                            # Extraer info básica
                            try:
                                producto = orden.find_element(By.XPATH, ".//a[@class*='item']").text.strip()
                            except:
                                producto = "No encontrado"
                            
                            try:
                                precio = orden.find_element(By.XPATH, ".//span[contains(@class, 'amount')]").text.strip()
                            except:
                                precio = "N/A"
                            
                            print(f"   {i+1}. {producto[:60]}... | {precio}")
                        except:
                            pass
                    
                    print()
                    log(f"✅ Muestra extraída exitosamente")
                else:
                    log("⚠️ No se encontraron órdenes (puede que no haya compras o la estructura cambió)")
                    # Guardar screenshot para debugging
                    driver.save_screenshot("debug_no_orders.png")
                    log("📸 Screenshot guardado: debug_no_orders.png")
                    
            except Exception as e:
                log(f"⚠️ Error extrayendo órdenes: {e}")
            
            return True
        else:
            log("❌❌❌ LOGIN FALLÓ ❌❌❌")
            driver.save_screenshot("debug_login_failed.png")
            log("📸 Screenshot guardado: debug_login_failed.png")
            return False
            
    except Exception as e:
        log(f"❌ ERROR: {e}")
        import traceback
        traceback.print_exc()
        
    finally:
        if driver:
            print()
            log("🛑 Cerrando navegador...")
            try:
                driver.quit()
            except:
                pass
        
        print()
        print("=" * 70)
        print("📋 RESUMEN")
        print("=" * 70)
        print("Si viste '✅ LOGIN EXITOSO':")
        print("  → El script ebay_stealth_scraper.py funcionará")
        print()
        print("Si viste '❌ LOGIN FALLÓ':")
        print("  → Revisa el screenshot debug_*.png")
        print("  → Verifica credenciales")
        print("  → Puede ser CAPTCHA (prueba en modo visible)")
        print()
        print("Archivos generados:")
        print("  - cookies_ebay.json (para reuse)")
        print("  - debug_*.png (capturas de pantalla)")
        print("=" * 70)

if __name__ == "__main__":
    test_login()