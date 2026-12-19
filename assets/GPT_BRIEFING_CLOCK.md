# Auftrag 5: Die Schachuhr für "DEFCON GAMBIT" (high polished!)

Du baust in Blender (`/opt/homebrew/bin/blender` 5.3.1, gern per Python-Skript im Hintergrund wie in den
früheren Aufträgen) eine **Schachuhr als 3D-Modell**, die im Spiel neben dem Brett auf dem Lagetisch steht.
Stil: siehe `assets/previews/` (Figuren `*.png`, Brett `board.png`, War Room `warroom.png`) und die Berichte
`assets/GPT_REPORT*.md`. Brett und Tisch: `assets/models/board.glb`.

## Idee
Eine Turnier-Schachuhr, neu gedacht als militärisches Sci-Fi-Gerät aus dem Kalten Krieg, passend zum War Room:
ein massives, gefastes Stahlgehäuse mit leicht nach hinten geneigter Frontplatte, zwei großen Anzeigefenstern
(links Weiß, rechts Schwarz), oben zwei schwere Drucktasten (Plunger) mit Gummikappen, dazwischen eine
Mittelbrücke mit kleiner Kennung als Geometrie (z. B. "CHRONO-7"), Schraubköpfe, Panelfugen, Lüftungsschlitze,
Gummifüße, ein Kippschalter mit Schutzkappe, eine kleine Leuchtleiste. Linke Hälfte mit Cyan-Akzenten (Weiß),
rechte Hälfte mit Orange-Rot-Akzenten (Schwarz). Ernst, wertig, präzise. **High polished**: Fasen an allen
sichtbaren Kanten, saubere Proportionen, glaubwürdige Details, aber nicht unruhig.

## Maße und Ausrichtung (Blender, Z oben, Meter, Maßstab 1; ein Brettfeld ist 1 × 1 m)
- **Ursprung** = Mitte der Unterseite (Gummifüße stehen auf z = 0).
- **Länge entlang X:** etwa 2,6 m (Weiß-Hälfte bei −X, Schwarz-Hälfte bei +X). **Tiefe entlang Y:** höchstens 1,2 m.
  **Höhe:** höchstens 1,0 m inklusive gedrückter/ungedrückter Tasten.
- **Die Frontplatte mit den Anzeigen zeigt nach −Y** und ist um ca. 20–30° nach hinten geneigt
  (also schräg nach oben-vorne gerichtet), damit man sie von einer Kamera schräg oben gut lesen kann.
- **Anzeigefenster:** je ca. 0,95 × 0,42 m, leicht versenkt hinter einer Glasscheibe-Andeutung (Rahmen, keine
  echte Transparenz nötig). Die Fensterfläche selbst ist ein eigenes Rechteck-Mesh mit den Materialien
  `ScreenW` (links) bzw. `ScreenB` (rechts) – **dort steht nichts drauf**, das Spiel blendet die Zeit selbst ein.
- **Drucktasten:** zwei eigene Objekte `ButtonW` (über der linken Hälfte) und `ButtonB` (rechts),
  **Ursprung jeweils am Fuß der Taste**, damit das Spiel sie per Verschiebung nach unten (ca. 0,06 m) drücken kann.
- **Zwei Leuchten** (z. B. kleine Lämpchen oder Ringe neben den Tasten) als eigene Objekte `LedW` und `LedB`
  mit Materialien `LedW` bzw. `LedB`; das Spiel schaltet sie für die Seite am Zug ein.
- **Zwei Empties** `DisplayW` und `DisplayB` genau in der Mitte der Fensterflächen, 2 mm davor.
  Ausrichtung: lokale +Z-Achse = Flächennormale (nach außen), lokale +X-Achse = Leserichtung (nach +X),
  lokale +Y = "oben" auf der Anzeige. Diese Empties müssen im GLB als Knoten erhalten bleiben.

## Technische Vorgaben
- Keine Animation, kein Rig. Höchstens ~40 000 Dreiecke.
- **Materialien, exakt so benannt** (Principled BSDF): `Housing` (dunkler gebürsteter Stahl), `Trim`
  (heller Stahl), `Rubber`, `Glass` (dunkel, glänzend), `ScreenW`, `ScreenB` (fast schwarz, Emission sehr schwach
  0,05 in Cyan bzw. Orange), `LedW` (Cyan 0.25/0.85/1.0, Emission 3), `LedB` (Orange 1.0/0.33/0.10, Emission 3),
  `GlowCyan`, `GlowOrange` (Akzentleisten, Emission 2–3), `Label` (Kennungsgeometrie).
  Prozedurale Shader werden beim glTF-Export nicht übernommen – Details über Geometrie und Materialaufteilung.
- **Export:** `assets/models/clock.glb` (glTF Binary, +Y up, Materialien an, Modifikatoren anwenden,
  Empties/Objektnamen erhalten).
- **Blend-Datei:** `assets/blender/clock.blend`
- **Vorschauen** (Cycles, 1600 × 900): `assets/previews/clock.png` (schräg von vorne oben auf die Frontplatte;
  für die Vorschau gern Platzhalter-Ziffern "5:00" / "4:37" auf den Fenstern, aber NICHT mit exportieren)
  und `assets/previews/clock_table.png` (Uhr neben dem Brett aus `board.glb`, z. B. bei x = 0, y = −5,6 auf
  Tischhöhe – nur für das Bild, nicht exportieren).
- Keine externen Assets, keine Downloads.
- **Nicht ändern:** `scripts/`, `project.godot`, andere Dateien unter `assets/models/`.

## Abschluss
Bericht nach `assets/GPT_REPORT_CLOCK.md`: Aufbau, Maße (Bounding Box), Dreieckszahl, Materialien,
**genaue Positionen und Ausrichtung** von `DisplayW`, `DisplayB`, `ButtonW`, `ButtonB`, `LedW`, `LedB`
(in Blender-Koordinaten), Prüfung am exportierten GLB (Knotennamen vorhanden, Materialien vorhanden), Schwächen.
