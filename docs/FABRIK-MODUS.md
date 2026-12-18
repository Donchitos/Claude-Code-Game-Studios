# Fabrik-Modus (Phase 0) – Stand Schritt 6e (Zug-Dock, Band-Kreuzung, Strom)

## Starten
1. Godot 4.7.2 installieren (godotengine.org, Standard-Version, nicht .NET).
2. In Godot "Importieren" → `project.godot` in diesem Ordner wählen → F5.

Für einen schnellen Einstieg: Konsole öffnen (F1 oder ^) und eines der
Beispiele bauen, dann Tab drücken (Live-Modus):
- `/demo stahl`: Erz → Eisen → Stahl → Bleche
- `/demo pc`: PC-Endmontage, gefüttert von fünf Zuliefer-Docks
- `/demo oel`: Rohöl-Paletten → Flüssig-Entpacker → Rohr → zwei Raffinerien;
  Kunststoff-Granulat geht über einen Palettierer, Benzin über Rohr und
  Flüssig-Palettierer als Paletten hinaus
- `/demo kette`: Stahlkette, deren Ausgangs-Dock mit einer kleinen
  Rohrwerk-Fabrik daneben gekoppelt ist
- `/demo lager`: Lagerhaus mit 18 Regalen, Stapler-Strecken und 9 Staplern;
  je zwei Stapler holen an drei Eingangs-Docks ab und bringen ins Regal,
  drei bringen aus dem Regal zum Ausgangs-Dock – das Lager füllt sich
- `/demo stockwerke`: Erz und Kohle fahren per Vertikal-Förderband ins
  OG 1 zum Hochofen, das Eisen kommt per Vertikal-Förderband wieder ins EG
  zum Ausgangs-Dock (Bild auf/ab wechselt das Stockwerk)
- `/demo musterhalle`: je Sektor eine Maschine in Stufe I, II und III
  (braucht ein grosses Grundstück: `/addplot gross`)
- `/demo halle`: Stahlkette in einer eingerichteten Halle (Büro-Ecke,
  Container, Wasserturm, Silos, Schornstein, Klimageräte)
- `/demo baukasten`: alle Deko-Teile aus dem Gebäude-Baukasten nebeneinander
- `/demo bahn`: Erz kommt per Zug-Dock über vier Bänder, eine Kohle-Linie
  kreuzt sie über Band-Kreuzungen
- `/demo referenz <produkt>`: baut die ganze Kette eines der sieben
  Referenzprodukte (pc, auto, elektroauto, smartphone, windkraftanlage,
  flugzeug, frachtschiff) ab Rohstoff-Docks, siehe unten

## Steuerung
| Aktion | Eingabe |
|---|---|
| Bauen / Auswählen | Linksklick |
| Band legen | Förderband wählen (B), mit gedrückter Maustaste ziehen |
| Rohr legen | Rohrleitung wählen (P), mit gedrückter Maustaste ziehen |
| Stapler-Strecke legen | Stapler-Strecke wählen (T), mit gedrückter Maustaste ziehen |
| Drehen | R |
| Abreissen | Rechtsklick (oder X und Klicken/Ziehen) |
| Kamera schwenken | Rechte Maustaste ziehen, WASD |
| Kamera drehen/neigen | Mittlere Maustaste oder Shift + rechte Maustaste, Q/E |
| Zoom | Mausrad |
| Stockwerk wechseln | Pfeil-Buttons unten rechts, oder Bild auf / Bild ab |
| Live/Edit umschalten | Tab (Edit-Modus hält die Zeit an) |
| Pause / Tempo | Leertaste, 1 / 2 / 3 |
| Debug-Konsole | F1 oder ^ |
| Alle Tasten anzeigen | H oder „?“ oben |
| Dach (Binder, Lampen) ein/aus | U oder „Dach“ oben |

## Regeln, die man wissen muss
- Ein Band, das in eine Maschine zeigt, liefert hinein. Ein Band direkt neben
  einer Maschine, das von ihr weg zeigt, nimmt den Ausstoss mit.
