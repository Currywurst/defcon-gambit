# Auftrag 3: Schachbrett und Kommandotisch für "DEFCON GAMBIT"

Du baust in Blender (`/opt/homebrew/bin/blender`, Version 5.3.1, gern per Python-Skript im Hintergrund wie in
Auftrag 1) ein hochwertiges Schachbrett samt Tisch für das Godot-Spiel DEFCON GAMBIT.
Projekt: `.`. Stil und Figuren: siehe `assets/GPT_BRIEFING.md`
und die Bilder in `assets/previews/`. Das Brett steht mitten in einer dunklen Kommandozentrale aus der Zeit des Kalten Kriegs
mit Sci-Fi-Einschlag: der zentrale "Lagetisch", auf dem die Simulation läuft. Hochwertig, präzise, schwer, edel, technisch.

## Inhalt (eine Datei)
1. **Spielfläche:** 8 × 8 Felder, jedes **genau 1,00 m × 1,00 m**, zusammen 8 × 8 m, mittig im Ursprung.
   Helle Felder: hellgrau-blaues, leicht metallisches Material. Dunkle Felder: tiefdunkles, glänzendes Material.
   Feine Fugen zwischen den Feldern sind gut (max. 2 cm), feine Details (Gravur, Panelkanten, kleine Rasterlinien) gern,
   aber die Felder müssen auf einen Blick klar hell/dunkel lesbar bleiben. Keine Texturen nötig; prozedurale Shader in Blender
   werden beim glTF-Export NICHT übernommen, also Details als Geometrie oder über die Materialien lösen.
2. **Rahmen:** umlaufender Rahmen um die Spielfläche, Außenmaß max. 9,4 × 9,4 m, mit eingelassenen Leuchtleisten:
   auf der weißen Seite cyan, auf der schwarzen Seite orange-rot, an den beiden anderen Seiten neutral (hellgrau-blau).
   Koordinaten als Geometrie in den Rahmen eingelassen (leuchtend): Buchstaben a–h entlang der weißen Seite
   (von links nach rechts aus Sicht von Weiß), Ziffern 1–8 entlang der linken Seite (aus Sicht von Weiß, von vorn nach hinten).
   Gern auch auf den gegenüberliegenden Seiten gespiegelt. Schrift schlicht, technisch.
3. **Tisch:** darunter ein massiver runder oder achteckiger Lagetisch (Durchmesser etwa 12–13 m, Oberkante 0,15–0,3 m
   unter der Spielfläche, Unterkante bei −1,0 m = Fußboden des Raums). Details wie Paneele, Lüftungsschlitze,
   Konsolen-Elemente, eine umlaufende Leuchtkante (cyan, dezent). Keine Stühle, keine Bildschirme (die gibt es schon im Raum).
   Keinen Fußboden mitbauen.

## Technische Vorgaben (wichtig)
- **Einheiten:** Meter, Maßstab 1. **Oberseite der Felder exakt auf Blender z = 0.** Nichts außer Leuchtleisten, Schrift und
  Rahmen darf über z = 0,03 hinausragen, und auf den 64 Feldern selbst darf nichts über z = 0 liegen (Figuren stehen dort).
- **Lage der Felder:** Feld a1 ist in Blender bei x = −3,5, y = −3,5 (Mitte des Feldes). h1 bei x = +3,5, y = −3,5.
  a8 bei x = −3,5, y = +3,5. **Die weiße Seite ist Blender −Y**, die schwarze +Y. a1 ist ein dunkles Feld, h1 ein helles.
- **Materialien, exakt so benannt** (Principled BSDF, Emission für die Leuchtmaterialien, Stärke 3–5):
  `LightSquare`, `DarkSquare`, `Frame`, `Trim` (dunklere Details), `Table`, `GlowWhite` (cyan 0.25/0.85/1.0),
  `GlowBlack` (orange 1.0/0.33/0.10), `GlowNeutral` (hellgrau-blau), `Glyph` (Koordinaten, leuchtend hellcyan).
- Höchstens ~120 000 Dreiecke gesamt. Keine Animation, kein Rig.
- **Export:** `./assets/models/board.glb`
  (glTF Binary, +Y up, Materialien an, Modifikatoren anwenden).
- **Blend-Datei:** `./assets/blender/board.blend`
- **Vorschauen** (Cycles, 1600 × 900, dunkler Hintergrund, Glow sichtbar):
  `assets/previews/board.png` (schräg von der weißen Seite, ganze Anlage) und `assets/previews/board_detail.png` (Nahaufnahme einer Ecke mit Koordinaten).
- Keine externen Assets, keine Downloads.
- **Nicht ändern:** irgendetwas in `scripts/`, `project.godot`, andere Dateien unter `assets/models/`. Die Einbindung ins Spiel macht jemand anderes.

## Abschluss
Kurzer Bericht nach `assets/GPT_REPORT_BOARD.md`: Maße (Spielfläche, Rahmen, Tisch, Ober-/Unterkanten), Dreieckszahl,
Materialien, Prüfung der Feldpositionen (a1 dunkel bei −3,5/−3,5), bekannte Schwächen.
