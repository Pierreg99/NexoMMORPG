// Fetch pinned CC0 photographic originals. Game/runtime never makes these requests.
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { createHash } from 'node:crypto';
const assets = ['metal_plate', 'denim_fabric', 'brown_leather', 'snow_02', 'coast_sand_01', 'dark_rock_02', 'brown_mud_02'];
const directory = 'assets/textures/physical'; mkdirSync(directory, { recursive: true });
const manifest = { license: 'CC0-1.0', provider: 'Poly Haven', downloaded: '2026-10-23', resolution: '1k', assets: {} };
const previous=existsSync(directory+'/manifest.json')?JSON.parse(readFileSync(directory+'/manifest.json')):{assets:{}};
for (const id of assets) {
  const cached=previous.assets[id];
  if(cached&&Object.values(cached.files).every(f=>existsSync(f.path)&&createHash('sha256').update(readFileSync(f.path)).digest('hex')===f.sha256)){manifest.assets[id]=cached;continue;}
  const data = JSON.parse(execFileSync('curl', ['-fLsS', '--max-time', '45', 'https://api.polyhaven.com/files/' + id], { maxBuffer: 8000000 }));
  const entry = { source: 'https://polyhaven.com/a/' + id, files: {} };
  for (const channel of ['diff', 'nor_gl', 'rough']) {
    const aliases = channel === 'diff' ? ['diff','diffuse','color','col','col_1'] : channel === 'rough' ? ['rough','roughness'] : [channel];
    const key = Object.keys(data).find(key => aliases.includes(key.toLowerCase()));
    const file = data[key]?.['1k']?.jpg;
    if (!file) throw Error(id + ': missing ' + channel);
    const path = `${directory}/${id}-${channel}.jpg`;
    execFileSync('curl', ['-fLsS', '--max-time', '60', file.url, '-o', path]);
    const bytes = readFileSync(path);
    if (createHash('md5').update(bytes).digest('hex') !== file.md5) throw Error('Source MD5 mismatch: ' + path);
    entry.files[channel] = { path, url: file.url, sha256: createHash('sha256').update(bytes).digest('hex') };
  }
  manifest.assets[id] = entry; console.log('Verified CC0 PBR set: ' + id);
}
writeFileSync(directory + '/manifest.json', JSON.stringify(manifest, null, 2) + '\n');
