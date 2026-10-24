# Wochenberichte

Ein Bericht ist eine Momentaufnahme des tatsächlichen Repository-Stands. Markdown dient zum Lesen, die gleichnamige JSON-Datei enthält Zählwerte, Quellcommit, Arbeitsbaumstatus und echte Prozess-Ergebnisse.

```bash
python3 scripts/update-project-status.py
python3 scripts/generate-weekly-status.py --run-checks
```

Optional wählt `--date YYYY-MM-DD` das Berichtsdatum. Ohne `--run-checks` werden Prüfungen als **nicht ausgeführt** erfasst. Ein fehlgeschlagener Prüfprozess erzeugt weiterhin den Bericht und gibt einen fehlgeschlagenen Prozessstatus zurück.

Die Berichtswoche umfasst Montag bis Sonntag. Die Commit-Liste erfasst die sieben UTC-Kalendertage bis einschließlich Berichtsdatum und zeigt höchstens 30 Einträge; ein Freitagsbericht zählt somit ab Samstag der Vorwoche. Der Quellcommit wird vor dem Commit des Berichts erfasst.

Der Generator zählt Daten, Modelle und eventuell lokal vorbereitete FBX-/Mapdateien. Er führt bei aktivierter Prüfung den portablen C++-Regeltest, die Migrationsdatenprüfung und – falls vorhanden – die README-Statusprüfung aus. Er bewertet weder einen Unreal-C++-Build noch einen Editor-Lauf, Online-Verbindungen oder physische Geräte. Eine gefundene Engine-Installation ist kein bestandener Build.

Der [GitHub-Workflow](../../.github/workflows/weekly-status.yml) ist montags um **08:00 UTC** und manuell ausführbar. Er erstellt bzw. aktualisiert einen eigenen `automation/weekly-YYYY-MM-DD`-Branch und veröffentlicht die Berichtsdateien samt erzeugtem README-Status als Pull Request. **Bestehen alle ausgeführten Prüfungen und enthält der Branch ausschließlich diese drei erzeugten Dateien, versucht der Workflow den automatischen Merge.** Er bindet den Merge an den geprüften Quellcommit und umgeht keine Branch-Regeln. Bei echten Testfehlern bleibt der Lauf fehlgeschlagen und der Bericht als PR offen. Ohne frisch erzeugten Bericht bricht die Veröffentlichung ab.

Der Workflow benötigt aktive GitHub Actions, `contents: write`, `pull-requests: write` und die Erlaubnis, dass Actions Pull Requests erstellen darf. Eine Kontosperre oder ein Ausgabenlimit muss auf GitHub behoben werden; der Generator umgeht diese Sperren nicht. Ein ausgeführter automatischer Merge wurde hier noch nicht nachgewiesen.

Der erste [manuell gestartete Wochenlauf am 24.10.2026](https://github.com/Pierreg99/NexoMMORPG/actions/runs/40043308310) wurde bereits vor dem ersten Arbeitsschritt blockiert. GitHub meldete fehlgeschlagene Kontozahlungen beziehungsweise ein zu erhöhendes Ausgabenlimit. Dieser Lauf hat deshalb keinen neuen Bericht und keinen automatischen Merge erzeugt. Die eingecheckten Berichte wurden lokal erstellt und geprüft.

[Unreal-Roadmap](../UNREAL_ROADMAP.md) · [Unreal-Startanleitung](../../unreal/README.md)
