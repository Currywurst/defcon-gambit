# GPT REPORT — CLOCK

## Ergebnis
High-polished Cold-War/Sci-Fi-Turnieruhr für DEFCON GAMBIT. Exportiert: `assets/models/clock.glb`, `assets/blender/clock.blend`; Vorschauen: `assets/previews/clock.png`, `assets/previews/clock_table.png`.

## Aufbau und Maße
- Bounding Box (Export-Geometrie): min [-1.324, -0.644332, 0.0], max [1.324, 0.46, 0.975], Größe [2.648, 1.104331, 0.975] m.
- Gehäuse ca. 2,6 m breit, unter 1,2 m tief und unter 1,0 m hoch; Frontplatte 22° nach hinten geneigt.
- Gebürstetes Stahlgehäuse mit Fasen, zwei versenkten Anzeige-/Rahmenmodulen, Plungern, Mittelbrücke, `CHRONO-7`, Kippschalter, Lüftungsschlitzen und vier Gummifüßen.
- `ButtonW`/`ButtonB` und `LedW`/`LedB` stehen senkrecht auf der Deckplatte hinter der Frontkante; sie ragen nicht in die Anzeigeöffnungen. `CHRONO-7` ist auf die schmale Mittelbrücke verkleinert.
- Tischvorschau: komplette Uhr neben dem Brettrahmen bei x=7,15, y=-0,75; Frontplatte zeigt zur Kamera und steht nicht auf dem Brett.
- Preview-Ziffern `5:00` / `4:37` liegen nur in `PREVIEW_ONLY` und sind nicht im GLB.

## Gameplay-Knoten
- DisplayW: location=[-0.63, -0.493026, 0.641743]; world Euler XYZ deg=[68.000004, -0.0, 0.0]
- DisplayB: location=[0.63, -0.493026, 0.641743]; world Euler XYZ deg=[68.000004, -0.0, 0.0]
- ButtonW: location=[-0.78, 0.12, 0.85]; world Euler XYZ deg=[0.0, -0.0, 0.0]
- ButtonB: location=[0.78, 0.12, 0.85]; world Euler XYZ deg=[0.0, -0.0, 0.0]
- LedW: location=[-0.53, 0.12, 0.96]; world Euler XYZ deg=[0.0, -0.0, 0.0]
- LedB: location=[0.53, 0.12, 0.96]; world Euler XYZ deg=[0.0, -0.0, 0.0]
`DisplayW`/`DisplayB`: +Z zeigt aus der Anzeige heraus, +X nach rechts, +Y nach oben. Button-Ursprünge liegen am Fuß; Drücken ist mit ca. -0,06 m lokaler Z-Verschiebung vorgesehen.

## Materialien
`Housing`, `Trim`, `Rubber`, `Glass`, `ScreenW`, `ScreenB`, `LedW`, `LedB`, `GlowCyan`, `GlowOrange`, `Label`

## Exportprüfung
- Dreiecke: 11244 (Limit 40.000).
- Knotennamen vorhanden: DisplayW, DisplayB, ButtonW, ButtonB, LedW, LedB.
- Materialnamen vorhanden: `Housing`, `Trim`, `Rubber`, `Glass`, `ScreenW`, `ScreenB`, `LedW`, `LedB`, `GlowCyan`, `GlowOrange`, `Label`.
- Sichtachsen-Prüfung: Button-/LED-Geometrie liegt bei y=0,12 hinter den Displayflächen (Displayfront ca. y=-0,49); `Label` bleibt auf der Mittelbrücke im zentralen Zwischenraum und verdeckt keine ScreenW/ScreenB-Fläche.
- Keine Animation, kein Rig.

## Schwächen
- Die Anzeigen sind leere Flächen; die Laufzeit setzt die Zeit über `DisplayW`/`DisplayB`.
- `board.glb` wird nur für die Tischvorschau importiert und nicht mit der Uhr exportiert.
- GlTF-Materialien bleiben bewusst einfach; gebürstete Optik entsteht aus Materialaufteilung, Fasen und Beleuchtung.
