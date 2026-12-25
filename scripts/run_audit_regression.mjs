// Run the real Lua runtime in an isolated copy, keeping player saves and signed receipts untouched.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const runtime = process.env.ZHUBO_RUNTIME || path.resolve(repo, '../maker-demo-clone/.cli/UrhoXRuntime.exe');
const out = path.resolve(process.env.ZHUBO_AUDIT_OUT || path.join(repo, '../_audit/zhubo-fix-20261209'));
const full = process.argv.includes('--full');
fs.mkdirSync(out, { recursive: true });
const sandbox = fs.mkdtempSync(path.join(os.tmpdir(), 'zhubo-audit-'));
for (const dir of ['maker', 'data', 'scripts']) fs.cpSync(path.join(repo, dir), path.join(sandbox, dir), { recursive: true });
for (const name of fs.readdirSync(repo).filter(n => n.endsWith('.md'))) fs.copyFileSync(path.join(repo, name), path.join(sandbox, name));
for (const dir of ['cp2', 'cp3', 'cp4', 'feel-batch']) fs.mkdirSync(path.join(sandbox, 'rebuild', dir), { recursive: true });
// Historical harnesses have absolute evidence paths. Relocate their copies, never the originals.
function relocate(dir) {
  for (const item of fs.readdirSync(dir, { withFileTypes: true })) {
    const name = path.join(dir, item.name);
    if (item.isDirectory()) relocate(name);
    else if (/\.(lua|mjs)$/.test(name)) {
      const original = fs.readFileSync(name, 'utf8');
      const updated = original.replaceAll('E:/taptap/zhubo', sandbox.replaceAll('\\', '/'));
      if (updated !== original) fs.writeFileSync(name, updated);
    }
  }
}
relocate(path.join(sandbox, 'maker/scripts')); relocate(path.join(sandbox, 'scripts'));
// The runtime's default UI font is a resource-path lookup, separate from the game's assets/ font.
const font = path.join(sandbox, 'maker/assets/Fonts/MiSans-Regular.ttf');
if (fs.existsSync(font)) {
  fs.mkdirSync(path.join(sandbox, 'maker/Data/Fonts'), { recursive: true });
  fs.copyFileSync(font, path.join(sandbox, 'maker/Data/Fonts/MiSans-Regular.ttf'));
}
fs.writeFileSync(path.join(sandbox, 'maker/zhubo_play_save.json'), JSON.stringify({ unlocked_endings: [], unlocked_talents: [], total_runs: 0, cleared_runs: 0 }));
// main.lua's legacy first lookup otherwise emits engine errors before its valid fallback.
// Provide that directory with the exact same data in the sandbox; no production path changes.
fs.cpSync(path.join(sandbox, 'maker/assets/data'), path.join(sandbox, 'maker/maker-demo-clone/assets/data'), { recursive: true });
const readJSON = p => JSON.parse(fs.readFileSync(p, 'utf8').replace(/\u0000/g, ''));
const results = [];
function lua(script, receipt) {
  const label = path.basename(script, '.lua');
  const validate = path.join(out, `${label}-runtime.json`);
  const result = spawnSync(runtime, [script, '-tapcode_dir=.', '-tool_mode', '-graphicsheadless', '-validate', '-validate-frames=30', '-validate-timeout=60', `-validate-output=${validate.replaceAll('\\', '/')}`], {
    cwd: path.join(sandbox, 'maker'), windowsHide: true, timeout: 90000, encoding: 'utf8',
    env: { ...process.env, ZHUBO_TEST_OUT: path.join(out, 'audit_regression.json').replaceAll('\\', '/') },
  });
  fs.writeFileSync(path.join(out, `${label}.log`), (result.stdout || '') + (result.stderr || '') + (result.error ? String(result.error) : ''));
  const reportFile = receipt ? path.join(sandbox, receipt) : path.join(out, 'audit_regression.json');
  const report = fs.existsSync(reportFile) ? readJSON(reportFile) : null;
  if (receipt && report) fs.writeFileSync(path.join(out, `${label}-assertions.json`), JSON.stringify(report, null, 2));
  const meta = fs.existsSync(validate) ? readJSON(validate) : null;
  const failures = report?.assertions?.filter(x => !x.pass) || [];
  const pass = !result.error && result.status === 0 && report?.total > 0 && report.failed === 0 && meta?.result === 'PASS';
  results.push({ label, pass: Boolean(pass), total: report?.total, failed: report?.failed, runtime: meta?.result, runtimeErrors: meta?.summary, failures });
  console.log(`${pass ? 'PASS' : 'FAIL'} ${label}: ${report?.passed ?? '?'}/${report?.total ?? '?'}; runtime=${meta?.result ?? 'missing'}`);
  for (const row of failures) console.log(`  ${row.name}: ${typeof row.detail === 'object' ? JSON.stringify(row.detail) : row.detail}`);
}
lua('scripts/audit_regression.lua');
if (full) {
  for (const [script, file] of [
    ['cp4_reg_flow', 'flow_test'], ['cp4_reg_gaps', 'gaps_test'], ['cp4_reg_meme', 'meme_test'], ['cp4_dedupe_test', 'dedupe_test'],
    ['feel_batch_test', 'feel_batch_test'],
  ]) lua(`scripts/${script}.lua`, file === 'feel_batch_test' ? 'rebuild/feel-batch/feel_batch_test.json' : `rebuild/cp4/${file}.json`);
  for (const name of ['test_cards', 'validate_transcription', 'test_stage2_core_loop', 'test_audit_death']) {
    const result = spawnSync(process.execPath, [`scripts/${name}.mjs`], { cwd: sandbox, timeout: 90000, encoding: 'utf8', windowsHide: true });
    const log = (result.stdout || '') + (result.stderr || '');
    fs.writeFileSync(path.join(out, `${name}.log`), log);
    results.push({ label: name, pass: result.status === 0 });
    console.log(`${result.status === 0 ? 'PASS' : 'FAIL'} ${name}: ${log.match(/Result:.*$/m)?.[0] || log.slice(-400)}`);
  }
}
fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify({ sandbox, results }, null, 2));
console.log(`Evidence: ${out}`);
process.exitCode = results.every(x => x.pass) ? 0 : 1;
