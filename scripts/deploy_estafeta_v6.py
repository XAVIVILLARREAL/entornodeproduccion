import time, re, schedule, json, requests
from datetime import datetime
from playwright.sync_api import sync_playwright

URL = "https://full-supabase.xtremediagnostics.com"
KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24iLCJleHAiOjIwOTM1NDEyNjl9.ru0dohD7q8CszirK2BPrMOF7E-R-RDw7la4RbBl6vk8"
URL_LOGIN = "https://www.estafetamembers.com/Ebay_Site_UI/LoginEbay.aspx"
URL_TABLA = "https://www.estafetamembers.com/Ebay_FE_UI/MySends.aspx"
USER = "javi.rios.acisum@gmail.com"
PASS = "Javier2019"

def log(m): print(f"[{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}] {m}", flush=True)

def upsert(d):
    try:
        r = requests.post(f"{URL}/rest/v1/estafeta_mirror", headers={"apikey": KEY, "Authorization": f"Bearer {KEY}", "Content-Type": "application/json", "Prefer": "resolution=merge-duplicates"}, json=d)
        return r
    except: return None

def get_qty_from_details(page, detail_url):
    try:
        page.goto(detail_url, wait_until="networkidle", timeout=15000)
        text = page.inner_text("body")
        matches = re.findall(r"(?:Cantidad|Piezas|Qty)[:\s]*(\d+)", text, re.I)
        if matches: return sum(int(m) for m in matches)
        lines = text.splitlines()
        qty = 0
        in_items = False
        for l in lines:
            if "CANTIDAD" in l.upper(): in_items = True; continue
            if in_items:
                if any(x in l.upper() for x in ["TOTAL", "COSTOS", "HANDLING"]): break
                parts = l.split("\t")
                if parts[0].strip().isdigit(): qty += int(parts[0].strip())
        return qty if qty > 0 else None
    except: return None

def parse_date_from_estafeta(text):
    """Extrae fecha del texto de Estafeta Members"""
    patterns = [
        r"(\d{1,2}/\d{1,2}/\d{4})",
        r"(\d{4}-\d{2}-\d{2})",
        r"(\d{2}-[A-Za-z]{3}-\d{4})",
    ]
    for pattern in patterns:
        match = re.search(pattern, text)
        if match:
            return match.group(1)
    return None

def find_next_page_button(page, current_page):
    """Busca el botón de siguiente página por número"""
    # Buscar todos los elementos que parezcan números de página
    selectors = [
        "a.ListNavigation_Next",           # Botón "Next" con clase específica
        "table td a",                       # Links en celdas de tabla
        ".ListNavigation a",                # Links con clase de navegación
        "td[align='right'] a",              # Alineación a la derecha
        "td[align='center'] a",              # Alineación centrada
        "a[href*='MySends']",               # Links a la misma página
        "a:has-text('>')",                  # Símbolo mayor que
        "a:has-text('»')",                 # Flecha derecha
    ]
    
    # Método 1: Buscar botón "Next" con clase
    for sel in selectors[:3]:
        btn = page.query_selector(sel)
        if btn and btn.is_visible():
            txt = btn.inner_text().strip().upper()
            if any(x in txt for x in ["NEXT", "SIGUIENTE", ">", "»", ">>"]):
                log(f"  Encontrado botón Next: {txt}")
                return btn
    
    # Método 2: Buscar por números de página - buscar todos los <a> con números
    all_links = page.query_selector_all("a")
    for link in all_links:
        txt = link.inner_text().strip()
        href = link.get_attribute("href") or ""
        # Buscar links que parezcan navegación de páginas (números o flechas)
        if txt.isdigit():
            try:
                num = int(txt)
                if num > current_page:
                    log(f"  Encontrado link de página: {txt}")
                    return link
            except: pass
        elif ">" in txt or "»" in txt or "next" in txt.lower():
            log(f"  Encontrado link navegación: '{txt}'")
            return link
    
    # Método 3: Buscar en toda la página elementos que parezcan pagination
    page_text = page.inner_text("body")
    # Buscar patrones como "1 2 3 4 5" o "Page 1 of 5"
    import re as re_module
    page_match = re_module.search(r"Page\s+\d+\s+of\s+(\d+)", page_text, re.I)
    if page_match:
        total_pages = int(page_match.group(1))
        log(f"  Detectadas {total_pages} páginas totales")
        if current_page < total_pages:
            # Buscar el número siguiente
            for link in all_links:
                txt = link.inner_text().strip()
                if txt.isdigit() and int(txt) == current_page + 1:
                    return link
    
    log(f"  No se encontró botón para página {current_page + 1}")
    return None

