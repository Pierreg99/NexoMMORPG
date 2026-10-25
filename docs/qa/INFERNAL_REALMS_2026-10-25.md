# Infernalische Ebenen, Dämonen und Waffen · 25.10.2026

Devil Haze Sky und Emberforge erhalten steinerne Torbögen aus einzelnen Keilsteinen mit Fugen, Pfeilern, Strebepfeilern und einem modellierten Fallgitter. Lava liegt außerhalb des 24-Meter-Laufbereichs. Celestial und Hyper Dimension ergänzen Bögen und gerippte Kolonnaden; Endworld zeigt einen beschädigten Bogen. Die vorherigen einfachen Kegelinseln in Devil Haze Sky und Endworld werden durch unregelmäßige Felsen mit steinernen Deckplatten ersetzt. Fünf Waffenständer zeigen die neuen Modelle im Lager.

Diese Bauten sind zusätzliche Kulissen, keine neu begehbaren Level oder zusätzlichen Regionen. Der Bestand bleibt bei zwölf nativen Regionen. Die Höllengestaltung ist in den bestehenden Regionen Devil Haze Sky und Emberforge umgesetzt; es gibt keine zusätzliche dreizehnte Karte namens Hölle.

## Tatsächliche Spielaufnahmen

![Devil Haze Sky](infernal-2026-10-25/devil-haze-sky-2.png)

![Celestial](infernal-2026-10-25/celestial-2.png)

![Endworld](infernal-2026-10-25/endworld-2.png)

Die drei Bilder stammen direkt aus dem Godot/OpenGL-Viewport im Cinematic-Profil. Der [Renderer-Bericht](infernal-2026-10-25/visual.json) enthält zusätzlich die tatsächlich erfassten Bilder für Emberforge und Hyper Dimension sowie alle drei Profile in jeder dieser fünf Regionen.

## Neue Modelle und ihre Einbindung

| Modell | Tatsächliche Geometrie | Im nativen Spiel |
|---|---|---|
| Infernal Sentinel | 12.712 Dreiecke, 20 Knochen, fünf Clips | Wächter in Emberforge, Devil Haze Sky und Endworld |
| Abyssal Archon | 12.888 Dreiecke, 20 Knochen, fünf Clips | Endworld-Bossdarstellung |
| Rissklinge | 2.456 Dreiecke, geschlossene Diamantschneide, Parierstange, Griffwicklung | Ankerbeute, Inventar und Handbefestigung |
| Höllengleve | 2.540 Dreiecke, geschlossener Klingenkopf, Nieten, Griff und Endspitze | Ankerbeute, Inventar und Handbefestigung |

Die Dämonen besitzen zusammenhängende Arm-, Bein- und Rumpfflächen, Gelenkgewichte, gebogene Hörner, Augenlider, Kiefer/Zähne, Krallen, gespaltene Hufe und gegliederte Panzerplatten. Vorhandene Brute-Animationsabläufe liefern Idle, Walk, Attack_A, Hit und Death. Diese Modelle sind eigene Entwicklungsassets; fotorealistische Anatomie, eine neue KI oder neue Kampfanimationen sind damit nicht abgenommen.

![Dämonen im Godot-Renderer](infernal-2026-10-25/demons-closeup.png)

![Waffen im Godot-Renderer](infernal-2026-10-25/weapons-closeup.png)

Die beiden Nahaufnahmen verwenden eine isolierte Bühne mit zusätzlichen Prüfleuchten im tatsächlichen Godot-Renderer. Diese Beleuchtung ist für die Assetkontrolle eingerichtet und ist nicht die Beleuchtung aller Spielregionen.

![Rissklinge an der animierten Scout-Hand](infernal-2026-10-25/equipped-riftblade.png)

Beide Waffen richten ihren Griff am rechten Handsockel aus. Bei den beiden Scout-Piloten wird dafür eine BoneAttachment3D am vorhandenen Hand_R-Knochen erzeugt. Acht Avatar-/Waffenkombinationen sind mit tatsächlich fortgeschalteter Run-Animation auf Bewegung und Griffausrichtung geprüft. Die Waffen sind tragbare Modelle; Schaden läuft weiter über die bestehenden Fähigkeiten. Ein eigenständiges Nahkampfsystem wurde nicht hinzugefügt.

