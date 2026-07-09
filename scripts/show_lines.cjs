const fs = require('fs');
const c = fs.readFileSync('scripts/ebay_stealth_scraper.py', 'utf8');
const lines = c.split('\n');
for (let i = 195; i < 205; i++) {
    console.log(i + ': ' + lines[i]);
}