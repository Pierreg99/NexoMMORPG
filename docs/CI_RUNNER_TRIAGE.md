# GitHub Actions – Runner-Diagnose für NexoMMORPG (#9)

**Ausgangsbefund vom 22.10.2026:** Einige Runs endeten in Sekunden als `failure`, laut [Issue #9](https://github.com/Pierreg99/NexoMMORPG/issues/9) ohne `Set up job`, `runner_id` oder ausgeführte Job-Steps. Bis ein Runner zugewiesen wird, ist ein Fehler in JavaScript oder GLB-Asset **nicht nachgewiesen**.

1. [Actions-Runs](https://github.com/Pierreg99/NexoMMORPG/actions) öffnen und die *erste* Fehlermeldung sowie Workflow-Validierungsannotationen sichern.
2. In **Settings → Actions → General** erlaubte Actions und Workflow-Berechtigungen prüfen. Für private Repos: Actions-Billing, Budget, Limits und Organisationsrichtlinien prüfen.
3. Prüfen, ob `ubuntu-latest` zugewiesen wird; GitHub-hosted Runner benötigen einen erfolgreichen `Set up job`-Schritt.
4. Ein minimales `workflow_dispatch` mit `runs-on: ubuntu-latest` und `run: echo runner-ok` ausprobieren. Solange selbst das ohne Steps scheitert, ist Blender-/Khronos-Debugging nachrangig.
5. Sobald Jobs Schritte ausführen: mit `node scripts/audit-asset-integrity.mjs` beginnen, dann `node scripts/check-nexus-pilot.mjs`, danach `node tools/validate/validate-pilot.mjs` nach `npm ci`. Bei echtem Fehler vollständiges `build/nexus-scout-validator-report.json` als PR-Artefakt beifügen.
6. **Nicht** `continue-on-error` verwenden oder Testfehler mit `|| true` verstecken. CI vor grünen Logs nicht als erfolgreich darstellen.

Quellen: [GitHub Actions Logs](https://docs.github.com/en/actions/how-tos/monitor-workflows/use-workflow-run-logs) · [Troubleshooting](https://docs.github.com/en/actions/how-tos/troubleshoot-workflows).

## Aktueller Befund / Isolationsprobe am 22.10.2026

Die PR-#24-Runs **39727959307** (Static client smoke) und **39727959364** (GLB Build) sind beide als `failure` abgeschlossen, doch ihre Job-API lieferte jeweils `steps: []`. Ein Abruf der Job-Logs endete mit `BlobNotFound` (404). Das belegt **keine Ausführung** von Node, Blender oder Khronos und damit keinen konkreten Asset-Fehler.

Die isolierte [Runner-Probe](../.github/workflows/runner-probe.yml) verwendet `ubuntu-latest`, benötigt **kein Checkout, keine Paketinstallation, kein Netzwerk und kein GLB**. Sie startet bei Änderungen ihrer Workflow-Datei bzw. nach dem Merge manuell über `workflow_dispatch`:

- Kommt `RUNNER_ALLOCATED` + `RUNNER_PROBE_OK`, funktioniert die Runner-Zuteilung. Danach die originalen Workflows erneut starten und deren **erste fehlgeschlagene Step-Logs** auswerten.
- Gibt es wieder `failure` bei **null Job-Steps**, GitHub-Repo-Actions-Freigabe, Organisationseinstellungen, private Repo-Minuten/Billing/Budget sowie Hinweise im Actions-Web-UI prüfen. Kein Node-/Blender-Fix ohne Runner-Evidenz.
- Laufen Steps und `node --version` versagt, Environment/Runner-Image diagnostizieren. Der Probe-Check allein validiert **keine** GLBs.

**Die Probe ersetzt weder die roten Statuschecks noch ein Review. PR #24 darf nicht auf Basis dieses bloßen Metadaten-Audits als grün bezeichnet werden.**


## Zusätzliche CI-Workflow-Korrektur (22.10.2026)

Im bereits auf `main` befindlichen Static-Smoke-Workflow waren vor dem Atlas- und dem Pilot-Test drei wörtliche `\\n` statt echter Zeilenumbrüche committed. Diese können eine YAML-/Workflow-Validierungsfehlermeldung **vor Ausführung der Steps** verursachen. Sie werden im separaten Fix-PR zu echten Zeilenumbrüchen konvertiert. Dadurch wird **nicht** behauptet, dass alle vorherigen Runs ausschließlich daran scheiterten: Die ältere Runner-Probe und Issue #9 bleiben getrennte Befunde. Erst die Job-/Workflow-Annotations eines neuen Runs nach dem Fix entscheiden.
