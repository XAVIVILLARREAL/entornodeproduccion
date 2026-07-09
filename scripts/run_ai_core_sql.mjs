// Run SQL migration for Nexus AI Core views
import fs from 'fs';

const sql = fs.readFileSync(
  'C:/Users/javir/vs-code-proyectos/ERP-BEFORE-AI/supabase/migrations/20260519_nexus_ai_core_v01.sql',
  'utf-8'
);

const API_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY';

async function main() {
  console.log('Executing SQL migration...');
  console.log(`SQL length: ${sql.length} chars`);

  const response = await fetch('https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql', {
    method: 'POST',
    headers: {
      'apikey': API_KEY,
      'Authorization': 'Bearer ' + API_KEY,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({ sql })
  });

  const text = await response.text();
  console.log('Status:', response.status);
  
  if (response.ok) {
    console.log('✅ SQL ejecutado correctamente');
  } else {
    console.log('❌ Error:', text.substring(0, 500));
  }
}

main().catch(e => { console.error('FATAL:', e.message); process.exit(1); });
