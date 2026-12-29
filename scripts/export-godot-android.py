#!/usr/bin/env python3
"""Build and verify a signed Godot ARM64 development APK, without Gradle or an NDK.

Requires Godot 4.6.3 + its Android export templates, Java/keytool and Android SDK 36.
Signing uses a local development keystore outside Git, never a production identity.
"""
from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PACKAGE = "com.pierreg99.nexo.godot"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--android-sdk", default=os.environ.get("ANDROID_SDK_ROOT") or os.environ.get("ANDROID_HOME"))
    parser.add_argument("--java-home", "--java-sdk", dest="java_home", default=os.environ.get("JAVA_HOME"))
    parser.add_argument("--build-tools", default="36.0.0")
    parser.add_argument("--output", type=Path, default=ROOT / "build/android-godot/Nexo-arm64-debug.apk")
    parser.add_argument("--skip-import", action="store_true", help="Use only after a successful import of this source tree")
    args = parser.parse_args()
    output = args.output.expanduser().resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    report_path = output.parent / "godot-android-report.json"
    log_path = output.parent / "godot-android-export.log"
    report = {
        "schemaVersion": 1,
        "startedAtUtc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "status": "running",
        "scope": "Signed ARM64 development APK; installation, physical devices and online play are separate acceptance gates",
        "deviceTests": "not-run",
        "networkTests": "not-run",
        "steps": [],
    }
    log_path.write_text("", encoding="utf-8")

    def run(label: str, command: list[str], env: dict | None = None, timeout: int = 900) -> str:
        print(label + "…", flush=True)
        result = subprocess.run(command, cwd=ROOT, env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, timeout=timeout, check=False)
        with log_path.open("a", encoding="utf-8") as stream:
            stream.write("\n== " + label + " ==\n" + result.stdout)
        report["steps"].append({"name": label, "exitCode": result.returncode})
        if result.returncode:
            raise RuntimeError(f"{label} failed (exit {result.returncode}); see {log_path}")
        return result.stdout

    try:
        godot = shutil.which(args.godot)
        if not godot:
            raise RuntimeError("Godot executable not found; install Godot 4.6.3 and its Android export templates")
        version = run("Check Godot version", [godot, "--version"], timeout=30).strip()
        if not version.startswith("4.6.3."):
            raise RuntimeError("This export profile is verified with Godot 4.6.3; use matching editor/templates")
        report["godotVersion"] = version
        if not args.android_sdk:
            raise RuntimeError("Set --android-sdk or ANDROID_SDK_ROOT/ANDROID_HOME to an installed Android SDK")
        sdk = Path(args.android_sdk).expanduser().resolve()
        java_binary = shutil.which("java")
        java_home = Path(args.java_home).expanduser().resolve() if args.java_home else Path(java_binary).resolve().parent.parent if java_binary else None
        if java_home is None:
            raise RuntimeError("Java not found; configure --java-home with a Java 17+ installation")
        suffix = ".exe" if os.name == "nt" else ""
        java = java_home / ("bin/java" + suffix)
        keytool = java_home / ("bin/keytool" + suffix)
        adb = sdk / "platform-tools" / ("adb" + suffix)
        tools = sdk / "build-tools" / args.build_tools
        signer = tools / ("apksigner.bat" if os.name == "nt" else "apksigner")
        aapt = tools / ("aapt2.exe" if os.name == "nt" else "aapt2")
        zipalign = tools / ("zipalign.exe" if os.name == "nt" else "zipalign")
        for required in [java, keytool, adb, signer, aapt, zipalign, sdk / "platforms/android-36/android.jar"]:
            if not required.is_file():
                raise RuntimeError("Missing required Android export tool: " + str(required))
        environment = os.environ.copy()
        environment["JAVA_HOME"] = str(java_home)
        environment["ANDROID_SDK_ROOT"] = str(sdk)
        environment["PATH"] = str(java_home / "bin") + os.pathsep + environment.get("PATH", "")
        if sys.platform == "darwin":
            raise RuntimeError("This CLI wrapper supports Linux/Windows; on macOS configure Android in the Godot Editor and use Export Project")
        # A separate CLI editor config avoids changing the developer's editor preferences.
        # Godot retains its normal data/template directory; only configuration is isolated.
        config = output.parent / ".godot-export-config"
        settings = config / "godot/editor_settings-4.6.tres"
        settings.parent.mkdir(parents=True, exist_ok=True)
        environment["XDG_CONFIG_HOME"] = str(config)
        if os.name == "nt":
            # APPDATA contains both settings and export templates on Windows.
            # Preserve just the required Android templates in the isolated config.
            original_appdata = Path(environment.get("APPDATA", str(Path.home() / "AppData/Roaming")))
            installed = original_appdata / "Godot/export_templates/4.6.3.stable"
            isolated = config / "Godot/export_templates/4.6.3.stable"
            isolated.mkdir(parents=True, exist_ok=True)
            for name in ["android_debug.apk", "android_release.apk", "version.txt"]:
                template = installed / name
                if not template.is_file():
                    raise RuntimeError("Missing installed Godot Android template: " + str(template))
                shutil.copyfile(template, isolated / name)
            environment["APPDATA"] = str(config)
        key_dir = Path.home() / ".local/share/nexo/development-signing"
        key_dir.mkdir(parents=True, exist_ok=True)
        key = key_dir / "android-debug.keystore"
        if not key.exists():
            run("Create local development key", [str(keytool), "-genkeypair", "-keystore", str(key),
                "-storepass", "android", "-alias", "androiddebugkey", "-keypass", "android",
                "-keyalg", "RSA", "-keysize", "2048", "-validity", "10000",
                "-dname", "CN=NEXO Development,O=NEXO,C=DE"], environment, timeout=60)
            if os.name != "nt":
                key.chmod(0o600)
        values = {"export/android/java_sdk_path": str(java_home), "export/android/android_sdk_path": str(sdk),
                  "export/android/debug_keystore": str(key), "export/android/debug_keystore_user": "androiddebugkey",
                  "export/android/debug_keystore_pass": "android"}
        settings.write_text('[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' +
                            "\n".join(name + " = " + json.dumps(value) for name, value in values.items()) + "\n", encoding="utf-8")
        run("Prepare catalog assets", [sys.executable, str(ROOT / "scripts/prepare-godot-assets.py")], environment)
        project = ROOT / "godot"
        if not args.skip_import:
            run("Import Godot resources", [godot, "--headless", "--path", str(project), "--import"], environment)
        report["sourceCommit"] = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip()
        report["workingTreeHasChanges"] = bool(subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT, text=True).strip())
        with tempfile.TemporaryDirectory(prefix="nexo-apk-", dir=output.parent) as folder:
            candidate = Path(folder) / output.name
            run("Export Godot ARM64 APK", [godot, "--headless", "--path", str(project),
                "--export-debug", "Android ARM64", str(candidate)], environment)
            if not candidate.is_file() or candidate.stat().st_size == 0:
                raise RuntimeError("Godot returned without a new APK; old archives do not count as this run")
            with zipfile.ZipFile(candidate) as archive:
                names = archive.namelist()
                abis = sorted({name.split("/")[1] for name in names if name.startswith("lib/") and name.endswith(".so")})
                if abis != ["arm64-v8a"]:
                    raise RuntimeError("APK must contain only ARM64 native libraries, found: " + repr(abis))
                for name in ["worlds", "models", "skins", "abilities", "overdrive", "worldscale",
                             "realms", "connections", "terrain"]:
                    relative = f"Data/{name}.json"
                    exported = archive.read("assets/" + relative)
                    if exported != (project / relative).read_bytes():
                        raise RuntimeError("APK contains stale or mismatched catalog " + relative)
                worlds = json.loads(archive.read("assets/Data/worlds.json"))["worlds"]
                realms = json.loads(archive.read("assets/Data/realms.json"))["realms"]
                regions = json.loads(archive.read("assets/Data/terrain.json"))["regions"]
                if set(regions) != {world["id"] for world in worlds + realms}:
                    raise RuntimeError("The terrain catalog must cover every world")
                for region in regions:
                    relative = f"Data/terrain/{region}.bin.gz"
                    if archive.read("assets/" + relative) != (project / relative).read_bytes():
                        raise RuntimeError("APK contains a stale heightfield: " + relative)
                report["heightfieldsVerified"] = sorted(regions)
                models = json.loads(archive.read("assets/Data/models.json"))["models"]
                for model in models:
                    metadata = archive.read("assets/Assets/Models/" + model["id"] + ".glb.import").decode("utf-8")
                    imported = re.search(r'path="res://([^"]+)"', metadata)
                    if not imported or "assets/" + imported.group(1) not in names:
                        raise RuntimeError("APK is missing an imported model resource: " + model["id"])
                report["importedModelResourcesVerified"] = len(models)
                report["audioClipsVerified"] = []
                for clip in sorted((project / "audio").glob("*.ogg")):
                    relative = clip.relative_to(project).as_posix()
                    metadata = archive.read("assets/" + relative + ".import").decode("utf-8")
                    imported = re.search(r'path="res://([^"]+)"', metadata)
                    if not imported or "assets/" + imported.group(1) not in names:
                        raise RuntimeError("APK is missing an imported audio clip: " + relative)
                    report["audioClipsVerified"].append(relative)
                report["architectureTexturesVerified"] = []
                for texture in sorted((ROOT / "assets/textures/architecture").glob("*.png")):
                    relative = "Assets/Textures/" + texture.name
                    metadata = archive.read("assets/" + relative + ".import").decode("utf-8")
                    imported = re.search(r'path="res://([^"]+)"', metadata)
                    if not imported or archive.read("assets/" + imported.group(1)) != (project / imported.group(1)).read_bytes():
                        raise RuntimeError("APK is missing or contains a stale architecture texture: " + relative)
                    report["architectureTexturesVerified"].append(relative)
                report["landscapeTexturesVerified"] = []
                manifest = "landscape/manifest.json"
                if archive.read("assets/" + manifest) != (project / manifest).read_bytes():
                    raise RuntimeError("APK contains a stale landscape manifest")
                for name in sorted(json.loads(archive.read("assets/" + manifest))["files"]):
                    relative = "landscape/" + name
                    metadata = archive.read("assets/" + relative + ".import").decode("utf-8")
                    imported = re.search(r'path(?:\.etc2)?="res://([^"]+)"', metadata)
                    if not imported or archive.read("assets/" + imported.group(1)) != (project / imported.group(1)).read_bytes():
                        raise RuntimeError("APK is missing or contains a stale landscape texture: " + relative)
                    report["landscapeTexturesVerified"].append(relative)
                report["bundledShaderResourcesVerified"] = []
                for shader in sorted((project / "shaders").glob("*.gdshader*")):
                    if shader.suffix not in {".gdshader", ".gdshaderinc"}:
                        continue
                    relative = shader.relative_to(project).as_posix()
                    direct = "assets/" + relative
                    if direct in names:
                        if archive.read(direct) != shader.read_bytes():
                            raise RuntimeError("APK contains a stale shader: " + relative)
                    else:
                        remap = archive.read(direct + ".remap").decode("utf-8")
                        resource = re.search(r'path="res://([^"]+)"', remap)
                        if not resource or "assets/" + resource.group(1) not in names:
                            raise RuntimeError("APK is missing a converted shader resource: " + relative)
                    report["bundledShaderResourcesVerified"].append(relative)
                report["licenseFiles"] = []
                for name in ["LICENSE_GODOT.txt", "LICENSE_GODOT_THIRDPARTY.txt", "THIRD_PARTY_ASSETS.md"]:
                    source = project / name
                    if archive.read("assets/" + name) != source.read_bytes():
                        raise RuntimeError("APK license file is stale or missing: " + name)
                    report["licenseFiles"].append(name)
                report["abis"] = abis
                report["assetEntries"] = sum(name.startswith("assets/") for name in names)
            signature = run("Verify APK signature", [str(signer), "verify", "--verbose", "--print-certs", str(candidate)], environment, 60)
            run("Verify 16 KiB APK library alignment", [str(zipalign), "-c", "-P", "16", "4", str(candidate)], environment, 60)
            report["apkNativeLibraryAlignment"] = "16-KiB ZIP alignment checked; physical-device acceptance is separate"
            badging = run("Inspect Android manifest", [str(aapt), "dump", "badging", str(candidate)], environment, 60)
            report["manifestWarnings"] = [line for line in badging.splitlines() if line.startswith("warn:")]
            package_match = re.search(r"package: name='([^']+)'", badging)
            if not package_match or package_match.group(1) != PACKAGE:
                raise RuntimeError("Unexpected package name in APK manifest")
            target = re.search(r"targetSdkVersion:'(\d+)'", badging)
            if not target or target.group(1) != "36":
                raise RuntimeError("APK target SDK does not match the configured SDK 36")
            signature_match = re.search(r"Signer #1 certificate SHA-256 digest: ([0-9a-f]+)", signature)
            report["signing"] = {"type": "local-development", "signatureVerified": True,
                                 "certificateSha256": signature_match.group(1) if signature_match else None}
            report["package"] = PACKAGE
            report["targetSdk"] = 36
            if "android.permission.INTERNET" in badging:
                raise RuntimeError("Offline client unexpectedly requests Internet access")
            digest = hashlib.sha256()
            with candidate.open("rb") as stream:
                for block in iter(lambda: stream.read(1024 * 1024), b""):
                    digest.update(block)
            report["apk"] = {"file": output.name, "bytes": candidate.stat().st_size, "sha256": digest.hexdigest()}
            shutil.copyfile(candidate, output)
        report["status"] = "signed-apk-verified"
        print("Signed ARM64 APK: " + str(output), flush=True)
        return 0
    except (OSError, RuntimeError, ValueError, KeyError, zipfile.BadZipFile, subprocess.SubprocessError) as error:
        report["status"] = "failed"
        report["error"] = str(error)
        print(str(error), file=sys.stderr)
        return 1
    finally:
        report["finishedAtUtc"] = dt.datetime.now(dt.timezone.utc).isoformat()
        report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    sys.exit(main())
