# Upload and run the parse script
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/add_parse.py << "ADDPARSE"
#!/usr/bin/env python3
content = open("/app/ebay_playwright_scraper.py", "r").read()

new_functions = """
# ==========================================
# PARSEO DE PRODUCTO
# ==========================================
import re

def parse_producto(titulo):
    result = {"tipo": None, "marca": None, "modelo": None, "procesador": None, "ram": None, "disco": None, "categoria": None}
    titulo_lower = titulo.lower()
    
    if any(w in titulo_lower for w in ["laptop", "notebook", "portatil"]): result["tipo"] = "laptop"
    elif any(w in titulo_lower for w in ["desktop", "pc", "torre", "all-in-one"]): result["tipo"] = "desktop"
    elif any(w in titulo_lower for w in ["cpu", "procesador", "ryzen", "intel"]): result["tipo"] = "componente"; result["categoria"] = "cpu"
    elif any(w in titulo_lower for w in ["ram", "memoria", "ddr4", "ddr5"]): result["tipo"] = "componente"; result["categoria"] = "ram"
    elif any(w in titulo_lower for w in ["ssd", "hdd", "nvme", "disco"]): result["tipo"] = "componente"; result["categoria"] = "storage"
    elif any(w in titulo_lower for w in ["gpu", "grafica", "rtx", "gtx"]): result["tipo"] = "componente"; result["categoria"] = "gpu"
    
    marcas = ["dell", "hp", "lenovo", "asus", "acer", "apple", "macbook", "msi"]
    for marca in marcas:
        if marca in titulo_lower: result["marca"] = marca.title(); break
    
    if "i9" in titulo_lower: result["procesador"] = "Intel i9"
    elif "i7" in titulo_lower: result["procesador"] = "Intel i7"
    elif "i5" in titulo_lower: result["procesador"] = "Intel i5"
    elif "i3" in titulo_lower: result["procesador"] = "Intel i3"
    elif "ryzen 9" in titulo_lower or "r9" in titulo_lower: result["procesador"] = "AMD Ryzen 9"
    elif "ryzen 7" in titulo_lower or "r7" in titulo_lower: result["procesador"] = "AMD Ryzen 7"
    elif "ryzen 5" in titulo_lower or "r5" in titulo_lower: result["procesador"] = "AMD Ryzen 5"
    
    ram_match = re.search(r"(\d{1,2})\s*gb\s*(ram|memory)?", titulo_lower)
    if ram_match: result["ram"] = f"{ram_match.group(1)}GB"
    
    if "tb" in titulo_lower:
        disco_match = re.search(r"(\d)\s*tb", titulo_lower)
        if disco_match: result["disco"] = f"{disco_match.group(1)}TB"
    elif "ssd" in titulo_lower or "nvme" in titulo_lower:
        disco_match = re.search(r"(\d{3,4})\s*(gb|g)", titulo_lower)
        if disco_match: result["disco"] = f"{disco_match.group(1)}GB SSD"
    
    return result

def mejorado_match(producto_nombre, catalogo):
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
        score += (len(common) / max(len(prod_words), 1)) * 10
        
        if score > best_score and score >= 25:
            best_score = score
            best_match = item
    
    return best_match, parsed

"""

if "def parse_producto" not in content:
    content = content.replace("def match_con_catalogo(producto_nombre):", new_functions + "def match_con_catalogo(producto_nombre):")
    print("Added parse_producto and mejorado_match")
else:
    print("Functions already exist")

# Update payload
old_save = "\"producto\": compra.get(\"producto\", \"\"),"
new_save = '''"producto": compra.get("producto", ""),
            "marca": parse_producto(compra.get("producto", "")).get("marca"),
            "tipo": parse_producto(compra.get("producto", "")).get("tipo"),
            "procesador": parse_producto(compra.get("producto", "")).get("procesador"),
            "ram": parse_producto(compra.get("producto", "")).get("ram"),
            "disco": parse_producto(compra.get("producto", "")).get("disco"),'''

if old_save in content:
    content = content.replace(old_save, new_save)
    print("Updated guardar payload")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")
ADDPARSE'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Write:"
Write-Host $r.stdout