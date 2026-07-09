"""Debug Estafeta - Ver cómo se ve la paginación"""
import time, json
from playwright.sync_api import sync_playwright

URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USER = "javi.rios.acisum@gmail.com"
PASS = "Javier2019"

def debug_pagination():
    print("=== DEBUG: Paginación de Estafeta ===")
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            page = browser.new_page()
            
            # Login
            page.goto(URL_LOGIN)
            page.fill("input[type=password]", PASS)
            for i in page.query_selector_all("input[type=text]"):
                if i.is_visible(): i.fill(USER); break
            page.click("input[type=submit]")
            page.goto(URL_TABLA, wait_until="networkidle")
            time.sleep(2)
            
            print("\n=== HTML de la página ===")
            # Obtener HTML completo
            html = page.content()
            
            # Buscar todos los elementos de paginación
            print("\n=== Buscando elementos de paginación ===")
            
            # 1. Buscar todos los links con números
            all_links = page.query_selector_all("a")
            print(f"Total de links en página: {len(all_links)}")
            
            print("\n--- Links que parecen números ---")
            for link in all_links:
                txt = link.inner_text().strip()
                href = link.get_attribute("href") or ""
                # Filtrar solo los que parecen números de página
                if txt.isdigit():
                    print(f"  [NUMERO] texto='{txt}' href='{href[:80]}'")
                elif any(x in txt for x in ["Next", "next", ">", "»", "1", "2", "3"]):
                    print(f"  [NAV] texto='{txt}' href='{href[:80]}'")
            
            # 2. Buscar tablas con pagination
            tables = page.query_selector_all("table")
            print(f"\n--- Tablas encontradas: {len(tables)} ---")
            for idx, table in enumerate(tables):
                rows = table.query_selector_all("tr")
                cells = table.query_selector_all("td")
                print(f"  Tabla {idx+1}: {len(rows)} filas, {len(cells)} celdas")
            
            # 3. Buscar div/p con clase relacionada a paginación
            pagination_elements = page.query_selector_all("[class*=Page], [class*=page], [class*=Nav], [class*=nav]")
            print(f"\n--- Elementos con clases de paginación: {len(pagination_elements)} ---")
            for el in pagination_elements[:10]:
                cls = el.get_attribute("class") or ""
                txt = el.inner_text().strip()[:50]
                print(f"  class='{cls}' text='{txt}'")
            
            # 4. Extraer texto de la zona inferior de la página (donde suele estar pagination)
            print("\n=== Texto del footer/pagination ===")
            body_text = page.inner_text("body")
            lines = body_text.split('\n')
            
            # Buscar líneas que parezcan pagination
            for line in lines:
                line = line.strip()
                if not line: continue
                # Patrones de pagination
                if any(x in line for x in ["Page", "page", "Pages", "pages", "of", "Of", "1 2 3", "1,2,3"]):
                    print(f"  >> '{line}'")
            
            # 5. Obtener HTML del área inferior
            print("\n=== Buscando en el HTML ===")
            # Buscar patrones en HTML
            import re
            page_patterns = re.findall(r'Page\s+\d+\s+of\s+\d+', html, re.I)
            print(f"Patrones 'Page X of Y' encontrados: {page_patterns}")
            
            nav_patterns = re.findall(r'<a[^>]*class="[^"]*Nav[^"]*"[^>]*>.*?</a>', html, re.I)
            print(f"Links con clase Nav: {len(nav_patterns)}")
            for p in nav_patterns[:5]:
                print(f"  {p[:100]}")
            
            # 6. Intentar hacer clic en el número 2
            print("\n=== Intentando hacer clic en '2' para siguiente página ===")
            for link in all_links:
                txt = link.inner_text().strip()
                if txt == "2":
                    print(f"  Encontrado link '2': href={link.get_attribute('href')}")
                    # Hacer clic
                    link.click()
                    page.wait_for_load_state("networkidle")
                    time.sleep(1)
                    
                    # Verificar si cambió
                    current_url = page.url
                    print(f"  URL después de clic: {current_url}")
                    
                    # Volver a verificar enlaces
                    new_links = page.query_selector_all("a")
                    print(f"  Nuevos links después de cambio: {len(new_links)}")
                    break
            
            browser.close()
            
    except Exception as e:
        print(f"Falla: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    debug_pagination()