- Docks gehen nur an den Rand des Grundstücks.
- Ein gerades Band trägt 60 Stück pro Minute, ein Band in einer Kurve nur 36.
  Kurven zeigt das Spiel mit einem eigenen Kurvenstück (`logistik/foerderband_kurve`).
- Die Ampel bewertet die letzte Minute: grün ab 90 % Auslastung, gelb wartet
  meist auf Nachschub, rot ist meist blockiert.
- Maschinen lassen sich im Edit-Modus im Infofeld rechts auf Stufe II
  (×1.5) und III (×2.2) ausbauen. Abriss gibt alles zurück, auch den Ausbau.
- Eingangs-Docks liefern jedes Produkt (Liste im Infofeld), nicht nur
  Rohstoffe, wahlweise als Einzelstücke oder als Paletten. Flüssigkeiten
  kommen immer als Tank-Paletten.

### Rohrleitungen und Flüssigkeiten
- Flüssigkeiten werden in Litern gerechnet. Maschinen mit Flüssigkeiten
  (Raffinerien, Chemiewerke, Käserei …) nehmen und geben sie über
  Rohrleitungen, die an die Maschine grenzen.
- Rohre, die sich berühren, sind ein Netz. Ein Netz führt nur eine
  Flüssigkeit: die erste, die hineinläuft. Ein Rohr, das zwei Netze mit
  verschiedenen Flüssigkeiten verbinden würde, lässt sich nicht bauen.
  "Rohrnetz leeren" im Infofeld (oder `/flush`) macht ein Netz wieder frei.
- Ein Netz trägt höchstens 1200 L pro Minute. Ab 16 Rohrstücken sinkt der
  Durchfluss um 2 % pro Stück (bis auf 40 %). Mehr Durchsatz heisst also:
  kurze Netze, oder mehrere Netze nebeneinander mit einer Zelle Abstand.
- Rohre dürfen über Förderbänder laufen, aber nicht durch Maschinen.
  Abreissen auf so einer Zelle nimmt zuerst das Rohr weg.

### Paletten
- Paletten sind gratis und unendlich, sie fassen nur Ware zusammen
  (fest: 50 Rohstoffe, 40 Zwischenprodukte oder 8 Endprodukte; flüssig: 1000 L).
- Palettierer: Band hinein, Paletten auf ein wegführendes Band.
  Entpacker: Paletten hinein, Einzelstücke hinaus.
- Flüssig-Palettierer: füllt aus dem angrenzenden Rohr eine Tank-Palette.
  Flüssig-Entpacker: leert Tank-Paletten ins angrenzende Rohr.
- Ausgangs-Docks verladen 90 Stück und zusätzlich 6 Paletten pro Minute.
  Wer viel verschickt, palettiert also vorher.
- Maschinen nehmen keine Paletten an: vorher entpacken.
- Baumenü: Kategorie wählen oder suchen, z. B. "Kupfer" findet alle
  Maschinen, die Kupfer brauchen oder herstellen.

### Mehrere Fabriken koppeln
- "+ Fabrik" setzt ein weiteres Grundstück ins Testareal.
- Ausgangs-Dock auswählen (Edit-Modus) → "Koppeln mit Eingangs-Dock" und ein
  Eingangs-Dock einer anderen Fabrik wählen. Was das Ausgangs-Dock verlädt,
  fährt in 8 Sekunden hinüber (Bogen über den Fabriken) und kommt dort aus
  dem Eingangs-Dock, Stücke wie Paletten.
- Höchstens 30 Ladungen sind unterwegs. Steht die Empfänger-Fabrik (Edit-
  Modus) oder nimmt sie zu wenig ab, staut es sich beim Sender.
- "Kopplung lösen" im Infofeld (oder `/unlink`) trennt; Abreissen eines der
  beiden Docks auch. Was unterwegs war, geht dabei verloren.

### Lagerhaus: Regale, Strecken, Stapler
- Das Lager wird im selben Raster gebaut wie die Fabrik, aus drei Teilen:
  Stapler-Strecken (T), Palettenregale (1×3 Zellen, 8 Plätze, beliebig
  gemischt) und Gabelstapler (auf eine Strecke stellen).
