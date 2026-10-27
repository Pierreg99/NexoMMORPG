#!/usr/bin/env python3
"""Stage existing catalog sources for Godot without committing duplicate GLBs.

Run before opening Godot or exporting Android. --check validates the prepared tree.
Source hashes are checked against the shared Unreal model catalog.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]


def digest(path):
    with path.open('rb') as source:
        result = hashlib.sha256()
        for block in iter(lambda: source.read(1024 * 1024), b''):
            result.update(block)
        return result.hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    data = ROOT / 'unreal/Content/Data'
    target = ROOT / 'godot'
    models = json.loads((data / 'models.json').read_text(encoding='utf-8'))['models']
    files = []
    for name in ['worlds', 'models', 'skins', 'abilities', 'worldscale']:
        files.append((data / (name + '.json'), target / 'Data' / (name + '.json')))
    # Catalogs added by later passes; staged whenever they exist.
    for name in ['vehicles', 'superpowers', 'dragons', 'story', 'characters', 'dungeons', 'heroes', 'terrain', 'enemies', 'realms', 'connections']:
        if (data / (name + '.json')).is_file():
            files.append((data / (name + '.json'), target / 'Data' / (name + '.json')))
    files.append((ROOT / 'data/precision-overdrive.json', target / 'Data/overdrive.json'))
    # Region heightfields (scripts/generate-terrain.py).
    files.extend((p, target / 'Data/terrain' / p.name) for p in sorted((data / 'terrain').glob('*.bin.gz')))
    for model in models:
        if not re.fullmatch(r'[a-z0-9-]+', model['id']):
            raise ValueError('Unsafe model ID: ' + model['id'])
        source = (ROOT / model['source']).resolve()
        if not source.is_relative_to(ROOT) or digest(source) != model['sha256']:
            raise ValueError('Source hash mismatch: ' + model['id'])
        files.append((source, target / 'Assets/Models' / (model['id'] + '.glb')))
    files.extend((p, target / 'Assets/Textures' / p.name)
                 for p in sorted((ROOT / 'assets/textures/physical').glob('*.jpg')))
    files.extend((p, target / 'Assets/Textures' / p.name)
                 for p in sorted((ROOT / 'assets/textures/architecture').glob('*.png')))
    files.extend((ROOT / 'assets/textures/auralis' / name, target / 'Assets/Textures' / name)
                 for name in ['bark-color.jpg', 'bark-normal.jpg', 'bark-roughness.jpg',
                              'fir-needles-color.jpg', 'fir-needles-alpha.jpg'])
    files.extend((p, target / 'Assets/Fonts' / p.name)
                 for p in sorted((ROOT / 'assets/fonts').glob('*.ttf')))
    stale = []
    for source, destination in files:
        matches = destination.is_file() and digest(source) == digest(destination)
        if matches:
            continue
        if args.check:
            stale.append(str(destination.relative_to(ROOT)))
        else:
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, destination)
    expected = {str(destination.relative_to(target / 'Assets/Models'))
                for _, destination in files if destination.parent == target / 'Assets/Models'}
    # A deleted catalog entry must not survive inside the exported app.
    for old in (target / 'Assets/Models').glob('*.glb'):
        if old.name not in expected:
            if args.check:
                stale.append('Unexpected model: ' + old.name)
            else:
                old.unlink()
                old.with_suffix('.glb.import').unlink(missing_ok=True)
    if stale:
        raise RuntimeError('Godot staging is stale; run prepare-godot-assets.py:\n' + '\n'.join(stale))
    print(json.dumps({'status': 'prepared-sources-current', 'models': len(models),
                      'files': len(files), 'mode': 'check' if args.check else 'prepare',
                      'scope': 'Shared source staging and SHA256; no runtime or APK test inferred'}))
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError, RuntimeError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
