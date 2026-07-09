$fixScript = @'
import re
import sys

# Read the file
with open('/app/ebay_stealth_scraper.py', 'r', encoding='utf-8') as f:
    content = f.read()

# Find and replace the driver line
old_line = 'driver = uc.Chrome(options=opciones, version_main=134)'
new_lines = '''CHROME_PATH = "/ms-playwright/chromium-1217/chrome-linux64/chrome"
        driver = uc.Chrome(options=opciones, executable_path=CHROME_PATH)'''

content = content.replace(old_line, new_lines)

# Write back
with open('/app/ebay_stealth_scraper.py', 'w', encoding='utf-8') as f:
    f.write(content)

print("Fix applied!")
'@

$fixScript | docker exec -i ebay_stealth_bot python3 -