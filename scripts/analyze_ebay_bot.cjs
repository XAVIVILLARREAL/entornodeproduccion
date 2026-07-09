// Modo Dios - Análisis del contenedor ebay_stealth_bot
// Guarda output en archivo para evitar problemas de captura
const https = require('https');
const fs = require('fs');
const API_URL = 'mcp-server.xtremediagnostics.com';
const API_KEY = 'xtreme-god-v3-8f2d9a1b4c';

const outputLines = [];

function log(msg) {
  console.log(msg);
  outputLines.push(msg);
}

function godCommand(cmd) {
  return new Promise((resolve, reject) => {
    const data = JSON.stringify({ command: cmd });
    const options = {
      hostname: API_URL,
      path: '/shell/exec',
      method: 'POST',
      headers: {
        'X-API-Key': API_KEY,
        'Content-Type': 'application/json'
      },
      rejectUnauthorized: false,
      timeout: 20000
    };
    const req = https.request(options, (res) => {
      let body = '';
      res.on('data', chunk => body += chunk);
      res.on('end', () => resolve(body));
    });
    req.on('error', e => reject(e.message));
    req.on('timeout', () => { req.destroy(); reject('TIMEOUT'); });
    req.write(data);
    req.end();
  });
}

async function main() {
  log('========================================');
  log('  MODO DIOS - ANALIZANDO EBAY_STEALTH_BOT');
  log('========================================\n');

  // 1. Listar todos los contenedores Docker
  log('===== [1] CONTENEDORES DOCKER =====');
  try {
    const containers = await godCommand("docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Image}}'");
    log(containers || '(sin respuesta)');
  } catch(e) { log('ERROR: ' + e); }

  // 2. Inspeccionar config del contenedor ebay_stealth_bot
  log('\n===== [2] CONFIG DEL CONTENEDOR =====');
  try {
    const config = await godCommand('docker inspect ebay_stealth_bot --format "{{json .Config}}"');
    log(config || '(sin respuesta)');
  } catch(e) { log('ERROR: ' + e); }

  // 3. Ver logs recientes
  log('\n===== [3] LOGS RECIENTES (últimas 80 líneas) =====');
  try {
    const logs = await godCommand('docker logs ebay_stealth_bot --tail 80 2>&1');
    log(logs || '(sin logs)');
  } catch(e) { log('ERROR: ' + e); }

  // 4. Status y puertos
  log('\n===== [4] PUERTOS, VOLUMENES Y NETWORK =====');
  try {
    const mounts = await godCommand('docker inspect ebay_stealth_bot --format "{{json .Mounts}}"');
    log('Volumenes: ' + (mounts || 'vacio'));
    const ports = await godCommand('docker inspect ebay_stealth_bot --format "{{json .NetworkSettings.Ports}}"');
    log('Puertos: ' + (ports || 'vacio'));
    const env = await godCommand('docker inspect ebay_stealth_bot --format "{{range .Config.Env}}{{.}}\n{{end}}"');
    log('Variables ENV:\n' + (env || 'vacio'));
  } catch(e) { log('ERROR: ' + e); }

  log('\n===== [5] ARCHIVOS DENTRO DEL CONTENEDOR =====');
  try {
    // Intentar listar archivos
    const files = await godCommand('docker exec ebay_stealth_bot ls -la /app/ 2>&1');
    log('Contenido de /app/:\n' + (files || '(vacio)'));
  } catch(e) { log('No se pudo listar /app/: ' + e); }

  try {
    const rootFiles = await godCommand('docker exec ebay_stealth_bot ls -la / 2>&1 | head -30');
    log('\nRaiz del contenedor:\n' + (rootFiles || '(vacio)'));
  } catch(e) { log('ERROR raiz: ' + e); }

  // 6. Encontrar y mostrar el scraper principal
  log('\n===== [6] CÓDIGO PRINCIPAL DEL BOT =====');
  try {
    const pyFiles = await godCommand('docker exec ebay_stealth_bot sh -c "ls /app/*.py 2>/dev/null; ls /*.py 2>/dev/null; ls /home/*.py 2>/dev/null"');
    log('Archivos .py encontrados: ' + (pyFiles || 'NINGUNO'));
    
    if (pyFiles && pyFiles.trim()) {
      const filesArr = pyFiles.trim().split('\n');
      for (const f of filesArr.slice(0, 3)) {
        const cleanF = f.trim();
        if (cleanF) {
          log('\n--- Contenido de: ' + cleanF + ' ---');
          const content = await godCommand('docker exec ebay_stealth_bot cat "' + cleanF + '" 2>&1 | head -100');
          log(content || '(vacio)');
        }
      }
    } else {
      // Buscar JS
      const jsFiles = await godCommand('docker exec ebay_stealth_bot sh -c "ls /app/*.js 2>/dev/null; ls /*.js 2>/dev/null; ls /app/*.json 2>/dev/null"');
      log('Archivos JS/JSON: ' + (jsFiles || 'NINGUNO'));
    }
  } catch(e) { log('ERROR: ' + e); }

  log('\n========================================');
  log('  ANÁLISIS COMPLETADO');
  log('========================================');

  // Guardar a archivo
  fs.writeFileSync('c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/ebay_bot_analysis.txt', outputLines.join('\n'), 'utf8');
  log('\n✅ Output guardado en ebay_bot_analysis.txt');
}

main().catch(e => {
  log('FATAL: ' + e.message);
  fs.writeFileSync('c:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/ebay_bot_analysis.txt', outputLines.join('\n'), 'utf8');
});