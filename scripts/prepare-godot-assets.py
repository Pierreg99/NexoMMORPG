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


def stage_landscape_import(texture, check, stale):
    """Runtime-loaded textures bypass the editor's automatic 3D import detection."""
    if not texture.name.startswith(('brown_mud_02-', 'coast_sand_01-', 'dark_rock_02-', 'snow_02-', 'bark-')):
        return
    sidecar = texture.with_suffix('.jpg.import')
    previous = sidecar.read_text(encoding='utf-8') if sidecar.exists() else ''
    # Keep the existing UID when upgrading an already staged 2D import. Godot fills
    # in the platform-specific cache paths during --import, including ETC2 on Android.
    if 'mipmaps/generate=true' in previous and 'compress/mode=2' in previous:
        return
    if check:
        stale.append(str(sidecar.relative_to(ROOT)))
        return
    uid = re.search(r'^uid="uid://[a-z0-9]+"$', previous, re.MULTILINE)
    header = '[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n'
    if uid:
        header += uid.group() + '\n'
    sidecar.write_text(header + '\n[params]\n\ncompress/mode=2\nmipmaps/generate=true\n'
                       'detect_3d/compress_to=0\n', encoding='utf-8')


def check_landscape(directory):
    """The runtime loads these resources by name. Check the original files before import."""
    manifest = json.loads((directory / 'manifest.json').read_text(encoding='utf-8'))['files']
    textures = {p.name for p in directory.iterdir() if p.suffix in ('.jpg', '.png')}
    if textures != set(manifest):
        raise ValueError('Landscape manifest does not match the shipped textures')
    for name in sorted(textures):
        if digest(directory / name) != manifest[name]['sha256']:
            raise ValueError('Landscape source hash mismatch: ' + name)
        params = (directory / (name + '.import')).read_text(encoding='utf-8')
        if 'mipmaps/generate=true' not in params.splitlines():
            raise ValueError('Landscape texture needs mipmaps: ' + name)
    return len(textures)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    data = ROOT / 'unreal/Content/Data'
    target = ROOT / 'godot'
    landscape = check_landscape(target / 'landscape')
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
        if not matches:
            if args.check:
                stale.append(str(destination.relative_to(ROOT)))
            else:
                destination.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(source, destination)
        if destination.suffix == '.jpg':
            stage_landscape_import(destination, args.check, stale)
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
                      'files': len(files), 'landscapeTextures': landscape, 'mode': 'check' if args.check else 'prepare',
                      'scope': 'Shared source staging and SHA256; no runtime or APK test inferred'}))
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, ValueError, KeyError, RuntimeError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
