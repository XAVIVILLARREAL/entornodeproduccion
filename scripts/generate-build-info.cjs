/**
 * Script que genera src/config/buildInfo.ts con info del último commit de git
 * Se ejecuta en prebuild (npm run build) y también vía cron en producción
 * 
 * ✅ Usa timezone de México (UTC-6) para fechas del commit
 * ✅ Incluye: hash corto, fecha, hora y mensaje del último commit
 */

const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

// ── Obtener info del último commit de git ──
let commitHash = '???';
let commitFullHash = '???';
let commitDateMexico = '???';
let commitTimeMexico = '???';
let commitTimestamp = '';
let commitMessage = '';

try {
  commitFullHash = execSync('git log -1 --format=%H', { encoding: 'utf8' }).trim();
  commitHash = execSync('git log -1 --format=%h', { encoding: 'utf8' }).trim();
  const commitUnix = execSync('git log -1 --format=%ct', { encoding: 'utf8' }).trim();
  commitMessage = execSync('git log -1 --format=%s', { encoding: 'utf8' }).trim();
  
  // Convertir timestamp Unix a fecha/hora en México
  const commitDate = new Date(parseInt(commitUnix) * 1000);
  commitTimestamp = commitDate.toISOString();
  
  commitDateMexico = commitDate.toLocaleDateString('es-MX', {
    timeZone: 'America/Mexico_City',
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
  });
  
  commitTimeMexico = commitDate.toLocaleTimeString('es-MX', {
    timeZone: 'America/Mexico_City',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hour12: false
  });
} catch (e) {
  console.warn('⚠️ No se pudo leer git — usando fecha actual como fallback');
  const now = new Date();
  commitTimestamp = now.toISOString();
  commitDateMexico = now.toLocaleDateString('es-MX', { timeZone: 'America/Mexico_City', day: '2-digit', month: '2-digit', year: 'numeric' });
  commitTimeMexico = now.toLocaleTimeString('es-MX', { timeZone: 'America/Mexico_City', hour: '2-digit', minute: '2-digit', second: '2-digit', hour12: false });
  commitHash = 'dev';
  commitMessage = '(sin commit)';
}

const content = `// ⚠️ ESTE ARCHIVO ES AUTO-GENERADO - NO EDITAR MANUALMENTE
// Contiene info del último commit de git (o fallback de fecha actual)
// Se genera con: node scripts/generate-build-info.cjs
// ✅ Timezone: America/Mexico_City (UTC-6)

export const BUILD_INFO = {
  timestamp: "${commitTimestamp}",
  fechaMexico: "${commitDateMexico}",
  horaMexico: "${commitTimeMexico}",
  commitHash: "${commitHash}",
  commitFullHash: "${commitFullHash}",
  commitMessage: "${commitMessage.replace(/"/g, '\\"')}"
};
`;

const outputPath = path.join(__dirname, '..', 'src', 'config', 'buildInfo.ts');
fs.writeFileSync(outputPath, content);

console.log(`✅ Build info generado desde git: ${commitHash} | ${commitDateMexico} ${commitTimeMexico} | "${commitMessage}" (México UTC-6)`);
