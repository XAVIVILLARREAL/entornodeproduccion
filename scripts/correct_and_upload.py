#!/usr/bin/env python3
"""Fix file by removing bad lines and upload"""

import base64
import sys

# Read local file
with open('scripts/ebay_stealth_scraper.py', 'r') as f:
    content = f.read()

# Fix: remove lines that break try/except blocks
lines = content.split('\n')
fixed_lines = []
skip_next = False

for i, line in enumerate(lines):
    # Skip lines that break try/except blocks
    if '        driver.get(img_url)' in line and i > 0:
        prev = lines[i-1] if i > 0 else ''
        if 'try:' in prev or prev.strip().startswith('#'):
            continue
    fixed_lines.append(line)

fixed_content = '\n'.join(fixed_lines)

# Encode to base64
encoded = base64.b64encode(fixed_content.encode('utf-8')).decode('ascii')
print(f"ENCODED:{len(encoded)}")
print(encoded)