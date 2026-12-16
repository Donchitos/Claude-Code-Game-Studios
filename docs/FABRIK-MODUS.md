# Fabrik-Modus (Phase 0) – Stand Schritt 2

## Starten
1. Godot 4.7.2 installieren (godotengine.org, Standard-Version, nicht .NET).
2. In Godot "Importieren" → `project.godot` in diesem Ordner wählen → F5.

Für einen schnellen Einstieg: Konsole öffnen (F1 oder ^) und eines der
Beispiele bauen, dann Tab drücken (Live-Modus):
- `/demo stahl`: Erz → Eisen → Stahl → Bleche
- `/demo pc`: PC-Endmontage, gefüttert von fünf Zuliefer-Docks
- `/demo musterhalle`: je Sektor eine Maschine in Stufe I, II und III
  (braucht ein grosses Grundstück: `/addplot gross`)

## Steuerung
| Aktion | Eingabe |
|---|---|
| Bauen / Auswählen | Linksklick |
| Band legen | Förderband wählen (B), mit gedrückter Maustaste ziehen |
| Drehen | R |
| Abreissen | Rechtsklick (oder X und Klicken/Ziehen) |
| Kamera schwenken | Rechte Maustaste ziehen, WASD |
| Kamera drehen/neigen | Mittlere Maustaste oder Shift + rechte Maustaste, Q/E |
| Zoom | Mausrad |
| Live/Edit umschalten | Tab (Edit-Modus hält die Zeit an) |
| Pause / Tempo | Leertaste, 1 / 2 / 3 |
| Debug-Konsole | F1 oder ^ |

## Regeln, die man wissen muss
- Ein Band, das in eine Maschine zeigt, liefert hinein. Ein Band direkt neben
  einer Maschine, das von ihr weg zeigt, nimmt den Ausstoss mit.
- Docks gehen nur an den Rand des Grundstücks.
- Ein gerades Band trägt 60 Stück pro Minute, ein Band in einer Kurve nur 36.
- Die Ampel bewertet die letzte Minute: grün ab 90 % Auslastung, gelb wartet
  meist auf Nachschub, rot ist meist blockiert.
- Maschinen lassen sich im Edit-Modus im Infofeld rechts auf Stufe II
  (×1.5) und III (×2.2) ausbauen. Abriss gibt alles zurück, auch den Ausbau.
- Eingangs-Docks liefern jedes feste Produkt (Liste im Infofeld), nicht nur
  Rohstoffe. So kommt z. B. Kunststoff-Granulat in die Fabrik, solange es
  keine Rohrleitungen gibt.
- Maschinen mit Flüssigkeiten (Raffinerien, Chemiewerke, Käserei …) sind im
  Baumenü gesperrt, bis Rohrleitungen kommen (Schritt 3).
- Baumenü: Kategorie wählen oder suchen, z. B. "Kupfer" findet alle
  Maschinen, die Kupfer brauchen oder herstellen.

## Daten
Produkte, Rezepte, Maschinen, Docks und alle Zahlen stehen in
`assets/data/factory_*.json`. Eine neue Maschine braucht nur einen neuen
Eintrag dort, keinen Code.

## Tests
- Logik: `godot --headless --path . -s res://tests/run_tests.gd`
- Editor-Eingaben (braucht ein Fenster): `godot --path . -s res://tests/integration/editor_input_check.gd`
