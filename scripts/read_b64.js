var fs = require('fs');
var content = fs.readFileSync('scripts/container_b64.txt', 'utf8');
console.log('File length:', content.length);
console.log('First 200 chars:', content.substring(0, 200));