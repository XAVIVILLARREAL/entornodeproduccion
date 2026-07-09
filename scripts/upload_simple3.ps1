# Upload add_parse_simple.py using heredoc
$cmd = 'docker exec ebay_stealth_bot bash -c ''cat > /tmp/add_parse_simple.py << "ENDPY"
#!/usr/bin/env python3
import re
content = open("/app/ebay_playwright_scraper.py", "r").read()

new_func = """
def parse_producto(titulo):
    result = {"tipo": None, "marca": None, "modelo": None, "procesador": None, "ram": None, "disco": None, "categoria": None}
    tl = titulo.lower()
    if any(w in tl for w in ["laptop", "notebook", "portatil"]): result["tipo"] = "laptop"
    elif any(w in tl for w in ["desktop", "pc", "torre", "all-in-one"]): result["tipo"] = "desktop"
    elif any(w in tl for w in ["cpu", "procesador", "ryzen", "intel"]): result["tipo"] = "componente"; result["categoria"] = "cpu"
    elif any(w in tl for w in ["ram", "memoria", "ddr4", "ddr5"]): result["tipo"] = "componente"; result["categoria"] = "ram"
    elif any(w in tl for w in ["ssd", "hdd", "nvme", "disco"]): result["tipo"] = "componente"; result["categoria"] = "storage"
    elif any(w in tl for w in ["gpu", "grafica", "rtx", "gtx"]): result["tipo"] = "componente"; result["categoria"] = "gpu"
    marcas = ["dell", "hp", "lenovo", "asus", "acer", "apple", "macbook", "msi"]
    for m in marcas:
        if m in tl: result["marca"] = m.title(); break
    if "i9" in tl: result["procesador"] = "Intel i9"
    elif "i7" in tl: result["procesador"] = "Intel i7"
    elif "i5" in tl: result["procesador"] = "Intel i5"
    elif "i3" in tl: result["procesador"] = "Intel i3"
    elif "ryzen 9" in tl or "r9" in tl: result["procesador"] = "AMD Ryzen 9"
    elif "ryzen 7" in tl or "r7" in tl: result["procesador"] = "AMD Ryzen 7"
    elif "ryzen 5" in tl or "r5" in tl: result["procesador"] = "AMD Ryzen 5"
    m = re.search(r"(\d{1,2})\s*gb", tl)
    if m: result["ram"] = m.group(1) + "GB"
    m = re.search(r"(\d)\s*tb", tl)
    if m and "tb" in tl: result["disco"] = m.group(1) + "TB"
    else:
        m = re.search(r"(\d{3,4})\s*(gb|g)", tl)
        if m and ("ssd" in tl or "nvme" in tl): result["disco"] = m.group(1) + "GB SSD"
    return result

def mejorado_match(nombre, catalogo):
    parsed = parse_producto(nombre)
    pl = nombre.lower()
    best, best_score = None, 0
    for item in catalogo:
        il = item.get("producto_servicio", "").lower()
        score = 0
        if parsed.get("tipo") and parsed["tipo"] in il: score += 30
        if parsed.get("marca") and parsed["marca"].lower() in il: score += 25
        if parsed.get("procesador") and parsed["procesador"].lower() in il: score += 20
        if parsed.get("ram") and parsed["ram"].lower() in il: score += 15
        common = set(pl.split()) & set(il.split())
        score += (len(common) / max(len(set(pl.split())), 1)) * 10
        if score > best_score and score >= 25:
            best_score = score
            best = item
    return best, parsed
"""

if "def parse_producto" not in content:
    content = content.replace("def match_con_catalogo(producto_nombre):", new_func + "def match_con_catalogo(producto_nombre):")
    print("Added parse_producto")

old = "\"producto\": compra.get(\"producto\", \"\"),"
new = "\"producto\": compra.get(\"producto\", \"\"),\n            \"marca\": parse_producto(compra.get(\"producto\", \"\")).get(\"marca\"),\n            \"tipo\": parse_producto(compra.get(\"producto\", \"\")).get(\"tipo\"),"
if old in content:
    content = content.replace(old, new)
    print("Updated payload")

with open("/app/ebay_playwright_scraper.py", "w") as f:
    f.write(content)
print("Done")
ENDPY'''

$uri = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + [Uri]::EscapeDataString($cmd)
$r = Invoke-RestMethod -Uri $uri -Method GET -Headers @{'X-API-Key'='xtreme-god-v3-8f2d9a1b4c'} -TimeoutSec 60
Write-Host "Write:"
Write-Host $r.stdout