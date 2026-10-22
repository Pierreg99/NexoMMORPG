// Validates assets/models/*.glb: Khronos glTF Validator (zero errors required) + Nexo contract checks.
// Usage: node tools/validate/validate-models.mjs [--repo <root>] [--report <file.json>] [--catalog <file.json>] [--ids a,b]
// --catalog writes the generated asset catalog (never hand-edit it). With --ids only those models are
// validated and their catalog entries are merged into the existing catalog (entries without a GLB are dropped).
import { readFileSync, writeFileSync, existsSync, statSync } from 'node:fs';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import validator from 'gltf-validator';

const args = process.argv.slice(2);
const opt = (k, d) => (args.includes(k) ? args[args.indexOf(k) + 1] : d);
const here = dirname(fileURLToPath(import.meta.url));
const repo = resolve(opt('--repo', join(here, '..', '..')));
const cfg = JSON.parse(readFileSync(join(repo, 'tools/blender/models.json'), 'utf8'));
const lim = cfg.limits;

function parseGlb(buf) {
  if (buf.readUInt32LE(0) !== 0x46546c67) throw new Error('not a GLB (bad magic)');
  if (buf.readUInt32LE(4) !== 2) throw new Error('GLB version != 2');
  const len = buf.readUInt32LE(12);
  if (buf.readUInt32LE(16) !== 0x4e4f534a) throw new Error('first chunk is not JSON');
  return JSON.parse(buf.subarray(20, 20 + len).toString('utf8'));
}

