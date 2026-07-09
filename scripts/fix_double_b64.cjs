const fs = require('fs');
const content = fs.readFileSync('scripts/container_b64.txt', 'utf8').trim();
// The container file is double-encoded in base64
// First decode
const decoded1 = Buffer.from(content, 'base64').toString('utf8');
// Check if it's still base64 (double encoded)
if (decoded1.match(/^[A-Za-z0-9+\/=]+$/)) {
    // Double encoded - decode again
    const decoded2 = Buffer.from(decoded1, 'base64').toString('utf8');
    fs.writeFileSync('scripts/ebay_stealth_decoded.py', decoded2);
    console.log('Double encoded - decoded to:', decoded2.length, 'chars');
} else {
    fs.writeFileSync('scripts/ebay_stealth_decoded.py', decoded1);
    console.log('Single encoded - saved:', decoded1.length, 'chars');
}

// Show first 500 chars
const decoded = fs.readFileSync('scripts/ebay_stealth_decoded.py', 'utf8');
console.log('First 500 chars:');
console.log(decoded.substring(0, 500));