- Stapler fahren nur auf Strecken, in beide Richtungen, und suchen sich den
  kürzesten Weg. Gegenverkehr passiert, gleiche Richtung reiht sich ein, an
  Kreuzungen wird gewartet. Wer zu lange wartet, sucht einen anderen Weg.
- Jeder Stapler wird von Hand eingestellt: Stapler anklicken, im Infofeld
  "Abholen bei" und "Bringen zu" wählen. Ohne Einstellung steht er.
  - Abholen bei: ein Eingangs-Dock, das Paletten liefert und kein Band hat
    (bis zu 4 Paletten warten dort), ein Palettierer, oder "Regale".
  - Bringen zu: "Regale", ein Ausgangs-Dock oder ein (Flüssig-)Entpacker.
  - Zur Auswahl stehen nur Orte, die an eine Strecke grenzen. Regale
    brauchen Gänge zwischen den Reihen.
- "Regale" heisst: der nächste Platz, beim Abholen die nächste Palette,
  die das Ziel annimmt. Von Regal zu Regal geht nicht.
- Wird der Auftrag umgestellt, während der Stapler eine Palette trägt,
  bringt er sie zuerst zum neuen Ziel.
- Das Infofeld des Staplers sagt, worauf er wartet (kein Auftrag, keine
  Palette am Abholort, Ziel voll). Das Infofeld der Fabrik warnt bei
  Abholorten mit Paletten, an denen kein Stapler eingestellt ist.
- Sind die Regale voll, stauen sich die Paletten an den Docks und
  Palettierern, und davor steht die Produktion.
- Das Infofeld der Fabrik zeigt unter "Lager": Zulauf, Verladen,
  belegte Regalplätze und Stapler-Auslastung, und darunter den Engpass
  (Regale voll, zu wenige Stapler oder Verlade-Docks am Limit).
  Regal und Stapler lassen sich anklicken.

### Stockwerke
- Unten rechts: "+ Stockwerk" baut ein Stockwerk obendrauf (Edit-Modus,
  Preis im Tooltip, Platzhalter 20 $ pro Rasterzelle, höchstens 4
  Stockwerke mit EG). "−" reisst das oberste ab, wenn es leer ist.
- Jedes Stockwerk hat ein eigenes Raster in Grundstücksgrösse. Gezeigt
  wird das gewählte Stockwerk und alles darunter; Stockwerke darüber sind
  ausgeblendet.
- Lkw-Docks gibt es nur im Erdgeschoss.
- Verbindungen (Kategorie "Stockwerke") werden im unteren Stockwerk gebaut
  und belegen dieselbe Zelle im Stockwerk darüber:
  - Vertikal-Förderband: Stückgut, 60 pro min, 2 s Fahrt.
  - Lastenaufzug: Paletten, 4 pro min, 6 s Fahrt; Band oder Stapler bringt
    und holt ab (Abholen bei / Bringen zu: Lastenaufzug).
  - Steigleitung: Flüssigkeit vom Rohrnetz am einen Ende ins Rohrnetz am
    anderen, 1'200 L pro min.
- Richtung: zuerst rauf. Verbindung anklicken → "Richtung umdrehen"
  (Ware, die gerade unterwegs ist, geht dabei verloren).
- Blueprints nehmen alle Stockwerke und Verbindungen mit.
- "+ Stockwerk" → "Büro-Stockwerk" baut ein Büro obendrauf (60 % vom Stockwerk-Preis):
  schon eingerichtet mit Büro-Kabinen, Pausenraum, Spinden, Wartebereich,
  Pflanzen und Klimageräten. Dort geht nur Deko, keine Maschinen und keine
  Verbindungen hinein. Es bleibt das oberste Stockwerk und lässt sich samt
  Einrichtung wieder abreissen. `/demo halle` hat eins im OG 1.

