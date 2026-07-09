# Create parse_producto function and improve match
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/add_parse.sh << "PARSEEND"
#!/bin/bash

cat > /tmp/parse_producto.py << "PARSECODE"
import re

def parse_producto(titulo):
    """Extrae componentes del título del producto"""
    result = {
        "tipo": None,       # laptop, desktop, componente
        "marca": None,      # Dell, HP, Lenovo, etc.
        "modelo": None,     # Modelo específico
        "procesador": None, # i5, i7, Ryzen, etc.
        "ram": None,        # 8GB, 16GB, etc.
        "disco": None,      # 256GB, 512GB, 1TB
        "categoria": None    # cpu, gpu, ram, storage, etc.
    }
    
    titulo_lower = titulo.lower()
    
    # Detectar tipo
    if any(w in titulo_lower for w in ["laptop", "notebook", "portatil"]):
        result["tipo"] = "laptop"
    elif any(w in titulo_lower for w in ["desktop", "pc", "torre", "all-in-one"]):
        result["tipo"] = "desktop"
    elif any(w in titulo_lower for w in ["cpu", "procesador", "ryzen", "intel", "i3", "i5", "i7", "i9"]):
        result["tipo"] = "componente"
        result["categoria"] = "cpu"
    elif any(w in titulo_lower for w in ["ram", "memoria", "ddr4", "ddr5"]):
        result["tipo"] = "componente"
        result["categoria"] = "ram"
    elif any(w in titulo_lower for w in ["ssd", "hdd", "nvme", "disco"]):
        result["tipo"] = "componente"
        result["categoria"] = "storage"
    elif any(w in titulo_lower for w in ["gpu", "grafica", "rtx", "gtx", "rx "]):
        result["tipo"] = "componente"
        result["categoria"] = "gpu"
    
    # Marcas
    marcas = ["dell", "hp", "lenovo", "asus", "acer", "apple", "macbook", "msi", "gigabyte", "razer", "samsung", "lg", "microsoft", "surface"]
    for marca in marcas:
        if marca in titulo_lower:
            result["marca"] = marca.title()
            break
    
    # Procesador
    if "i9" in titulo_lower:
        result["procesador"] = "Intel i9"
    elif "i7" in titulo_lower:
        result["procesador"] = "Intel i7"
    elif "i5" in titulo_lower:
        result["procesador"] = "Intel i5"
    elif "i3" in titulo_lower:
        result["procesador"] = "Intel i3"
    elif "ryzen 9" in titulo_lower or "r9" in titulo_lower:
        result["procesador"] = "AMD Ryzen 9"
    elif "ryzen 7" in titulo_lower or "r7" in titulo_lower:
        result["procesador"] = "AMD Ryzen 7"
    elif "ryzen 5" in titulo_lower or "r5" in titulo_lower:
        result["procesador"] = "AMD Ryzen 5"
    
    # RAM
    ram_match = re.search(r"(\d{1,2})\s*gb\s*(ram|memory)?", titulo_lower)
    if ram_match:
        result["ram"] = f"{ram_match.group(1)}GB"
    
    # Disco
    if "tb" in titulo_lower:
        disco_match = re.search(r"(\d)\s*tb", titulo_lower)
        if disco_match:
            result["disco"] = f"{disco_match.group(1)}TB"
    elif "ssd" in titulo_lower or "nvme" in titulo_lower:
        disco_match = re.search(r"(\d{3,4})\s*(gb|g)", titulo_lower)
        if disco_match:
            result["disco"] = f"{disco_match.group(1)}GB SSD"
    
    return result

def mejorado_match(producto_nombre, catalogo):
    """Match mejorado usando parse_producto"""
    parsed = parse_producto(producto_nombre)
    producto_lower = producto_nombre.lower()
    
    best_match = None
    best_score = 0
    
    for item in catalogo:
        item_nombre = item.get('producto_servicio', '')
        item_lower = item_nombre.lower()
        score = 0
        
        # Si tienen el mismo tipo, bonus
        if parsed.get('tipo'):
            if parsed['tipo'] in item_lower:
                score += 30
        
        # Si tienen la misma marca, bonus
        if parsed.get('marca'):
            if parsed['marca'].lower() in item_lower:
                score += 25
        
        # Si tienen el mismo procesador, bonus
        if parsed.get('procesador'):
            if parsed['procesador'].lower() in item_lower:
                score += 20
        
        # Si tienen la misma RAM, bonus
        if parsed.get('ram'):
            if parsed['ram'].lower() in item_lower:
                score += 15
        
        # Similitud de keywords
        prod_words = set(producto_lower.split())
        item_words = set(item_lower.split())
        common = prod_words & item_words
        keyword_score = (len(common) / max(len(prod_words), 1)) * 10
        score += keyword_score
        
        if score > best_score and score >= 25:
            best_score = score
            best_match = item
    
    return best_match, parsed
