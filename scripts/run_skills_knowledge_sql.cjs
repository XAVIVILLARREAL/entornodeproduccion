const MCP_URL = 'https://mcp-server.xtremediagnostics.com/shell/exec';
const MCP_KEY = 'xtreme-god-v3-8f2d9a1b4c';
const SQL_PATH = 'C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/supabase/migrations/20260521_skills_knowledge_v01.sql';
const fs = require('fs');

async function exec(cmd, timeout = 30) {
  const url = `${MCP_URL}?cmd=${encodeURIComponent(cmd)}`;
  const c = new AbortController();
  setTimeout(() => c.abort(), timeout * 1000);
  const r = await fetch(url, { headers: { 'X-API-Key': MCP_KEY }, signal: c.signal });
  return { ok: r.ok, text: await r.text() };
}

async function main() {
  console.log('Ejecutando Skills + Knowledge SQL...');

  const r = await exec('echo pong', 10);
  if (!r.ok) { console.log('ERROR: bridge no disponible'); process.exit(1); }
  console.log('Bridge OK');

  const sql = fs.readFileSync(SQL_PATH, 'utf-8');
  const cmds = sql.split(';').map(s => s.trim()).filter(s => s && !s.startsWith('--'));
  console.log(`${cmds.length} comandos`);

  let ok = 0, err = 0;
  for (let i = 0; i < cmds.length; i++) {
    const escaped = cmds[i].replace(/'/g, "'\\''").replace(/\n/g, ' ');
    const docker = `docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c '${escaped}'`;
    try {
      const res = await exec(docker, 30);
      if (res.ok) ok++;
      else { err++; console.log(`[${i+1}/${cmds.length}] ERROR: ${res.text.substring(0,100)}`); }
    } catch (e) { err++; console.log(`[${i+1}/${cmds.length}] EXCEPTION: ${e.message.substring(0,80)}`); }
  }
  console.log(`\nResultado: ${ok} OK, ${err} ERROR`);

  // reload schema
  try { await exec(`docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c "NOTIFY pgrst, 'reload schema'"`, 15); console.log('Schema recargado'); }
  catch { console.log('Schema no recargado'); }
}
main().catch(e => console.error(e));