### Händler (wenn das Lager voll ist)
- Unten rechts "Händler": alle freien Paletten in den Regalen der Fabrik
  (alle Stockwerke), je Ware "1 verkaufen" oder "Alle". Beim Klick auf ein
  Regal gibt es dieselben Knöpfe nur für dieses Regal.
- Jedes Produkt hat einen festen Preis: Rohstoffe 4 $ pro Stück (Flüssiges
  0.05 $ pro Liter), alles andere aus dem Wert der Zutaten plus Maschinenzeit,
  mal 1.2. Der Händler zahlt 80 % davon. Werte in `factory_balance.json`
  unter `trader`; ein Produkt kann mit `"price"` einen eigenen Preis haben.
- Paletten, die ein Stapler schon abholt, bleiben liegen.
- Konsole: `/sell <produkt> [anzahl]`, `/preis <produkt>`.

### Meldungen, Sound, Einstellungen
- "Meldungen" unten rechts listet Probleme in laufenden Fabriken, das
  wichtigste zuerst: Produktionsstopp (Maschine steht mehr als die halbe
  Minute mit vollem Ausgang), Lager voll, Engpass (Maschine wartet mehr als
  die halbe Minute auf eine Zutat), Warnungen (Stapler ohne Auftrag,
  Abholort ohne Stapler). Klick springt hin und wählt die Stelle aus. Die
  Liste nennt nur das Problem, nie die Lösung.
- Effekte: Bauen (Bänder und Rohre klingen eigen), Abreissen, Drehen (R),
  Ausbau, neues Stockwerk, Fehler, Alarm bei neuen Problemen, erste Lieferung
  eines Produkts. Knöpfe klicken leise.
- Fabrik-Klang: laufende Maschinen in der Nähe der Kamera brummen im Raum,
  je nach Art (Ofen, Presse, Chemie, Säge, Textil, Lebensmittel, Elektronik,
  Montage, Mineralien, Turbine, Motor); am Ende eines Arbeitsgangs gibt es
  einen Schlag, ein Zischen oder ein Klirren. Höchstens 10 Maschinen auf
  einmal, die nächsten. Dazu Bänder mit Ware, fahrende Stapler (Heben,
  Rückfahr-Piepen), ab und zu ein Lastwagen oder Zug an aktiven Docks,
  Hallenklang und Wind (lauter beim Herauszoomen). Im Edit-Modus ist es
  still, weil die Zeit steht.
- Musik: drei ruhige Stücke (Frühschicht, Fliessband, Nachtschicht),
  gemischt, mit Pausen dazwischen.
- Alle Klänge sind selbst erzeugt: `python3 tools/audio/make_sounds.py` und
  `make_music.py` bauen die Dateien in `assets/audio/` neu. Welche Datei wo
  klingt und wie laut, steht in `assets/data/factory_sounds.json`.
- "Einstellungen": Lautstärke Gesamt, Effekte, Fabrik, Musik und Klicks,
  Vollbild, Schatten, Alarm-Ton pro Meldungsart an/aus. Gespeichert in
  `user://settings.json`.
- Das Baumenü zeigt oben "Zuletzt verwendet" (die letzten 6 Bauteile).

### Zug-Docks, Band-Kreuzungen, Strom
- Zug-Docks (Eingang und Ausgang) sind ein Bahnsteig über 4 Randzellen;
  mit R drehen, bis er entlang dem Rand liegt. Jede Zelle gibt an ein Band
  ab bzw. nimmt von einem an. Rate: 240 Stück oder 16 Paletten pro Minute
  rein, 360 Stück oder 24 Paletten raus (Lkw-Dock: 60/4 und 90/6).
  Platzhalter in `factory_machines.json`.
- Band-Kreuzung: zwei Bänder kreuzen sich, die Ware fährt in ihrer
  Richtung geradeaus weiter. Sie ist langsamer als ein Band (70 %,
  `belt.crossing_speed_factor`), Kreuzungen kosten also Durchsatz. Auf ein
  bestehendes Band gesetzt, ersetzt sie es.
