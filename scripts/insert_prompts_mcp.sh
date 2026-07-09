#!/bin/bash
# Script para insertar prompts via MCP

# Prompt 1
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'nexIQ', 'ProductoHero', 'Professional product shot Nexiq scanner no people 4x5 vertical format', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 2
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'nexIQ', 'UsoReal', 'Nexiq scanner connected truck enginebay workshop setting no people', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 3
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'caterpillar', 'ProductoHero', 'Professional product shot CAT diagnostic equipment no people yellow black', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 4
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'caterpillar', 'UsoReal', 'CAT diagnostic tool heavy machinery engine industrial workshop', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 5
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'johndeere', 'ProductoHero', 'Professional product shot JD diagnostic equipment no people green yellow', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 6
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'johndeere', 'UsoReal', 'JD tractor diagnostic tool agricultural workshop farm equipment', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 7
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'case', 'ProductoHero', 'Professional product shot Case construction equipment no people orange black', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# Prompt 8
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'case', 'UsoReal', 'Case equipment diagnostic tool construction workshop industrial', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

# CopyGen prompts
curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'nexIQ', 'Tecnico', 'Generate technical headline Nexiq scanner max 40 chars include brand urgency B2B', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'caterpillar', 'Industrial', 'Generate industrial headline CAT equipment max 40 chars power reliability', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'johndeere', 'Rural', 'Generate rural headline JD equipment max 40 chars tradition innovation', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

curl -k "https://mcp-server.xtremediagnostics.com/shell/exec" \
  -d "cmd=docker exec marketing_db psql -U postgres -d postgres -c \"INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'case', 'Constructor', 'Generate construction headline Case equipment max 40 chars toughness', 'CEO')\"" \
  -H "X-API-Key: xtreme-god-v3-8f2d9a1b4c"

echo "Done!"