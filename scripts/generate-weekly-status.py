#!/usr/bin/env python3
"""Create an evidence-based weekly report. Standard library only; never asserts an Unreal build.

python3 scripts/generate-weekly-status.py --run-checks
The optional check mode compiles portable C++ rules and validates migration data.
Reports record their own exit codes; these checks do not compile the Unreal module.
"""
from __future__ import annotations

import argparse
import collections
import datetime as dt
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
UTC = dt.timezone.utc
READ_ERRORS: list[str] = []


def command(args: list[str], timeout: int = 120) -> dict:
    try:
        result = subprocess.run(args, cwd=ROOT, text=True, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, timeout=timeout, check=False)
        return {"command": args, "exitCode": result.returncode,
                "status": "pass" if result.returncode == 0 else "fail",
                "output": result.stdout[-20000:]}
    except (OSError, subprocess.TimeoutExpired) as error:
        return {"command": args, "exitCode": None, "status": "fail", "output": str(error)}


def git(*args: str) -> str:
    result = command(["git", *args])
    return result["output"].strip() if result["exitCode"] == 0 else "unavailable"


def read_json(path: str) -> dict:
    file = ROOT / path
    if not file.is_file():
        READ_ERRORS.append("Missing data file: " + path)
        return {}
    try:
        value = json.loads(file.read_text(encoding="utf-8"))
        if not isinstance(value, dict):
            raise ValueError("Expected a JSON object")
        return value
    except (OSError, ValueError) as error:
        READ_ERRORS.append(path + ": " + str(error))
        return {}


def rows(path: str, key: str) -> list:
    value = read_json(path).get(key)
    if not isinstance(value, list) or not all(isinstance(row, dict) for row in value):
        READ_ERRORS.append(f"{path}: Expected {key} to be a list of objects")
        return []
    return value


def escape(value: object) -> str:
    return str(value).replace("|", "\\|").replace("\n", " ")


def engine_available() -> bool:
    if shutil.which("UnrealEditor") or shutil.which("UnrealEditor-Cmd"):
        return True
    # UE_ROOT is a non-secret installation selector. Do not inspect any other environment bindings.
    engine_root = os.environ.get("UE_ROOT")
    return bool(engine_root and any((Path(engine_root) / path).is_file() for path in [
        "Engine/Binaries/Linux/UnrealEditor-Cmd", "Engine/Binaries/Win64/UnrealEditor-Cmd.exe"]))


def collect_checks(enabled: bool) -> list[dict]:
    specs = [
        ("Unreal-Migrationsdaten und Quellprüfsummen", [sys.executable, "unreal/Tests/test_data.py"]),
    ]
    if not enabled:
        return [{"name": "Portable C++-Spielregeln", "status": "not-run"},
                {"name": specs[0][0], "status": "not-run"}]
    checks = []
    if (ROOT / "scripts/update-project-status.py").is_file():
        specs.append(("README-Status entspricht den Daten", [sys.executable, "scripts/update-project-status.py", "--check"]))
    with tempfile.TemporaryDirectory(prefix="nexo-weekly-") as folder:
        executable = str(Path(folder) / "nexo-rules")
        compile_result = command(["g++", "-std=c++17", "-Wall", "-Wextra", "-Werror",
                                  "-Iunreal/Source/NexoMMORPG/Public", "unreal/Tests/rules.cpp",
                                  "-o", executable])
        compile_result["name"] = "Portable C++-Spielregeln kompilieren"
        checks.append(compile_result)
        if compile_result["status"] == "pass":
            run = command([executable])
            run["name"] = "Portable C++-Spielregeln ausführen"
            # Preserve a reproducible description after the temporary binary is removed.
            run["command"] = ["<temporary native rules executable>"]
            checks.append(run)
        else:
            checks.append({"name": "Portable C++-Spielregeln ausführen", "status": "not-run"})
    for label, args in specs:
        result = command(args)
        result["name"] = label
        checks.append(result)
    return checks


