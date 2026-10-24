"""Artifact-gate tests with a mocked UAT, never an Android/Unreal build claim."""
import contextlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import zipfile

SPEC = importlib.util.spec_from_file_location('package_android', Path(__file__).resolve().parents[1] / 'Tools/package_android.py')
PACKAGE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PACKAGE)


class AndroidArtifactGate(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.project = self.root / 'project'
        self.engine = self.root / 'engine'
        self.output = self.root / 'output'
        (self.engine / 'Engine/Build/BatchFiles').mkdir(parents=True)
        (self.engine / 'Engine/Build/Build.version').write_text(json.dumps({'MajorVersion': 5, 'MinorVersion': 6}))
        for name in ['RunUAT.sh', 'RunUAT.bat']:
            (self.engine / 'Engine/Build/BatchFiles' / name).write_text('test fixture; never executed')
        (self.project / 'Content/Data').mkdir(parents=True)
        (self.project / 'Content/Data/worlds.json').write_text(json.dumps({'worlds': [{'map': 'Auralis'}]}))
        (self.project / 'Content/Nexo/Maps').mkdir(parents=True)
        (self.project / 'Content/Nexo/Maps/Auralis.umap').touch()

    def run_package(self, callback=None, extra=()):
        argv = ['package_android.py', '--engine-root', str(self.engine), '--output', str(self.output), *extra]
        with patch.object(PACKAGE, 'PROJECT', self.project), patch('sys.argv', argv), \
             patch.object(PACKAGE.subprocess, 'run', side_effect=callback) as uat, \
             contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            result = PACKAGE.main()
            return result, uat.call_count

    def create_apk(self, abi='arm64-v8a'):
        self.output.mkdir(exist_ok=True)
        with zipfile.ZipFile(self.output / 'fixture.apk', 'w') as archive:
            archive.writestr(f'lib/{abi}/libUnreal.so', b'test fixture, not an executable')

    def test_missing_engine_never_runs_uat(self):
        (self.engine / 'Engine/Build/Build.version').unlink()
        with self.assertRaises(SystemExit) as error:
            self.run_package()
        self.assertEqual(error.exception.code, 2)
        self.assertFalse(self.output.exists())

    def test_missing_imported_maps_blocks_packaging(self):
        (self.project / 'Content/Nexo/Maps/Auralis.umap').unlink()
        with self.assertRaises(SystemExit):
            self.run_package()
        self.assertFalse(self.output.exists())

    def test_dry_run_produces_no_artifacts(self):
        self.assertEqual(self.run_package(extra=['--dry-run']), (0, 0))
        self.assertFalse(self.output.exists())

    def test_successful_process_without_apk_is_failure(self):
        with self.assertRaisesRegex(RuntimeError, 'without a new APK'):
            self.run_package()
        self.assertEqual(json.loads((self.output / 'packaging-report.json').read_text())['status'], 'packaging-failed')

    def test_stale_apk_is_not_new_build_evidence(self):
        self.create_apk()
        with self.assertRaisesRegex(RuntimeError, 'without a new APK'):
            self.run_package()

    def test_wrong_abi_is_rejected(self):
        with self.assertRaisesRegex(RuntimeError, 'lacks ARM64'):
            self.run_package(callback=lambda *args, **kwargs: self.create_apk('x86_64'))

    def test_arm64_archive_records_hash_but_no_runtime_success(self):
        self.assertEqual(self.run_package(callback=lambda *args, **kwargs: self.create_apk()), (0, 1))
        report = json.loads((self.output / 'packaging-report.json').read_text())
        self.assertEqual(report['status'], 'apk-produced')
        self.assertEqual(len(report['apks'][0]['sha256']), 64)
        self.assertEqual(report['deviceTests'], 'not-run')
        self.assertEqual(report['runtimeTests'], 'not-run')


if __name__ == '__main__':
    unittest.main(verbosity=2)
