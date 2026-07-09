#!/usr/bin/env python3
"""Script para agregar parse_producto y mejorado_match al bot de eBay"""

content = open("/app/ebay_playwright_scraper.py", "r").read()

# Add the functions before match_con_catalogo
new_functions = '''
# ==========================================
# PARSEO DE PRODUCTO
# ==========================================
import re

def parse_producto(titulo):
    """Extrae componentes del título del producto"""
    result = {"tipo": None, "marca": None, "modelo": None, "procesador": None, "ram": None, "disco": None, "categoria": None}
    titulo_lower = titulo.lower()
    
    # Detectar tipo
    if any(w in titulo_lower for w in ["laptop", "notebook", "portatil"]):
        result["tipo"] = "laptop"
    elif any(w in titulo_lower for w in ["desktop", "pc", "torre", "all-in-one"]):
        result["tipo"] = "desktop"
    elif any(w in titulo_lower for w in ["cpu", "procesador", "ryzen", "intel"]):
        result["tipo"] = "componente"
        result["categoria"] = "cpu"
    elif any(w in titulo_lower for w in ["ram", "memoria", "ddr4", "ddr5"]):
        result["tipo"] = "componente"
        result["categoria"] = "ram"
    elif any(w in titulo_lower for w in ["ssd", "hdd", "nvme", "disco"]):
        result["tipo"] = "componente"
        result["categoria"] = "storage"
    elif any(w in titulo_lower for w in ["gpu", "grafica", "rtx", "gtx"]):
        result["tipo"] = "componente"
        result["categoria"] = "gpu"
    
    # Marcas
    marcas = ["dell", "hp", "lenovo", "asus", "acer", "apple", "macbook", "msi"]
    for marca in marcas:
        if marca in titulo_lower:
            result["marca"] = marca.title()
            break
    
    # Procesador
    if "i9" in titulo_lower: result["procesador"] = "Intel i9"
    elif "i7" in titulo_lower: result["procesador"] = "Intel i7"
    elif "i5" in titulo_lower: result["procesador"] = "Intel i5"
    elif "i3" in titulo_lower: result["procesador"] = "Intel i3"
    elif "ryzen 9" in titulo_lower or "r9" in titulo_lower: result["procesador"] = "AMD Ryzen 9"
    elif "ryzen 7" in titulo_lower or "r7" in titulo_lower: result["procesador"] = "AMD Ryzen 7"
    elif "ryzen 5" in titulo_lower or "r5" in titulo_lower: result["procesador"] = "AMD Ryzen 5"
    
    # RAM
    ram_match = re.search(r"(\\d{1,2})\\s*gb\\s*(ram|memory)?", titulo_lower)
    if ram_match: result["ram"] = f"{ram_match.group(1)}GB"
    
    # Disco
    if "tb" in titulo_lower:
        disco_match = re.search(r"(\\d)\\s*tb", titulo_lower)
        if disco_match: result["disco"] = f"{disco_match.group(1)}TB"
    elif "ssd" in titulo_lower or "nvme" in titulo_lower:
        disco_match = re.search(r"(\\d{3,4})\\s*(gb|g)", titulo_lower)
        if disco_match: result["disco"] = f"{disco_match.group(1)}GB SSD"
    
    return result

def mejorado_match(producto_nombre, catalogo):
    """Match mejorado usando parse_producto"""
    parsed = parse_producto(producto_nombre)
    producto_lower = producto_nombre.lower()
    
    best_match = None
    best_score = 0
    
    for item in catalogo:
        item_nombre = item.get("producto_servicio", "")
        item_lower = item_nombre.lower()
        score = 0
        
        if parsed.get("tipo") and parsed["tipo"] in item_lower: score += 30
        if parsed.get("marca") and parsed["marca"].lower() in item_lower: score += 25
        if parsed.get("procesador") and parsed["procesador"].lower() in item_lower: score += 20
        if parsed.get("ram") and parsed["ram"].lower() in item_lower: score += 15
        
        prod_words = set(producto_lower.split())
        item_words = set(item_lower.split())
        common = prod_words & item_words
        keyword_score = (len(common) / max(len(prod_words), 1)) * 10
        score += keyword_score
        
        if score > best_score and score >= 25:
            best_score = score
            best_match = item
    
    return best_match, parsed

'''

if "def parse_producto" not in content:
    content = content.replace("def match_con_catalogo(producto_nombre):", new_functions + "def match_con_catalogo(producto_nombre):")
    print("Added parse_producto and mejorado_match")
else:
    print("Functions already exist")

# Update guardar_compra_en_supabase to use the parsed data
old_save = '"producto": compra.get("producto", ""),'
new_save = '''"producto": compra.get("producto", ""),
            "marca": parse_producto(compra.get("producto", "")).get("marca"),
            "tipo": parse_producto(compra.get("producto", "")).get("tipo"),
            "procesador": parse_producto(compra.get("producto", "")).get("procesador"),
            "ram": parse_producto(compra.get("producto", "")).get("ram"),
            "disco": parse_producto(compra.get("producto", "")).get("disco"),'''

if old_save in content:
    content = content.replace(old_save, new_save)
    print("Updated guardar payload")
else:
    print("Payload already updated or pattern not found")

# Update match_con_catalogo to use mejorado_match
old_match = '''    catalogo = res.json()

        # Similitud simple con keywords
        producto_lower = producto_nombre.lower()
        keywords = set(producto_lower.split())

        best_match = None
        best_score = 0

        for item in catalogo:
            item_nombre = item.get('producto_servicio', '').lower()
            item_keywords = set(item_nombre.split())

            # Calcular intersecciÃ³n
            common = keywords & item_keywords
            if len(common) > 0:
                score = len(common) / max(len(keywords), 1)
                if score > best_score and score > 0.3:
                    best_score = score
                    best_match = item

        return best_match'''

new_match = '''    catalogo = res.json()

        # Usar match mejorado
        best_match, parsed = mejorado_match(producto_nombre, catalogo)
        
        if best_match:
            log("MATCH", f"Match: {producto_nombre[:40]} -> {best_match.get('producto_servicio', '')[:40]}")
            log("MATCH", f"  Tipo: {parsed.get('tipo')}, Marca: {parsed.get('marca')}, Proc: {parsed.get('procesador')}")

        return best_match'''

if "# Similitud simple con keywords" in content:
    content = content.replace(old_match, new_match)
    print("Updated match_con_catalogo")
else:
    print("Match already updated or pattern not found")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)

print("Done")