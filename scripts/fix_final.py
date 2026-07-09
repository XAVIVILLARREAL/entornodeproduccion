#!/usr/bin/env python3
"""Convertir a Unix y eliminar línea problemática"""

with open('/app/ebay_stealth_scraper.py', 'rb') as f:
    content = f.read()

# Convertir CRLF a LF
content = content.replace(b'\r\n', b'\n')
lines = content.split(b'\n')

# Buscar línea con driver.get(img_url) sin indentación de 8 espacios
new_lines = []
skip_next = False

for i, line in enumerate(lines):
    if skip_next:
        skip_next = False
        continue
    
    # Si la línea actual es vacía y la siguiente es driver.get(img_url)
    if line == b'' and i+1 < len(lines) and lines[i+1].strip() == b'driver.get(img_url)':
        skip_next = True  # Saltar esta línea y la siguiente
        continue
    
    new_lines.append(line)

content = b'\n'.join(new_lines)

with open('/app/ebay_stealth_scraper.py', 'wb') as f:
    f.write(content)

print("OK - Convertido a Unix y corregido")