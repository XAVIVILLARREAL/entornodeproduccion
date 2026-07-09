#!/usr/bin/env python3
import base64
import sys

# Read from stdin
data = sys.stdin.read()
# Extract base64 after "ENCODED:"
if "ENCODED:" in data:
    b64_data = data.split("ENCODED:")[1].strip()
else:
    b64_data = data.strip()

# Decode
content = base64.b64decode(b64_data).decode('utf-8')
with open('/app/ebay_stealth_scraper.py', 'w') as f:
    f.write(content)
print("OK")