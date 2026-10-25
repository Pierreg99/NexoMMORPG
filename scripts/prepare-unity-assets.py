#!/usr/bin/env python3
"""Stage the shared catalogs, GLBs and ground textures for the Unity client without committing copies.

Writes unity/Assets/StreamingAssets/Nexo/{Data,Models,Textures}; --check validates the staged tree.
Source hashes are checked against the shared Unreal model catalog, as for Godot.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]
TARGET = ROOT / 'unity/Assets/StreamingAssets/Nexo'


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
    models = json.loads((data / 'models.json').read_text(encoding='utf-8'))['models']
    files = [(data / (name + '.json'), TARGET / 'Data' / (name + '.json'))
             for name in ['worlds', 'models', 'skins', 'abilities', 'worldscale']]
    for model in models:
        if not re.fullmatch(r'[a-z0-9-]+', model['id']):
            raise ValueError('Unsafe model ID: ' + model['id'])
        source = (ROOT / model['source']).resolve()
        if not source.is_relative_to(ROOT) or digest(source) != model['sha256']:
            raise ValueError('Source hash mismatch: ' + model['id'])
        files.append((source, TARGET / 'Models' / (model['id'] + '.glb')))
    files.extend((p, TARGET / 'Textures' / p.name) for p in sorted((ROOT / 'assets/textures/physical').glob('*.jpg')))
    stale = []
    for source, destination in files:
        if destination.is_file() and digest(source) == digest(destination):
            continue
        if args.check:
            stale.append(str(destination.relative_to(ROOT)))
        else:
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, destination)
    expected = {destination.name for _, destination in files if destination.parent == TARGET / 'Models'}
    for old in (TARGET / 'Models').glob('*.glb') if (TARGET / 'Models').is_dir() else []:
        if old.name not in expected:
            if args.check:
                stale.append('Unexpected model: ' + old.name)
            else:
                old.unlink()
    if stale:
        raise RuntimeError('Unity staging is stale; run prepare-unity-assets.py:\n' + '\n'.join(stale))
    print(json.dumps({'status': 'prepared-sources-current', 'models': len(models), 'files': len(files),
                      'mode': 'check' if args.check else 'prepare',
                      'scope': 'Shared source staging and SHA256 for Unity StreamingAssets; no Unity Editor, player or APK test inferred'}))
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError, RuntimeError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
