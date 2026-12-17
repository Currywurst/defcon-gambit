# Auftrag 4: Der War Room für "DEFCON GAMBIT" (high polished!)

Du baust in Blender (`/opt/homebrew/bin/blender` 5.3.1, gern per Python-Skript im Hintergrund wie in den Aufträgen 1 und 3)
den Raum, in dem das Schachspiel stattfindet. Projekt: `.`.
Stil: siehe `assets/previews/` (Figuren `*.png`, Brett `board.png`). Brett und Lagetisch gibt es schon (`assets/models/board.glb`).

## Idee
Eine unterirdische Kommandozentrale aus dem Kalten Krieg, neu gedacht mit Sci-Fi-Technik: ein großer runder Saal,
in dessen Mitte der Lagetisch mit dem Schachbrett steht. Ringsum abgestufte Ränge mit Bedienkonsolen, darüber eine Galerie,
schwere Betonwände mit Stahlrippen, Kabelkanäle, Lüftungsgitter, Warnmarkierungen, eine gewaltige Decke mit Lichtringen
und Stahlträgern, über dem Tisch ein Lampenkranz. Ernst, monumental, dunkel, mit präzisen Leuchtakzenten in Cyan (Weiß-Seite)
und Orange-Rot (Schwarz-Seite). **High polished**: Fasen an allen Kanten, saubere Proportionen, viele glaubwürdige Details
(Nieten, Panelfugen, Handläufe, Treppen, Konsolentasten, Schalterreihen, Gitterroste), aber nicht unruhig. Keine Menschen,
keine Schrift außer kurzen technischen Kennungen (z. B. Sektornummern "S-01" … oder "LEVEL B4") als Geometrie.

## Feste Maße und freizuhaltende Bereiche (wichtig, sonst kollidiert es mit dem Spiel)
Koordinaten in Blender (Z oben). Der Ursprung ist die Brettmitte, die Brettoberfläche liegt bei z = 0.
- **Fußboden des Saals:** z = −1,0 (Oberkante). Der Lagetisch (bereits vorhanden, nicht mitbauen) belegt Radius ≤ 6,5 m von z = −1 bis 0.
  Ein Bodenleuchtring liegt bereits bei Radius 8,6 m auf dem Boden – davon 0,3 m Abstand halten oder ihn in ein Bodendetail integrieren.
- **Freie Zone für den Tisch:** Radius < 8,2 m: nur Fußboden, nichts darüber.
- **Konsolenring:** zwischen Radius 9 und 12,5 m, höchstens bis z = 0,0 (also maximal 1 m über dem Boden), damit der Blick aufs Brett frei bleibt.
- **Wandbildschirme (gibt es schon im Spiel, NICHT mitbauen):** 10 Bildschirme, je 7,0 m breit × 4,2 m hoch × 0,2 m tief,
  Mittelpunkt auf Radius 13,5 m in Höhe z = 3,0, gleichmäßig verteilt im Winkel 0°, 36°, 72° … 324°, wobei 0° auf Blender +Y liegt
  (Position: x = sin(a)·13,5, y = cos(a)·13,5, z = 3,0; also ein Bildschirm genau auf +Y, dann im 36°-Takt herum),
  jeweils zur Saalmitte gewandt. Diese Volumen (plus 0,1 m Luft) **frei lassen**. Baue gern Halterungen, Trägergerüste,
  Rahmenstützen und Kabel hinter bzw. an den Rändern dieser Bildschirme, damit sie eingebaut wirken.
- **Kamera:** Die Spielkamera kreist um die Brettmitte im Abstand 6–17 m, bis zu 17 m hoch. Daher:
  **Wände erst ab Radius 19 m**, **Decke frühestens ab z = 18 m**. Zwischen Radius 8,2 und 19 m darf über z = 1,5 nichts stehen
  außer den Bildschirm-Halterungen direkt an den Bildschirmen (bis Radius 13,0 nach innen) und dünnen Trägern hoch oben (z > 12).
- Der Saal muss sowohl von schräg oben (Standardansicht, ca. 50–60° Neigung) als auch in Kampf-Nahaufnahmen (Kamera knapp
  über dem Brett, Blick fast waagerecht in den Saal) gut aussehen. In Nahaufnahmen sieht man vor allem Ränge, Wände und Bildschirme.

## Technische Vorgaben
- Meter, Maßstab 1. Keine Animation, kein Rig.
- **Materialien, exakt so benannt** (Principled BSDF; Leuchtmaterialien mit Emission 2–5):
  `Concrete`, `Steel`, `DarkSteel`, `Floor`, `Console`, `Rubber`, `Hazard` (gelb-schwarz nur als Geometrie-Streifen oder Farbe),
  `GlowCyan` (0.25/0.85/1.0), `GlowOrange` (1.0/0.33/0.10), `GlowWhite` (warmweiße Lampen), `GlowAmber` (Konsolenlämpchen).
  Prozedurale Blender-Shader werden beim glTF-Export nicht übernommen – Details über Geometrie und Materialaufteilung lösen.
- Höchstens ~400 000 Dreiecke gesamt. Wiederholte Teile (Konsolen, Sitze, Träger) gern als verknüpfte Duplikate/Instanzen.
- **Export:** `assets/models/warroom.glb` (glTF Binary, +Y up, Materialien an, Modifikatoren anwenden).
- **Blend-Datei:** `assets/blender/warroom.blend`
- **Vorschauen** (Cycles, 1600 × 900; Brett und Tisch aus `assets/models/board.glb` dafür importieren, NICHT mit exportieren):
  `assets/previews/warroom.png` (Übersicht schräg von oben, Kamera ca. bei (0, −12, 9) auf die Mitte),
  `assets/previews/warroom_low.png` (niedrige Kamera ca. bei (3, −4, 0,6), Blick waagerecht Richtung +Y in den Saal).
  Für die Vorschau dürfen Platzhalter-Flächen an den Bildschirmpositionen stehen (dunkel, leicht leuchtend), aber nicht im Export.
- Keine externen Assets, keine Downloads.
- **Nicht ändern:** `scripts/`, `project.godot`, andere Dateien unter `assets/models/`.

## Abschluss
Bericht nach `assets/GPT_REPORT_WARROOM.md`: Aufbau (was steht wo, Radien/Höhen), Dreieckszahl, Materialien,
Prüfung der freizuhaltenden Bereiche (Tischzone, Konsolenhöhe, Bildschirm-Volumen, Kamerakorridor, Wand-/Deckenabstand), Schwächen.
