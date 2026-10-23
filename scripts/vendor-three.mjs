// Copy the pinned MIT-licensed runtime and only its reachable addon dependencies.
// Regenerate: npm ci --prefix tools/validate && node scripts/vendor-three.mjs
import { readFileSync, writeFileSync, mkdirSync, rmSync } from 'node:fs';
import { resolve, dirname, relative, sep } from 'node:path';
import { createHash } from 'node:crypto';
const source = resolve('tools/validate/node_modules/three'), destination = resolve('client/vendor/three');
const packageInfo = JSON.parse(readFileSync(resolve(source, 'package.json'), 'utf8'));
if (packageInfo.version !== '0.169.0') throw Error('Expected three@0.169.0');
const entries = [
  'build/three.module.js', 'examples/jsm/objects/Sky.js', 'examples/jsm/controls/OrbitControls.js',
  'examples/jsm/loaders/GLTFLoader.js', 'examples/jsm/postprocessing/EffectComposer.js',
  'examples/jsm/postprocessing/RenderPass.js', 'examples/jsm/postprocessing/SSAOPass.js',
  'examples/jsm/postprocessing/UnrealBloomPass.js', 'examples/jsm/postprocessing/ShaderPass.js',
  'examples/jsm/postprocessing/OutputPass.js', 'examples/jsm/shaders/FXAAShader.js',
  'examples/jsm/environments/RoomEnvironment.js'
];
const files = new Map();
function visit(path) {
  path = resolve(source, path);
  if (!path.startsWith(source + sep)) throw Error('Dependency outside Three.js');
  const local = relative(source, path).split(sep).join('/');
  if (files.has(local)) return;
  const content = readFileSync(path); files.set(local, content);
  for (const match of content.toString().matchAll(/(?:from\s*|import\s*)['"]([^'"]+)['"]/g)) {
    if (match[1].startsWith('.')) visit(resolve(dirname(path), match[1]));
  }
}
for (const entry of entries) visit(entry);
files.set('LICENSE', readFileSync(resolve(source, 'LICENSE')));
rmSync(destination, { recursive: true, force: true });
const manifest = { version: packageInfo.version, source: 'https://www.npmjs.com/package/three/v/0.169.0', license: 'MIT', files: {} };
for (const [name, content] of [...files].sort(([a], [b]) => a.localeCompare(b))) {
  const path = resolve(destination, name); mkdirSync(dirname(path), { recursive: true }); writeFileSync(path, content);
  manifest.files[name] = createHash('sha256').update(content).digest('hex');
}
writeFileSync(resolve(destination, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n');
console.log(`Vendored Three.js ${packageInfo.version}: ${files.size} files with SHA-256 manifest`);
