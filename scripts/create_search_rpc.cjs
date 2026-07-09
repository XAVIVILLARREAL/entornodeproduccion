const M = 'https://mcp-server.xtremediagnostics.com/shell/exec';
const K = 'xtreme-god-v3-8f2d9a1b4c';
async function x(c) {
  const r = await fetch(M + '?cmd=' + encodeURIComponent(c), { headers: { 'X-API-Key': K } });
  return r.ok ? 'OK' : (await r.text()).substring(0, 200);
}
async function main() {
  const sql = "CREATE OR REPLACE FUNCTION search_knowledge(query_embedding vector(1536), match_threshold float DEFAULT 0.7, match_count int DEFAULT 10) RETURNS TABLE (id uuid, title text, content text, similarity float, category text) LANGUAGE plpgsql IMMUTABLE PARALLEL SAFE AS $$ BEGIN RETURN QUERY SELECT kb.id, kb.title, kb.content, 1 - (kb.embedding <=> query_embedding) AS similarity, kb.category FROM knowledge_base kb WHERE 1 - (kb.embedding <=> query_embedding) > match_threshold ORDER BY kb.embedding <=> query_embedding LIMIT match_count; END; $$";
  const e = sql.replace(/'/g, "'\\''");
  console.log(await x("docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c '" + e + "'"));
  console.log(await x("docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c 'GRANT EXECUTE ON FUNCTION search_knowledge TO web_anon'"));
  console.log(await x("docker exec supabase-datos-chatwood-db-lite-1 psql -U admin -d xtreme_db -c \"NOTIFY pgrst, 'reload schema'\""));
  console.log('DONE');
}
main().catch(e => console.error(e.message));
