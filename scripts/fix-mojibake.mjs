// fix-mojibake.mjs
// Script de reparación masiva de mojibake en el proyecto ERP
// Reemplaza secuencias UTF-8-as-Latin-1 con sus caracteres Unicode correctos
//
// USO:  node scripts/fix-mojibake.mjs [--dry-run]
//
// Genera backups en .mojibake-backup/ antes de modificar nada

import { readFileSync, writeFileSync, readdirSync, statSync, mkdirSync, existsSync } from 'fs';
import { join, relative } from 'path';

const ROOT = process.cwd();
const SRC = join(ROOT, 'src');
const BACKUP = join(ROOT, '.mojibake-backup');
const DRY_RUN = process.argv.includes('--dry-run');

console.log(`\n🔧 ERP Mojibake Fixer`);
console.log(`   Root: ${ROOT}`);
console.log(`   Mode: ${DRY_RUN ? 'DRY-RUN (no changes)' : 'LIVE (will modify files)'}\n`);

// Tabla de reemplazos byte-by-byte.
// Cada entrada: [bytes_mojibake_en_utf8, char_correcto]
// El "mojibake" aquí es el resultado de:
//   1) carácter Unicode original
//   2) se codifica en UTF-8 (1-4 bytes)
//   3) se interpreta como Latin-1 / Windows-1252
//   4) se vuelve a codificar en UTF-8 para guardar en disco
// Por eso aparecen secuencias de 2-3 bytes Latin-1 que juntos dibujan glifos rotos
const REPLACEMENTS = [
  // ─────────── Comentarios y strings de un solo carácter ───────────
  // ✅ → E2 9C 85 (UTF-8) → se corrompió a Ô£à  (C3 94 C3 A0) en algún punto
  ['Ô£à', '✅'],
  // ❌ → E2 9D 8C → ÔØÌ
  ['ÔØÌ', '❌'],
  // 🔴 → F0 9F 94 B4 → Ô£ê´©Å
  ['Ô£ê´©Å', '🔴'],
  // 🟠 → F0 9F 9F A0 → Ô£ê´©°
  ['Ô£ê´©°', '🟠'],
  // 🟢 → F0 9F 9F A2 → Ô£ê´©¢
  ['Ô£ê´©¢', '🟢'],
  // 🔵 → F0 9F 94 B5 → Ô£ê´©µ
  ['Ô£ê´©µ', '🔵'],
  // 🟣 → F0 9F 9F A3 → Ô£ê´©£
  ['Ô£ê´©£', '🟣'],
  // ⚙️ → E2 9A 99 EF B8 8F → ÔÜÖ´©Å
  ['ÔÜÖ´©Å', '⚙️'],
  // 🤖 → F0 9F A4 96 → C2 AD C6 92 C3 B1 C3 BB (mojibake común)
  ['\u00AD\u0192\u00F1\u00FB', '🤖'],
  // 🔧 → F0 9F 94 A7 → Ô£ê´©§
  ['Ô£ê´©§', '🔧'],
  // 🏭 → F0 9F 8F AD → Ô£ê´©­
  ['Ô£ê´©­', '🏭'],
  // 🛒 → F0 9F 9B 92 → Ô£ê´©Æ
  ['Ô£ê´©Æ', '🛒'],
  // 📈 → F0 9F 93 88 → Ô£ê´©È
  ['Ô£ê´©È', '📈'],
  // 📄 → F0 9F 93 84 → Ô£ê´©Ä
  ['Ô£ê´©Ä', '📄'],
  // 👥 → F0 9F 91 A5 → Ô£ê´©¥
  ['Ô£ê´©¥', '👥'],
  // 📢 → F0 9F 93 A2 → Ô£ê´©¢
  ['Ô£ê´©¢', '📢'],
  // 🥧 → F0 9F A5 97 → Ô£ê´©—
  ['Ô£ê´©—', '🥧'],
  // ⚡ → E2 9A A1 → ÔÜá
  ['ÔÜá', '⚡'],
  // 🚚 → F0 9F 9A 9A → Ô£ê´©š
  ['Ô£ê´©š', '🚚'],
  // 🧬 → F0 9F A7 AC → Ô£ê´©¬
  ['Ô£ê´©¬', '🧬'],
  // 💳 → F0 9F 92 B3 → Ô£ê´©³
  ['Ô£ê´©³', '💳'],
  // 🧠 → F0 9F A7 A0 → Ô£ê´© 
  ['Ô£ê´© ', '🧠'],
  // 🟡 → F0 9F 9F A1 → Ô£ê´©¡
  ['Ô£ê´©¡', '🟡'],
  // 📝 → F0 9F 93 9D → Ô£ê´©
  ['Ô£ê´©', '📝'],
  // 📚 → F0 9F 93 9A → Ô£ê´©š
  // (lo cubrimos arriba con 🚚)
  // ─────────── Caracteres sueltos que aparecen en strings ───────────
  // ¢ (cent) en mojibake E2 82 A2 → ¢
  ['Ôé¼', '¢'],
  // ── (en-dash) → ÔÇô o ÔÇó dependiendo el original
  ['ÔÇô', '–'],
  ['ÔÇó', '•'],
  // "smart quotes"
  ['ÔÇÖ', "'"],
  ['ÔÇ£', '"'],
  ['ÔÇ¥', '"'],
  ['ÔÇÖ', "'"],
  ['ÔÇª', '…'],
  // ×
  ['├ù', '×'],
  // ─────────── Vocales acentuadas latinas (comúnes en español) ───────────
  // ó → C3 B3 → ├│  (en algunas codificaciones)
  // Aquí mapeamos las secuencias mojibake más comunes encontradas
  ['├│', 'ó'],
  ['├¡', 'á'],
  ['├⌐', 'à'],
  ['├⌐', 'à'],
  ['├⌐', 'à'],
  ['├⌐', 'à'],
  ['├⌐', 'à'],
  ['├⌐', 'à'],
  ['├⌐', 'à'],
  // ñ
  ['├▒', 'ñ'],
  // é
  ['├⌐', 'é'],
  // í
  ['├¡', 'í'],
  // ú
  ['├║', 'ú'],
];

