// Modo Dios v2 - Análisis del contenedor ebay_stealth_bot
// Usa GET con ?cmd= como los scripts que SÍ funcionan
const https = require('https');
const fs = require('fs');
const API_URL = 'mcp-server.xtremediagnostics.com';
const API_KEY = 'xtreme-god-v3-8f2d9a1b4c';

const outputLines = [];

function log(msg) {
  console.log(msg);
  outputLines.push(msg);
}

function escapeUrl(str) {
  return encodeURIComponent(str);
}

function godCommandGET(cmd) {
  return new Promise((resolve, reject) => {
    const path = '/shell/exec?cmd=' + escapeUrl(cmd);
    const options = {
      hostname: API_URL,
      path: path,
      method: 'GET',
      headers: {
        'X-API-Key': API_KEY
      },
      rejectUnauthorized: false,
      timeout: 30000
    };
    const req = https.request(options, (res) => {
      let body = '';
      res.on('data', chunk => body += chunk);
      res.on('end', () => {
        try {
          const parsed = JSON.parse(body);
          resolve(parsed);
        } catch(e) {
          resolve({ stdout: body, stderr: '' });
        }
      });
    });
    req.on('error', e => reject(e.message));
    req.on('timeout', () => { req.destroy(); reject('TIMEOUT'); });
    req.end();
  });
}

async function main() {
  log('=========================================');
  log(' MODO DIOS v2 - ANALIZANDO EBAY_STEALTH_BOT');
  log('=========================================\n');

  // 1. Listar todos los contenedores Docker
  log('===== [1] CONTENEDORES DOCKER =====');
  try {
    const r1 = await godCommandGET("docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'");
    log('STDOUT:\n' + (r1.stdout || ''));
    if (r1.stderr) log('STDERR:\n' + r1.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 2. Ver contenedor específico ebay_stealth_bot
  log('\n===== [2] DOCKER INSPECT EBAY_STEALTH_BOT =====');
  try {
    const r2 = await godCommandGET('docker inspect ebay_stealth_bot 2>&1 | head -80');
    log('STDOUT:\n' + (r2.stdout || ''));
    if (r2.stderr) log('STDERR:\n' + r2.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 3. Logs recientes
  log('\n===== [3] LOGS RECIENTES (últimas 100 líneas) =====');
  try {
    const r3 = await godCommandGET('docker logs ebay_stealth_bot --tail 100 2>&1');
    log('STDOUT:\n' + (r3.stdout || '(sin logs)'));
    if (r3.stderr) log('STDERR:\n' + r3.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 4. Listar archivos dentro del contenedor
  log('\n===== [4] ARCHIVOS EN EL CONTENEDOR =====');
  try {
    const r4 = await godCommandGET('docker exec ebay_stealth_bot ls -la / 2>&1');
    log('RAÍZ:\n' + (r4.stdout || ''));
    if (r4.stderr) log('STDERR:\n' + r4.stderr);
  } catch(e) { log('ERROR: ' + e); }

  try {
    const r4b = await godCommandGET('docker exec ebay_stealth_bot sh -c "ls -la /app 2>/dev/null || echo NO_APP_DIR; ls -la /home 2>/dev/null || echo NO_HOME; ls -la /opt 2>/dev/null || echo NO_OPT" 2>&1');
    log('\nDIRS DE TRABAJO:\n' + (r4b.stdout || ''));
    if (r4b.stderr) log('STDERR:\n' + r4b.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 5. Python files
  log('\n===== [5] ARCHIVOS .PY =====');
  try {
    const r5 = await godCommandGET('docker exec ebay_stealth_bot sh -c "find / -name \"*.py\" -type f 2>/dev/null | head -30" 2>&1');
    log('Archivos Python:\n' + (r5.stdout || 'NINGUNO'));
    if (r5.stderr) log('STDERR:\n' + r5.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 6. Archivos de configuración
  log('\n===== [6] ARCHIVOS .ENV .JSON .YML =====');
  try {
    const r6 = await godCommandGET('docker exec ebay_stealth_bot sh -c "find / -name \"*.env\" -o -name \"*.json\" -o -name \"*.yml\" -o -name \"*.yaml\" -o -name \"*.cfg\" -o -name \"*.toml\" 2>/dev/null | grep -v node_modules | grep -v __pycache__ | head -20" 2>&1');
    log('Archivos Config:\n' + (r6.stdout || 'NINGUNO'));
    if (r6.stderr) log('STDERR:\n' + r6.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 7. Mostrar contenido scraper principal
  log('\n===== [7] CÓDIGO PRINCIPAL DEL BOT =====');
  try {
    const r7 = await godCommandGET('docker exec ebay_stealth_bot sh -c "ls -la /*.py /app/*.py /home/*.py /opt/*.py /tmp/*.py 2>/dev/null" 2>&1');
    log('Python files root:\n' + (r7.stdout || 'NO PY FILES FOUND'));
    if (r7.stdout) {
      const lines = r7.stdout.split('\n').filter(l => l.includes('.py'));
      for (const line of lines.slice(0, 5)) {
        const parts = line.trim().split(/\s+/);
        const filePath = parts[parts.length - 1];
        if (filePath && filePath.endsWith('.py')) {
          log(`\n--- CONTENIDO: ${filePath} ---`);
          const rCode = await godCommandGET(`docker exec ebay_stealth_bot cat "${filePath}" 2>&1 | head -150`);
          log(rCode.stdout || '(vacio)');
        }
      }
    }
  } catch(e) { log('ERROR: ' + e); }

  // 8. Imagen Docker del contenedor
  log('\n===== [8] IMAGEN Y PUERTOS =====');
  try {
    const r8 = await godCommandGET("docker inspect ebay_stealth_bot --format 'Image: {{.Config.Image}}\nPorts: {{json .NetworkSettings.Ports}}\nEnv: {{range .Config.Env}}{{.}}\n{{end}}' 2>&1");
    log('Info:\n' + (r8.stdout || ''));
    if (r8.stderr) log('STDERR:\n' + r8.stderr);
  } catch(e) { log('ERROR: ' + e); }

  // 9. Ver procesos corriendo dentro
  log('\n===== [9] PROCESOS DENTRO DEL CONTENEDOR =====');
  try {
    const r9 = await godCommandGET('docker top ebay_stealth_bot 2>&1');
    log('Procesos:\n' + (r9.stdout || '(sin info)'));
    if (r9.stderr) log('STDERR:\n' + r9.stderr);
  } catch(e) { log('ERROR: ' + e); }

  log('\n=========================================');
  log(' ANÁLISIS COMPLETADO');
  log('=========================================');

  // Guardar a archivo
  fs.writeFileSync('c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/ebay_bot_analysis.txt', outputLines.join('\n'), 'utf8');
  log('\n✅ Output guardado en ebay_bot_analysis.txt');
}

main().catch(e => {
  log('FATAL: ' + e.message);
  fs.writeFileSync('c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/ebay_bot_analysis.txt', outputLines.join('\n'), 'utf8');
});