def run_scraper(max_pages=10):
    log(f"Iniciando Estafeta Scraper v6.2 - Paginación completa. Max páginas: {max_pages}")
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            page = browser.new_page()
            page.goto(URL_LOGIN); page.fill("input[type=password]", PASS)
            for i in page.query_selector_all("input[type=text]"):
                if i.is_visible(): i.fill(USER); break
            page.click("input[type=submit]"); page.goto(URL_TABLA, wait_until="networkidle")
            
            for pg in range(1, max_pages + 1):
                log(f"=== PROCESANDO PÁGINA {pg} ===")
                rows = page.query_selector_all("table tr")
                log(f"  {len(rows)-1} filas encontradas en esta página")
                
                for i in range(1, len(rows)):
                    cols = rows[i].query_selector_all("td")
                    if len(cols) < 6: continue
                    guia = cols[1].inner_text().strip()
                    estatus = cols[5].inner_text().strip()
                    
                    # Extraer fecha de la columna correcta (índice 3 o 4)
                    fecha_real = None
                    fecha_text = cols[3].inner_text().strip() if len(cols) > 3 else ""
                    if not fecha_text or fecha_text.startswith("$"):
                        fecha_text = cols[2].inner_text().strip() if len(cols) > 2 else ""
                    fecha_real = parse_date_from_estafeta(fecha_text)
                    
                    # Navegacion Directa para obtener detalles
                    qty = None
                    link = cols[5].query_selector("a")
                    if link:
                        detail_url = link.get_attribute("href")
                        if detail_url:
                            if not detail_url.startswith("http"): detail_url = "https://www.estafetamembers.com/Ebay_FE_UI/" + detail_url
                            log(f"  -> Navegando a detalles: {guia}")
                            qty = get_qty_from_details(page, detail_url)
                            page.goto(URL_TABLA, wait_until="networkidle")
                    
                    precio = None
                    if "$" in (fr := cols[4].inner_text().strip()):
                        try: precio = float(fr.replace("$","").replace(",",""))
                        except: pass
                    
                    # Payload con fecha correcta
                    payload = {
                        "guia_usa": guia, 
                        "precio": precio, 
                        "cantidad_productos": qty, 
                        "estatus": estatus, 
                        "updated_at": datetime.now().isoformat()
                    }
                    if fecha_real:
                        payload["fecha"] = fecha_real
                    
                    upsert(payload)
                    if fecha_real:
                        log(f"  ✓ {guia} | {fecha_real} | ${precio}" if precio else f"  ✓ {guia} | {fecha_real}")
                    else:
                        log(f"  ⚠ {guia} | sin fecha (raw: '{fecha_text[:30]}')")
                
                # Navegación a siguiente página
                log(f"  Buscando siguiente página después de página {pg}...")
                next_btn = find_next_page_button(page, pg)
                
                if next_btn and next_btn.is_visible():
                    log(f"  → Haciendo clic en siguiente página...")
                    next_btn.click()
                    page.wait_for_load_state("networkidle")
                    time.sleep(1)  # Esperar que cargue
                else:
                    log(f"  ✗ No hay más páginas (fin en página {pg})")
                    break
                    
            browser.close()
            log(f"Scraper completado: {pg} páginas procesadas")
    except Exception as e: log(f"Falla: {e}")

if __name__ == "__main__":
    run_scraper(max_pages=5)
