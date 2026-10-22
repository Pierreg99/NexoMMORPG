# GitHub Actions – Runner-Diagnose für NexoMMORPG (#9)

**Ausgangsbefund vom 22.10.2026:** Einige Runs endeten in Sekunden als `failure`, laut [Issue #9](https://github.com/Pierreg99/NexoMMORPG/issues/9) ohne `Set up job`, `runner_id` oder ausgeführte Job-Steps. Bis ein Runner zugewiesen wird, ist ein Fehler in JavaScript oder GLB-Asset **nicht nachgewiesen**.

1. [Actions-Runs](https://github.com/Pierreg99/NexoMMORPG/actions) öffnen und die *erste* Fehlermeldung sowie Workflow-Validierungsannotationen sichern.
2. In **Settings → Actions → General** erlaubte Actions und Workflow-Berechtigungen prüfen. Für private Repos: Actions-Billing, Budget, Limits und Organisationsrichtlinien prüfen.
3. Prüfen, ob `ubuntu-latest` zugewiesen wird; GitHub-hosted Runner benötigen einen erfolgreichen `Set up job`-Schritt.
4. Ein minimales `workflow_dispatch` mit `runs-on: ubuntu-latest` und `run: echo runner-ok` ausprobieren. Solange selbst das ohne Steps scheitert, ist Blender-/Khronos-Debugging nachrangig.
5. Sobald Jobs Schritte ausführen: mit `node scripts/audit-asset-integrity.mjs` beginnen, dann `node scripts/check-nexus-pilot.mjs`, danach `node tools/validate/validate-pilot.mjs` nach `npm ci`. Bei echtem Fehler vollständiges `build/nexus-scout-validator-report.json` als PR-Artefakt beifügen.
6. **Nicht** `continue-on-error` verwenden oder Testfehler mit `|| true` verstecken. CI vor grünen Logs nicht als erfolgreich darstellen.

Quellen: [GitHub Actions Logs](https://docs.github.com/en/actions/how-tos/monitor-workflows/use-workflow-run-logs) · [Troubleshooting](https://docs.github.com/en/actions/how-tos/troubleshoot-workflows).
