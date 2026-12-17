# DEFCON GAMBIT — War Room

Gebaut in Blender 5.3.1 mit metrischen Einheiten und Maßstab 1. Der Ursprung liegt in der Brettmitte auf Spielhöhe. Alle Angaben unten verwenden Blender-Koordinaten mit Z nach oben.

## Aufbau

| Baugruppe | Lage und Ausführung | Dreiecke |
|---|---|---:|
| Deck | Bodenoberkante −1,00 m, radial geteilte Platten, eingelassene Metallbänder und dunkle Fuge | 19.948 |
| Tiers | Drei Ränge ab ca. 12,59 / 14,97 / 17,17 m, Laufebenen bei ca. −0,68 / −0,33 / +0,04 m | 11.568 |
| Operations | Zehn Gruppen mit je drei Bedienplätzen, Sitzen, Instrumenten, Schaltern und Kabeln. Dazwischen zehn markierte Aufgänge mit Zwischenstufen und Rostprofilen | 79.320 |
| Display mounts | Zehn Rahmen im 36°-Raster ab +Y mit Rückplatten, Doppelstützen, Zuleitungen und Leuchtleisten | 13.200 |
| Gallery | Betonsegmente, Stahlrippen, nummerierte Schleusen 01–10, Galerie auf 6,95 m mit Handläufen, darüber Lamellenfelder | 109.852 |
| Crown | 40 Radialträger, sechs konzentrische Stahlprofile, Lichtbänder und 40 Leuchten auf einem Kranz bei Radius 5,33 m | 33.748 |
| **Gesamt** | **Sechs statische Meshes** | **267.636** |

Die Seite bei −Y trägt Cyan, die gegenüberliegende Seite bei +Y Orange-Rot. Die Sektorkennungen bestehen aus Geometrie.

## Geometrieprüfung am exportierten GLB

Die Prüfung liest Positionen und Dreiecksindizes aus dem GLB und rechnet die Y-up-Achsen zurück. Radialgrenzen berücksichtigen auch die nächstgelegenen Punkte auf den projizierten Dreieckskanten.

- **Tisch und Bodenring.** Unterhalb der Decke liegt im Radius 8,20 m ausschließlich Boden bis z = −1,00 m. Das ebene Bodenband von 8,20 bis 8,96 m nimmt den vorhandenen Leuchtring bei 8,60 m auf. Die erste erhabene Geometrie beginnt bei 9,271 m.
- **Bedienplätze.** Sitze, Pulte und Leitungen liegen zwischen 9,27 und 12,00 m. Die höchste Stelle im Konsolenbereich liegt bei z = −0,006 m. Die Aufgänge führen außen weiter bis Radius 18,374 m und erreichen maximal z = 0,049 m.
- **Bildschirme.** Für jeden Winkel wurden alle Dreiecke ins lokale Bildschirmkoordinatensystem gedreht. Die achsenparallelen Grenzen jedes Dreiecks wurden gegen den um 0,10 m je Seite erweiterten Quader von 7,20 × 0,40 × 4,40 m geprüft. Alle zehn Prüfungen ergaben null Überschneidungen. Der kleinste nachgewiesene Abstand zum ursprünglichen Bildschirm beträgt 0,125 m.
- **Kamerakorridor.** Zwischen Radius 8,20 und 19,00 m stehen über z = 1,50 m bis zum Deckenansatz nur die Bildschirmhalterungen. Sie reichen von Radius 13,148 bis 14,896 m und bis z = 5,482 m.
- **Wand und Decke.** Der innerste Punkt der Wand- und Galeriegruppe liegt bei Radius 19,026 m. Die Decke beginnt bei z = 18,154 m. Die tiefer reichenden äußeren Stützen der Deckengruppe bleiben bei Radius ≥ 19,071 m.

## Dateien und Materialien

- [Blender-Szene](blender/warroom.blend) mit Vorschaukamera und Flächenlichtern.
- [Binäres glTF](models/warroom.glb) mit angewendeten Modifikatoren, +Y oben, ohne Kameras, Lichtobjekte, Animation oder Rig.
- [Übersicht](previews/warroom.png) aus (0, −12, 9) und [niedrige Ansicht](previews/warroom_low.png) aus (3, −4, 0,6), jeweils Cycles, 1600 × 900. Erst nach Speichern und Export wurden für die Renderings das bestehende board.glb und zehn leicht leuchtende dunkle Bildschirmflächen eingefügt.

Die elf Principled-Materialien im GLB sind Concrete, Steel, DarkSteel, Floor, Console, Rubber, Hazard, GlowCyan, GlowOrange, GlowWhite und GlowAmber. GlowWhite verwendet Emissionsstärke 4, die übrigen Leuchtmaterialien 2,4. Alle Details sind geometrisch ausgeführt, ohne externe Texturen.

## Grenzen

Die großen Bauteile und Pultgehäuse haben modellierte Fasen. Kleine Tasten, Roststäbe und einige Profilkanten bleiben scharf. Wiederholungen sind je Baugruppe zusammengefasst. Einzelne Pulte lassen sich im Edit-Modus bearbeiten. Die Vorschauflächen verdecken Teile der Ränge wie die späteren Bildschirme. Lichtwirkung und Kontrast hängen im Spiel von der Godot-Beleuchtung und den tatsächlichen Bildschirminhalten ab. Die Prüfung erfolgte am GLB ohne Laufzeittest in Godot.