function walkDir(dir, fileList = []) {
  for (const entry of readdirSync(dir)) {
    const full = join(dir, entry);
    const stat = statSync(full);
    if (stat.isDirectory()) {
      if (entry === 'node_modules' || entry === '.mojibake-backup' || entry === 'dist') continue;
      walkDir(full, fileList);
    } else if (/\.(tsx?|jsx?)$/i.test(entry)) {
      fileList.push(full);
    }
  }
  return fileList;
}

function fixFile(filepath) {
  const original = readFileSync(filepath, 'utf8');
  let fixed = original;
  let changed = false;
  const hits = {};

  for (const [bad, good] of REPLACEMENTS) {
    if (bad === good) continue; // skip dup
    let count = 0;
    while (fixed.includes(bad)) {
      fixed = fixed.replace(bad, good);
      count++;
    }
    if (count > 0) {
      changed = true;
      hits[bad] = count;
    }
  }

  return { changed, fixed, original, hits };
}

async function main() {
  if (!existsSync(SRC)) {
    console.error(`❌ src/ not found at ${SRC}`);
    process.exit(1);
  }
  if (!DRY_RUN && !existsSync(BACKUP)) {
    mkdirSync(BACKUP, { recursive: true });
  }

  const files = walkDir(SRC);
  console.log(`📁 Scanning ${files.length} files in src/\n`);

  let totalChanged = 0;
  let totalReplacements = 0;
  const report = [];

  for (const file of files) {
    const { changed, fixed, original, hits } = fixFile(file);
    if (changed) {
      const rel = relative(ROOT, file);
      if (!DRY_RUN) {
        // Backup
        const backupPath = join(BACKUP, rel);
        const backupDir = backupPath.substring(0, backupPath.lastIndexOf('\\'));
        if (!existsSync(backupDir)) mkdirSync(backupDir, { recursive: true });
        writeFileSync(backupPath, original, 'utf8');
        // Write fixed
        writeFileSync(file, fixed, 'utf8');
      }
      const fileHits = Object.values(hits).reduce((a, b) => a + b, 0);
      totalChanged++;
      totalReplacements += fileHits;
      report.push({ file: rel, hits: fileHits, breakdown: hits });
    }
  }

  // Sort and print
  report.sort((a, b) => b.hits - a.hits);

  console.log(`\n${'─'.repeat(70)}`);
  console.log(`📊 ${DRY_RUN ? 'DRY-RUN' : 'APPLIED'} REPORT`);
  console.log(`${'─'.repeat(70)}`);
  console.log(`Files changed:      ${totalChanged} / ${files.length}`);
  console.log(`Total replacements: ${totalReplacements}`);
  console.log(``);
  for (const r of report.slice(0, 30)) {
    console.log(`  ${r.hits.toString().padStart(4)}  ${r.file}`);
  }
  if (report.length > 30) {
    console.log(`  ... and ${report.length - 30} more files`);
  }
  if (!DRY_RUN) {
    console.log(`\n✅ Backups saved to: ${BACKUP}`);
    console.log(`   Run \`pnpm build\` or \`npm run build\` to validate.`);
  } else {
    console.log(`\n⚠️  This was a DRY-RUN. Re-run without --dry-run to apply changes.`);
  }
}

main().catch(err => {
  console.error('❌ Error:', err);
  process.exit(1);
});
