# DEFCON GAMBIT – Figuren

Für jeden Namen liegen unter `models/` die Dateien `<name>.blend` und `<name>.glb`, unter `previews/` die Bilder `<name>.png` (Idle, Frame 0) und `<name>_attack.png` (Attack, Frame 25). Alle zwölf PNGs messen 800 × 800 Pixel. Die Modelle wurden in Blender 5.3.1 ohne externe Assets erstellt.

| Name | Höhe in m | Dreiecke | Knochen im GLB |
|---|---:|---:|---|
| bishop | 0.95 | 9452 | Root, Body, Arm.L, Arm.R, Staff, Beam, Head, Leg.L, Leg.R |
| king | 1.1 | 9324 | Root, Body, Arm.L, Arm.R, Sword, Head, Leg.L, Leg.R |
| knight | 0.8 | 7780 | Root, Body, Front.L, Front.R, Head, Rear.L, Rear.R, Tail |
| pawn | 0.6 | 8612 | Root, Body, Arm.L, Arm.R, Rifle, Head, Leg.L, Leg.R |
| queen | 1 | 11168 | Root, Body, Arm.L, Arm.R, Head, Orb.L, Orb.R, Leg.L, Leg.R |
| rook | 0.7 | 9768 | Root, Body, Turret, Cannon, Wheel.L0, Wheel.L1, Wheel.L2, Wheel.R0, Wheel.R1, Wheel.R2 |

## Animationen und Prüfung

Alle sechs BLEND-Dateien wurden erneut geöffnet und enthalten fünf Actions bei 30 fps. Die GLBs enthalten jeweils ein Mesh, ein Skelett und die Materialien `Main`, `Accent` und `Glow`. Blender-Front ist −Y, glTF verwendet +Y als Hochachse. Der Sockel bleibt am Ursprung.

| Action | Sekunden | Frames inklusive Endpose |
|---|---:|---:|
| Idle | 2,0 | 0–60 |
| Walk | 1,0 | 0–30 |
| Attack | 1,2 | 0–36 |
| Hit | 0,5 | 0–15 |
| Victory | 1,5 | 0–45 |

Die Prüfung der GLBs umfasste Höhe, Bodenlage, Dreieckszahl, Materialien, Clipdauer und übereinstimmende Start- und Endposen für Idle und Walk. Der Treffer ist um Frame 25 vorgesehen. Die Bewegung über das Brett übernimmt das Spiel.

## Abweichungen und Grenzen

Die automatische Freigabeprüfung blockierte Blender-MCP. Die Erstellung lief deshalb lokal in separaten Blender-Hintergrundprozessen. Die Sichtprüfung erfolgte anhand der Renderbilder. Ohne verfügbares Metal-Gerät wurden die PNGs mit Cycles auf der CPU gerendert. Die BLEND-Dateien sind für Eevee eingerichtet. Beleuchtung und Glühen können dort anders aussehen.

Die Beine bewegen sich als starre Einheiten. Beim Turm drehen sich die Räder, die Kettenglieder bleiben fest. Der Umhang folgt dem Oberkörper. Die Salve ist durch Rückstoß dargestellt. Beim Läufer ist der Strahl Teil des Rigs. Die Spielintegration und mögliche Überschneidungen mit Nachbarfiguren während der Angriffe wurden nicht getestet.
