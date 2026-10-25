#!/usr/bin/env python3
"""Run the Unity client checks that do not need a Unity Editor and record them in build/unity/verification.json.

1. Native C++ reference dump from unreal/.../NexoFlora.h and NexoRules.h (g++ or clang++).
2. Unity core (.NET 8, C# 9): parity with that dump, shared catalogs, Worldscale scatter, campaign and saves.
3. Type check of the Unity runtime layer against UnityEngine reference assemblies, with and without the Input System.
4. Optional: --require-staged also validates unity/Assets/StreamingAssets via scripts/prepare-unity-assets.py --check.
This is not a Unity Editor import, shader compile, play-mode or device test.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'build/unity'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--dotnet', default=os.environ.get('DOTNET', 'dotnet'))
    parser.add_argument('--require-staged', action='store_true')
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    report = {'scope': 'Unity core and runtime type checks without a Unity Editor; editor import, shaders, rendering and devices are separate.',
              'checks': [], 'unityEditor': {'status': 'not-run', 'reason': 'No Unity Editor in this environment'}}
    env = dict(os.environ, DOTNET_CLI_TELEMETRY_OPTOUT='1', DOTNET_NOLOGO='1')
    try:
        compiler = shutil.which('g++') or shutil.which('clang++')
        dotnet = shutil.which(args.dotnet) or args.dotnet
        if not compiler:
            raise RuntimeError('A C++17 compiler is required for the native parity reference')
        dump = OUT / ('parity-dump.exe' if os.name == 'nt' else 'parity-dump')
        subprocess.run([compiler, '-std=c++17', '-O1', '-Wall', '-Wextra', '-Werror', '-I' + str(ROOT / 'unreal/Source/NexoMMORPG/Public'),
                        str(ROOT / 'unity/Tests/parity_dump.cpp'), '-o', str(dump)], check=True)
        with (OUT / 'parity.txt').open('w') as stream:
            subprocess.run([str(dump)], check=True, stdout=stream)
        core = OUT / 'unity-core.json'
        subprocess.run([dotnet, 'run', '-c', 'Release', '--project', str(ROOT / 'unity/Tests/CoreTests'), '--',
                        '--data', str(ROOT / 'unreal/Content/Data'), '--parity', str(OUT / 'parity.txt'), '--report', str(core)], check=True, env=env)
        result = json.loads(core.read_text())
        report['checks'].append({'check': 'unity-core', 'status': result['status'], 'checks': result['checks'], 'parity': result.get('parity'),
                                 'campaign': result.get('campaign'), 'worldscaleInstances': result.get('worldscale', {}).get('instances')})
        for input_system in ['true', 'false']:
            subprocess.run([dotnet, 'build', '-c', 'Release', str(ROOT / 'unity/Tests/EngineCompileCheck'), '-p:InputSystem=' + input_system],
                           check=True, env=env, stdout=subprocess.DEVNULL)
            report['checks'].append({'check': 'unity-runtime-typecheck', 'inputSystem': input_system == 'true', 'status': 'pass',
                                     'scope': 'UnityEngine.Modules 2021.3.33 reference assemblies plus glTFast/Input System signature stubs'})
        if args.require_staged:
            subprocess.run([sys.executable, str(ROOT / 'scripts/prepare-unity-assets.py'), '--check'], check=True)
            report['checks'].append({'check': 'streaming-assets-staged', 'status': 'pass'})
        report['status'] = 'available-checks-pass'
        return 0
    except (RuntimeError, subprocess.CalledProcessError, OSError, KeyError, ValueError) as error:
        report['status'] = 'fail'
        report['error'] = str(error)
        return 1
    finally:
        (OUT / 'verification.json').write_text(json.dumps(report, indent=2) + '\n')
        print(json.dumps(report, indent=2))


if __name__ == '__main__':
    sys.exit(main())
