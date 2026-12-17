# DEFCON GAMBIT – Schachbrett und Lagetisch

Blender 5.3.1, Maßstab 1:1, alle Maße in Metern. Höhen beziehen sich auf Blender-Z. Im GLB ist +Y oben.

| Bauteil | Außenmaß | Unterkante | Oberkante |
|---|---|---:|---:|
| Spielfläche | 8 × 8, Raster 1 × 1 | −0,015 | 0,000 |
| Rahmen mit Träger und Beschlägen | 9,10 × 9,10 | −0,250 | +0,026 |
| Runder Lagetisch | Ø 12,90 | −1,000 | −0,1555 |

Die Tischpaneele enden bei −0,184. Die vier mittigen Konsoleneinsätze erreichen −0,1555. 

## Exportprüfung

Die GLB enthält 110.652 Dreiecke. Alle 64 Feldpositionen und Materialzuordnungen wurden anhand der exportierten Scheitelpunkte geprüft. Die 32 dunklen und 32 hellen Felder enden exakt bei z = 0. Die 5-mm-Fasen ergeben oben etwa 1 cm breite Fugen.

Weiß steht an −Y. a1 liegt dunkel bei (−3,5 | −3,5), h1 hell bei (+3,5 | −3,5) und a8 hell bei (−3,5 | +3,5). Die Buchstaben stehen auf der weißen Seite, die Ziffern links.

Die neun Principled-Materialien sind LightSquare, DarkSquare, Frame, Trim, Table, GlowWhite, GlowBlack, GlowNeutral und Glyph. Die vier Leuchtmaterialien verwenden Emissionsstärke 3,5.

## Grenzen

Die Cycles-Vorschauen verwenden einen Leuchteffekt im Blender-Compositor. In Godot hängen Lichtschein und Spiegelungen von der Raumbeleuchtung und den Umgebungseinstellungen ab. Die Einbindung ins Spiel wurde auftragsgemäß ausgelassen.