- Strom: jede Maschine hat einen Stromwert (beim Arbeiten), höhere Stufen
  brauchen mehr. Das Fabrik-Infofeld zeigt "jetzt" und "wenn alle
  arbeiten". Im Testareal ist jede Fabrik automatisch angeschlossen, Strom
  bremst also noch nichts (Stromnetz kommt mit der Weltkarte).

### Referenzprodukte
- `/demo referenz pc` (oder auto, elektroauto, smartphone,
  windkraftanlage, flugzeug, frachtschiff) baut neben die bestehenden
  Fabriken ein Raster aus Fabriken, eine pro Maschine. Jede hat die
  Maschine, je Zutat ein eigenes Eingangs-Dock mit Band (Flüssigkeiten:
  Tank-Paletten → Flüssig-Entpacker → Rohr) und rechts ein Ausgangs-Dock.
  Rohstoff-Docks liefern selbst, alle anderen Eingänge sind mit dem
  Ausgang der Zuliefer-Fabrik gekoppelt. Die Kamera springt zur Endmontage.
- Mit Tab in den Live-Modus: nach etwa 2½ bis 4 Minuten Spielzeit kommt
  das erste Endprodukt am Ausgang an (Test: alle sieben werden geliefert).
- Grösse der Ketten: PC 28 Fabriken, Auto 22, Elektroauto 27,
  Smartphone 27, Windkraftanlage 12, Flugzeug 19, Frachtschiff 15.
- Die Anlagen sind absichtlich schlicht, als Nachweis, dass jede Kette mit
  den normalen Bauteilen geht, und als Startpunkt für eigene bessere
  Layouts. Start direkt damit: `-- --demo=referenz:pc --live`.

### Speichern und Laden
- Unten rechts "Speichern" und "Laden" (oder `/save`, `/load` in der
  Konsole). Es gibt einen fortlaufenden Spielstand in
  `user://savegame.json`; er wird zusätzlich alle 5 Minuten automatisch
  geschrieben (Platzhalter `save.autosave_s`).
- Gespeichert wird das ganze Testareal: Geld, Fabriken mit allen
  Stockwerken, Ware auf Bändern, Maschinenpuffer, Paletten in Regalen, an
  Docks und auf Staplern, Rohrinhalte, Stapler-Aufträge, Kopplungen und
  ob eine Fabrik im Live- oder Edit-Modus war.
- Nicht gespeichert: Ware, die gerade zwischen zwei Fabriken oder
  Stockwerken unterwegs ist, und die Statistik der letzten Minute (sie
  füllt sich nach dem Laden neu).
- Laden ersetzt das aktuelle Testareal. Beim Start wird nichts von selbst
  geladen.

### Blueprints
- Ohne Auswahl zeigt das Infofeld die Fabrik; dort Namen eingeben und
  "Als Blueprint" speichern. Gespeichert wird die ganze Fabrik: Maschinen
  mit Stufe, Bänder, Rohre, Umwandler und Docks mit ihrer Einstellung,
  Lager und Stapler-Aufträge, alle Stockwerke.
- "+ Fabrik" → Blueprint wählen setzt eine Kopie als neues Grundstück ins
  Testareal und kostet den vollen Baupreis. Die Kopie ist unabhängig vom
  Original. Kopplungen werden nicht mitkopiert.
- Konsole: `/blueprint save <name>`, `/blueprint place <name>`,
  `/blueprint list`, `/blueprint delete <name>`.
- Blueprints liegen in `user://blueprints.json` und bleiben über Neustarts
  erhalten.

## 3D-Modelle
Jede der 84 Maschinen hat ihr eigenes Modell, dazu Förderband,
Band-Kreuzung, die vier Umwandler, Stapler-Strecke, Palettenregal,
Gabelstapler, die drei Stockwerk-Verbindungen und die vier Docks. Dazu:

- **Produkte:** jedes der 121 Produkte hat ein kleines Modell (Erz in der
  Kiste, Getreide in Säcken, Rinder, Stahlträger, Chips im Tray, Auto als
  Modell auf Sockel ...). Es fährt auf dem Band mit und steht, grösser, auf
  jeder Palette. Das kleine farbige Schild an jedem Modell trägt die
  Produktfarbe aus den Daten, damit man Ware weiter an der Farbe erkennt.