def build_report(day: dt.date, run_checks: bool) -> dict:
    READ_ERRORS.clear()
    captured = dt.datetime.now(UTC).replace(microsecond=0).isoformat()
    models = rows("assets/models/catalog.json", "assets") + rows("data/character-pilot-models.json", "assets")
    native_models = rows("unreal/Content/Data/models.json", "models")
    worlds = rows("unreal/Content/Data/worlds.json", "worlds")
    browser_regions = rows("data/world-regions.json", "regions")
    abilities = rows("unreal/Content/Data/abilities.json", "abilities")
    wardrobe = rows("unreal/Content/Data/skins.json", "skins")
    concepts = read_json("data/character-skins-v1.json")
    concept_counts = concepts.get("counts")
    if not isinstance(concept_counts, dict):
        READ_ERRORS.append("data/character-skins-v1.json: Expected counts to be an object")
        concept_counts = {}
    descriptor = read_json("unreal/NexoMMORPG.uproject")
    week_start = day - dt.timedelta(days=day.weekday())
    since = (day - dt.timedelta(days=6)).isoformat() + "T00:00:00Z"
    until = (day + dt.timedelta(days=1)).isoformat() + "T00:00:00Z"
    commits = []
    commit_log = git("log", "-30", "--date=short", "--format=%h\t%ad\t%s", "--since="+since,
                     "--until="+until)
    for line in commit_log.splitlines():
        fields = line.split("\t", 2)
        if len(fields) == 3:
            commits.append({"sha": fields[0], "date": fields[1], "subject": fields[2]})
    changed = git("status", "--porcelain", "--untracked-files=normal")
    prepared = list((ROOT / "unreal/SourceAssets").glob("*/asset.json"))
    generated_maps = list((ROOT / "unreal/Content/Nexo/Maps").glob("*.umap"))
    checks = collect_checks(run_checks)
    if READ_ERRORS:
        checks.append({"name": "Lesbare Datenquellen", "status": "fail", "exitCode": None, "output": "\n".join(READ_ERRORS)})
    return {
        "schemaVersion": 1,
        "date": day.isoformat(), "capturedAtUtc": captured,
        "week": {"from": week_start.isoformat(), "to": (week_start+dt.timedelta(days=6)).isoformat()},
        "source": {"commit": git("rev-parse", "HEAD"), "branch": git("branch", "--show-current"),
                   "workingTreeHasChanges": None if changed == "unavailable" else bool(changed),
                   "changedEntries": None if changed == "unavailable" else len(changed.splitlines()),
                   "commitHistoryAvailable": commit_log != "unavailable"},
        "counts": {
            "browserRegions": len(browser_regions),
            "catalogAndPilotModels": len(models),
            "categories": dict(collections.Counter(m.get("category", "unknown") for m in models)),
            "unrealWorldDefinitions": len(worlds), "unrealModelRecords": len(native_models),
            "unrealAbilityDefinitions": len(abilities),
            "runtimePalettePresets": len(wardrobe),
            "fullSkinConcepts": concept_counts.get("full", 0),
            "miniSkinConcepts": concept_counts.get("mini", 0),
            "preparedLocalFbxRecords": len(prepared), "generatedLocalUnrealMaps": len(generated_maps)
        },
        "worlds": [{"id": w.get("id", "unknown"), "name": w.get("name", "unknown")} for w in worlds],
        "unreal": {"targetVersion": descriptor.get("EngineAssociation", "unknown"),
                   "editorDetected": engine_available(), "moduleBuild": "unverified",
                   "editorRuntime": "unverified", "multiplayerRuntime": "unverified",
                   "physicalDevices": "unverified"},
        "checks": checks, "dataReadErrors": list(READ_ERRORS),
        "commitWindow": {"daysIncludingReportDate": 7, "maximumListedCommits": 30},
        "commitsLastSevenDays": commits,
        "scope": "Repository snapshot, portable native rules and data checks. No Unreal module, editor, networking or device acceptance is inferred."
    }


