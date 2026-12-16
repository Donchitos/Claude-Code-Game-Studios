# Fabrik-Modus (Phase 0) – Schritt 1

## Starten
1. Godot 4.7.2 installieren (godotengine.org, Standard-Version, nicht .NET).
2. In Godot "Importieren" → `project.godot` in diesem Ordner wählen → F5.

Für einen schnellen Einstieg: Konsole öffnen (F1 oder ^), `/demo` eingeben,
dann Tab drücken (Live-Modus).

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

## Daten
Produkte, Rezepte, Maschinen, Docks und alle Zahlen stehen in
`assets/data/factory_*.json`. Eine neue Maschine braucht nur einen neuen
Eintrag dort, keinen Code.

## Tests
- Logik: `godot --headless --path . -s res://tests/run_tests.gd`
- Editor-Eingaben (braucht ein Fenster): `godot --path . -s res://tests/integration/editor_input_check.gd`
