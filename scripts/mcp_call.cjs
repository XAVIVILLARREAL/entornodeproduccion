// MCP Server caller - Simple HTTP GET
const https = require('https');

const cmd = process.argv[2];
if (!cmd) {
  console.error('Usage: node mcp_call.cjs "command"');
  process.exit(1);
}

const url = 'https://mcp-server.xtremediagnostics.com/shell/exec?cmd=' + encodeURIComponent(cmd);
const options = {
  headers: {
    'X-API-Key': 'xtreme-god-v3-8f2d9a1b4c'
  }
};

https.get(url, options, (res) => {
  let data = '';
  res.on('data', chunk => data += chunk);
  res.on('end', () => {
    try {
      const json = JSON.parse(data);
      if (json.stdout) console.log(json.stdout);
      if (json.stderr) console.error(json.stderr);
      if (json.code) process.exitCode = json.code;
    } catch(e) {
      console.log(data);
    }
  });
}).on('error', (e) => {
  console.error('Error:', e.message);
  process.exit(1);
});