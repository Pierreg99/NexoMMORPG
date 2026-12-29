#!/usr/bin/env python3
"""Package the Godot Windows and Linux x86-64 releases, including notices.

Run from any directory with Godot 4.6.3 and the matching release templates.
Archives are created from fresh temporary exports. Never ship cached outputs
from a previous successful build after a failed export.
"""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
PROJECT = ROOT / "godot"
TARGETS = {"Windows": "Nexo.exe", "Linux": "Nexo.x86_64"}
NOTICES = ("LICENSE_GODOT.txt", "LICENSE_GODOT_THIRDPARTY.txt", "THIRD_PARTY_ASSETS.md")


def export(godot: str, target: str) -> None:
    name = TARGETS[target]
    output = ROOT / "build" / (target.lower() + "-godot")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as temp:
        stage = Path(temp)
        executable = stage / name
        package = stage / "Nexo.pck"
        log = output / "export.log"
        with log.open("w", encoding="utf-8") as stream:
            subprocess.run([godot, "--headless", "--path", str(PROJECT),
                            "--export-release", target + " x86_64", str(executable)],
                           stdout=stream, stderr=subprocess.STDOUT, check=True)
        if "ERROR:" in log.read_text(encoding="utf-8", errors="replace"):
            raise RuntimeError(f"Godot reported export errors. See {log}")
        for path, magic in [(executable, b"MZ" if target == "Windows" else b"\x7fELF"),
                            (package, b"GDPC")]:
            with path.open("rb") as stream:
                if stream.read(len(magic)) != magic:
                    raise RuntimeError(f"Unexpected {target} output in {path.name}")
        if target == "Linux":
            executable.chmod(0o755)
        archive = stage / f"Nexo-{target}-x86_64.zip"
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
            for path in [executable, package, *(PROJECT / notice for notice in NOTICES)]:
                z.write(path, "Nexo/" + path.name)
            z.writestr("Nexo/START.txt", (
                f"Entpacke den ganzen Ordner. Starte {name} neben Nexo.pck.\n"
                "WASD bewegt die Figur. Halte die rechte Maustaste für die Kamera.\n"
                "Esc öffnet das Menü. Unter Reise → Zeitreise wählst du einen Planeten\n"
                "und eine Epoche. Gehe zum Zeitanker und drücke E. M öffnet die Karte.\n"
                "Unter Reise → Sternwacht folgst du den türkisfarbenen Signalen.\n"
                "H öffnet den Fotomodus. Wähle unter Motiv ein Tier in deiner Nähe.\n"
                "Unter Steuerung → Komfort → Umgebung regelst du die Tierlaute.\n"
                "Am Feuer kannst du mit E rasten und im Inventar kochen.\n"
                "Unter Steuerung findest du die Gamepad-Vorlagen. Unter Tasten kannst du\n"
                "Tastatur und Gamepad getrennt belegen. Bild hoch/runter wechselt den Reiter.\n"
                "Unter Steuerung → Touch → Touch-Tasten anpassen kannst du zwei Layouts\n"
                "und Fähigkeiten für Touchscreens einrichten. Halte im Spiel die goldenen\n"
                "Pfeile gedrückt, um direkt zum Editor zu gelangen.\n"))
        with zipfile.ZipFile(archive) as z:
            damaged = z.testzip()
            if damaged:
                raise RuntimeError(f"Corrupt archive member {damaged}")
        digest = hashlib.sha256()
        with archive.open("rb") as stream:
            for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                digest.update(chunk)
        for path in [executable, package, archive]:
            path.replace(output / path.name)
        checksum = f"{digest.hexdigest()}  {archive.name}"
        (output / (archive.name + ".sha256")).write_text(checksum + "\n", encoding="utf-8")
        print(checksum, flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--target", choices=TARGETS, help="Build one platform only")
    args = parser.parse_args()
    godot = shutil.which(args.godot)
    if not godot or not subprocess.check_output([godot, "--version"], text=True).startswith("4.6.3."):
        parser.error("Use Godot 4.6.3 with matching desktop templates")
    subprocess.run([sys.executable, str(ROOT / "scripts/prepare-godot-assets.py")], cwd=ROOT, check=True)
    subprocess.run([godot, "--headless", "--path", str(PROJECT), "--import"], check=True)
    for target in ([args.target] if args.target else TARGETS):
        export(godot, target)


if __name__ == "__main__":
    main()