- **Fahrzeuge:** vor jedem Lkw-Dock parkt ein Sattelzug, auf jedem Zug-Dock
  steht eine Lok mit zwei Wagen (Kesselwagen für Flüssigkeiten, offene
  Schüttgutwagen für Rohstoffe, sonst Containerwagen). Lieferwagen und
  Werks-Kipper sind schon gebaut, für später (Werks-Lkw, Makro-Transport).
- **Halle:** um jedes Stockwerk steht eine Fabrikhalle aus Wandfeldern
  (über Docks ein Banddurchlass, ab und zu ein Fensterfeld), Stützen,
  Dachbindern und Hallenleuchten. Die Wände auf der Kameraseite blenden aus,
  damit man hineinsieht. Einstellbar unter `hall` in `factory_visuals.json`,
  dort auch die Fassade (`facade`: grau, `klinker` oder `paneel`).
- **Deko:** in der Bauliste unter „Deko“: Büro-Kabine, Pausenraum,
  Spinde, Wartebereich, Pflanze, Container-Stapel, Wasserturm, Silo,
  Schornstein, Klimagerät, Absperrung, Bodenmarkierung, dazu aus dem
  Gebäude-Baukasten Poller, Anfahrschutz, Container, Doppelsilo,
  Tankbatterie, Kamine, Tanne, Lichtmast, Verteilerkasten, Hausanschluss,
  Pförtnerhaus, Schranke, beladene Paletten, AGV-Ladestation,
  Bodenmarkierungen und Parkplatz. Rein kosmetisch,
  kostet Geld, R dreht, kommt im Blueprint und im Spielstand mit.
  Beispiel: `/demo halle`.

Die Modelle liegen als .glb unter `assets/models/` (maschinen, logistik,
lager, stockwerke, docks, produkte, fahrzeuge, gebaeude, deko) und stehen in
`assets/models/catalog.json`: `machine:<id>` für eine Maschine,
`produkt:<id>`, `fahrzeug:<name>`, `zug:<wagentyp>`, `halle:<teil>`, sonst
die Bauteil-id. Fehlt eine Datei, zeigt das Spiel Platzhalter (Kisten in
Produktfarbe). Rohrleitungen zeichnet das Spiel selbst, weil sie ihre Farbe
je Flüssigkeit wechseln.

Gebaut werden alle Modelle von `tools/blender/build_factory_models.py`
(Blender 4.x mit numpy) aus dem Baukasten `tools/blender/kit.py`
(Tanks, Gehäuse, Rohre, Ventile, Geländer, Leitern, Roboter, Bänder ...);
`machines.py` setzt jede Maschine in ihrer echten Grösse zusammen (1 Feld =
2 m, Ausgang auf +x), `logistics.py` Logistik und Docks, `products.py` die
Produkte (klein, wenige Dreiecke, weil viele gleichzeitig fahren),
`vehicles.py` die Fahrzeuge und `buildings.py` Halle und Deko.

- Alles bauen: `blender --background --factory-startup --python tools/blender/build_factory_models.py`
- Nur einzelne: `... -- hochofen stahlwerk lager/gabelstapler produkte/kohle`
- Mit Vorschaubildern: `xvfb-run -a blender ... -- --render /tmp/vorschau`
- Liste: `... -- --list`

Die Blender-Skills aus arjun988/blender-skills liegen unter
`.claude/skills/`. Licht, Himmel und Hallenboden stehen unter `scene` in
`assets/data/factory_visuals.json`.

## Daten
Produkte, Rezepte, Maschinen, Docks und alle Zahlen stehen in
`assets/data/factory_*.json`. Eine neue Maschine braucht nur einen neuen
Eintrag dort, keinen Code.

## Tests
- Logik: `godot --headless --path . -s res://tests/run_tests.gd`
- Editor-Eingaben (braucht ein Fenster): `godot --path . -s res://tests/integration/editor_input_check.gd`
