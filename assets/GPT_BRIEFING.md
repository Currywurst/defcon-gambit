# Auftrag: Animierte Schachfiguren für "DEFCON GAMBIT"

Du arbeitest in Blender über das Blender-MCP (Tools wie `execute_blender_code`, `get_scene_info`,
`get_viewport_screenshot`). Blender läuft bereits mit aktivem MCP-Server.

## Spiel und Stil
DEFCON GAMBIT ist ein 3D-Schachspiel in einer Kommandozentrale aus der Zeit des Kalten Kriegs, mit
modernem Sci-Fi-Einschlag. Jeder Schlagzug wird als kurze Kampfszene gespielt, ähnlich wie bei den
klassischen "Battle Chess"-Spielen, aber in eigenem Design.
Die Figuren sind **stilisierte Kampfroboter/Mechs**: harte Oberflächen, klare Silhouetten, Panzerplatten,
Fasen (Bevel), leuchtende Akzentstreifen. Auf einem Schachbrett müssen sie sofort als Schachfigur
erkennbar sein (Krone des Königs, Halo/Krone der Dame, Mitra des Läufers, Zinnen am Turm, Pferdekopf beim Springer).
Qualität: so gut wie möglich, keine plumpen Klötze. Moderate Polygonzahl (je Figur höchstens ~15k Dreiecke).

## Die sechs Figuren (je eine Datei, teamneutral)
| Datei | Figur | Höhe (m) | Idee | Waffe |
|---|---|---|---|---|
| pawn.glb | Bauer | 0.60 | Infanterie-Roboter, Helm mit Visier | Gewehr |
| knight.glb | Springer | 0.80 | vierbeiniger Mech mit Pferdekopf | Sprungangriff, Kopfstoß |
| bishop.glb | Läufer | 0.95 | schlanker Techno-Priester mit Mitra | Stab, aus dessen Spitze ein Strahl kommt |
| rook.glb | Turm | 0.70 | Kettenpanzer mit zinnenbewehrtem Turm | Kanone |
| queen.glb | Dame | 1.00 | eleganter Mech mit Halo-Krone, schwebende Orbs | Energie-Orbs |
| king.glb | König | 1.10 | schwerer Kommandeur-Mech, Umhang, Krone | Schwert |

Jede Figur steht auf einem runden Sockel: Radius 0.33 m, Höhe 0.06 m, mit leuchtendem Ring.
Die Grundfläche muss in ein Feld von 1 × 1 m passen (Breite ohne Waffe max. ca. 0.7 m).

## Technische Vorgaben (wichtig, sonst passen sie nicht ins Spiel)
1. **Einheiten:** Meter, Maßstab 1. Der Fußpunkt/Ursprung liegt bei (0, 0, 0), die Figur steht auf z = 0.
2. **Blickrichtung:** Die Figur schaut entlang **Blender −Y** (zur Front-Ansicht hin).
3. **Genau drei Materialien pro Figur**, exakt so benannt (das Spiel färbt sie per Team um):
   - `Main`: Hauptpanzerung (Principled BSDF, hellgrau, metallic 0.8, roughness 0.3)
   - `Accent`: Gelenke, dunkle Teile (dunkelgrau, metallic 0.6, roughness 0.45)
   - `Glow`: Leuchtstreifen, Visiere, Sockelring (Emission, hellcyan, Stärke 4)
   Keine Texturen nötig.
4. **Rig:** Je Figur ein Armature-Objekt mit sinnvollen Knochen (Wurzel, Körper, Kopf, Arme/Beine bzw.
   Waffe/Kanone/Stab/Schwert). Die Mesh-Teile hängen mit Gewichten oder starrer Bindung (Vertex-Gruppen, Gewicht 1.0) an den Knochen.
5. **Animationen** als Actions, exakt so benannt, bei 30 fps:
   - `Idle` (ca. 2 s, nahtlose Schleife): leichtes Atmen/Schweben, Glow-Elemente bewegen sich ggf.
   - `Walk` (ca. 1 s, nahtlose Schleife): Gehen bzw. Rollen bzw. Schweben auf der Stelle (keine Wurzelbewegung nach vorn, das macht das Spiel)
   - `Attack` (ca. 1.2 s): ausdrucksstarker Angriff passend zur Waffe (Gewehr anlegen und Salve, Aufbäumen und Sprung, Stab heben, Kanonen-Rückstoß, Orbs auswerfen, Schwerthieb von oben). Der Treffer-Moment liegt bei etwa 70 % der Länge.
   - `Hit` (ca. 0.5 s): Treffer-Reaktion, Zurückzucken
   - `Victory` (ca. 1.5 s): kurze Siegerpose
   Jede Action als eigener NLA-Track bzw. so, dass der glTF-Export alle Actions als separate Animationen mitnimmt.
6. **Export:** pro Figur eine glTF-Binary-Datei nach
   `./assets/models/<name>.glb`
   (Export-Optionen: +Y up, Animationen an, "export_animation_mode" = 'ACTIONS', Materialien an, nur die Objekte dieser Figur).
   Am besten jede Figur in einer eigenen Szene oder nacheinander bauen, exportieren und dann die Szene leeren.
7. **Blend-Dateien:** Speichere zusätzlich jede Figur als
   `./assets/models/<name>.blend`.
8. **Vorschauen:** Rendere pro Figur ein Standbild (Eevee, 800 × 800, dunkler Hintergrund, 3/4-Ansicht von vorn,
   Glow sichtbar) nach `./assets/previews/<name>.png`
   und zusätzlich ein Bild mitten in der Attack-Animation nach `.../previews/<name>_attack.png`.

## Arbeitsweise
- Arbeite Figur für Figur. Prüfe dein Ergebnis zwischendurch mit `get_viewport_screenshot` und verbessere es, wenn die Figur grob oder unleserlich wirkt.
- Lade keine externen Modelle oder Assets herunter (kein Poly Haven, Sketchfab, Hyper3D, Meshy usw.). Alles wird selbst in Blender modelliert.
- Schreibe am Ende eine kurze Zusammenfassung nach
  `./assets/GPT_REPORT.md`:
  welche Dateien entstanden sind, Knochennamen, Animationsnamen und Längen, bekannte Schwächen.
