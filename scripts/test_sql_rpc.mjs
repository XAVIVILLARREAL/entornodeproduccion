// Test exec_sql endpoint
const API_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY';

async function main() {
  console.log('Testing exec_sql endpoint...');
  
  // Test 1: Simple query
  const response = await fetch('https://full-supabase.xtremediagnostics.com/rest/v1/rpc/exec_sql', {
    method: 'POST',
    headers: {
      'apikey': API_KEY,
      'Authorization': 'Bearer ' + API_KEY,
      'Content-Type': 'application/json',
      'Accept': 'application/json'
    },
    body: JSON.stringify({ sql: 'SELECT 1 as test' })
  });

  console.log('Status:', response.status);
  const text = await response.text();
  console.log('Response:', text);
}

main().catch(e => console.error('FATAL:', e.message));