## Geprüfter Umfang

- [glTF und Modellverträge](infernal-2026-10-25/models.json): alle vier neuen Modelle mit null Validatorfehlern und null Warnungen; beide Dämonen unter dem unveränderten 16.000-Dreiecke-Budget. Die vollständige Repository-Prüfung besteht mit 44 Generator-Modellen; die zwei Scout-Piloten bleiben separate Quellen.
- [Laufzeit](infernal-2026-10-25/runtime.json): 46 importierte Modelle, 145 Clips, zwölf Regionen mit Bodenkontakt, 13 tragbare Items, Fähigkeiten, Touch und isolierte Speicherfortsetzung.
- [Kampagne](infernal-2026-10-25/campaign.json): zwölf tatsächliche Abschlüsse, 600 Essenz, einmalige Belohnungen und Speicherfortsetzung. Der Test prüft zusätzlich, dass beide Waffen durch die reguläre Ankerbeute erhalten werden; Nähe und Abklingzeiten sind geskriptet.
- [Renderer](infernal-2026-10-25/visual.json): 15 Ebenen-/Profilbilder, zwei Modellnahaufnahmen und eine Ausrüstungsaufnahme; acht bewegte Hand-/Griffprüfungen. Mesa/llvmpipe ist Software-Rendering. Physische Android-FPS und Temperatur sind noch nicht geprüft. Die zwei bekannten Freigabewarnungen von jeweils 87.380 Bytes beim Beenden bleiben offen.
- [Unreal-Quellen](infernal-2026-10-25/fbx.json): vier zusätzliche Mesh-FBXs und zehn Animations-FBXs tatsächlich lokal erzeugt. Der lokale Gesamtbestand umfasst 46 Mesh- und 145 Animations-FBXs. Import, Materialkontrolle, Rückimport der vier neuen Quellen und Engine-Build bleiben offen.

## Gebaute Pakete

Die [signierte ARM64-Entwicklungs-APK](infernal-2026-10-25/android.json) umfasst **131.054.080 Bytes**. Signatur, alle 46 Modellressourcen, vier Kataloge, vier Shader, beide Legierungstexturen und 16-KiB-Archivausrichtung sind geprüft. SHA256: `cef3e0bb6cc97f8cce00919aa10497c5256ea642d37fca6a17e330f67edbb65d`. Datei im Arbeitsbereich: `build/android-godot/Nexo-arm64-debug.apk`. Der bekannte Android-Vorlagenhinweis bleibt dokumentiert.

Die [erneuerten MJS-Pakete](infernal-2026-10-25/mjs.json) umfassen 25 Modellquellen in `play` und 46 in `full`. Die beiden Dämonen sind im reduzierten Modellbestand enthalten; die Waffen stehen im vollständigen Modellstudio bereit. Die fünf neuen nativen Godot-Szenengestaltungen sind kein Bestandteil der acht Browserregionen.

- `Nexo-MJS-play.zip`: 40,850,389 Bytes; SHA256 `a0099477afe6561043b98265f3ea70723d525b6e7acc905f03716d1c6bd2b2cd`.
- `Nexo-MJS-full.zip`: 53,336,709 Bytes; SHA256 `fddc2f3ca5fab3b78613c03b5a7adb63d981f16713d834e79168db82ca7de31d`.

Die Pakete liegen lokal unter `build/release/` beziehungsweise `build/android-godot/`. Der GitHub-Release-Dateiupload war zuletzt durch HTTP 401 blockiert; GitHub Actions startet wegen Konto-Abrechnung nicht. Es wird kein nicht vorhandener Download angeboten.

[Quellstand und Belegprüfsummen](infernal-2026-10-25/provenance.json) · [Godot](../../godot/README.md) · [Android](../GODOT_ANDROID.md) · [Roadmap](../UNREAL_ROADMAP.md)
