# Stilisierter Realismus · Licht und Oberflächen · 25.10.2026

Der native Godot-Pass verbindet glaubwürdige PBR-Oberflächen mit einer stilisierten futuristischen Darstellung. Er ist eine weitere Entwicklungsstufe; das Produktionsniveau von Genshin Impact oder ein fotorealistischer Gesamtbestand ist damit noch nicht erreicht. Geometrie, Gesichter, Haare, Vegetation und individuell ausgearbeitete Schauplätze brauchen weitere eigene Art-Pässe.

- Ein neuer statischer Himmels-Shader ergänzt weich geschichtete Wolken, Horizonthaze und ein zum tatsächlichen Sonnenlicht ausgerichtetes Sonnenlichtbild. Es sind prozedurale Hintergrundwolken, keine volumetrische Wettersimulation. Ohne TIME entsteht keine laufende Neuberechnung der Sky-Radiance.
- Bodenfarbe, Normalen und Rauheit erhalten gemeinsam eine gedrehte zweite Texturabtastung. Die zweite Tangentennormale wird in den ersten Raum zurückgedreht. Das reduziert auffällige Wiederholungen und hält die Materialkanäle zusammen. Trockener Boden erhält höhere Mindestrauheit und schwächere Glanz-/Normalenspitzen.
- Importierte Materialien behalten ihre Texturen, Farben und Metallanteile. Anisotrope Texturfilter, dezente Lichtkanten, begrenzte Normalenstärke und kontrollierte Rauheit verbessern die Lesbarkeit. Kopien für Farbpaletten übernehmen die Behandlung. Materialien werden wiederverwendet; die GLBs und ihre Animationsdaten werden nicht verändert.
- Kühleres Fülllicht und reduzierte Himmelsaufhellung unterstützen die Trennung der Formen. Wasser erhält höhere Rauheit und schwächere Spiegelspitzen; der helle Horizont und die vorhandenen Wellen bleiben Teil der Szene.

## Tatsächliche Vergleichsbilder

Die Umweltaufnahmen verwenden dieselben Kameras und dieselbe Umgebungs-Spielzeit. Figurenanimationen laufen unabhängig weiter; ihre Posen sind deshalb keine pixelgleichen Vergleichsbedingungen. Keine Konzeptbilder oder Unreal-Aufnahmen.

| Region | Vorher | Nachher |
|---|---|---|
| tideglass | [Bild](realism-2026-10-25/tideglass-before.png) | [Bild](realism-2026-10-25/tideglass-after.png) |
| emberforge | [Bild](realism-2026-10-25/emberforge-before.png) | [Bild](realism-2026-10-25/emberforge-after.png) |
| quantum-realms | [Bild](realism-2026-10-25/quantum-realms-before.png) | [Bild](realism-2026-10-25/quantum-realms-after.png) |
| devil-haze-sky | [Bild](realism-2026-10-25/devil-haze-sky-before.png) | [Bild](realism-2026-10-25/devil-haze-sky-after.png) |

![Tideglass · aktuelle tatsächliche Aufnahme](realism-2026-10-25/tideglass-after.png)

![Quantum Realms · aktuelle tatsächliche Aufnahme](realism-2026-10-25/quantum-realms-after.png)

## Prüfstand

Der [echte X11/OpenGL-Lauf](realism-2026-10-25/after.json) besteht mit vier gespeicherten Umweltansichten und **36 tatsächlich gerenderten Regions-/Profilkombinationen**. Performance deaktiviert Wolkendetails, zusätzliche PBR-Abtastung und Modell-Lichtkanten. Das wird auch auf einer duplizierten Farbpalette geprüft. Reduzierte Bewegung ergibt an der Küste bei Spielzeiten 6 und 123 pixelgleiche Aufnahmen. Die [Baseline](realism-2026-10-25/before.json) stammt von bb08515 vor diesem Pass.

[Laufzeit](realism-2026-10-25/runtime.json) und [Kampagne](realism-2026-10-25/campaign.json) bestehen weiterhin mit 46 Modellen, 145 Clips, zwölf Regionen und 600 Essenz. Die Tests verwenden geskriptete Interaktionen und ersetzen keine manuelle Geräteprüfung. Mesa/llvmpipe ist Software-Rendering; beim Beenden bleiben zwei bekannte Texturfreigabe-Warnungen zu je 87.380 Bytes offen. Physische Tablet-FPS, Temperatur und Unreal-Editor-Abnahme sind nicht bestätigt.

Die [neue signierte ARM64-Entwicklungs-APK](realism-2026-10-25/android.json) umfasst **131.259.185 Bytes**; SHA256 `09bebae406617389face4e63f7b571d163ed785fd4d716a6f082f55c661f3994`. Alle 46 Modellressourcen, fünf Datendateien, nun fünf Shader, Signatur und 16-KiB-Archivausrichtung sind geprüft. Datei: `build/android-godot/Nexo-arm64-debug.apk`. Der Android-Vorlagenhinweis bleibt dokumentiert.

Dieser Rendering-Pass gehört zu Godot. MJS und Unreal übernehmen ihn nicht automatisch; ihre bisherigen Modellquellen bleiben erhalten. Der GitHub-Release-Dateiupload war zuletzt durch HTTP 401 blockiert, Actions durch Konto-Abrechnung. Die APK liegt lokal; es wird kein nicht vorhandener Download beworben.

[Quellstand und Prüfsummen](realism-2026-10-25/provenance.json) · [Godot](../../godot/README.md) · [Roadmap](../UNREAL_ROADMAP.md)
