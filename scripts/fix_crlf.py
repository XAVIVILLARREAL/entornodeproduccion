#!/usr/bin/env python3
"""Eliminar línea 199 con manejo de CRLF"""

with open('/app/ebay_stealth_scraper.py', 'rb') as f:
    content = f.read()

# Convertir CRLF a LF para procesamiento
content = content.replace(b'\r\n', b'\n')

lines = content.split(b'\n')
print(f"Líneas: {len(lines)}")

# Buscar y eliminar línea problemática
new_lines = []
found = False
for i, line in enumerate(lines):
    # Buscar "try:" seguido de línea con driver.get(img_url)
    if i > 0 and line == b'' and i+1 < len(lines):
        if lines[i-1] == b'        try:' and lines[i+1].strip() == b'driver.get(img_url)':
            print(f"Eliminando línea {i+1} y {i+2}")
            found = True
            continue
    new_lines.append(line)

if found:
    content = b'\n'.join(new_lines)
    # Volver a CRLF
    content = content.replace(b'\n', b'\r\n')
    with open('/app/ebay_stealth_scraper.py', 'wb') as f:
        f.write(content)
    print("OK - Archivo corregido")
else:
    print("Patrón no encontrado")