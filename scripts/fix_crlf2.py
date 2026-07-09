#!/usr/bin/env python3
"""Fix file with CRLF"""

with open('/app/ebay_stealth_scraper.py', 'rb') as f:
    content = f.read()

# Convert CRLF to LF
content = content.replace(b'\r\n', b'\n')

# Remove bad line after try:
content = content.replace(b'try:\n        driver.get(img_url)\n', b'try:\n')

# Convert back to CRLF
content = content.replace(b'\n', b'\r\n')

with open('/app/ebay_stealth_scraper.py', 'wb') as f:
    f.write(content)
print("Fixed!")