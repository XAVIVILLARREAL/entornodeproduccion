// Script para insertar prompts en marketing_db
const { execSync } = require('child_process');

const inserts = [
  // nexIQ ImageGen prompts
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'nexIQ', 'ProductoHero', 'Professional product photography of Nexiq USB Link diagnostic scanner, no people, isolated on clean background, 4:5 vertical format, sharp focus, studio lighting, automotive diagnostic tool, black and blue color scheme, commercial photography style', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'nexIQ', 'UsoReal', 'Nexiq diagnostic scanner connected to truck enginebay, no people, workshop setting, diagnostic equipment, clean professional shot, 4:5 vertical format, technical product photography', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'nexIQ', 'DetalleTecnico', 'Close-up detail shot of Nexiq scanner interface screen showing diagnostic codes, no people, technical precision, clean lighting, 4:5 vertical format, macro product photography', 'CEO')",
  
  // caterpillar ImageGen prompts
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'caterpillar', 'ProductoHero', 'Professional product photography of Caterpillar diagnostic equipment, no people, yellow and black colors, isolated on clean background, 4:5 vertical format, heavy equipment tools, commercial photography', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'caterpillar', 'UsoReal', 'CAT diagnostic tool near heavy machinery engine, no people, industrial workshop setting, technical equipment, 4:5 vertical format, clean professional shot', 'CEO')",
  
  // johndeere ImageGen prompts
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'johndeere', 'ProductoHero', 'Professional product photography of John Deere diagnostic equipment, no people, green and yellow colors, clean background, 4:5 vertical format, agricultural technology tools, commercial photography', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'johndeere', 'UsoReal', 'John Deere tractor diagnostic tool in agricultural workshop, no people, farm equipment setting, clean technical shot, 4:5 vertical format', 'CEO')",
  
  // case ImageGen prompts
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'case', 'ProductoHero', 'Professional product photography of Case construction diagnostic equipment, no people, orange and black colors, isolated on clean background, 4:5 vertical format, heavy equipment tools, commercial photography', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('imagegen', 'case', 'UsoReal', 'Case equipment diagnostic tool in construction workshop setting, no people, industrial environment, clean technical shot, 4:5 vertical format', 'CEO')",
  
  // CopyGen prompts
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'nexIQ', 'Tecnico', 'Generate a technical headline for Nexiq scanner: maximum 40 characters, include brand name, create urgency, B2B appeal. Then generate description with concrete benefit and light urgency ending.', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'caterpillar', 'Industrial', 'Generate industrial headline for CAT equipment: maximum 40 characters, include CAT branding, emphasize power and reliability, B2B appeal. Then generate description with specifications.', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'johndeere', 'Rural', 'Generate rural-focused headline for JD equipment: maximum 40 characters, blend tradition with innovation, B2B appeal for farmers. Then generate description emphasizing productivity.', 'CEO')",
  "INSERT INTO marketing_engine.agent_prompts (agent_type, brand, style, prompt_text, created_by) VALUES ('copygen', 'case', 'Constructor', 'Generate construction-focused headline for Case equipment: maximum 40 characters, emphasize toughness and performance, B2B appeal. Then generate description with durability specs.', 'CEO')"
];

async function insertAll() {
  for (let i = 0; i < inserts.length; i++) {
    const cmd = `docker exec marketing_db psql -U postgres -d postgres -c "${inserts[i]}"`;
    console.log(`Inserting ${i + 1}/${inserts.length}...`);
    try {
      execSync(cmd, { encoding: 'utf8', stdio: 'pipe' });
      console.log('OK');
    } catch (e) {
      console.log('Error:', e.stderr || e.message);
    }
  }
  console.log('Done!');
}

insertAll();