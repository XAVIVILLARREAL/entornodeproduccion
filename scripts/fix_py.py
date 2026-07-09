#!/usr/bin/env python3
"""Fix file properly"""

with open('/app/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Fix: remove the bad line after try:
import re
# Pattern: "try:\n        driver.get(img_url)\n"
content = re.sub(r'try:\n        driver\.get\(img_url\)\n', 'try:\n', content)

with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)
print("Fixed!")