PARSECODE

# Read the file
sed -i '/def match_con_catalogo/i\
# ==========================================\
# PARSEO DE PRODUCTO\
# ==========================================\
\
def parse_producto(titulo):\
    """Extrae componentes del título del producto"""\
    result = {"tipo": None, "marca": None, "modelo": None, "procesador": None, "ram": None, "disco": None, "categoria": None}\
    titulo_lower = titulo.lower()\
    \
    # Detectar tipo\
    if any(w in titulo_lower for w in ["laptop", "notebook", "portatil"]):\
        result["tipo"] = "laptop"\
    elif any(w in titulo_lower for w in ["desktop", "pc", "torre", "all-in-one"]):\
        result["tipo"] = "desktop"\
    elif any(w in titulo_lower for w in ["cpu", "procesador", "ryzen", "intel"]):\
        result["tipo"] = "componente"\
        result["categoria"] = "cpu"\
    elif any(w in titulo_lower for w in ["ram", "memoria", "ddr4", "ddr5"]):\
        result["tipo"] = "componente"\
        result["categoria"] = "ram"\
    elif any(w in titulo_lower for w in ["ssd", "hdd", "nvme", "disco"]):\
        result["tipo"] = "componente"\
        result["categoria"] = "storage"\
    elif any(w in titulo_lower for w in ["gpu", "grafica", "rtx", "gtx"]):\
        result["tipo"] = "componente"\
        result["categoria"] = "gpu"\
    \
    # Marcas\
    marcas = ["dell", "hp", "lenovo", "asus", "acer", "apple", "macbook", "msi"]\
    for marca in marcas:\
        if marca in titulo_lower:\
            result["marca"] = marca.title()\
            break\
    \
    # Procesador\
    if "i9" in titulo_lower: result["procesador"] = "Intel i9"\
    elif "i7" in titulo_lower: result["procesador"] = "Intel i7"\
    elif "i5" in titulo_lower: result["procesador"] = "Intel i5"\
    elif "i3" in titulo_lower: result["procesador"] = "Intel i3"\
    elif "ryzen 9" in titulo_lower or "r9" in titulo_lower: result["procesador"] = "AMD Ryzen 9"\
    elif "ryzen 7" in titulo_lower or "r7" in titulo_lower: result["procesador"] = "AMD Ryzen 7"\
    elif "ryzen 5" in titulo_lower or "r5" in titulo_lower: result["procesador"] = "AMD Ryzen 5"\
    \
    # RAM\
    import re\
    ram_match = re.search(r"(\d{1,2})\s*gb\s*(ram|memory)?", titulo_lower)\
    if ram_match: result["ram"] = f"{ram_match.group(1)}GB"\
    \
    # Disco\
    if "tb" in titulo_lower:\
        disco_match = re.search(r"(\d)\s*tb", titulo_lower)\
        if disco_match: result["disco"] = f"{disco_match.group(1)}TB"\
    elif "ssd" in titulo_lower or "nvme" in titulo_lower:\
        disco_match = re.search(r"(\d{3,4})\s*(gb|g)", titulo_lower)\
        if disco_match: result["disco"] = f"{disco_match.group(1)}GB SSD"\
    \
    return result\
\
def mejorado_match(producto_nombre, catalogo):\
    """Match mejorado usando parse_producto"""\
    parsed = parse_producto(producto_nombre)\
    producto_lower = producto_nombre.lower()\
    \
    best_match = None\
    best_score = 0\
    \
    for item in catalogo:\
        item_nombre = item.get("producto_servicio", "")\
        item_lower = item_nombre.lower()\
        score = 0\
        \
        if parsed.get("tipo") and parsed["tipo"] in item_lower: score += 30\
        if parsed.get("marca") and parsed["marca"].lower() in item_lower: score += 25\
        if parsed.get("procesador") and parsed["procesador"].lower() in item_lower: score += 20\
        if parsed.get("ram") and parsed["ram"].lower() in item_lower: score += 15\
        \
        prod_words = set(producto_lower.split())\
        item_words = set(item_lower.split())\
        common = prod_words \& item_words\
        keyword_score = (len(common) / max(len(prod_words), 1)) * 10\
        score += keyword_score\
        \
        if score > best_score and score >= 25:\
            best_score = score\
            best_match = item\
    \
    return best_match, parsed\
\
' /app/ebay_playwright_scraper.py

echo "Parse functions added"
PARSEEND'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Result:"
Write-Host $r.stdout