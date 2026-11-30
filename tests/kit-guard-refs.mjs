// 套件自己的 skill 也要過守衛對帳（2026-11-29）：install 會把 hd5-*/SKILL.md 裝進專案的 .claude/skills/，
// 專案的 check-guard-refs --check 會掃它們——套件寫了檢查器看不懂的「守衛：」標記，導入後每個專案的守衛對帳都紅（IMOCore 導入 493e4e7 實例：8 處）。
// 只驗套件能驗的：腳本名要在套件裡、形式要看得懂；guard:xxx／XxxTests 是專案端的，這裡只驗形式。
// 用法：node tests/kit-guard-refs.mjs   最後一行 ALL PASSED，否則 exit 1
import { readdirSync, readFileSync, existsSync } from 'node:fs'
import { join, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
const kit = join(dirname(fileURLToPath(import.meta.url)), '..')
const { extractRules, parseGuardRefs, makeResolver } = await import(new URL('../hd5-workflow/tools/check-guard-refs.mjs', import.meta.url))
const docs = readdirSync(kit, { withFileTypes: true }).filter(e => e.isDirectory() && /^hd5-/.test(e.name))
  .flatMap(e => [join(kit, e.name, 'SKILL.md'), ...(existsSync(join(kit, e.name, 'templates', 'agents')) ? readdirSync(join(kit, e.name, 'templates', 'agents')).filter(f => f.endsWith('.md')).map(f => join(kit, e.name, 'templates', 'agents', f)) : [])])
  .filter(p => existsSync(p))
const loc = { scriptRoots: [kit], testDirs: [], testExtensions: [], packageJson: null, backlog: join(kit, '__no-backlog__'), personalHooks: { prefixes: [] } }
const base = makeResolver(loc, { hooksDir: join(kit, '__no-hooks__') })
const resolve = ref => /^[A-Z]\w*(?:Tests?|Guard\w*)(?:\.\w+)?$/.test(ref) || /^guard:[a-z0-9]+$/.test(ref) ? { ok: true } : base(ref)
const bad = []
for (const doc of docs) {
  const rel = doc.slice(kit.length + 1).split(String.fromCharCode(92)).join('/'), text = readFileSync(doc, 'utf8')
  for (const r of extractRules(text)) for (const ref of parseGuardRefs(r.text)) { const v = resolve(ref); if (!v.ok) bad.push(`${rel}:${r.line} ${v.why}`) }
  text.replace(/\r\n/g, '\n').split('\n').forEach((l, i) => {
    if (l.includes('🔴') || !/守衛[:：]/.test(l)) return
    for (const ref of parseGuardRefs(l)) { const v = resolve(ref); if (!v.ok) bad.push(`${rel}:${i + 1} ${v.why}`) }
  })
}
const uniq = [...new Set(bad)]
if (uniq.length) { console.log(`  FAIL ${docs.length} 份套件文件的「守衛：」標記有 ${uniq.length} 處看不懂（導入後專案的守衛對帳會紅）`); for (const b of uniq) console.log(`       ${b}`); console.log('FAILED: 1'); process.exit(1) }
console.log(`  ok   ${docs.length} 份套件文件的「守衛：」標記都看得懂`); console.log('ALL PASSED')
