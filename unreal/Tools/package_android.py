"""Prepare an ARM64/ASTC development APK using an installed Unreal/Android toolchain.

Does not download Unreal or Android SDKs. A successful process must also produce an APK.
Run the asset bootstrap first. --dry-run only prints the planned command.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import zipfile

PROJECT = Path(__file__).resolve().parents[1]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--engine-root', default=os.environ.get('UE_ROOT'))
    parser.add_argument('--output', type=Path, default=PROJECT.parent / 'build/android')
    parser.add_argument('--dry-run', action='store_true')
    args = parser.parse_args()
    if not args.engine_root:
        parser.error('Set UE_ROOT or --engine-root to Unreal Engine 5.6; no APK was built.')
    engine = Path(args.engine_root).expanduser().resolve()
    version_path = engine / 'Engine/Build/Build.version'
    uat = engine / 'Engine/Build/BatchFiles' / ('RunUAT.bat' if os.name == 'nt' else 'RunUAT.sh')
    if not version_path.is_file() or not uat.is_file():
        parser.error('Engine root must contain Build.version and RunUAT; no APK was built.')
    version = json.loads(version_path.read_text(encoding='utf-8'))
    if version.get('MajorVersion') != 5 or version.get('MinorVersion') != 6:
        parser.error('This packaging profile targets Unreal 5.6; use that engine version.')
    worlds = json.loads((PROJECT / 'Content/Data/worlds.json').read_text(encoding='utf-8'))['worlds']
    missing = [w['map'] for w in worlds if not (PROJECT / 'Content/Nexo/Maps' / (w['map'] + '.umap')).is_file()]
    if missing:
        parser.error('Run the Unreal asset bootstrap first; missing imported maps: ' + ', '.join(missing))
    output = args.output.resolve()
    command = [str(uat), 'BuildCookRun', '-noP4', '-unattended', '-utf8output',
               '-project=' + str(PROJECT / 'NexoMMORPG.uproject'), '-target=NexoMMORPG',
               '-platform=Android', '-cookflavor=ASTC', '-clientconfig=Development',
               '-build', '-cook', '-stage', '-pak', '-package', '-archive',
               '-archivedirectory=' + str(output),
               '-map=' + '+'.join('/Game/Nexo/Maps/' + w['map'] for w in worlds)]
    if os.name != 'nt':
        command.insert(0, 'bash')
    print(json.dumps({'command': command, 'scope': 'ARM64 Android development APK; physical-device acceptance is separate'}, indent=2))
    if args.dry_run:
        return 0
    output.mkdir(parents=True, exist_ok=True)
    # Existing APKs must not turn an unsuccessful/stale archive into evidence of this run.
    before = {p: (p.stat().st_mtime_ns, p.stat().st_size) for p in output.rglob('*.apk')}
    report = {'status': 'running', 'engine': version, 'apks': [],
              'deviceTests': 'not-run', 'runtimeTests': 'not-run'}
    report_path = output / 'packaging-report.json'
    report_path.write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    try:
        subprocess.run(command, check=True)
        apks = [p for p in output.rglob('*.apk')
                if p.stat().st_size > 0 and before.get(p) != (p.stat().st_mtime_ns, p.stat().st_size)]
        if not apks:
            raise RuntimeError('UAT returned without a new APK; Android packaging is not verified.')
        for apk in apks:
            with zipfile.ZipFile(apk) as archive:
                if not any(n.startswith('lib/arm64-v8a/') and n.endswith('.so') for n in archive.namelist()):
                    raise RuntimeError('APK lacks ARM64 native libraries: ' + str(apk))
            report['apks'].append({'path': str(apk), 'sha256': hashlib.sha256(apk.read_bytes()).hexdigest(), 'bytes': apk.stat().st_size})
        report['status'] = 'apk-produced'
    except (OSError, RuntimeError, subprocess.CalledProcessError, zipfile.BadZipFile) as error:
        report['status'] = 'packaging-failed'
        report['error'] = str(error)
        raise
    finally:
        report_path.write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    print(json.dumps(report, indent=2))
    return 0


if __name__ == '__main__':
    try:
        sys.exit(main())
    except (OSError, RuntimeError, subprocess.CalledProcessError, ValueError) as error:
        print(str(error), file=sys.stderr)
        sys.exit(1)
