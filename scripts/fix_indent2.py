#!/usr/bin/env python3
"""Eliminar líneas problemáticas después de try:"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    lines = f.readlines()

new_lines = []
i = 0
while i < len(lines):
    line = lines[i]
    
    # Si encontramos try: seguido de driver.get(img_url) sin indentación
    if i > 0 and '        try:' in lines[i-1] and line.strip() == 'driver.get(img_url)':
        i += 1
        continue
    
    new_lines.append(line)
    i += 1

content = ''.join(new_lines)

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)

print("OK - Líneas eliminadas")