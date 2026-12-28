# Sternwacht in Godot 0.3.1

In jeder der 24 Welten empfängst du eine eigene Geschichte. Auf den sechs Zeitreiseplaneten bleibt das Signal über alle drei Epochen erhalten. Die Zeitanker und ihre Aufgaben bleiben unabhängig davon spielbar.

![Auralis Basin vom selben Kamerapunkt um 12, 18 und 22 Uhr](sternwacht/zeit.jpg)

## Der erste Stern

1. Öffne **Menü → Reise → Sternwacht** und nimm den Auftrag an. Die türkisfarbene Markierung auf Karte und Kompass führt zum ersten Erinnerungsstein. Lies ihn mit **E**, **Y** oder **Aktion**. Auch bereits gelesene Steine zählen beim erneuten Besuch.
2. Lies den zweiten markierten Stein zwischen 19 und 5 Uhr oder besiege zwei Patrouillen in der Region. Mit **Andere Spur zeigen** wechselst du das angezeigte Ziel. Beide Wege bleiben offen.
3. Gehe zu Fuß ans Lagerfeuer und benutze die Aktion. Du erhältst einmalig 150 Basis-EP und einen Stern. Auf breiten Bildschirmen zeigt das Sternbild die abgeschlossenen Regionen.

![Sternwacht mit sechs leuchtenden Sternen und den beiden Wegen zum Ziel](sternwacht/watch.jpg)

Nach einem, drei und sechs Sternen schaltest du nacheinander Windschritt (+8 % Lauftempo), Ausdauer (+12 % Regeneration) und Fokus (6 % kürzere Abklingzeit) frei. Wähle einen Segen im Menü. Mit 24 Sternen wirken alle drei gleichzeitig.

## Rast und Lagerküche

Ein Tag dauert 30 Minuten in der offenen Welt. In der Sternwacht kannst du die Tageszeit anhalten. Außerhalb des Kampfes kannst du am Feuer bis 6, 12, 18 oder 22 Uhr ruhen und dabei Leben und Ausdauer auffüllen. Die Lautstärke für Umgebung und Effekte regelst du getrennt unter **Steuerung → Komfort**.

![Feuerstelle mit Dreibein und Kochtopf bei Nacht](sternwacht/hearth.jpg)

Wähle am Feuer **Lagerküche** oder öffne **Inventar**. Eine Mahlzeit wirkt fünf Minuten aktiver Spielzeit. Ab zwölf Sternen halten neu zubereitete Mahlzeiten acht Minuten. Während eine Mahlzeit wirkt, verbraucht die Küche keine weiteren Zutaten. Das Anhalten der Tageszeit stoppt die Mahlzeit nicht.

| Gericht | Verbrauch | Wirkung |
|---|---|---|
| Wandersuppe | 1 Nahrung | Nach sechs Sekunden ohne Treffer jede Sekunde einen Lebenspunkt regenerieren |
| Eisenbrühe | 1 Nahrung und 1 Trank | 15 % weniger Kampfschaden erleiden |
| Runenbrot | 1 Nahrung und 1 Schriftrolle | 12 % mehr Schaden gegen Gegner verursachen |

![Inventar mit Rezepten, Vorräten und Kochaktionen](sternwacht/kitchen.jpg)

## Prüfstand

Godot 4.6.3, GL Compatibility unter Linux mit Mesa llvmpipe. Die Bilder zeigen echte Spielansichten mit fester Kamera und vorgegebenen Uhrzeiten. Für die Menüs bei 960 × 540 sind sechs abgeschlossene Regionen und Vorräte vorgegeben. Die Aufnahmen belegen weder Bildraten auf Geräten noch eine Prüfung mit Touchscreen.

Nach dem [Asset-Import](../../godot/README.md#run-locally) prüft der erste Befehl Spiellogik und Spielstände. Der zweite benötigt einen grafischen Bildschirm und schreibt sechs Bilder nach `build/watch/`.

```bash
godot --headless --path godot --script res://tests/watch_test.gd
godot --path godot --resolution 960x540 --fixed-fps 60 --script res://tests/watch_capture.gd
```

Der lokale Testlauf bestand 425 Prüfungen über 24 Welten. Dazu gehören die beiden Wege zum Signal, Rast, Zutatenverbrauch, Kampfwerte, Segen und das Laden von Spielständen. Auch die Tests für Kampf, Zeitreisen, Kartenziele und Landschaftsprofile bestanden.