const ids = opt('--ids') ? new Set(opt('--ids').split(',')) : null;
const report = [];
const catalogEntries = [];
let failed = 0;
for (const model of cfg.models) {
  if (ids && !ids.has(model.id)) continue;
  // Rigless models (static props) have no skin and no clips; model-level bones/clips/sockets/meshes add to the rig contract.
  const base = model.rig ? cfg.rigs[model.rig] : { bones: [], clips: [], meshes: [], sockets: [] };
  const rig = {
    bones: [...base.bones, ...(model.bones || [])], clips: [...base.clips, ...(model.clips || [])],
    meshes: [...base.meshes, ...(model.meshes || [])], sockets: [...(base.sockets || []), ...(model.sockets || [])],
  };
  const file = join(repo, 'assets/models', model.id + '.glb');
  const problems = [];
  const row = { id: model.id, rig: model.rig ?? null, file: 'assets/models/' + model.id + '.glb' };
  if (!existsSync(file)) { problems.push('missing file'); report.push({ ...row, problems }); failed++; console.log(`FAIL ${model.id}: missing`); continue; }
  const buf = readFileSync(file);
  row.bytes = statSync(file).size;
  const res = await validator.validateBytes(new Uint8Array(buf), { uri: model.id + '.glb', maxIssues: 50 });
  row.validator = { errors: res.issues.numErrors, warnings: res.issues.numWarnings, infos: res.issues.numInfos, hints: res.issues.numHints };
  for (const m of res.issues.messages.filter((m) => m.severity === 0)) problems.push(`validator: ${m.code} ${m.message} @ ${m.pointer ?? ''}`);
  const g = parseGlb(buf);
  const accessors = g.accessors || [];
  let tris = 0;
  for (const mesh of g.meshes || []) for (const p of mesh.primitives) {
    if ((p.mode ?? 4) !== 4) continue;
    tris += (p.indices !== undefined ? accessors[p.indices].count : accessors[p.attributes.POSITION].count) / 3;
  }
  row.triangles = tris;
  row.materials = (g.materials || []).length;
  const joints = g.skins?.[0]?.joints?.map((j) => g.nodes[j].name) ?? [];
  row.joints = joints.length;
  row.clips = (g.animations || []).map((a) => a.name);
  row.meshes = (g.nodes || []).filter((n) => n.mesh !== undefined).map((n) => n.name);
  row.sockets = (g.nodes || []).map((n) => n.name).filter((n) => n?.startsWith('socket_'));
  for (const so of rig.sockets || []) if (!row.sockets.includes(so)) problems.push('missing socket ' + so);
  const socketParents = new Map();
  (g.nodes || []).forEach((n) => (n.children || []).forEach((c) => socketParents.set(c, n.name)));
  const meshNodes = (g.nodes || []).filter((n) => n.mesh !== undefined).map((n) => n.name);
  (g.nodes || []).forEach((n, i) => {
    if (!n.name?.startsWith('socket_')) return;
    if (model.rig ? !joints.includes(socketParents.get(i)) : !meshNodes.includes(socketParents.get(i)))
      problems.push(n.name + (model.rig ? ' is not parented to a bone' : ' is not parented to a mesh node'));
  });
  // bounds of skinned geometry in bind pose (Y-up, meters)
  let min = [Infinity, Infinity, Infinity], max = [-Infinity, -Infinity, -Infinity];
  for (const mesh of g.meshes || []) for (const p of mesh.primitives) {
    const a = accessors[p.attributes.POSITION];
    for (let i = 0; i < 3; i++) { min[i] = Math.min(min[i], a.min[i]); max[i] = Math.max(max[i], a.max[i]); }
  }
  row.boundsMeters = { min: min.map((v) => +v.toFixed(3)), max: max.map((v) => +v.toFixed(3)) };
  if (model.rig && !g.skins?.length) problems.push('no skin');
  if (!model.rig && (g.skins?.length || row.clips.length)) problems.push('rigless model must not have a skin or clips');
  if (model.budget?.tris && tris > model.budget.tris) problems.push(`over triangle budget ${tris} > ${model.budget.tris}`);
  if (model.budget?.bytes && row.bytes > model.budget.bytes) problems.push(`over size budget ${row.bytes} > ${model.budget.bytes}`);
  for (const b of rig.bones) if (!joints.includes(b)) problems.push('missing bone ' + b);
  for (const c of rig.clips) if (!row.clips.includes(c)) problems.push('missing clip ' + c);
  for (const m of rig.meshes) if (!row.meshes.includes(m)) problems.push('missing mesh node ' + m);
  if (row.bytes > lim.maxFileBytes) problems.push(`file too large ${row.bytes} > ${lim.maxFileBytes}`);
  if (tris > lim.maxTriangles) problems.push(`too many triangles ${tris}`);
  if (row.materials > lim.maxMaterials) problems.push(`too many materials ${row.materials}`);
  if (row.joints > lim.maxJoints) problems.push(`too many joints ${row.joints}`);
  if (min[1] < -0.05) problems.push('geometry below ground (y < -0.05)');
  if (model.heightMeters && Math.abs(max[1] - model.heightMeters) > 0.1) problems.push(`height ${max[1]} != ${model.heightMeters}`);
  row.problems = problems;
  report.push(row);
  const preview = 'assets/models/previews/' + model.id + '.png';
  catalogEntries.push({
    id: model.id, category: model.category, style: model.style,
    ...(model.variantOf ? { variantOf: model.variantOf } : {}),
    ...(model.rig ? { rig: model.rig } : {}), file: row.file, preview: existsSync(join(repo, preview)) ? preview : null,
    tris: tris, bytes: row.bytes, clips: [...row.clips].sort(), sockets: [...row.sockets].sort(),
  });
  const ok = problems.length === 0;
  if (!ok) failed++;
  console.log(`${ok ? 'OK  ' : 'FAIL'} ${model.id.padEnd(17)} ${(row.bytes / 1024).toFixed(0).padStart(4)} KB  ${String(tris).padStart(5)} tris  ${row.joints} joints  ` +
    `validator E${row.validator.errors}/W${row.validator.warnings}  clips: ${row.clips.join(',')}`);
  for (const p of problems) console.log('     - ' + p);
}
const catPath = opt('--catalog');
if (catPath) {
  let entries = catalogEntries;
  if (ids && existsSync(catPath)) {
    const old = JSON.parse(readFileSync(catPath, 'utf8')).assets || [];
    const merged = new Map(old.map((e) => [e.id, e]));
    for (const e of catalogEntries) merged.set(e.id, e);
    const order = cfg.models.map((m) => m.id);
    entries = [...merged.values()].filter((e) => order.includes(e.id) && existsSync(join(repo, e.file)))
      .sort((a, b) => order.indexOf(a.id) - order.indexOf(b.id));
  }
  writeFileSync(catPath, JSON.stringify({ schemaVersion: '0.1.0', generatedBy: 'tools/validate/validate-models.mjs (do not edit by hand)',
    categories: [...new Set(entries.map((e) => e.category))], styles: [...new Set(entries.map((e) => e.style))], assets: entries }, null, 2) + '\n');
}
const out = opt('--report');
if (out) writeFileSync(out, JSON.stringify({ generatedBy: 'tools/validate/validate-models.mjs', models: report }, null, 2) + '\n');
console.log(failed ? `\n${failed} model(s) failed` : `\nAll ${report.length} models passed`);
process.exit(failed ? 1 : 0);
