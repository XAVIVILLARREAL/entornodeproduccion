async function main() {
  const AK = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoid2ViX2Fub24ifQ.pJXD3almCyEVF_Z5tWenWDXXot6L9zPBsn_gziHlwzY';
  const r = await fetch('https://full-supabase.xtremediagnostics.com/storage/v1/bucket', {
    method: 'POST',
    headers: { 'apikey': AK, 'Authorization': 'Bearer ' + AK, 'Content-Type': 'application/json' },
    body: JSON.stringify({ id: 'knowledge_files', name: 'knowledge_files', public: true })
  });
  console.log('Create bucket:', r.status, await r.text());
  // Try to list buckets
  const r2 = await fetch('https://full-supabase.xtremediagnostics.com/storage/v1/bucket', {
    headers: { 'apikey': AK, 'Authorization': 'Bearer ' + AK }
  });
  console.log('List buckets:', r2.status, await r2.text());
}
main().catch(e => console.error(e.message));