def markdown(report: dict) -> str:
    c, u, source = report["counts"], report["unreal"], report["source"]
    labels = {"pass": "Bestanden", "fail": "Fehlgeschlagen", "not-run": "Nicht ausgeführt"}
    if source['workingTreeHasChanges'] is None:
        worktree = "Der Arbeitsbaumstatus konnte nicht ermittelt werden."
    elif source['workingTreeHasChanges']:
        worktree = f"Der Arbeitsbaum enthält {source['changedEntries']} geänderte Einträge; dies ist ein Arbeitsstand."
    else:
        worktree = "Der Arbeitsbaum war beim Erfassen sauber."
    lines = [f"# NEXO · Wochenbericht {report['date']}", "",
             f"Woche **{report['week']['from']} bis {report['week']['to']}** · Erfasst: `{report['capturedAtUtc']}`.", "",
             f"Quellstand: `{source['commit']}` auf `{source['branch']}`. " + worktree, "",
             "## Aktueller Umfang", "", "| Bestand | Nachweis im Repository |", "|---|---:|",
             f"| Regionen des bestehenden Browser-Prototyps | {c['browserRegions']} |",
             f"| Katalog- und Pilotmodelle | {c['catalogAndPilotModels']} |",
             f"| Auswählbare Avatar-Modelle im Browser | {c['categories'].get('avatar', 0)} |",
             f"| Item-Modelle | {c['categories'].get('item', 0)} |",
             f"| Unreal-Weltdefinitionen | {c['unrealWorldDefinitions']} |",
             f"| Unreal-Modelldatensätze | {c['unrealModelRecords']} |",
             f"| Unreal-Fähigkeitsdefinitionen | {c['unrealAbilityDefinitions']} |",
             f"| Laufzeit-Farbpaletten | {c['runtimePalettePresets']} |",
             f"| Full-/Mini-Skin-Konzepte | {c['fullSkinConcepts']} / {c['miniSkinConcepts']} |",
             f"| Lokal vorbereitete FBX-Datensätze | {c['preparedLocalFbxRecords']} |",
             f"| Lokal vorhandene Unreal-Mapdateien | {c['generatedLocalUnrealMaps']} |", "",
             "Definitionen und vorbereitete Quellen sind keine bestätigten Unreal-Szenen. "
             "Farbpaletten sind keine einzeln modellierten Outfits. Ignorierte FBX-Quellen und erzeugte Maps "
             "können auf einem lokalen Rechner vorliegen und in einem frischen CI-Checkout fehlen.", "",
             "## In diesem Bericht ausgeführte Prüfungen", "", "| Prüfung | Ergebnis |", "|---|---|"]
    for check in report["checks"]:
        lines.append(f"| {escape(check['name'])} | {labels.get(check['status'], check['status'])} |")
    if report["dataReadErrors"]:
        lines += ["", "**Datenquellenfehler:** Mindestens eine Datei war nicht lesbar. Zählwerte aus diesen Quellen sind nicht belastbar; siehe JSON-Bericht und Prüfausgabe."]
    lines += ["", "Diese C++-Prüfung kompiliert nur die engineunabhängigen Spielregeln mit g++. "
              "Sie kompiliert weder das Unreal-Modul noch UHT-generierten Code.", "",
              "## Unreal-Abnahme", "", f"Zielversion: **Unreal Engine {u['targetVersion']}**. " +
              ("Ein Editor wurde erkannt; Erkennung allein ist kein Build- oder Laufzeitnachweis." if u['editorDetected'] else "Kein Unreal Editor wurde in diesem Prüfprozess erkannt."), "",
              "| Gate | Stand |", "|---|---|", "| Unreal-Modul kompilieren / UHT | Nicht nachgewiesen |",
              "| Import und Editor-/PIE-Lauf | Nicht nachgewiesen |",
              "| Listen-/Dedicated Server mit mehreren Clients | Nicht nachgewiesen |",
              "| Grafik, Touch und Performance auf physischen Geräten | Nicht nachgewiesen |", "",
              "Der Wochenlauf führt diese Unreal-Gates nicht aus. Ein separater Engine-Prüfstand "
              "muss frische Build-, Editor-, Mehrspieler- und Gerätebelege liefern.", "",
              "## Commits der letzten sieben Tage (maximal 30)", ""]
    if report["commitsLastSevenDays"]:
        for commit in report["commitsLastSevenDays"]:
            lines.append(f"- `{commit['sha']}` · {commit['date']} · {escape(commit['subject'])}")
    else:
        lines.append("Keine Commits im abgefragten Zeitfenster vorhanden." if source['commitHistoryAvailable'] else "Git-Historie nicht verfügbar.")
    lines += ["", "## Nächste Abnahme", "",
              "Die nächste offene Abnahme aus der [Unreal-Roadmap](../UNREAL_ROADMAP.md) bearbeiten. "
              "Fehlgeschlagene Prüfungen zuerst beheben; ein vorbereiteter Schritt wird erst nach "
              "seinem jeweiligen Nachweis als geprüft bezeichnet.", "",
              "[Unreal-Projekt und Startanleitung](../../unreal/README.md) · "
              "[Berichtsformat und Zeitplan](README.md)", ""]
    for check in report["checks"]:
        if check.get("output"):
            lines += ["<details>", f"<summary>{escape(check['name'])}: letzte Ausgabe</summary>", "",
                      "```text", "\n".join(check["output"].splitlines()[-18:]).replace("```", "'''"),
                      "```", "", "</details>", ""]
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--date", help="Report date, YYYY-MM-DD; defaults to the current UTC date")
    parser.add_argument("--run-checks", action="store_true", help="Run portable C++ rules and migration-data checks")
    args = parser.parse_args()
    day = dt.date.fromisoformat(args.date) if args.date else dt.datetime.now(UTC).date()
    report = build_report(day, args.run_checks)
    output = ROOT / "docs/status"
    output.mkdir(parents=True, exist_ok=True)
    base = output / ("WEEKLY_" + day.isoformat())
    base.with_suffix(".json").write_text(json.dumps(report, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    base.with_suffix(".md").write_text(markdown(report), encoding="utf-8")
    print(f"Wrote {base.relative_to(ROOT)}.md and .json")
    for check in report["checks"]:
        print(f"{check['status']}: {check['name']}")
    return 1 if any(c["status"] == "fail" for c in report["checks"]) else 0


if __name__ == "__main__":
    raise SystemExit(main())
