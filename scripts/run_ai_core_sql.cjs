/**
 * Ejecuta las vistas SQL para AI Assistant via MCP Bridge (Modo Dios)
 */
const MCP_URL = 'https://mcp-server.xtremediagnostics.com/shell/exec';
const MCP_KEY = 'xtreme-god-v3-8f2d9a1b4c';
const SQL_PATH = 'C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/supabase/migrations/20260519_nexus_ai_core_v01.sql';

const fs = require('fs');

async function execMCPShell(cmd, timeout = 30) {
  const url = `${MCP_URL}?cmd=${encodeURIComponent(cmd)}`;
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeout * 1000);
  
  try {
    const response = await fetch(url, {
      headers: { 'X-API-Key': MCP_KEY, 'User-Agent': 'Mozilla/5.0' },
      signal: controller.signal
    });
    const text = await response.text();
    return { ok: response.ok, status: response.status, text };
  } finally {
    clearTimeout(timer);
  }
}

async function main() {
  console.log('='.repeat(60));
  console.log('NEXUS AI CORE - Ejecutando vistas SQL via MCP Bridge');
  console.log('='.repeat(60));

  // 1. Test bridge
  console.log('\n[1/4] Verificando puente MCP...');
  try {
    const result = await execMCPShell('echo pong', 10);
    if (result.ok) {
      console.log('  [OK] Puente MCP disponible');
    } else {
      console.log(`  [ERROR] HTTP ${result.status}: ${result.text.substring(0, 100)}`);
      process.exit(1);
    }
  } catch (e) {
    console.log(`  [ERROR] No se pudo conectar: ${e.message}`);
    process.exit(1);
  }

  // 2. Read SQL
  console.log('\n[2/4] Leyendo archivo SQL...');
  const sql = fs.readFileSync(SQL_PATH, 'utf-8');
  console.log(`  ${sql.length} caracteres leidos`);

  // 3. Split into commands
  const commands = [];
  let current = [];
  let inDollar = false;

  for (const line of sql.split('\n')) {
    const stripped = line.trim();
    if ((stripped.startsWith('--') || !stripped) && !inDollar) continue;
    if (stripped.includes('$$')) inDollar = !inDollar;
    current.push(line);
    if (stripped.endsWith(';') && !inDollar) {
      const cmd = current.join('\n').trim();
      if (cmd && cmd !== ';') commands.push(cmd);
      current = [];
    }
  }
  if (current.length > 0) {
    const cmd = current.join('\n').trim();
    if (cmd) commands.push(cmd);
  }

  console.log(`  ${commands.length} comandos SQL a ejecutar`);

  // 4. Execute each command
  console.log('\n[3/4] Ejecutando comandos SQL...');
  let success = 0, errors = 0;

  for (let i = 0; i < commands.length; i++) {
    const cmd = commands[i];
    const escaped = cmd.replace(/'/g, "'\\''").replace(/\n/g, ' ');
    const dockerCmd = `docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c '${escaped}'`;

    try {
      const result = await execMCPShell(dockerCmd, 30);
      if (result.ok) {
        success++;
        process.stdout.write(`  [${i + 1}/${commands.length}] OK\r`);
      } else {
        errors++;
        console.log(`  [${i + 1}/${commands.length}] ERROR (HTTP ${result.status})`);
        console.log(`      ${result.text.substring(0, 200).replace(/\n/g, ' ')}`);
      }
    } catch (e) {
      errors++;
      console.log(`  [${i + 1}/${commands.length}] EXCEPTION: ${e.message.substring(0, 100)}`);
    }
  }

  console.log(`\n  Resultado: ${success} exitos, ${errors} errores`);

  // 5. Reload schema
  console.log('\n[4/4] Recargando schema PostgREST...');
  try {
    await execMCPShell(
      `docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c "NOTIFY pgrst, 'reload schema'"`,
      15
    );
    console.log('  [OK] Schema recargado');
  } catch {
    console.log('  [WARN] No se pudo recargar schema (no critico)');
  }

  console.log('\n' + '='.repeat(60));
  console.log(`✅ COMPLETADO: ${success} comandos ejecutados`);
  console.log('='.repeat(60));
}

main().catch(e => { console.error('FATAL:', e.message); process.exit(1); });
