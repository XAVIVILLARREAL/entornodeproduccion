const fs = require('fs');
const c = fs.readFileSync('scripts/ebay_stealth_scraper.py', 'utf8');
const lines = c.split('\n');
const fixed = [];
for (let i = 0; i < lines.length; i++) {
    const l = lines[i];
    const prev = i > 0 ? lines[i-1] : '';
    // Skip driver.get(img_url) right after try:
    if (l.includes('        driver.get(img_url)') && prev.includes('try:')) {
        continue;
    }
    fixed.push(l);
}
fs.writeFileSync('scripts/ebay_stealth_fixed.py', fixed.join('\n'));
console.log('Fixed: ' + fixed.length + ' lines from ' + lines.length);