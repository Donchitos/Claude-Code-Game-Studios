# Spielkonzept: [Arbeitstitel] – Globaler Wirtschafts-Gott-Simulator

## Wie dieses Dokument zu benutzen ist
Dieses Dokument hat zwei Teile:

1. **🎯 PHASE 0 – BAUAUFTRAG:** konkret, vollständig entschieden, direkt an
   Claude Code übergebbar. Das ist das, was jetzt gebaut werden soll. Keine
   offenen Fragen mehr – nur noch Platzhalterwerte, die beim Testen angepasst
   werden.
2. **Vollständige Vision (Referenz):** die gesamte Spielidee in allen
   Details, für spätere Phasen. Frühere offene Fragen wurden durch
   Standard-Entscheidungen ersetzt (klar als "Default" markiert), damit
   Claude Code auch hier nicht nachfragen muss, sondern einfach umsetzt.
   Silvan kann jeden Default beim Testen einfach umstossen.

---

# 🎯 PHASE 0 – BAUAUFTRAG (das, was jetzt gebaut wird)

## Ziel
**Der komplette Fabrik-Modus, fertig ausgebaut** – alle Maschinen, alle
Produkte, volles Editor-Featureset (Bänder, Docks, Stapler, Lager,
Blueprints). Kein Mini-Test mehr mit nur 2 Maschinen, sondern das gesamte
Bau- und Produktionssystem, wie es später auch im fertigen Spiel steckt.
**Alles ausserhalb der Fabrik (Weltkarte, Städte, Wirtschaft, Multiplayer)
kommt danach, nicht vorher.** Das ist die explizite Priorität: lieber den
Fabrik-Modus richtig gut machen, bevor irgendetwas anderes angefasst wird.

## Tech-Stack (entschieden)
- **Godot 4** (aktuell 4.7.2), 3D, GDScript, Renderer `gl_compatibility`.
- Entscheidung von Silvan (Dezember 2026): **Das Projekt bleibt bei Godot.**
  Eine Zwischenüberlegung, auf Unity zu wechseln, ist verworfen.
- Begründung:
  - Das Projekt läuft bereits in Godot: spielbarer 2D-Slice, Simulation
    (SimulationCore, DataRegistry, MachineInstance, Belt), Daten in
    `data/*.json`, 36 GDDs und die Claude-Code-Game-Studios-Vorlage. Ein
    Wechsel würde diese Arbeit wegwerfen.
  - Erfüllt beide langfristigen Kernanforderungen aus der Vision: 3D mit
    nahtlosem Zoom später und Multiplayer (Godot High-Level Multiplayer,
    ENet/WebRTC), ohne dass Phase 0 selbst schon Multiplayer enthält.
  - Liest `.glb`/`.gltf` nativ; die 448 eigenen Modelle (2-m-Raster,
    Y-oben, 1 Einheit = 1 m) passen ohne Umbau.
  - Kostenlos und quelloffen (MIT-Lizenz), keine Umsatzgrenzen, keine
    Gebühren.
- Hinweis für Claude Code: Godot 3 und Godot 4 unterscheiden sich stark.
  Nur Godot-4-API verwenden (z. B. `@export`, `@onready`, `Node3D`,
  `CharacterBody3D`, typisierte GDScript-Syntax) und im Zweifel die
  offizielle Dokumentation für Version 4.x prüfen.
- Die 3D-Modell-Beschaffung (eigene Blender-Skripte, optional
  Tripo/Meshy/BlenderMCP) ist unabhängig von der Engine.

## Umfang: der vollständige Fabrik-Modus – immer noch keine Weltkarte
Kein Zoom/LOD-System, keine Städte, keine Wirtschaft/Landkauf, kein
Multiplayer, keine Weltkarte. Aber **innerhalb** des Fabrik-Systems ist
jetzt alles enthalten, was in den Referenz-Abschnitten weiter unten
("Produktliste", "Maschinen", "Fabrik-Innenleben & Blueprint-System",
"Lagersystem") beschrieben ist.

### Testareal statt Weltkarte
- Ein freies, unbegrenzt grosses Testareal (Raster wie gehabt, 2×2 Meter
  pro Zelle) ersetzt die Weltkarte für Phase 0.
- Im Testareal können **mehrere Fabrik-Grundstücke** nebeneinander platziert
  werden (Standardgrössen Klein 10×10 / Mittel 20×20 / Gross 30×30 Zellen,
  siehe Fabrik-Innenleben-Abschnitt), um mehrstufige Produktionsketten über
  mehrere Fabriken hinweg zu testen (z.B. Chip-Fabrik → Smartphone-Fabrik).
- **Vereinfachte Kopplung für Testzwecke:** das Ausgangs-Dock einer Fabrik
  kann direkt mit dem Eingangs-Dock einer benachbarten Fabrik verbunden
  werden (Ware wandert direkt rüber, kein simuliertes Fahrzeug nötig). Das
  echte Lkw-/Makro-Transportsystem kommt erst in Phase 1/2 – hier geht es
  nur darum, komplexe Ketten überhaupt bauen und testen zu können.

### Vollständiger Produktions-Umfang
- **Alle Produkte und Maschinen** aus den Referenzabschnitten "Produktliste"
  und "Maschinen" weiter unten sind Teil von Phase 0 – inklusive der sieben
  bewusst schwierigen Referenz-Endprodukte (Elektroauto, Auto, Smartphone,
  PC, Windkraftanlage, Flugzeug, Frachtschiff) mit ihren tiefen,
  verzweigten Zulieferketten inklusive Baugruppen (Motor, Getriebe,
  Elektromotor, RAM-Speicher, Netzteil, Gehäuse). Diese
  dienen als anspruchsvolle Bau-Herausforderungen, an denen sich zeigt, ob
  der Editor auch bei grosser Komplexität noch gut zu bedienen ist.
- Rohstoff-Eingang weiterhin über Docks mit fixer Rate simuliert (kein
  echter Bergbau/Weltkarte nötig) – bzw. über `/spawnbox` aus der
  Debug-Konsole für schnelles Testen einzelner Ketten.

### Vollständiges Editor-Featureset
- Raster-basierte Platzierung von Maschinen (alle Typen/Stufen I-III),
  Förderbändern, Rohrleitungen
- Docks (Lkw-Dock, Zug-Dock), Stapler-Kurse (Wegpunkt-Routen)
- Kleiner Puffer pro Maschine + separat baubares Lagerhaus mit
  Paletten-System (siehe Lagersystem-Abschnitt) – vollständig, nicht nur
  Platzhalter
- Layout-Einfluss auf echten Durchsatz (Weglänge, Kreuzungen, Puffergrösse)
- Blueprint-System: Fabrik-Layout speichern und im Testareal beliebig oft
  neu platzieren (unabhängig editierbare Kopien, siehe Fabrik-Innenleben-
  Abschnitt)
- Live-Modus + Edit-Modus (Edit-Modus pausiert die Zeit dieser Fabrik)
- Stats-Panel pro Maschine und pro Fabrik (Ist-/Soll-Durchsatz, Auslastung)

### UI & Debug-Konsole
- GUI im festgelegten Stil (dunkel, clean, leichte Transparenz, siehe
  GUI-Design-Abschnitt), Tooltips mit Mini-Grafik beim Hover über Maschinen
- Volle Debug-/Testing-Commands aus dem eigenen Abschnitt weiter unten
  (`/spawnbox`, `/money`, `/freebuild`, `/clearfactory`, `/unlockall`,
  `/debugstats`, `/showbottlenecks`, `/god`, `/help`, Zeitsteuerung-Befehle)
- Soundeffekte für Bauen/Abreissen/Alarme (siehe Sound-&-Musik-Abschnitt)

### Explizit NICHT Teil von Phase 0
Weltkarte/Zoom-LOD-System, Landkauf, Städte, echtes Wirtschaftssystem
(Preise/Einnahmen/laufende Kosten als volle Simulation – Baukosten dürfen
rudimentär vorhanden sein, siehe Baukosten-Abschnitt, aber ohne Städte gibt
es noch keine echten Einnahmen), echtes Makro-Transportsystem (Lkw/Zug/
Flugzeug zwischen entfernten Standorten), automatischer Routenplaner,
Multiplayer-Implementierung, Tutorial, Meilenstein-/Freischaltungs-System.

### Wichtiger Architektur-Hinweis: datengetrieben statt hart codiert
Produkte, Rezepte und Maschinen sollen **nicht** fest im Code verdrahtet
sein, sondern über Datendateien definiert werden (z.B. JSON/Resource-Dateien
pro Produkt/Maschine: Name, Input(s), Output, Rate, Rastergrösse, Kosten).
Ziel: neue Produkte, Zwischenprodukte oder ganze Sektoren lassen sich später
**ohne Code-Änderung** hinzufügen, nur durch neue/angepasste Datendateien.
Das ist wichtig, weil die Produktliste bewusst als "Startpunkt, erweiterbar"
angelegt ist (siehe Produktliste-Abschnitt) – die Architektur muss das von
Anfang an unterstützen, sonst wird jede spätere Erweiterung unnötig
aufwändig.

## Erfolgskriterium für Phase 0
Der Spieler kann **jedes der sieben Referenz-Endprodukte** (Elektroauto,
Auto, Smartphone, PC, Windkraftanlage, Flugzeug, Frachtschiff) im Testareal
von Grund
auf bauen – von den
Rohstoff-Docks über alle Zwischenschritte bis zur Endmontage, verteilt über
mehrere gekoppelte Fabrik-Grundstücke bei Bedarf. Die Stats zeigen dabei
nachvollziehbar, wo Engpässe entstehen, und Layout-Änderungen zeigen einen
messbaren Effekt auf den Durchsatz. Erst wenn das rundläuft und sich gut
anfühlt, beginnt Phase 1 (Weltkarte, Städte, echte Wirtschaft).

## Was danach zu tun ist
1. Phase 0 (kompletter Fabrik-Modus) spielen/testen, konkretes Feedback zu
   Bedienung, Balancing-Platzhaltern und Komplexität geben – Claude Code
   passt entsprechend an.
2. Wenn der Fabrik-Modus überzeugt: Phase 1 aus dem Scope-&-Phasenplan-
   Abschnitt unten angehen (Weltkarte, Landkauf, Städte, echte Wirtschaft,
   echtes Makro-Transportsystem) – die Fabriken aus Phase 0 werden dann in
   die Weltkarte eingebettet, nicht neu gebaut.

---

# Vollständige Vision (Referenz für spätere Phasen)

## Kernfantasie
Du bist eine unsichtbare, lenkende Hand über die Menschheit. Von der Weltkarte
aus weist du Personen und Gruppen Aufgaben zu – wo abgebaut wird, wohin
transportiert, wo verarbeitet wird, wo Infrastruktur entsteht. Du siehst nicht
Individuen als Hauptinterface, sondern **Ströme**: Ressourcen, Bevölkerung,
Bedürfnisse. Über die Zeit wächst aus einzelnen Abbaustellen ein globales
Logistiknetz.

**Default-Entscheidung zum Setting:** durchgehend realistisch/modern (Öl,
Erz, Chips, Autos, Elektronik) statt einer Steinzeit-bis-Raumfahrt-
Zeitalter-Achse. Die ursprüngliche "Zeitalter"-Idee aus frühen Gesprächen
wurde zugunsten des klareren modernen Settings fallengelassen.

## Steuerungsmodell (Mischform)
- Spieler legt **Routen und Fabriken/Aufgaben** fest (was wird wo abgebaut,
  wohin transportiert, wo verarbeitet).
- Das Volk **führt eigenständig aus** – Personen bewegen sich, arbeiten.
- Der Spieler ist Stratege/Planer, nicht Einheiten-Mikromanager. Aber wenn
  gewünscht, kann er reinzoomen und einzelne Abläufe live beobachten.

## Core Loop
1. **Beobachten** – wo gibt's Ressourcen, wo sind Leute, was fehlt gerade?
2. **Anweisen** – Route/Auftrag festlegen (Mine → Strasse → Fabrik → Lager)
3. **Volk führt aus** – Transport läuft, Fabrik produziert
4. **Netzwerk wächst** – neue Verarbeitungsschritte nötig, mehr Infrastruktur
5. **Fortschritt schaltet frei** – neue Sektoren/Transportmittel/Maschinen-
   Stufen werden verfügbar (siehe Spielablauf-Abschnitt)

## Scope & Phasenplan

### Phase 0 – Vollständiger Fabrik-Modus
Siehe Bauauftrag oben. Kompletter Fabrik-Editor mit allen Maschinen,
Produkten, Docks, Staplern, Lagersystem und Blueprint-System – isoliert im
Testareal, ohne Weltkarte.

### Phase 1 – Weltkarte & Gesamt-Loop (wenn Phase 0 überzeugt)
Ziel: die in Phase 0 fertig gebauten Fabriken in eine echte Welt einbetten
und den Gesamt-Loop von Abbau bis Verkauf testen.
- Kleine, einzelne Karten-Region (Ebene 2), kein Planet-Massstab
- Landkauf-Grid (grundlegend)
- Echte Ressourcenquellen mit fixer Förderrate (kein Scout/Erkundung nötig)
- Echtes Makro-Transportsystem: Lkw, manuell zugewiesen (kein
  Auto-Routenplaner, kein Multi-Modal nötig)
- Die Fabriken aus Phase 0 (inkl. Blueprint-System) werden hier eingesetzt,
  nicht neu gebaut
- Eine Stadt mit Grundbedarf, Lieferung = Verkauf, feste Preise
- Echte laufende Kosten (Lohn/Unterhalt) und Baukosten wirken jetzt gegen
  ein echtes Konto (siehe Wirtschaft- und Baukosten-Abschnitt)

### Phase 2 – Ausbau (nach validiertem Kern)
- Zoom/LOD-System vollständig (nahtloser Übergang, Personen-Generierung)
- Mehrere Fabriken über eine grössere Karte verteilt
- Multi-Modal-Transport (Zug, Flugzeug) + automatischer Routenplaner
- Mehrere Städte, Städtewachstum, Sonderaufträge
- Landkauf-Grid vollständig, Scouts, Ressourcenfindung
- Multiplayer-Implementierung (Architektur dafür existiert idealerweise
  schon seit Phase 0/1, siehe Multiplayer-Abschnitt)

### Phase 3 – Langzeit-Vision
- Echte Erd-Kartendaten integrieren (stilisiertes Low-Poly-Terrain, siehe
  Grafik-Abschnitt – keine fotoreale Nachbildung, keine echten Städte)
- Vollere Bevölkerungssimulation
- Grössere Weltkarte, mehr Regionen, weitere Sektoren/Produkte

## Zoom/LOD-System

### Zoom-Stufen (3 Ebenen)
- **Ebene 1 – Planet/Weltkarte:** Landmasse, grobe Regionen, Cluster-Icons,
  Ressourcenfluss-Linien (Dicke = Volumen). Keine einzelnen Gebäude.
- **Ebene 2 – Region/Siedlung (Hauptspielebene):** einzelne Gebäude sichtbar
  und anklickbar. Hier wird gebaut und werden Routen gezogen.
- **Ebene 3 – Gebäude-Interior:** Maschinen, Förderbänder, Personen sichtbar
  (Maschinenbediener, Staplerfahrer).

### Kernprinzip: Abstrakte Zahlen sind die einzige Wahrheit
Die Zahlen-Ebene läuft immer und ist die eigentliche Simulation –
unabhängig davon, ob der Spieler hinschaut. Personen/Fahrzeuge in Ebene 3
bzw. auf Transportstrecken sind eine **Visualisierung dieser Zahlen**
("Playback"), keine unabhängig simulierten Agenten. Das hält das Spiel
performant, egal wie gross die Bevölkerung wird.

### Übergang: nahtloses Reinzoomen
- Zoom ist ein kontinuierlicher Wert (0 = Planet, 1 = Gebäude-Interior).
- Detail-Layer blenden bei Schwellwerten weich ein/aus.
- Klick auf ein Cluster-/Gebäude-Icon löst eine animierte, geeaste
  Kamerafahrt dorthin aus.

### Personen-Generierung (Focus-Trigger)
- Sobald Kamera-Fokus + Zoomtiefe ein Gebäude "trifft": aktuellen Zustand
  auslesen (Arbeiterzahl, Jobverteilung) und entsprechend viele
  Personen-Sprites spawnen. Verlassen der Ansicht: Personen verschwinden,
  nur die Zahl bleibt.
- **Default:** Seed pro Gebäude für konsistente "Belegschaft" bei
  wiederholtem Reinzoomen.

### Default-Entscheidungen (vormals offene Fragen)
- Reinzoomen in unbebautes Land: zeigt nur Landschaft/Ressourcen-Deposits
  (falls entdeckt), keine Personen.
- Zoom auf Transportstrecken (Träger/Fahrzeuge unterwegs sichtbar): Feature
  für Phase 2+, nicht für Phase 0/1 nötig.

### Steuerung pro Ebene
**Ebene 1:** Scroll = Zoom Richtung Cursor, Klick+Ziehen = Schwenken. Klick
auf Icon = Info-Popup mit "Hinfliegen"-Option. Zusätzlich **frei drehbar und
neigbar** (Rotation um einen fixen Punkt, Kamerawinkel frei änderbar) –
wie die 3D-Ansicht von Google Earth, nicht nur starrer Blick von oben.
**Ebene 2:** Bau-Modus (Typ wählen, Klick zum Platzieren, Snapping). Route
erstellen: Gebäude A → Linie zu B ziehen → Konfigurations-Popup. Gleiche
freie Dreh-/Neige-Kamera wie auf Ebene 1, damit der Übergang beim Zoomen
konsistent bleibt.
**Ebene 3:** rein beobachtend, keine Bau-/Routenfunktion (bleibt Ebene 2
vorbehalten).

## Fabrik-Innenleben & Blueprint-System

### Interior-Ansicht
Auf Ebene 2 sind Gebäude von oben sichtbar (Dächer). Klick auf Gebäude:
Kamera überblendet zur Innenansicht – Draufsicht auf Fabrikboden mit
Rasterzellen, Maschinen, Förderbändern, Docks.

### Zwei Modi pro Fabrik
**Live-Modus:** Simulation läuft normal. Maschine anklicken → Info. Stats-
Button → Durchsatz pro Maschine, Auslastung, Engpässe, Lagerbestände.

**Edit-Modus:** Bau-/Planungsmodus. Raster-basierte Platzierung von
Maschinen, Förderbändern, Rohrleitungen, Docks (Lkw/Zug), Stapler-Kurse
(Wegpunkt-Routen für Gabelstapler, getrennt vom Förderband-Netz).
**Default:** Zeit ist im Edit-Modus pausiert (kein Zeitdruck beim Planen).

### Mehrstöckige Fabriken
Die Fabrik-Innenansicht ist bereits echtes 3D mit frei dreh-/neigbarer
Kamera (siehe Zoom/LOD-System) – das macht mehrstöckige Fabriken direkt
umsetzbar, keine separate Technik nötig:
- Jedes Stockwerk hat sein **eigenes, unabhängig editierbares Raster**
  (genau wie die bisherige einzelne Fabrikfläche), mehrere Stockwerke
  liegen physisch übereinander.
- **Zwei Pfeil-Buttons (rauf/runter)** im Fabrik-Ansichtsmodus wechseln
  zwischen den Stockwerken – einfach und ohne Kamera-Kunststücke. Das
  aktuell angezeigte Stockwerk ist voll sichtbar, andere Stockwerke
  werden ausgeblendet/transparent dargestellt.
- **Vertikale Verbindungen zwischen Stockwerken:** Vertikal-Förderband/
  Schacht für Stückgut, Lastenaufzug für Paletten-/Stapler-Verkehr,
  Rohrleitungs-Steigleitung für Flüssigkeiten – jeweils einfache
  Erweiterungen der bestehenden Förderband-/Rohrleitungs-/Palettensysteme,
  kein komplett neues Konzept.
- Praktischer Nutzen: mehr Produktionsfläche, ohne mehr Grundstücksfläche
  kaufen zu müssen – zusätzliches Optimierungs-Element für fortgeschrittene
  Fabriken, aber kein Zwang (eine einstöckige Fabrik bleibt jederzeit
  vollwertig spielbar).
- Ein oberstes Stockwerk kann auch **rein kosmetisch** sein (Büro,
  Kontrollraum, Pausenraum mit Blick auf die Halle, siehe Grafik-&-
  Aussehen-Abschnitt) – ohne Produktionslogik, nur Deko/Atmosphäre.

### Docks & Fahrzeuge
Lkw/Zug docken an, laden über eine Wartezeit aus, fahren wieder ab.
Dock-Anzahl begrenzt Durchsatz an der Fabrikgrenze – zu wenige Docks →
Warteschlange. Bewusster, lösbarer Engpass (mehr Docks bauen), kein
Strassen-Stau.

### Layout-Qualität beeinflusst echten Durchsatz
Weglänge, Kreuzungen, zu wenig Puffer senken echten Durchsatz gegenüber dem
theoretischen Maschinen-Maximum – echtes Optimierungs-Puzzle wie in
Factorio.

### Blueprint-System
Fertige Fabrik als Vorlage speicherbar, beliebig oft platzierbar. Platzierte
Kopien sind danach unabhängig editierbar (keine Live-Verknüpfung zur
Vorlage).

### Mehrstufige Produktionsketten über mehrere Fabriken
Output einer Fabrik wird Input einer anderen (z.B. Chip-Fabrik → PC-Fabrik),
verbunden über Makro-Transport.

### Default-Entscheidungen (vormals offene Fragen)
- Fabrikgrundstücke: feste Standardgrössen zur Auswahl (Klein 10×10,
  Mittel 20×20, Gross 30×30 Zellen), keine freie Form.
- Maschinen-/Bandtypen-Freischaltung: an Meilensteine/Sektoren gekoppelt
  (siehe Spielablauf-Abschnitt), nicht an eine separate Tech-Baum-Struktur.

## Logistik & Transport

### Zwei Transport-Ebenen, zwei Grundeinheiten
- **Mikro-Ebene** (innerhalb Fabrik/Industriegebiet): Förderbänder,
  Rohrleitungen – Fluss in **einzelnen Stücken** (bzw. Litern/Minute in
  Rohrleitungen für Flüssigkeiten), siehe Fabrik-Innenleben-Abschnitt.
- **Makro-Ebene** (zwischen Standorten): Lastwagen, Flugzeuge, Züge –
  Fluss in **Paletten**. Ohne gebaute Infrastruktur (Strasse, Schiene,
  Flugroute) kein Transport möglich.

### Kapazität als Fluss, gemessen in Paletten
Jede Strecke hat eine maximale Durchsatzrate **in Paletten pro Zeiteinheit**
(z.B. Feldweg = 20 Paletten/Tag, Asphaltstrasse = 60 Paletten/Tag, Schiene
= 200 Paletten/Tag – Platzhalterwerte). Sichtbare Fahrzeuge sind eine
Visualisierung der Palettenrate, keine kollidierenden Einzel-Agenten.
Produziert eine Fabrik mehr Paletten als die Strecke trägt: Bottleneck
(Fabrik drosselt/staut), kein Verkehrsstau. Lösung ist Streckenausbau.
**Design-Ziel: Stau auf der Makro-Ebene soll praktisch nie vorkommen.**

### Standardeinheiten
- **Innerhalb der Fabrik:** Stücke pro Minute (feste Güter) bzw. Liter pro
  Minute (Flüssigkeiten in Rohrleitungen).
- **Makro-Transport (Lkw/Zug/Flugzeug, Strassen/Schienen/Flugrouten-
  Kapazität, Docks, Lagerhaus):** Paletten pro Minute – gleiche
  "pro Minute"-Konvention wie überall sonst im Spiel, nur in Paletten
  statt Stücken gezählt.
- Jedes Lkw/Zug/Flugzeug hat eine feste **Ladekapazität pro Fahrt in
  Paletten** (z.B. Lkw = 4 Paletten, Zugwaggon = 20 Paletten –
  Platzhalterwerte). In der UI wird daraus immer eine **Rate in
  Paletten/Minute** angezeigt (Kapazität ÷ Zykluszeit für Beladen, Fahrt,
  Entladen, Rückfahrt) – nicht nur die statische Kapazität pro Fahrt.
  Genau diese Rate ist es, die im Durchsatz-Abgleich (siehe unten) mit der
  Produktionsrate der Quelle verglichen wird.

### Flüssigkeits-Paletten (für Öl, Benzin, Milch usw.)
- Flüssigkeiten laufen innerhalb der Fabrik durch Rohrleitungen (siehe
  Fabrik-Innenleben-Abschnitt), nicht als Stücke auf Bändern.
- Für den Makro-Transport gibt es einen **Flüssig-Palettierer**: wandelt
  den Rohrleitungs-Fluss in **Flüssigkeits-Paletten** (Tank-Container-
  Abstraktion) um, die wie normale Paletten auf Lkw/Zug/Flugzeug passen.
- Am Ziel wandelt ein **Flüssig-Entpacker** die Flüssigkeits-Palette
  zurück in Rohrleitungs-Fluss, der dann normal in die Fabrik einspeist.
- Gleiches Grundprinzip wie bei festen Gütern: Flüssigkeits-Paletten sind
  ebenfalls unendlich und kostenlos (siehe Lagersystem-Abschnitt),
  unterscheiden sich nur im Fassungsvermögen je nach Flüssigkeit.

### Durchsatz-Abgleich (Angebot vs. Fahrzeugkapazität)
Anzeige pro Ressourcenquelle: Fahrzeug-Palettenkapazität × Fahrten pro
Zeiteinheit (abhängig von Distanz) im Vergleich zur Paletten-Produktionsrate
der Quelle (Palettierer-Output) – zeigt direkt, wie viele Fahrzeuge nötig
sind.

### Globales Rastersystem für Infrastruktur
Strassen, Bahngleise, Flughäfen im selben globalen Raster wie die
Landparzellen – komplett custom vom Spieler gebaut, keine vorgefertigten
Gebäude.

### Automatischer Routenplaner (Kernfeature, Phase 2)
Spieler wählt zwei Fabriken → Spiel berechnet beste Route über das gesamte
Multi-Modal-Netzwerk + benötigte Fahrzeuganzahl (basierend auf
Palettenkapazität) und **baut/kauft diese automatisch** (Spieler bestätigt
und bezahlt).

### Fabrik-Infopanel
Klick auf Fabrik zeigt Input-Bedarf und Output – intern in Stücke/Minute
(bzw. Liter/Minute), an den Docks zusätzlich umgerechnet in Paletten/Minute.

### Fahrzeug-Infopanel (Lkw/Zug/Flugzeug anklicken)
- Jedes sichtbare Fahrzeug auf der Makro-Ebene ist anklickbar (nicht nur
  Gebäude) – zeigt: welches Produkt, wie viele Paletten geladen sind,
  Start-Fabrik, Ziel-Fabrik, aktueller Fortschritt/ETA.
- Wichtig fürs Spielgefühl: der Spieler soll dem Lkw beim Fahren auf der
  Karte sichtbar zusehen können (Bewegung entlang der Strasse, nicht
  teleportiert) – das Fahrzeug ist zwar "nur" eine Visualisierung der
  zugrunde liegenden Palettenrate (siehe Zoom/LOD-Kernprinzip), bewegt sich
  aber tatsächlich sichtbar über die Strecke, damit dieses Anklicken und
  Zuschauen überhaupt Sinn ergibt.

### Default-Entscheidungen (vormals offene Fragen)
- "Beste" Route = kürzeste Gesamtzeit (Standardkriterium, nicht Kosten).
- Spieler kann den automatisch vorgeschlagenen Plan vor Bestätigung manuell
  anpassen (keine reine Blackbox-Berechnung).
- Fehlt Infrastruktur für eine Route: Spiel zeigt, was fehlt, und bietet an,
  es automatisch mitzubauen (Kosten inklusive im Vorschlag).
- Verhältnis Raster zu realen Distanzen: relevant erst ab Phase 3 (echte
  Erdkarte), für Phase 0-2 auf Testregion ohne Belang.
- Ladekapazitäten pro Fahrzeugtyp (Lkw/Zug/Flugzeug) sind Platzhalterwerte,
  iterativ beim Playtesting angepasst.

## Lagersystem

### Zwei Lagerstufen, beide selbst gebaut
Kleiner Puffer in der Fabrik (Teil des Editors) + separat gebautes
Lagerhaus für grössere Mengen. Stapler müssen explizit zugewiesen werden,
die Ware zwischen Maschinen-Output, Lager und Lkw-Verladung bewegen.

### Das Lagerhaus ist eine eigene, selbst gebaute Anlage – kein Auto-Container
Ein Lagerhaus ist kein abstrakter Zahlen-Speicher, den man einfach "kauft".
Es wird im selben Edit-Modus wie eine Fabrik geplant und gebaut, mit
denselben Bausteinen (Raster, Docks, interne Transportwege) – und der
Spieler muss es aktiv dimensionieren, genau wie eine Fabrik:

1. **Entladestellen (Docks) am Wareneingang:** Wie viele Lkw/Züge
   gleichzeitig andocken und entladen können. Zu wenige Docks → Fahrzeuge
   stauen sich vor dem Lagerhaus (gleiches Bottleneck-Prinzip wie bei
   Fabrik-Docks, siehe Logistik-&-Transport-Abschnitt).
2. **Lagerflächen-Stellplätze:** Wie viele Paletten insgesamt gleichzeitig
   gelagert werden können. Muss zur tatsächlichen Produktionsrate der
   angeschlossenen Quelle(n) passen (z.B. Mine, Fabrik) – zu wenig Fläche
   → Rückstau bis zur Produktion (siehe "Volles Lager" unten).
3. **Stapler-Flotte:** Eigene, im Lagerhaus stationierte Gabelstapler, die
   Paletten (a) vom Entlade-Dock in die Lagerfläche bringen und (b) von der
   Lagerfläche zu den Verlade-Docks (z.B. zu wartenden Lkw) transportieren.
   Zu wenige Stapler → Paletten stauen sich an den Docks, obwohl noch
   Lagerplatz frei wäre – ein eigener, unabhängiger Engpass neben Fläche
   und Docks.

Alle drei Werte hängen zusammen und müssen gegeneinander abgewogen werden
– das ist bewusst dasselbe Planungs-Puzzle wie beim Fabrik-Layout, nur auf
Lagerlogistik übertragen: mehr Produktion verlangt mehr Fläche und/oder
mehr Docks und/oder mehr Stapler, aber der Spieler entscheidet selbst, wo
er die Kapazität aufbaut (z.B. lieber viel Fläche + wenig Stapler vs.
wenig Fläche + viele Stapler für schnellen Durchsatz).

### Kapazitäts-Infopanel fürs Lagerhaus
Wie beim Fabrik-Infopanel zeigt ein Klick auf das Lagerhaus einen direkten
Abgleich: aktuelle Zulieferrate (Paletten/Minute von allen angeschlossenen
Quellen) vs. Entlade-Dock-Durchsatz vs. freie Lagerfläche vs.
Stapler-Auslastung (%). Der Spieler sieht so sofort, welcher der drei
Werte gerade der limitierende Faktor ist, statt nur "Lager wird voll" ohne
Ursache zu sehen – konsistent mit dem Prinzip "kein Engpass ohne
Diagnosemöglichkeit" (siehe Design-Prinzip: Komplexität ohne Sackgassen).

### Stapler-Kurse: Spieler zeichnet Strecken, Fahrzeuge fahren "smart" darauf
Erweiterung des bereits im Fabrik-Innenleben-Abschnitt angelegten
Stapler-Kurse-Konzepts, jetzt für das Lagerhaus im Detail:

- Im Edit-Modus zeichnet der Spieler **Strecken** (Linien/Pfade) auf dem
  Lagerhausboden, auf denen sich Stapler bewegen dürfen – ähnlich wie
  Förderbänder oder Rohrleitungen platziert, aber als eigenes Netz getrennt
  vom Förderband-System. Strecken können sich verzweigen und kreuzen
  (z.B. ein Hauptweg vom Dock zur Lagerfläche, mit Abzweigungen zu
  einzelnen Regalreihen).
- Stapler fahren nicht auf starren Einzel-Wegpunkten wie einfache Kurse,
  sondern **bewegen sich frei entlang des vom Spieler gezeichneten
  Streckennetzes** und wählen selbstständig den kürzesten/sinnvollsten Weg
  zwischen Aufgabe (Palette abholen) und Ziel (Palette abliefern).
- **Kollisionsvermeidung:** Mehrere Stapler auf demselben Streckennetz
  fahren nicht ineinander – sie erkennen sich gegenseitig, weichen aus,
  warten an Kreuzungen/Engstellen, wenn nötig, und lassen sich nicht
  blockieren, ohne dass der Spieler manuell Ausweich-Routen einzeichnen
  muss. Dies ist eine Zwischenstufe zwischen dem einfachen
  Wegpunkt-Kurs-System (Spieler legt jede Bewegung exakt fest) und voll
  automatischem Pathfinding (Spieler zeichnet gar nichts): **der Spieler
  bestimmt, wo überhaupt gefahren werden darf, das "Wie genau" der
  Bewegung inklusive Ausweichen übernimmt die Simulation.**
- Gleiches Streckenprinzip gilt für alle vergleichbaren Kurzstrecken-
  Fahrzeuge im Spiel, nicht nur Lagerhaus-Stapler – insbesondere die
  standortinternen Fahrzeuge aus dem Mini-Fabrik-Prinzip (z.B.
  Werks-Lkw einer Mine zwischen Bagger und Lager, siehe "Universelles
  Prinzip: Jede Rohstoffgewinnung ist eine Mini-Fabrik"). Dort gilt exakt
  dieselbe Logik: Spieler zeichnet die Strecke vom Standort zum Lagerhaus,
  Fahrzeuge fahren smart und kollisionsfrei darauf.
- Zoom/LOD-Konsistenz: Wie überall gilt die zugrunde liegende Palettenrate
  als "Wahrheit" der Simulation; die sichtbaren, sich gegenseitig
  ausweichenden Stapler sind die Nahansichts-Visualisierung davon (siehe
  Zoom/LOD-System-Abschnitt). Bei geringem Zoom wird nur die Rate
  gerechnet, ohne einzelne Stapler zu simulieren.

### Beispiel: Mine → Lagerhaus, vollständig selbst geplant
Durchgehendes Beispiel, das alle Bausteine verbindet (siehe auch
"Universelles Prinzip: Jede Rohstoffgewinnung ist eine Mini-Fabrik"):

1. Spieler kauft/platziert einen **Bagger** an der Mine und weist ihn der
   Mine zu → Bagger fördert Erz mit fester Rate (Stück/Minute).
2. Spieler kauft **Werks-Lkw** (kleine, standortinterne Fahrzeuge,
   günstiger als Makro-Transport) für den Transport Mine → Lagerhaus und
   zeichnet die Strecke, auf der sie fahren.
3. Spieler baut das **Lagerhaus**: legt Lagerfläche (Palettenplätze),
   Entlade-Docks für die Werks-Lkw und Stapler-Kurse innerhalb des
   Lagerhauses fest.
4. Spieler kauft **Stapler** und weist sie dem Lagerhaus zu, damit sie
   ankommende Paletten vom Dock in die Lagerfläche bringen (und später von
   dort in wartende Makro-Lkw laden).
5. Über das Kapazitäts-Infopanel prüft der Spieler laufend, ob Bagger-
   Förderrate, Werks-Lkw-Kapazität, Lagerfläche, Entlade-Docks und
   Stapler-Anzahl zusammenpassen, und baut gezielt nach, wo der Engpass
   liegt.

### Palettenregale einzeln platzieren (Lagerfläche ist kein Auto-Wert)
Die Lagerfläche eines Lagerhauses ist keine abstrakte Zahl ("100
Palettenplätze"), sondern ergibt sich aus **einzeln platzierten
Palettenregalen**:
- Jedes **Regal** ist ein Bauobjekt wie eine Maschine: feste Grösse (z.B.
  1×3 Zellen), feste Kapazität (z.B. 8 Palettenplätze), frei im
  Lagerhaus-Raster platzierbar.
- **Regale nehmen beliebig gemischte Paletten auf** – keine feste
  Zuordnung "dieses Regal nur für Produkt X". Ein Stapler stellt einfach
  auf den nächsten freien Platz, egal welches Produkt.
- **Gänge zwischen den Regalreihen sind Pflicht**, damit Stapler
  überhaupt hindurchkommen – macht das Lagerhaus-Layout zu einem echten
  Planungs-Puzzle, genau wie das Fabrik-Layout mit Förderbändern: zu
  dicht gepackte Regalreihen bedeuten längere/blockierte Stapler-Wege und
  damit weniger echten Durchsatz, trotz theoretisch genug Kapazität.
- Die **Stapler-Kurse** (siehe oben) verlaufen konsequenterweise durch
  genau diese Gänge zwischen den Regalen – kein separates,
  loskoppeltes System.
- Das Kapazitäts-Infopanel zeigt dadurch einen konkreten Wert: "X von Y
  Regalplätzen belegt", nicht nur eine abstrakte Prozentzahl.
- Mögliche spätere Regal-Varianten (z.B. Hochregal mit mehr Kapazität pro
  Fläche) sind über das Skilltree- bzw. Level-System freischaltbar/
  verbesserbar (siehe eigene Skilltree- bzw. Maschinen-Abschnitte),
  bleiben aber optional für Phase 0.

### Paletten-System als Lager-Grundeinheit
Innerhalb der Fabrik bewegen sich Produkte als **einzelne Stücke** auf
Förderbändern (genau wie im Phase-0-Bauauftrag beschrieben) – Paletten
kommen erst am Übergang zu Lager/Transport ins Spiel:

- **Ausgang:** Maschine produziert einzelne Stücke → Förderband →
  **Palettierer** packt die Stücke zu Paletten → Paletten gehen ins
  Lager/zum Dock.
- **Eingang (bei einer anderen Fabrik):** ankommende Paletten am
  Eingangs-Dock → **Entpacker** löst die Palette wieder in einzelne Stücke
  auf → Förderband → weiter zu den Verarbeitungsmaschinen.
- Alle Paletten sind physisch gleich gross, aber die Kapazität pro Palette
  variiert je nach Produkt (kompakte Produkte wie Chips = hohe Stückzahl
  pro Palette, sperrige wie Öl = geringere Stückzahl).

### Paletten sind unendlich und kostenlos
Paletten selbst sind **keine begrenzte oder bezahlte Ressource** – sie
sind eine reine Container-Abstraktion für Lagerung/Transport, immer in
unbegrenzter Zahl verfügbar. Palettierer und Entpacker "verbrauchen" oder
"kosten" keine Paletten, sie wandeln nur zwischen Einzelstück- und
Paletten-Darstellung um. Kein Tracking von Palettenbestand nötig. Gilt
genauso für Flüssigkeits-Paletten.

### Flüssigkeits-Paletten
Flüssige Güter (Rohöl, Benzin/Diesel, Milch usw.) laufen innerhalb der
Fabrik durch Rohrleitungen statt Förderbändern. Für Lagerung/Makro-
Transport gibt es einen eigenen **Flüssig-Palettierer** (wandelt
Rohrleitungs-Fluss in Flüssigkeits-Paletten um) und einen **Flüssig-
Entpacker** (wandelt am Ziel zurück in Rohrleitungs-Fluss) – siehe
Logistik-&-Transport-Abschnitt für die volle Mechanik. Lagerhaus-
Palettenplätze gelten gleichermassen für feste und Flüssigkeits-Paletten.

### Volles Lager: harter Produktionsstopp + Händler-Notausgang
Ist Puffer/Lager voll, stoppt die Produktion. Ausweg: Verkauf an externe
Händler über ein Menü, direkt aus dem Lager.

### Default-Entscheidungen (vormals offene Fragen)
- Standard-Puffer: 10 Palettenplätze. Standard-Lagerhaus: 100 Palettenplätze
  (Platzhalterwerte, per Ausbaustufen erweiterbar).
- Stapler transportieren pro Fahrt einen Palettentyp (nicht gemischt).
- Lagerhaus hat eigene Docks, unabhängig von Fabrik-Docks (nutzbar als
  eigenständiges Verteilzentrum).
- Ein einzelner Stapler hat eine feste Kapazität (1 Palette pro Fahrt) und
  eine feste Geschwindigkeit – Durchsatz pro Stapler ergibt sich daraus wie
  bei anderen Fahrzeugen als Rate (Paletten/Minute), vergleichbar mit dem
  Kapazitäts-Konzept bei Lkw/Zug.
- Strecken für Stapler-Kurse sind Zwei-Wege-Strecken (keine erzwungene
  Einbahn-Richtung), Kollisionsvermeidung regelt Gegenverkehr automatisch;
  Einbahn-Strecken sind als spätere Optimierungsoption denkbar, aber kein
  Muss für Phase 0.
- Diese Stapler-Kurse-Mechanik (Strecke zeichnen, Fahrzeuge fahren smart
  und kollisionsfrei darauf) gilt einheitlich für Lagerhaus-Stapler UND
  alle standortinternen Mini-Fabrik-Fahrzeuge (Werks-Lkw an Minen,
  Feldern, Weiden usw.) – ein einziges wiederverwendetes System statt
  mehrerer separater Lösungen.

## Karte & Erkundung

### Kartenbasis: echte Erde (Landschaftsform, nicht fotoreal)
Nutzt echte geografische Daten für Küstenlinien/Höhenprofile als Basis für
stilisiertes Low-Poly-Terrain (siehe Grafik-Abschnitt) – kein fotorealer
Look, keine echten Städte/Strassen übernommen.

### Erkundung = Ressourcenfindung
Land ist sichtbar, Ressourcen-Vorkommen sind unbekannt bis gefunden. Scouts
suchen gezielt danach. Vorkommen an feste, plausible Orte gebunden (Eisen
im Gebirge etc.).

### Ressourcen: unendlich, aber ratenbegrenzt
Vorkommen erschöpfen sich nicht, haben aber eine maximale Förderrate je nach
Qualität.

### Landbesitz: Raster-basiertes Kaufsystem
Karte in Parzellen unterteilt, Land muss gekauft werden vor dem Bauen.

### Default-Entscheidungen (vormals offene Fragen)
- Geld für Landkauf kommt aus Verkaufserlösen (Städte + Händler, siehe
  Wirtschaft-Abschnitt) – keine separate Einnahmequelle nötig.
- Eine Standard-Fabrik (mittlere Grösse) passt auf eine Parzelle, grosse
  Fabriken brauchen mehrere zusammenhängende Parzellen.
- Landpreise steigen mit Nähe zu bekannten Ressourcen-Vorkommen und zu
  bestehenden Städten.
- Scouts werden manuell losgeschickt (Zielpunkt/Gebiet anklicken), kein
  Autopatrouille in Phase 0-2.

## Wirtschaft & Währung

### Einnahmequellen: Städte als Hauptmarkt + Händler als zweiter Kanal
Städte sind der primäre Absatzweg (Lieferung = Verkauf, kein separater
Klick). Externe Händler als zweiter, planbarer Kanal über ein Menü direkt
aus dem Lager.

### Preise: fix, nicht dynamisch
Jedes Produkt hat einen festen Verkaufspreis.

### Laufende Kosten
Löhne, Gebäude-Unterhalt, Infrastruktur-Wartung laufen kontinuierlich.
Ungenutzte/ineffiziente Fabriken kosten weiterhin Geld.

### Default-Entscheidungen (vormals offene Fragen)
- Bevölkerungs-Konsum erzeugt **keine** separate Einnahme – Einnahmen kommen
  ausschliesslich aus Stadt-Lieferungen und Händlerverkauf. Lohn ist reine
  Kostenseite.
- Löhne skalieren mit Anzahl beschäftigter Arbeiter (aus Fabrik-
  Personalbedarf), keine Qualifikationsstufen in Phase 0-2.
- Kein hartes Bankrott-Fail-State: bei negativem Kontostand laufen Schulden
  mit Zins, Produktion läuft weiter, aber keine neuen Käufe möglich, bis
  wieder positiv – passt zum verzeihenden Grundgefühl (siehe Balancing).
- Händler-Verkaufspreis = 80% des Stadt-Preises (Platzhalterwert).
- Exportpreise pro Produkt: Platzhalter-Startwerte, iterativ beim Playtesting
  angepasst (das bleibt bewusst eine laufende Aufgabe, kein Vorab-Entscheid).

## Investitionen & Kapitalmarkt (Ergänzung zur Produktionswirtschaft)
Passives Kapital-Arbeiten als zweite Säule neben der eigentlichen
Fabrikproduktion – bewusst **kein eigenständiges City-Building-Feature**,
sondern reine Finanzmechanik, die den Fabrik-&-Wirtschafts-Fokus des
Spiels ergänzt, nicht verwässert.

### Aktien & Beteiligungen
- **Aktien anderer (NPC-)Firmen** kaufen/verkaufen: Kurs hängt von deren
  simulierter Wirtschaftsleistung ab, Dividenden/Kursgewinne als passives
  Einkommen, ohne selbst zu produzieren.
- **Eigene Firma an die Börse bringen** (spätere Ausbaustufe): Kapital von
  aussen einsammeln für grosse Expansionen, gegen Gewinnbeteiligung/
  Kontrollverlust.
- **Beteiligung an fremden Fabriken/Minen** (auch anderer Spieler im
  Konkurrenz-Multiplayer, siehe Multiplayer-Abschnitt): investieren gegen
  Gewinnbeteiligung, ohne den Standort selbst zu verwalten.
- **Übernahmen/Fusionen:** genug Kapital → NPC-Firma komplett aufkaufen,
  wird Teil des eigenen Firmenimperiums (zusätzliche Fabriken/Standorte
  auf einen Schlag).

### Kredite, Anleihen & Absicherung
- **Kredite & Zinsen:** Bank finanziert grosse Investitionen (neue Fabrik,
  Lagerhaus, Rakete) gegen Zins, statt nur Barzahlung – echtes
  Risiko-/Rendite-Element, ergänzt das bestehende Schulden-mit-Zins-Modell
  aus dem Wirtschaft-Abschnitt.
- **Sichere Anlage (Staatsanleihen o.ä.):** risikoarme Parkmöglichkeit für
  überschüssiges Kapital mit kleinem, stetigem Ertrag – Gegenpol zu
  riskanteren Optionen.
- **Versicherungen:** gegen Produktionsausfälle (z.B. Feuer,
  Lieferkettenprobleme) versicherbar – laufende Kosten gegen
  Risikoabsicherung, passt zum "keine Sackgassen"-Prinzip.
- **Rohstoff-Terminmarkt:** auf zukünftige Rohstoffpreise spekulieren
  (z.B. Öl-Future kaufen), bevor Nachfrage-Schwankungen eintreffen –
  direkt verzahnt mit dem Marktportal (siehe Städte-&-Nachfrage-Abschnitt).

### Passives Immobilien-Investment (kein aktives Bauen)
- Der Spieler **baut keine Wohnsiedlungen selbst** – das bleibt bewusst
  ausserhalb des Spiel-Fokus.
- Stattdessen: **Anteile an/Finanzierung eines Wohnprojekts**, das ein NPC
  baut/betreibt, gegen passive Miet-/Verkaufserlöse als weitere
  Einnahmequelle.
- **Grundstücks-Spekulation:** Land in wirtschaftlich wachsenden Regionen
  früh kaufen, später mit Wertsteigerung weiterverkaufen – rein
  finanzielle Mechanik, kein Bauen nötig.

### Default-Entscheidungen (vormals offene Fragen)
- Alle Investment-Mechaniken sind optional – ein Spieler kann sich rein
  auf Produktion konzentrieren, rein auf Finanzen, oder mischen (siehe
  Design-Prinzip: Komplexität ohne Sackgassen).
- Konkrete Zinssätze/Kursverhalten/Renditen: Platzhalterwerte, iterativ
  beim Playtesting angepasst, wie alle anderen Wirtschaftszahlen.

## Städte & Nachfrage

### Automatisches Entstehen
Sobald Land gekauft und Fabriken gebaut sind, entstehen in der Nähe
automatisch Städte – angezogen von wirtschaftlicher Aktivität.

### Nachfrage-Mechanik: laufender Bedarf + Sonderaufträge
Laufender Grundbedarf (z.B. Nahrung) als Basis-Einnahmequelle, plus
gelegentliche Sonderaufträge mit Bonus-Bezahlung ("Stadt X braucht 100 Stk.
Käse").

### Lieferung = Verkauf
Ware zur Stadt transportieren löst automatisch Verkauf/Bezahlung aus.

### Städte wachsen mit guter Versorgung
Gut versorgte Städte wachsen (mehr Einwohner, mehr Bedarf) – sich selbst
verstärkender Kreislauf.

### Marktportal: Nachfrage-Übersicht (eigenes Menü)
Zentraler Bildschirm, der zeigt, welche Produkte gerade gefragt sind und
wo – damit der Spieler gezielt entscheiden kann, was als Nächstes
produziert wird, statt es selbst auf der Karte zusammenzusuchen:
- **Liste nach Nachfrage sortiert:** Produkt, aktuelle Gesamtnachfrage
  (laufender Bedarf + offene Sonderaufträge), Preis, Deckungsgrad
  ("du deckst 0%/50%/120% der Nachfrage").
- **Karten-Heatmap-Overlay:** wo Nachfrage nach einem ausgewählten
  Produkt gerade hoch ist – hilft bei der Standortwahl neuer Fabriken.
- **Lücken-Filter:** nur Produkte anzeigen, die aktuell niemand oder zu
  wenig beliefert.
- **Alle offenen Sonderaufträge zentral gesammelt**, mit Restlaufzeit und
  Bonus-Betrag, statt einzeln pro Stadt nachsehen zu müssen.
- **Trend-Pfeile** (steigend/fallend/stabil) pro Produkt.
- Bei Produktfamilien (z.B. Auto-Varianten) zeigt das Portal Nachfrage
  **pro konkreter Variante**, nicht nur der Oberkategorie.
- Klick auf eine Nachfrage-Zeile springt direkt zur Kartenposition bzw.
  öffnet den Fabrik-Planungsmodus dort.
- **Wichtig: reines Diagnose-/Informations-Tool, kein Auto-Planer.** Das
  Portal zeigt Nachfrage und Lücken, schlägt aber nicht vor, was konkret
  gebaut werden soll – Planung und Bauentscheidung bleiben vollständig
  beim Spieler (gleiches Prinzip wie bei der Bottleneck-Anzeige, siehe
  Hilfs-Tools-Abschnitt).

### Default-Entscheidungen (vormals offene Fragen)
- Neue Stadt entsteht, sobald die wirtschaftliche Aktivität in einem
  Umkreis um eine Fabrik einen Schwellwert überschreitet (z.B. kumulierte
  Produktionsrate in der Nähe).
- Städte liefern Arbeitskräfte für nahe Fabriken (Pendler-Mechanik) – das
  schliesst den Kreis zwischen Bevölkerung und Produktion.
- Nichterfüllung von Sonderaufträgen: Auftrag läuft einfach ab, keine
  Strafe, nur verpasster Bonus (verzeihendes Grundgefühl).
- Grundbedarf skaliert linear proportional zur Einwohnerzahl, keine
  Stadtentwicklungsstufen in Phase 0-2.

## Produktliste (Weltmarkt-Produkte)
Realistisch/modernes Setting, mehrere parallele Branchen. Umfangreiche
Liste als solide Basis für den vollständigen Fabrik-Modus (Phase 0) –
weiterhin erweiterbar, aber schon breit genug für echte Komplexität.

## Produktfamilien & Varianten-System (Weg zu tausenden Produkten)
Statt für jedes Produkt eine komplett eigene, einzigartige Kette von Hand
zu bauen, gibt es **Produktfamilien**: eine Basis-Rezeptstruktur mit
austauschbaren Parametern, die kombinatorisch viele konkrete Endprodukte
erzeugt. Das ist auch der praktische Weg, um "datengetrieben statt hart
codiert" (siehe Phase-0-Bauauftrag) tatsächlich einzulösen – Varianten sind
Dateneinträge, kein zusätzlicher Code.

**Beispiel PKW-Familie:** Karosserietyp (Kompakt/Kombi/SUV/Sportwagen/Van)
× Antrieb (Verbrenner/Elektro/Hybrid) × Ausstattungsniveau (Basis/Komfort/
Premium) → 5 × 3 × 3 = 45 konkrete Auto-Varianten aus derselben
zugrundeliegenden Logik (gleiche Baugruppen wie Motor/Getriebe/Elektromotor,
nur unterschiedliche Mengen/Kombination).

**Dieses Prinzip lässt sich auf viele Sektoren anwenden:**
- **Fahrzeuge:** Karosserietyp × Antrieb × Ausstattung (s.o.)
- **Elektronik:** Gerätetyp (Smartphone/Tablet/Laptop/Smartwatch/
  Kopfhörer) × Ausstattungsstufe (Basis/Standard/Premium/Flaggschiff) –
  alle nutzen dieselben Baugruppen (Chip, RAM, Akku, Gehäuse) in
  unterschiedlicher Kombination/Menge
- **Kleidung:** Kleidungstyp (T-Shirt/Hose/Jacke/Schuhe/Anzug/Kleid) ×
  Material (Baumwolle/Wolle/synthetisch) × Stil
- **Möbel:** Möbeltyp (Tisch/Stuhl/Schrank/Bett/Sofa/Regal) × Material
  (Holz/Metall/Kunststoff)
- **Schmuck:** Schmucktyp (Ring/Kette/Ohrringe/Armband) × Material (Gold/
  Silber) × mit/ohne Edelstein
- **Lebensmittel:** viele Sorten (Käse-, Wurst-, Brotsorten) als natürliche
  Varianten bestehender Ketten
- **Kraftwerke:** Kohle-, Solar-, Wasserkraftwerk als weitere Varianten
  neben Kern-/Gaskraftwerk/Windkraftanlage
- **Schiffe:** Kreuzfahrtschiff, Tanker, Fährschiff, Containerschiff als
  Varianten des Frachtschiffs
- **Flugzeuge:** Passagierflugzeug, Frachtflugzeug, Privatjet als Varianten

**Wichtig: Nicht alles muss produziert werden.** Der grosse Katalog gibt
Auswahl/Vielfalt (z.B. für unterschiedliche Stadt-Nachfrage oder
Spielerfreiheit), ist aber kein Zwang – ein Spieler kann sich auf wenige
Ketten konzentrieren und trotzdem erfolgreich sein (passt zum Design-
Prinzip "Komplexität ohne Sackgassen").

### Sektor: Getränkeindustrie (neu, weiteres Beispiel für Varianten)
- **Rohstoffe:** Wasser (aus Wasserwirtschaft), Getreide (für Bier),
  Trauben (neu, via Weinberg), Zucker (neu, via Zuckerrohr/Zuckerrübe-
  Anbau)
- **Zwischenprodukte:** Malz (aus Getreide), Traubenmost
- **Endprodukte (Varianten-Familie "Getränke"):** Bier, Wein, Mineralwasser,
  Süssgetränke, Fruchtsaft – alle aus denselben paar Grundzutaten
  (Wasser, Zucker, Frucht-/Getreidebasis) mit unterschiedlicher
  Rezeptur

### Sektor: Bergbau & Energie
- **Rohstoffe:** Eisenerz, Kupererz, Kohle, Rohöl, Bauxit (Aluminium-Erz),
  Lithium-Erz, Seltene-Erden-Erz, Sand/Quarz, Kalkstein
- **Zwischenprodukte:** Eisen, Kupfer, Aluminium, Lithium (raffiniert),
  Seltene Erden (raffiniert), Silizium, Benzin/Diesel,
  Kunststoff-Granulat, Zement
- **Weiterverarbeitung:** Stahl (Eisen + Kohle), Kupferkabel,
  Aluminiumbleche, Lithium-Zellen, Glas (aus Sand), Beton (Zement)

### Sektor: Landwirtschaft
- **Rohstoffe:** Getreide, Milch, Gemüse, Naturkautschuk (Kautschukbaum)
- **Zwischenprodukte:** Mehl, Käse, Gummi (vulkanisierter Kautschuk)
- **Endprodukte:** Brot, verarbeitete Lebensmittel (primär für
  Stadt-Nachfrage), Reifen (Gummi + Stahlgürtel)

### Sektor: Elektronik
- **Rohstoffe:** Silizium, Kupfer, Seltene Erden, Lithium (aus Bergbau-
  Kette)
- **Zwischenprodukte:** Gereinigtes Silizium, Wafer, Computerchips,
  Platinen, Kondensatoren, Akkuzellen
- **Endprodukte:** Smartphones (siehe Referenzprodukt), PCs/
  Elektronikgeräte, Akkupacks

### Sektor: Fahrzeugbau
- **Inputs:** Stahl, Aluminiumbleche, Chips/Platinen, Kunststoffteile
  (geformt aus Kunststoff-Granulat), Glas, Reifen, Akkupacks
- **Endprodukte:** Auto (klassisch, einfachere Kette), Elektroauto (siehe
  Referenzprodukt, deutlich tiefere Kette)

### Sektor: Bauwesen & Energie-Infrastruktur
- **Zwischenprodukte:** Beton, Glasfaser (aus Sand + Kunststoff),
  Verbundwerkstoff (für Rotorblätter)
- **Endprodukte:** Windkraftanlage (siehe Referenzprodukt)

### Sektor: Chemie & Pharma (neu)
- **Rohstoffe:** Erdgas, Kalisalz, Schwefel, Heilpflanzen (via Bauernhof,
  siehe Abschnitt "Universelles Prinzip: Jede Rohstoffgewinnung ist eine Mini-Fabrik")
- **Zwischenprodukte:** Ammoniak, Schwefelsäure, Kunstdünger,
  Pflanzenextrakt, pharmazeutische Wirkstoffe (kombiniert aus
  Pflanzenextrakt + chemischen Vorstufen), Schutzlack (Rostschutz, für
  Schiffbau)
- **Endprodukte:** Medikamente, Düngemittel

### Sektor: Forstwirtschaft & Holzverarbeitung (neu)
- **Rohstoffe:** Holz (via Sägewerk + Holzfäller-Trupp, siehe Basis+
  Fahrzeug-Abschnitt)
- **Zwischenprodukte:** Schnittholz/Bretter, Zellstoff
- **Endprodukte:** Papier, Möbel

### Sektor: Textilindustrie (neu)
- **Rohstoffe:** Baumwolle, Wolle (Landwirtschaft/Tierhaltung), plus
  synthetische Fasern aus Kunststoff-Granulat
- **Zwischenprodukte:** Garn, Stoff
- **Endprodukte:** Kleidung

### Sektor: Fischerei (neu)
- **Rohstoffe:** Fisch (via Hafen + Fischkutter, siehe Abschnitt
  "Universelles Prinzip: Jede Rohstoffgewinnung ist eine Mini-Fabrik")
- **Endprodukte:** verarbeitete Meeresfrüchte

### Sektor: Edelmetalle & Luxusgüter (neu)
- **Rohstoffe:** Golderz, Silbererz, Rohdiamanten
- **Zwischenprodukte:** Gold, Silber, geschliffene Diamanten
- **Endprodukte:** Schmuck (Luxusgut), Feinkontakte (für High-End-
  Elektronik)

### Sektor: Energieerzeugung – weitere Infrastruktur (neu, ergänzt Windkraft)
- **Rohstoffe:** Uran-Erz, Erdgas (auch für Chemie genutzt)
- **Zwischenprodukte:** Angereichertes Uran
- **Endprodukte:** Kernkraftwerk, Gaskraftwerk

### Sektor: Genussmittel (neu)
- **Rohstoffe:** Kaffeebohnen, Kakao (Landwirtschaft-artig)
- **Zwischenprodukte:** Geröstete Kaffeebohnen, Kakaomasse
- **Endprodukte:** Kaffee, Schokolade

### Sektor: Schwerindustrie – Schiffe & Flugzeuge (neu, führt viele Sektoren zusammen)
- **Endprodukte:** Frachtschiff, Flugzeug (siehe Referenzprodukte)

### Sektor: Werkzeugbau & Metallverarbeitung (neu, generisch genutzt)
- **Zwischenprodukte:** Schrauben, Stahlbleche, Stahlrohre, Werkzeugstahl
- Diese Produkte werden breit als Zulieferer in vielen anderen Ketten
  gebraucht (Fahrzeugbau, Bauwesen, Schwerindustrie) statt nur für ein
  einzelnes Endprodukt

### Sektor: Bauwesen – Wohn- und Gewerbebau (neu)
- **Rohstoffe:** Ton (via Tongrube)
- **Zwischenprodukte:** Ziegel, Fliesen, Isoliermaterial
- **Endprodukte:** Fertighaus-Modul (relevant für Städtewachstum, siehe
  Städte-&-Nachfrage-Abschnitt – Städte könnten künftig Fertighaus-Module
  statt nur abstraktem "Wachstum" brauchen, Detail für spätere Iteration)

### Sektor: Wasserwirtschaft (neu)
- **Rohstoffe:** Rohwasser (via Wasserpumpe)
- **Endprodukte:** Trinkwasser (Grundbedarf für Städte, siehe Städte-&-
  Nachfrage-Abschnitt)

### Sektor: Optik & Präzisionstechnik (neu)
- **Zwischenprodukte:** Linsen (aus Glas)
- **Endprodukte:** Kamera, Brille

### Sektor: Verpackungsindustrie (neu)
- **Endprodukte:** Kunststoffverpackung, Kartonverpackung (aus Papier)

### Sektor: Fleischwirtschaft (neu)
- **Rohstoffe (Viehzucht):** Rinder, Pferde, Schweine, Hühner, Lämmer –
  je via eigener Zuchtanlage/Weide (Detail zur genauen Zucht-Mechanik
  später, nach dem Standort-Setup-Muster des universellen
  Rohstoffgewinnungs-Prinzips)
- **Zwischenprodukte:** Rindfleisch (Kuhfleisch), Pferdefleisch
  (Rossfleisch), Schweinefleisch, Hühnerfleisch, Lammfleisch – je über
  eine Schlachterei
- **Endprodukte:** Wurst, verarbeitete Fleischwaren (primär für
  Stadt-Nachfrage)

### Sektor: Raumfahrt (neu, finales Endprodukt: Rakete)
- **Neue Rohstoffe:** Titan-Erz
- **Neue Zwischenprodukte:** Titan, Titan-Legierung, Flüssigsauerstoff,
  Flüssigwasserstoff, Hitzeschutzkeramik
- **Endprodukt:** Rakete – das ultimative Endprodukt des Spiels,
  zusammengesetzt aus 10 eigenständig komplexen Teilen (siehe eigener
  Abschnitt bei den Referenzprodukten)

### Sektor: Kunststoffindustrie (neu)
Eigener Zweig statt nur Teil der Chemie: Erdöl-/Rohstoff-Basis → Granulat
→ Spritzguss-Bauteile. Wichtiger Zulieferer für sehr viele andere Sektoren
(Elektronik, Fahrzeuge, Möbel, Verpackung, Spielzeug).

### Sektor: Glasindustrie (neu)
Fensterglas, Flaschen, Displays – verbindet Bauwesen, Verpackung und
Elektronik.

### Sektor: Papier- & Zellstoffindustrie (neu)
Eigener Zweig statt Nebenprodukt der Forstwirtschaft: Holz → Zellstoff →
Papier/Karton – Basis für Verpackungsmaterial, Bücher, Druckerzeugnisse.

### Sektor: Kosmetik & Körperpflege (neu)
Nutzt Chemie-/Pharma-Zulieferketten, eigener Konsumgüter-Zweig (Seife,
Shampoo, Parfüm) für die Städte-Nachfrage.

### Sektor: Möbelindustrie (neu)
Kombiniert Holz, Textil und Metall zu komplexeren Konsum-Endprodukten
(Tisch, Stuhl, Schrank, Sofa) – gutes Beispiel für sektorübergreifende
Zulieferung, passend zum Produktfamilien-System (Möbeltyp × Material).

### Sektor: Haushaltsgeräte (neu)
Waschmaschine, Kühlschrank u.ä. – nutzt Elektronik- und
Metallverarbeitungs-Ketten, guter Kandidat für weitere
Referenz-Endprodukte mit Baugruppen-Tiefe.

### Sektor: Spielzeug- & Freizeitartikel (neu)
Einfacher Konsumgüter-Zweig, gut geeignet für frühe Städte-Nachfrage
(niedrigere Komplexität als die tiefen Referenzprodukte).

### Sektor: Halbleiterindustrie (neu, eigener Zweig statt Teil von Elektronik)
Eigene, tiefe Kette mit Reinraum-Anforderung: Silizium → Wafer → Chip.
Passt zum "Taschenrechner-Komplexität"-Anspruch und liefert die Chip-
Baugruppe für Smartphone/PC/Auto-Referenzprodukte.

### Sektor: Batteriefertigung (neu, eigener Zweig)
Lithium-/Kobalt-Abbau → Zellen → Akkupacks – eigene Kette statt einfach
"Batterie kaufen", wichtige Baugruppe fürs Elektroauto-Referenzprodukt.

### Sektor: Wasserstoffwirtschaft (neu)
Elektrolyse-Anlagen erzeugen Wasserstoff als Energieträger/Kraftstoff –
verbindet Energie- und Chemiesektor, spätere Ausbaustufe für
Energieerzeugung/Fahrzeuge.

### Sektor: Recycling-Industrie (neu)
Verarbeitet Abfall/Schrott (aus Städten oder Produktionsresten) zurück zu
Rohstoffen – eigener Kreislauf-Mechanismus, ergänzt die reguläre
Rohstoffgewinnung, ohne die Umwelt-/Nachhaltigkeits-Mechanik selbst
einzuführen (die bewusst nicht Teil des Spiels ist, siehe
Design-Prinzip-Abschnitt).

### Sektor: Telekommunikation (neu)
Kabel, Antennen, später Satelliten (Anschluss an den Raumfahrt-Sektor) –
als zusätzlicher Bedarf für Städte-Wachstum denkbar (spätere Ausbaustufe).

### Sektor: Bergbau-Sonderformen (neu)
Tiefsee-/Offshore-Abbau als exotische, teurere Rohstoffquelle für spätere
Progression – nutzt dasselbe Mini-Fabrik-Extraktionsprinzip
(Standort-Setup), nur mit spezielleren/teureren Maschinen.

### Prinzip: Sektoren verzahnen sich bewusst
Endprodukte höherer Stufen brauchen Zwischenprodukte aus mehreren Sektoren
gleichzeitig – das erzeugt die gewünschte Netzwerk-Komplexität statt nur
linearer Ketten.

## Referenz-Endprodukte mit tiefen Ketten (bewusst schwierig)
Diese Endprodukte sind absichtlich komplex – viele parallele
Zulieferzweige, die erst in der Endmontage zusammenlaufen. Sie dienen als
anspruchsvolle Bau-Herausforderungen für den vollständigen Fabrik-Modus
(Phase 0) und testen, ob der Editor auch bei grosser Komplexität noch gut
bedienbar bleibt.

### Prinzip: Baugruppen statt Flach-Montage
Statt dass alle Zulieferteile direkt in einer einzigen Endmontage-Maschine
zusammenlaufen, gibt es zwischengeschaltete **Baugruppen** (Sub-Assemblies)
– z.B. wird erst ein kompletter Motor gebaut, bevor der Motor als *ein*
Teil in die Auto-Endmontage geht. Das erhöht die Rechentiefe bewusst (echte
Taschenrechner-Komplexität: wie viele Motoren pro Minute, wie viele
Rohstoffe braucht das wiederum) und macht grosse Fabriken realistischer
strukturiert, wie in echten Zulieferketten.

### 1. Elektroauto (7 parallele Zulieferzweige, inkl. Baugruppe Elektromotor)
- **Karosserie:** Eisenerz → Eisen → Stahl; zusätzlich Bauxit → Aluminium →
  Aluminiumbleche
- **Fenster:** Sand → Glas
- **Reifen:** Naturkautschuk → Gummi (+ Stahlgürtel aus der Stahl-Kette) →
  Reifen
- **Elektromotor (Baugruppe):** Kupfererz → Kupfer → Kupferkabel +
  Seltene-Erden-Erz → Seltene Erden (Magnetkomponenten) + Stahl →
  Elektromotor
- **Steuerelektronik:** Sand → Silizium → gereinigtes Silizium → Wafer →
  Chip → Platine (Steuereinheit)
- **Akku:** Lithium-Erz → Lithium → Lithium-Zellen → Akkupack
- **Kunststoffteile:** Rohöl → Kunststoff-Granulat → geformte Kunststoffteile
- **Endmontage:** alle 7 Zweige (inkl. der fertigen Elektromotor-Baugruppe)
  laufen in einer Montagefabrik zusammen → Elektroauto

### 2. Auto (klassisch, mit Verbrennungsmotor – 6 Zweige inkl. Motor & Getriebe)
- **Karosserie:** Eisenerz → Eisen → Stahl
- **Fenster:** Sand → Glas
- **Reifen:** Naturkautschuk → Gummi → Reifen
- **Motor (Baugruppe):** Stahl + Aluminiumbleche + Kupferkabel → Motor
- **Getriebe (Baugruppe):** Stahl + Aluminiumbleche → Getriebe
- **Kunststoffteile:** Rohöl → Kunststoff-Granulat → Kunststoffteile
- **Endmontage:** Motor + Getriebe + Karosserieteile + Fenster + Reifen +
  Kunststoffteile → Auto

### 3. Smartphone (kompakt, aber vielschichtig – 6 Zulieferzweige, inkl. Baugruppen)
- Sand → Silizium → gereinigtes Silizium → Wafer → Prozessor-Chip
- Wafer + Kupfer → **RAM-Speicher (Baugruppe)**
- Kupfererz → Kupfer → Kupferkabel → **Netzteil (Baugruppe, + Kunststoffteile)**
- Seltene-Erden-Erz → Seltene Erden → Spezialkomponenten (Display/Sensoren)
- Lithium-Erz → Lithium → Lithium-Zellen → Mini-Akku
- Aluminiumbleche/Kunststoffteile → **Gehäuse (Baugruppe)**
- Sand → Glas → Display-Glas
- **Endmontage:** Prozessor-Chip + RAM-Speicher + Netzteil + Gehäuse +
  Spezialkomponenten + Mini-Akku + Display-Glas → Smartphone

### 3b. PC (analog zum Smartphone, eigenes Endprodukt)
- Nutzt dieselben Baugruppen wie das Smartphone (Prozessor-Chip,
  RAM-Speicher, Netzteil, Gehäuse) – nur das Gehäuse ist grösser/aus
  anderem Material (mehr Stahl/Aluminium statt Kunststoff) und es kommt
  keine Akku-Baugruppe dazu.
- **Endmontage:** Prozessor-Chip + RAM-Speicher + Netzteil + Gehäuse
  (PC-Variante) + Platine → PC

### 4. Windkraftanlage (Schwerindustrie + Verbundwerkstoffe, 5 Zweige)
- Eisenerz → Eisen → Stahl → Turm-Segmente
- Kalkstein → Zement → Beton (Fundament)
- Rohöl → Kunststoff-Granulat, plus Sand → Glasfaser → Verbundwerkstoff →
  Rotorblätter
- Kupfererz → Kupfer → Kupferkabel (Generatorwicklung)
- Seltene-Erden-Erz → Seltene Erden → Magnetkomponenten (Generator)
- **Endmontage:** 5 Zulieferketten → Windkraftanlage

### 5. Flugzeug (tiefste Kette bisher, 7 parallele Zulieferzweige)
- **Rumpf/Flügel:** Bauxit → Aluminium → Aluminiumbleche
- **Fahrwerk:** Eisenerz → Eisen → Stahl
- **Avionik/Steuerelektronik:** Sand → Silizium → gereinigtes Silizium →
  Wafer → Chip + Kupfer → Computerchip → Platine
- **Verkabelung:** Kupfererz → Kupfer → Kupferkabel
- **Fenster/Cockpit:** Sand → Glas
- **Innenausstattung (Sitze):** Baumwolle/Wolle → Garn → Stoff, plus
  Rohöl → Kunststoff-Granulat → Kunststoffteile
- **Treibstoffsystem:** Rohöl → Benzin/Diesel (bzw. Kerosin-Variante)
- **Endmontage:** alle 7 Zweige laufen in einer Montagefabrik zusammen →
  Flugzeug

### 6. Frachtschiff (Schwerindustrie, Stahl-dominiert, 5 Zweige)
- **Rumpf (dominant):** Eisenerz → Eisen → Stahl (grosse Menge)
- **Korrosionsschutz:** Erdgas/Schwefel → Chemikalien → Schutzlack
- **Motor/Antrieb:** Stahl + Benzin/Diesel (Treibstoffsystem)
- **Navigation/Elektronik:** Silizium-Kette → Computerchip → Platine
- **Elektrik:** Kupfererz → Kupfer → Kupferkabel
- **Brücke/Fenster:** Sand → Glas
- **Endmontage:** 5-6 Zulieferketten → Frachtschiff

## Finales Endprodukt: Rakete (10 komplexe Teile)
Die Rakete ist das **ultimative Endziel** des Spiels – eine Stufe über den
sieben Referenzprodukten oben angesiedelt. Jedes der 10 Teile ist selbst
eine komplexe Baugruppe mit eigener mehrstufiger Zulieferkette, nicht nur
ein einfaches Zwischenprodukt. Erst wenn alle 10 Teile fertig produziert
und zur Endmontage zusammengeführt wurden, entsteht die Rakete.

1. **Haupttriebwerk:** Titan-Erz → Titan → Titan-Legierung; kombiniert mit
   Stahl, Kupferkabel und einer Steuerungs-Platine
2. **Treibstofftank:** Titan-Legierung + Aluminiumbleche, ausgelegt für
   Flüssigwasserstoff
3. **Oxidatortank:** Titan-Legierung + Aluminiumbleche, ausgelegt für
   Flüssigsauerstoff (separat vom Treibstofftank, wie bei echten Raketen)
4. **Rumpfsegment:** Titan-Legierung + Aluminiumbleche + Stahl
5. **Hitzeschild:** Hitzeschutzkeramik + Verbundwerkstoff (aus der
   Glasfaser-Kette)
6. **Bordcomputer:** Computerchip + RAM-Speicher + Platine
7. **Navigationssystem:** Spezialkomponenten (Sensoren, aus Seltenen
   Erden) + Computerchip + Platine
8. **Solarpanel-Modul:** Silizium/gereinigtes Silizium + Kupferkabel +
   Aluminiumbleche
9. **Kommunikationsantenne:** Kupferkabel + Aluminiumbleche + Computerchip
10. **Kommandokapsel:** Titan-Legierung + Hitzeschutzkeramik + Glas +
    Stoff (Sitze) + eigene Elektronik-Baugruppe

**Endmontage:** alle 10 Teile laufen in einer finalen Montagefabrik
zusammen → Rakete. Maschinen/genaue Rezepte für die neuen Rohstoffe
(Titan, Flüssigsauerstoff/-wasserstoff, Hitzeschutzkeramik) und die 10
Teile selbst werden im nächsten Schritt festgelegt, sobald die Produktliste
fertig ist.

### Default-Entscheidungen (vormals offene Fragen)
- Kein Treibstoffverbrauch für Fahrzeuge/Fabriken in Phase 0-2
  (vereinfachend), denkbare spätere Ausbaustufe.
- Diese Liste ist bereits umfangreich genug für den vollständigen
  Fabrik-Modus (Phase 0); weitere Produkte/Sektoren können iterativ
  während der Entwicklung ergänzt werden, ohne die Grundstruktur zu ändern.

## Maschinen
Leiten sich direkt aus der Produktliste ab – jeder Produktionsschritt
braucht mindestens einen Maschinentyp. Die vollständige, verbindliche
Liste aller Maschinen mit ihren genauen Rezepten steht im Abschnitt
**"Vollständige Rezeptliste (kanonisch)"** weiter unten – dort sind alle
Rohstoff-, Verarbeitungs- und Endmontage-Maschinen aus allen Sektoren
(Bergbau/Energie, Landwirtschaft, Elektronik, Fahrzeugbau, Bauwesen,
Chemie/Pharma, Forstwirtschaft, Textil, Fischerei, Edelmetalle,
Energieerzeugung, Genussmittel, Schwerindustrie) einzeln aufgeführt.

### Grobe Kategorien
- **Förder-/Extraktionsmaschinen:** Erzbagger, Bohranlagen, Steinbruch,
  sowie die Standort-Setups (Minen, Bauernhöfe, Viehhöfe, Sägewerk, Hafen)
- **Verarbeitungsmaschinen:** ein bis vier Veredelungsstufen pro
  Rohstoffkette, je nach Sektor (z.B. Erz → Metall → Legierung →
  Bauteil)
- **Endmontage-Maschinen:** Montagebänder/Kraftwerk-Montage, die mehrere
  Zulieferzweige zu einem Endprodukt zusammenführen (siehe
  Referenz-Endprodukte-Abschnitt)

### Ausbaustufen (Upgrades)
Jeder Maschinentyp hat mehrere Stufen (z.B. Hochofen I/II/III) mit
steigender Geschwindigkeit/Effizienz.

### Generische Infrastruktur (kein Produktionsschritt, aber Teil des Editors)
Förderband, Rohrleitung, Palettierer, Entpacker, Flüssig-Palettierer,
Flüssig-Entpacker.

### Default-Entscheidungen (vormals offene Fragen)
- Maschinen-Upgrades sind an Meilensteine gekoppelt (siehe Spielablauf),
  nicht an einen separaten linearen Tech-Baum.
- Unterschiedliche Maschinen dürfen unterschiedliche Rastergrössen haben
  (z.B. 1×1 bis 3×2 Zellen) – macht Layout-Planung interessanter.
- Genaue Werte pro Maschine/Stufe: Platzhalter-Startwerte, iterativ beim
  Playtesting angepasst.

## Skilltree: Maschinen verbessern
Klare Trennung von zwei unterschiedlichen Fortschritts-Systemen:
- **Level-System (bereits bestehend):** bestimmt, **was** der Spieler
  bauen darf – neue Maschinentypen/Sektoren (z.B. Pharma) bis hin zur
  Rakete am Ende, gekoppelt an Meilensteine (siehe Spielablauf-Abschnitt).
- **Skilltree (neu):** bestimmt, **wie gut** das, was bereits gebaut
  werden darf, performt – Geschwindigkeit/Kapazität/Effizienz bestehender
  Maschinen, Fahrzeuge und Stapler.

### Skillpunkte aus Level-Aufstieg
Jeder Level-Aufstieg (aus dem bestehenden Fortschritts-System) gibt einen
Skillpunkt, grössere Meilensteine (z.B. erste Rakete gebaut) geben
Bonus-Punkte. Skillpunkte sind frei auf alle Zweige verteilbar.

### Struktur: ein Zweig pro Maschinen-Kategorie
Statt eines Einzelbaums pro Maschinentyp (unpraktisch bei hunderten
Maschinen) gibt es **einen Skill-Zweig pro Maschinen-Kategorie** (z.B.
Förder-/Extraktionsmaschinen, Verarbeitungsmaschinen Metall,
Chemieanlagen, Montagebänder, Kraftwerke, Fahrzeuge/Transport, Stapler) –
ein Punkt in "Extraktion" verbessert z.B. alle Bagger gleichzeitig.
Zusätzlich sind **maschinenspezifische Einzel-Skills** für besonders
wichtige/teure Maschinen möglich (Hochofen, Montageband, Bagger, Lkw) als
tiefere Spezialisierung innerhalb des Kategorie-Zweigs.

### Skillbare Stats
- **Geschwindigkeit** (Durchsatz/Minute höher).
- **Kapazität** (Lkw/Zug: mehr Paletten pro Fahrt; Lagerhaus/Regal: mehr
  Palettenplätze; Maschine: grösserer interner Puffer).
- **Effizienz** (weniger Rohstoff-/Energieverbrauch pro Output-Einheit).
- **Baukosten/Bauzeit** (günstiger/schneller bauen).
- **Fahrzeug-spezifisch** (Stapler/Lkw/Traktor usw.): schnellere Fahrt,
  schnellere Beladezeit.

### Aufbau innerhalb eines Zweigs
Jeder Stat ist eine eigene kleine Leiter mit mehreren Stufen (z.B.
Geschwindigkeit I-V, je +5%) statt ein einziger Skillpunkt-Pool – klar
sichtbar, was investiert ist und was der nächste Punkt bringt. Manche
höheren Stufen setzen eine andere Stufe voraus (z.B. "Kapazität IV" erst
ab "Geschwindigkeit II"), erzeugt einen echten Baum statt nur
Einzelleisten.

### Darstellung
Übersichtskarte über alle Kategorien mit Fortschrittsbalken; Klick öffnet
die Detailansicht einer Kategorie (gleiches Drill-down-Prinzip wie die
Dashboards, siehe Hilfs-Tools- und GUI-Design-Abschnitt). Verbesserungen
sind direkt im mehrseitigen Infopanel jeder betroffenen Maschine/jedes
Fahrzeugs sichtbar (siehe Hilfs-Tools-Abschnitt: "Technische Daten"-Seite
zeigt, welche Skilltree-Boni gerade wirken).

### Default-Entscheidungen (vormals offene Fragen)
- Konkrete Werte pro Stufe: Platzhalter, iterativ beim Playtesting
  angepasst.
- Respec (Skillpunkte zurücksetzen): denkbar gegen Geld, keine
  Vorab-Festlegung nötig für Phase 0.

## Hilfs-Tools (Überblick behalten)

### Universelle Klick-Überwachung ("wirklich alles ist inspizierbar")
Jedes bewegte oder stehende Element im Spiel ist anklickbar und zeigt
Live-Daten – gleiches Prinzip wie die Tooltips (siehe GUI-Design-
Abschnitt), aber als vertiefte Detail-Ansicht statt nur Hover-Tooltip.
**Keine Ausnahmen:** jedes sichtbare Objekt im Spiel hat eine Zahl/Rate
dahinter (Zoom/LOD-Kernprinzip) → jedes sichtbare Objekt ist klickbar, um
genau diese Zahl zu sehen. Konkret unter anderem:
- **Lkw/Zug/Flugzeug (auch Traktor/Mähdrescher/Holzfäller-Trupp/
  Fischkutter):** aktuelle Ladung (was, wie viel), Start- und Zielort,
  Fortschritt der aktuellen Fahrt, nächste geplante Fahrt.
- **Maschinen:** aktueller Durchsatz vs. theoretisches Maximum, Input-/
  Output-Puffer-Stand, Status (läuft/gestoppt/wartet auf Rohstoff).
- **Personen** (sobald im LOD-System sichtbar): Rolle, aktuelle Tätigkeit,
  welcher Maschine/Aufgabe zugewiesen.
- **Förderband-Segmente, Rohrleitungen, Palettierer/Entpacker:** aktueller
  Durchsatz an genau dieser Stelle.
- **Docks:** Warteschlange, aktueller Status (be-/entladen/frei).
- **Lagerhaus-Regale:** Belegung (wie viele Plätze frei/belegt).
- **Stapler-Kurse/Strecken:** aktuelle Auslastung, wie viele Fahrzeuge
  gerade unterwegs sind.
- **Stromleitungen:** aktuell durchfliessende Last.
- Konsistent mit dem Zoom/LOD-Kernprinzip: die angezeigten Daten kommen
  immer aus der zugrunde liegenden Zahlen-Simulation, das sichtbare
  Objekt ist nur die Visualisierung davon.

### Mehrseitige Infopanels
Bei genug Inhalt öffnet ein Klick kein einzeiliges Tooltip, sondern ein
vollwertiges Infopanel mit mehreren Seiten/Tabs (Fahrzeuge, Maschinen,
Stapler, Lagerhaus-Regale, Docks, Kraftwerke – überall dieselbe Struktur,
nur mit objektspezifischem Inhalt gefüllt):
- **Seite 1 – Status jetzt:** aktuelle Fahrt/Aufgabe, Ladung, Ziel,
  Fortschritt/ETA, Geschwindigkeit.
- **Seite 2 – Verlauf/Statistik:** Liniendiagramm der Auslastung/Fahrten
  über Zeit, Gesamtmenge transportiert/produziert, Durchschnittswerte.
- **Seite 3 – Technische Daten/Ausbaustufe:** Kapazität, Geschwindigkeit,
  welche Skilltree-Boni gerade wirken (siehe Skilltree-Abschnitt),
  Bau-/Unterhaltskosten.

### Fabriken als benannte Einheiten
Jede Fabrik (und jeder andere komplexe Standort: Lagerhaus, Mine,
Raketenkomplex usw.) bekommt automatisch einen Standardnamen,
**umbenennbar** durch den Spieler. Überall wo eine Fabrik referenziert
wird (Fahrzeug-Infopanel, Marktportal, Finanz-Dashboard, Bottleneck-
Übersicht) erscheint der Name statt nur einer Position/ID. Eine zentrale
**Standort-Liste** (Name + Mini-Status-Ampel je Zeile) erlaubt direkten
Sprung zu jedem Standort.

### Kontext-Mini-Anzeige & Sprung-Buttons (Spielfluss ohne Menü-Stress)
- Solange man in einer Fabrik-/Standort-Ansicht ist, zeigt ein kleines,
  immer sichtbares Feld (Bildschirmecke) den Namen sowie die wichtigsten
  Zahlen (Durchsatz, Auslastung, aktuelle Warnung) – ohne dass ein
  grosses Dashboard extra geöffnet werden muss.
- In den globalen Dashboards (Finanzen, Marktportal, Bottleneck-
  Übersicht) springt ein **"Zur Fabrik"-Button** direkt zum betroffenen
  Standort, statt selbst auf der Karte suchen zu müssen.
- Umgekehrt: aus der Standort-Ansicht heraus ein Shortcut zurück zum
  jeweils relevanten Dashboard.

### Fabrik-eigene Statistiken
Jede Fabrik hat ein eigenes Statistik-Panel (erweitert das bereits im
Fabrik-Innenleben-Abschnitt beschriebene Stats-Panel): Gesamtdurchsatz,
Auslastung über Zeit (Verlauf, nicht nur Momentaufnahme), Engpass-
Historie, laufende Kosten dieser einen Fabrik.

### Globales Statistik-Menü (Finanzen, Produktion, mehr)
Ein separates Menü (nicht an eine einzelne Fabrik gebunden), **umfassend,
aber clean** – Grundsatz: Übersicht zeigt nur die wichtigsten
Kennzahlen, Details erst per Drill-down (Klick):
- **Übersicht (Startansicht):** Gesamtvermögen, Cashflow/Minute,
  Netto-Gewinn-Trend als kleiner Graph, Kredit-Auslastung, aktuelle
  Warnhinweise – nur was eine Entscheidung erfordern könnte.
- **Produktion:** Einnahmen/Kosten pro Fabrik/Standort, Gewinnmarge pro
  Produktkette, Gesamtausstoss pro Produkt über alle Fabriken hinweg.
- **Portfolio/Investments:** Aktien, Beteiligungen, Anleihen,
  Grundstücke – aktueller Wert, Rendite seit Kauf, Dividenden-Historie
  (siehe Investitionen-&-Kapitalmarkt-Abschnitt).
- **Kredite & Verbindlichkeiten:** offene Kredite, Zinssätze, fällige
  Raten, Gesamtverschuldung.
- **Versicherungen:** laufende Policen, Kosten, Schadensfälle.
- **Handel:** Käufe/Verkäufe an externe Händler, Energiehandel
  (Stromzukauf vs. -verkauf), Preisverlauf wichtiger Produkte.
- Weitere Reiter (z.B. Bevölkerung, Transport-Auslastung) können bei
  Bedarf ergänzt werden, sobald die zugrunde liegenden Systeme (Städte,
  Wirtschaft) in Phase 1/2 existieren.

### Diagramm-Prinzip (gilt für alle Dashboards/Panels)
- **Ein Diagrammtyp pro Kennzahl, konsequent überall gleich:** Geld immer
  als Liniendiagramm, Auslastung immer als Kapazitätsbalken, Anteile als
  Ringdiagramm/Donut, Vergleiche als Balkendiagramm, kleine Verläufe in
  Listen als Sparklines, räumliche Verteilung als Karten-Heatmap.
- **Feste Farbsprache** (siehe GUI-Design-Abschnitt): Grün = gesund,
  Gelb/Orange = beobachten, Rot = Engpass/Verlust, Blau = Geld/Standard,
  Grau = neutral/inaktiv, Violett = besonderes Ereignis.
- **Vollständig interaktiv:** Hover/Klick auf einen Punkt im
  Liniendiagramm zeigt exakten Wert + Datum (Tooltip); Zeitraum
  wählbar/einzoombar (Tag/Woche/Monat/gesamt); Klick auf ein
  Balken-/Ringsegment filtert/springt zu den Details dahinter.
- **Drill-down statt Auflistung:** Übersicht zeigt Summen/Graphen, Klick
  öffnet die Aufschlüsselung – gilt einheitlich für Finanz-Dashboard,
  Marktportal, Lagerhaus-Kapazitätspanel, Fabrik-Mini-Anzeige.
- **Grosszügiger Weissraum:** "umfassend" heisst viele Infos verfügbar,
  nicht alle gleichzeitig überladen auf einem Bildschirm.
- **Kein Auto-Vorschlag:** Diagramme/Panels zeigen ausschliesslich Daten
  und Engpässe, nie automatische Bau-Empfehlungen – Planung bleibt beim
  Spieler (siehe Marktportal- und Design-Prinzip-Abschnitt).

### Zentrale Benachrichtigungsliste
Sammelt alle Probleme (Lager voll, Fabrik gestoppt, Engpass, Stadt
unversorgt). Klick springt direkt zur betroffenen Stelle.

### Produktionsketten-Überblick
Endprodukt auswählen → gesamte Kette über alle beteiligten Fabriken/Orte
visualisiert.

### Umschaltbare Karten-Overlays
Ressourcenfluss, Probleme/Alarme, Landbesitz, Finanzen (Kosten-/
Ertragsverteilung nach Region), Produktion, Nachfrage-Heatmap (siehe
Marktportal) – einzeln oder kombinierbar einblendbar.

### Default-Entscheidungen (vormals offene Fragen)
- Benachrichtigungen sortiert nach Schweregrad (Produktionsstopp > Engpass
  > Warnung), innerhalb gleicher Schwere neueste zuerst.
- Alarmtypen einzeln stummschaltbar in den Einstellungen.
- Produktionsketten-Überblick als eigene Vollbild-Ansicht (nicht ins
  normale Karten-Overlay gemischt), damit die Kette klar lesbar bleibt.
- Die universelle Klick-Überwachung gilt schon ab Phase 0 für Maschinen
  (Lkw/Personen erst relevant, sobald Phase 1/2 diese Systeme einführen).
- Bottleneck-/Diagnose-Anzeigen (`showbottlenecks` und die Panels hier)
  zeigen bewusst **nur das Problem, nie die Lösung** – der Spieler
  entscheidet und rechnet selbst, was nachgebaut werden muss.

## Spielablauf, Progression & Belohnungen

### Einstieg: geführtes Tutorial
Schritt-für-Schritt: erste Mine, erste Fabrik (Basisversion des Editors),
erste Lieferung an eine Stadt.

### Fortschritt: frei verfügbar + Freischaltungen
Grundbausteine von Anfang an verfügbar. Grössere Dinge (weitere Sektoren,
Zugnetz, Flugzeuge, Maschinen-Upgrades) werden über Meilensteine
freigeschaltet.

### Ziel: Meilensteine als Orientierung, kein hartes Ende
Kein "Spiel gewonnen"-Ereignis, aber klare Meilensteine für
Orientierung/Erfolgsgefühl. Danach Sandbox-Wachstum ohne Zwang aufzuhören.

### Default-Entscheidungen (vormals offene Fragen)
- Erste grobe Meilenstein-Reihe: (1) erste Fabrik läuft, (2) erste
  Stadt-Lieferung, (3) erste Stadt wächst spürbar, (4) zweiter Sektor
  freigeschaltet, (5) erstes Multi-Modal-Netzwerk aktiv.
- Tutorial deckt nur den Phase-0/1-Basis-Loop ab; fortgeschrittene Systeme
  (Blueprint, Auto-Routenplaner) werden bei Freischaltung kontextuell per
  Tooltip eingeführt, nicht im initialen Tutorial.
- Keine separate Achievement-Schicht in Phase 0-2 – Freischaltungen selbst
  sind die Belohnung.

## Multiplayer

### Zwei Modi bei Session-Start wählbar
- **Modus A – Ko-op (Grundmodell):** Alle Spieler einer Session teilen
  sich dieselbe Wirtschaft/dasselbe Netzwerk. Aktionen sind in Echtzeit
  für alle sichtbar. Kleine Gruppengrösse: ca. 2-4 Freunde.
- **Modus B – Konkurrenzkampf (neu):** Jeder Spieler hat **eigenes
  Budget, eigene Fabriken, eigenes Firmenimperium** – gleiche Karte,
  gleiche Städte/Nachfrage, aber getrennte Wirtschaft. Beide Modi nutzen
  dieselbe Architektur (mehrere getrennte Wirtschafts-Konten in derselben
  Session/Karte statt einem gemeinsamen Konto).

### Konkurrenzkampf: Details
- **Geteilte Ressourcen-Knappheit:** Rohstoffvorkommen sind lokal
  begrenzt (siehe Karte-&-Erkundung) – wer zuerst eine Mine claimed, hat
  sie, echter Wettbewerb um gute Standorte.
- **Geteilter Nachfrage-Pool:** Städte-Nachfrage ist eine gemeinsame
  Ressource – wer zuerst liefert, kassiert. Das Marktportal (siehe
  Städte-&-Nachfrage-Abschnitt) zeigt hier zusätzlich an, ob ein
  Konkurrent eine Nachfrage schon bedient.
- **Rangliste:** Vermögen, Produktionsvolumen, Marktanteil pro Produkt –
  Statuswettbewerb im Dashboard, kein erzwungenes Sieg-Ereignis (passt
  zum "kein hartes Ende"-Prinzip aus dem Spielablauf-Abschnitt).
- Direkte Interaktion zwischen Konkurrenten (Infrastruktur-Miete,
  Übernahmeangebote, Sabotage) ist eine spätere Ausbaustufe, kein
  Muss für die erste Umsetzung des Konkurrenzmodus.

### Multiplayer ist von Anfang an Architektur-relevant
Kein späteres Ausbaufeature – die technische Architektur (Zustands-Sync,
wer die "Wahrheit" der Simulation hält) sollte schon ab Phase 0 mitgedacht
werden, auch wenn Phase 0 selbst Singleplayer bleibt (siehe Bauauftrag oben
und Engine-Empfehlung).

### Default-Entscheidungen (vormals offene Fragen)
- Freies Bauen für alle Spieler, keine Rollen-/Zonen-Aufteilung (kleine
  Vertrauensgruppe aus Freunden, kein Bedarf an Beschränkung).
- Bei gleichzeitigen, widersprüchlichen Aktionen (z.B. zwei Spieler bauen
  auf derselben Parzelle): Host/Server-Autorität entscheidet, letzter
  Befehl gewinnt (einfaches Last-Write-Wins statt komplexer Konfliktlösung).
- Gemeinsames Budget/Wirtschaft für alle Spieler in der Session.
- Singleplayer ist einfach "Session mit einem Spieler", gleiche Architektur
  – kein separater Modus nötig.
- Host-basiert (ein Spieler hostet) für Phase 0-2, dedizierter Server ist
  spätere Option bei Bedarf.

## Weitere Ergänzungen
Kleinere, ergänzende Systeme aus dem Brainstorming, die den bestehenden
Fabrik-/Wirtschafts-Fokus vertiefen, ohne neue Fremdkörper einzuführen
(explizit ausgeschlossen bleiben: Umwelt-/Verschmutzungsmechanik,
automatische Bau-Vorschläge, aktives Wohnsiedlungs-Bauen, eigener
Software-Entwicklungs-Zweig – siehe jeweilige Abschnitte).

### Qualitätsstufen pro Produkt
Standard/Premium-Stufen, abhängig von Maschinen-Ausbaustufe/Skilltree –
höhere Qualität = höherer Verkaufspreis, aber langsamer/teurer produziert.
Gibt dem Skilltree zusätzlichen Sinn.

### Forschungs-/R&D-Gebäude
Eigene kleine Fabrik, produziert keine physischen Güter, sondern
"Forschungspunkte" (aus Rohstoffen + Zeit), um neue Produktvarianten/
Rezeptverbesserungen freizuschalten. Klare Abgrenzung zum Skilltree:
Skilltree verbessert bestehende Maschinen, Forschung schaltet neue
Varianten/Rezepte frei – beides physisch/produktionsbasiert, kein
Fremdkörper.

### Lieferverträge zwischen Spielern
Feste Menge X pro Minute dauerhaft liefern gegen Fixpreis statt nur
Ad-hoc-Verkauf – praktisch bei mehrstufigen Ketten über mehrere Spieler
(Konkurrenzmodus) oder mit NPC-Firmen.

### Zufällige Markt-Events
Kurzfristige Nachfrage-/Preis-Spitzen für ein Produkt (z.B. "Chip-Mangel
weltweit – Preise +50% für 2 Tage") – belebt das Marktportal, ohne hart
zu bestrafen.

### Saisonale Landwirtschaft
Ernteerträge schwanken leicht mit Jahreszeiten – mehr Tiefe für den
Landwirtschafts-Sektor, nutzt das bestehende Zeitsteuerungs-System.

### Blueprint-Marktplatz
Eigene Fabrik-Blueprints exportieren/mit Freunden teilen – Ergänzung zum
bestehenden Blueprint-System.

### Replay-/Zeitraffer-Kamera
Kurzer, kinoartiger Kamera-Moment bei grossen Meilensteinen (Schiffs-
Stapellauf, Raketenstart) – rein kosmetisch, kein Gameplay-Effekt.

## Balancing – Grundrichtung

### Grundgefühl: verzeihend statt fordernd
Wirtschaftliche Fehler sollen selten existenzbedrohend sein – gemütliches
Aufbauen statt knapper Marge und Überlebensdruck.

### Kurve: klassischer Aufbauspiel-Verlauf (schwer → leicht)
Früh im Spiel enger/anspruchsvoller, mit wachsendem Netzwerk spürbar
einfacher (Snowball-Kurve). Spätere Herausforderung kommt eher aus
Komplexität (grosse Netzwerke managen) als aus wirtschaftlichem Druck.

### Was bewusst offenbleibt
Konkrete Zahlen (Startkapital, Anfangskosten, Wachstumsraten, Maschinen-
werte) sind **keine** Vorab-Entscheidung, sondern genau das, was beim
Testen iterativ angepasst wird – das ist der Kern dessen, was Silvan beim
Spielen der Prototypen tun wird.

## Design-Prinzip: Komplexität ohne Sackgassen
Das Spiel darf und soll komplex sein (siehe die tiefen Baugruppen-Ketten,
viele Sektoren, Statistik-Menüs) – aber der Spieler soll nie in eine
Situation geraten, in der er nicht mehr weiterkommt oder nicht mehr weiss,
was zu tun ist. Konkrete Massnahmen dafür:
- **Kein unumkehrbarer Fehler:** Abreissen erstattet vollen Preis zurück
  (siehe Abreissen-&-Zurückbauen-Abschnitt), kein Bankrott-Fail-State
  (siehe Wirtschaft-Abschnitt) – Experimentieren bleibt immer sicher.
- **Werkzeuge zum Verstehen, nicht nur zum Bauen:** die Hilfs-Tools
  (Klick-Überwachung, Statistik-Menüs, Produktionsketten-Überblick,
  Benachrichtigungsliste) sind bewusst so umfangreich, damit der Spieler
  bei jeder Fabrik/jedem Netzwerk jederzeit nachvollziehen kann, wo genau
  ein Problem liegt, statt raten zu müssen.
- **Komplexität ist optional-progressiv:** die einfachen Ketten (z.B.
  Eisenerz → Stahl) bleiben immer die Basis; die sehr tiefen
  Referenzprodukte (Flugzeug, Frachtschiff) sind freiwillige
  Herausforderungen, kein Zwang, um voranzukommen.
- **Bei Bedarf: Hinweise statt Stillstand.** Wenn Claude Code merkt, dass
  ein Spieler an einer Stelle "feststeckt" (z.B. Engpass seit langer Zeit
  ungelöst), ist ein dezenter Hinweis über die Benachrichtigungsliste
  denkbar (Detail für spätere Iteration, nicht Teil von Phase 0).

## Grafik & Aussehen

### Stil: sauberes, realistischeres Low-Poly (aktualisierte Referenz)
Zielstil ist nicht mehr der ursprüngliche knallig-verspielte Kenney-
Cartoon-Look (dicke schwarze Outlines), sondern ein **ruhigerer,
sauberer Low-Poly-Render-Stil** ohne dicke Outlines, mit weicherer
Schattierung und gedämpfteren, realistischeren Industriefarben (Grau/
Weiss/Blau-Töne mit einzelnen Farbakzenten wie Warnfarben oder farbige
Container) – Referenz: isometrische Industriegebiet-/Fabrikhallen-
Renderbilder (Werkshallen mit Regalen/Robotern/Büro-Galerie, Aussenareal
mit Lkw/Containern/Wassertürmen). Klar lesbar statt fotorealistisch
bleibt weiterhin der Grundsatz.

### Technische Basis: 3D, keine fotoreale Erdnachbildung
3D nötig für nahtloses Zoomen, inklusive echter 3D-Kamera im
Gebäude-Interior (siehe Zoom/LOD-System) – das macht z.B. mehrstöckige
Fabriken direkt umsetzbar. Reale Geografie liefert nur die
Landschaftsform als Basis für stilisiertes Low-Poly-Terrain. Welt startet
leer/frei von Zivilisation – Städte entstehen ausschliesslich durch
Spieleraktivität.

### Maschinen müssen sektor-spezifisch aussehen ("es soll Sinn machen")
Eine Autoproduktions-Maschine darf nicht gleich aussehen wie eine
Medikamenten-Maschine – keine generischen, nur umgefärbten Boxen als
Dauerlösung. Umsetzung so einfach wie möglich gehalten:
- **Grundform pro Sektor unterscheidbar** (z.B. Chemie/Pharma: Tanks,
  aussen sichtbare Rohrleitungen, geschlossene helle Gehäuse; Automobil/
  Metall: offene Roboterarme, Förderband mit sichtbaren Karosserieteilen;
  Elektronik: kleine, cleane geschlossene Gehäuse; Lebensmittel/Fleisch:
  Edelstahl-Look; Landwirtschaft/Rohstoffe: wuchtiger, mechanischer).
- Farbe/Wände selbst sind im Baumenü vom Spieler frei anpassbar – die
  sektor-spezifische Unterscheidung kommt in erster Linie über die
  **Form/Bauteile** der Maschine, nicht über eine vorgeschriebene Palette.
- **Baukasten aus wiederverwendbaren, sektor-typischen Bauteilen** (Tank,
  Rohr, Gehäusetyp, Förderband-Verkleidung) statt Einzelanfertigung pro
  Maschine – spart Aufwand, bleibt aber klar unterscheidbar. Gleiches
  Prinzip wie das Produktfamilien-System, nur für 3D-Modelle statt Rezepte.
- Ausbaustufen (Stufe I/II/III) bleiben innerhalb derselben Formsprache
  (mehr Anbauten/Rohre/Details bei höherer Stufe), klar demselben Sektor
  zuordenbar.

### Deko-Elemente für Fabrik-Aussenseite und Umgebung
Rein kosmetische, frei platzierbare Bauteile ohne Funktion:
- **Dach/Fassade:** Schornstein/Kamin, Lüftungsanlagen/Klimageräte,
  Wassertank/Wasserturm, Silos, aussen sichtbare Rohrleitungen,
  Tank-Batterien, farbige Fassadenstreifen.
- **Aussenbereich/Hof:** gestapelte Container (verschiedene Farben),
  Absperrungen/Warnbaken, schwarz-gelbe Bodenmarkierungen mit Pfeilen.
- **Innen (Büro/Sozialräume):** Bürokabinen mit Fenstern, Wartebereich
  mit Stühlen, Pflanzen, Spinde/Umkleide, Pausenraum-Möbel – passend zum
  kosmetischen Obergeschoss aus dem Fabrik-Innenleben-Abschnitt.
- **Innen (Produktionshalle, ergänzt bestehende Liste):** Roboterarme als
  Deko-/Funktionselement, sichtbare Dachträger-Konstruktion,
  Sicherheitszonen-Bodenmarkierungen, hängende Beleuchtung.

### Woher die 3D-Modelle kommen
Claude Code kann keine fertigen 3D-Modelle erzeugen, nur Code schreiben.
Kenney.nl bleibt eine Quelle für einfachere Elemente (Infrastruktur,
generische Deko), deckt den neuen, ruhigeren Referenzstil aber nicht
vollständig ab – für Fabrikgebäude/Maschinen im neuen Stil sind ergänzend
passende CC0-/Low-Poly-Industrie-Pakete oder KI-3D-Generierung (Meshy/
Tripo, siehe Asset-Sourcing-Plan) vorgesehen. Export als .glb/.glTF,
direkt in Godot importierbar (Godot liest `.glb`/`.gltf` nativ und legt
beim Import automatisch LOD-Stufen an). Silvan lädt Pakete selbst herunter/generiert
Modelle selbst und legt sie in den Projektordner; Claude Code baut den
Code, der sie einliest, platziert und animiert.

### Default-Entscheidungen (vormals offene Fragen)
- Farbpalette: gedämpfter/realistischer Industrie-Look (siehe neue
  Stil-Referenz oben) statt durchgehend knallig-bunt – Wände/Farben
  bleiben trotzdem vom Spieler frei anpassbar.
- Fahrzeuge/Maschinen/Personen: erkennbar aber vereinfacht dargestellt,
  sektor-spezifische Form (siehe oben), nicht extrem abstrahiert.
- Tag-/Nachtzyklus und Wetter: rein atmosphärisch in Phase 0-2, kein
  Gameplay-Einfluss (vereinfachend), denkbare spätere Ausbaustufe.

## GUI-Design

### Glassmorphism-Stil, dunkel, mit definierter Farbsprache
- Referenz: durchsichtige, angerauhte Glaskarten (Frosted-Glass) mit
  **schön abgerundeten Ecken** und feinem hellem Highlight-Rand, auf
  dunklem Grund schwebend – gilt konsequent für **alle** UI-Elemente
  (Dashboards, Fabrik-Mini-HUD, Tooltips, Baumenüs, Infopanels,
  Einstellungen-Menü, Benachrichtigungsliste).
- **Hintergrund:** sehr dunkles Anthrazit/Blaugrau (kein reines Schwarz).
- **Haupt-Akzentfarbe:** gedecktes, nicht zu helles Petrol-/Stahlblau –
  aktive Buttons, ausgewählte Menüpunkte, Rahmen-Highlights,
  Liniendiagramm-Standardfarbe, Fortschrittsbalken im Normalzustand.
- **Türkis** (heller als das Haupt-Petrolblau): zweite Diagrammfarbe bei
  mehreren Serien im selben Chart (z.B. zwei Fabriken vergleichen).
- **Zustands-Ampel (Zahlen/Diagramme):** Grün = positiv/gesund, Gelb/
  Orange = beobachten, Rot = Engpass/Verlust/handeln nötig – gilt
  einheitlich überall (siehe Diagramm-Prinzip im Hilfs-Tools-Abschnitt).
- **Violett/Magenta:** seltene Highlight-Farbe für besondere Ereignisse
  (neuer Meilenstein, Skillpunkt verfügbar, Sonderauftrag mit Bonus).
- **Grau:** neutral/inaktiv (pausierte Fabrik, noch nicht gebautes
  Blueprint-Element).

### Baumenü: Struktur & Navigation
- **Seitliche Kategorie-Leiste** (Icons + Text), an die bestehende
  Maschinen-Kategorisierung angelehnt (Rohstoffe/Extraktion,
  Verarbeitung, Endmontage, Infrastruktur, Logistik, Lagerhaus), mit
  Unterkategorien pro Sektor.
- **Suchleiste** oben im Baumenü – unverzichtbar bei hunderten/tausenden
  Maschinen/Produkten (siehe Produktfamilien-System).
- **Favoriten/Zuletzt verwendet:** kleine Reihe der letzten 5-6
  platzierten Maschinen, reduziert wiederholte Klicks.
- **Gesperrte Maschinen sichtbar, aber ausgegraut** mit Schloss-Icon +
  Tooltip (z.B. "ab Level 12"), statt komplett versteckt.
- **Grid aus quadratischen Icon-Kacheln** (Icon + Name), visuell
  konsistent mit dem Kachel-Look der Dashboards.

### Icon-Stil
- Einfache, flächige Icons (kein Fotorealismus, kein Mini-3D-Rendering),
  meist Weiss/Hellgrau-Linien auf dem dunklen Glas-Hintergrund – Icons
  konkurrieren farblich nicht mit den Zustandsfarben.
- **Kategorie-Kennzeichnung am Rand/Hintergrund der Icon-Kachel** (dünner
  farbiger Rand oder Punkt pro Sektor) statt am Icon selbst – schnelles
  Scannen langer Listen, ohne dass Icons selbst uneinheitlich bunt wirken.
- **Konsistente Symbolsprache über Produktfamilien hinweg:** alle
  Varianten einer Familie (z.B. Auto-Karosserietypen) nutzen dasselbe
  Grund-Icon mit kleiner Varianten-Kennzeichnung statt eigener Icons für
  jede der potenziell tausenden Varianten.
- **Status-Badge oben rechts auf der Kachel:** Schloss (gesperrt),
  Zahnrad (durch Skilltree verbessert), Ausrufezeichen (aktueller
  Engpass an dieser Maschine).

### Tooltips
- Maschinen, Gebäude und andere interaktive Elemente zeigen beim Hover
  einen ausführlichen Tooltip: was wird produziert, aktuelle Auslastung,
  plus eine kleine begleitende Grafik (z.B. Mini-Balken oder Mini-Diagramm
  für Durchsatz/Auslastung) statt reinem Text.
- Gleiche Tooltip-Logik gilt konsistent für Maschinen im Fabrik-Editor,
  Gebäude auf der Weltkarte und Icons in den Karten-Overlays (siehe
  Hilfs-Tools-Abschnitt).

## Vorgehen mit Claude Code

### Reihenfolge
1. **Jetzt:** Phase-0-Bauauftrag (ganz oben im Dokument) umsetzen lassen –
   direkt, ohne weitere Rückfragen, da alle Entscheidungen getroffen sind.
2. Testen, konkretes Feedback geben, Claude Code passt Platzhalterwerte an.
3. Wenn Phase 0 überzeugt: Phase 1 aus dem Scope-&-Phasenplan-Abschnitt
   angehen.
4. Erst danach, bei Bedarf: `/map-systems` auf diesem Dokument, um die
   einzelnen Referenz-Abschnitte in separate GDDs pro System aufzuteilen,
   gefolgt von `/design-system`, `/review-all-gdds`, `/gate-check`,
   `/create-architecture`.

### Wichtiger technischer Hinweis für Claude Code
Multiplayer ist von Anfang an mitgedacht (siehe Multiplayer-Abschnitt) –
die Architektur sollte Simulation/Zustand von Darstellung trennen, auch
wenn Phase 0 selbst Singleplayer bleibt, damit später kein Rewrite nötig
wird.

### Anleitung: 3D-Modell-Werkzeuge für Claude Code einrichten
Damit Claude Code beim Bauen nicht auf hässliche Platzhalter-Boxen
angewiesen ist (siehe Grafik-&-Aussehen-Abschnitt), sollten folgende
Werkzeuge eingerichtet werden. Genaue Installationsbefehle ändern sich
gelegentlich – im Zweifel die aktuelle README des jeweiligen Projekts
prüfen, das Grundprinzip bleibt aber gleich.

**Werkzeug 1 – Tripo-MCP-Server (bereits vorbereitet, höchste Priorität)**
Silvan hat bereits einen Tripo3D-Account mit 600 Gratis-Credits. Einrichtung:
1. Auf tripo3d.ai unter "API" einen API-Key erzeugen (nicht die
   v2→v3-Migrationsanleitung – die betrifft nur bestehende Integrationen).
2. In Claude Code: `claude mcp add tripo -- npx -y @tripo3d/tripo-mcp-server -e TRIPO_API_KEY=<dein-key>`
   (fertig gerigged/exportierte `.glb`-Dateien lassen sich direkt in den
   Godot-Projektordner (`assets/models/`) schreiben, Godot importiert sie
   automatisch).
3. Damit kann Claude Code künftig für jedes komplexe/sektor-spezifische
   Objekt (Fahrzeug, Hauptmaschine, Person) per Text-Prompt automatisch
   ein Modell generieren lassen, ohne dass Silvan manuell etwas
   herunterladen muss.

**Werkzeug 2 – Blender + BlenderMCP (für Anpassen/Kombinieren/einfache Eigenbauten)**
1. Blender (kostenlos, blender.org) lokal installieren, Version 3.0+.
2. `uv`-Paketmanager installieren (Voraussetzung für den MCP-Server).
3. Die BlenderMCP-Erweiterung (`addon.py` aus dem Projekt "ahujasid/
   blender-mcp") über Blender-Einstellungen → Add-ons → Installieren
   einbinden und aktivieren; im 3D-Viewport (Taste N) erscheint ein
   "BlenderMCP"-Tab, dort auf "Connect to Claude" klicken.
4. Claude Code über die MCP-Konfiguration mit dem Befehl `uvx blender-mcp`
   verbinden (per `claude mcp add` oder – falls das noch nicht
   funktioniert – über die Konfigurationsdatei, wie in der Projekt-README
   beschrieben).
5. Im BlenderMCP-Panel lassen sich zusätzlich (optional, per Häkchen +
   API-Key) folgende Zusatzdienste aktivieren:
   - **Poly Haven:** kostenlose CC0-Texturen/HDRIs/Modelle.
   - **Sketchfab:** durchsuchbare Modell-Bibliothek (Lizenz pro Modell
     prüfen – nicht alles ist frei nutzbar).
   - **Hyper3D Rodin:** weitere KI-3D-Generierung (kostenpflichtig,
     Alternative zu Tripo/Meshy).
   - **Hunyuan3D:** weitere KI-3D-Generierung (siehe Preistabelle weiter
     oben im Gespräch, ca. 0.08-0.38 $ pro Modell je nach Version).
6. Mit diesem Zugang kann Claude Code bestehende Modelle **live in
   Blender bearbeiten**: umfärben, skalieren, aus mehreren Paketen
   zusammensetzen (Kit-Bashing für sektor-spezifische Maschinenformen,
   siehe Grafik-&-Aussehen-Abschnitt), und einfache geometrische
   Grundformen (Zylinder/Box-basierte Deko wie Schornstein, Tank, Silo,
   Rohr, Container) direkt selbst bauen.

**Werkzeug 3 – Reine Blender-Batch-Skripte (kein MCP nötig)**
Für die Massenverarbeitung eines ganzen heruntergeladenen Asset-Pakets
(z.B. ein Kenney/Quaternius-Paket) braucht es keinen MCP-Server: Claude
Code kann über sein normales Terminal-Zugriff (Bash-Tool) direkt
`blender --background --python skript.py` aufrufen. Ein solches Skript
liest automatisch alle Modelle eines Ordners ein, konvertiert sie zu
`.glb` und erzeugt dabei einen **Katalog** (JSON: Name, Kategorie, Grösse,
Materialslots) – das Spiel baut sich danach datengetrieben aus diesem
Katalog auf, statt jedes Modell einzeln im Code zu referenzieren (passt
zum "datengetrieben statt hart codiert"-Architekturprinzip aus dem
Bauauftrag).

**Werkzeug 4 – Meshy-MCP-Server (Alternative/Ergänzung zu Tripo)**
Gleiches Prinzip wie Tripo: `claude mcp add meshy -- npx -y @meshy-ai/meshy-mcp-server -e MESHY_API_KEY=<dein-key>`.
Sinnvoll als Ausweichoption, falls Tripo bei bestimmten Modellen
schlechte Ergebnisse liefert oder das Gratis-Guthaben aufgebraucht ist.

### Standard-Arbeitsweise für Claude Code festlegen
Damit Claude Code bei 3D-Modellen automatisch so vorgeht, wie gewünscht,
folgende Regel als Projektanweisung (z.B. in einer `CLAUDE.md`-Datei im
Projektordner) hinterlegen, statt es bei jeder Anfrage neu zu erklären:

> Bei jedem benötigten 3D-Modell in dieser Reihenfolge vorgehen:
> 1. Prüfen, ob im Projektordner bereits ein passendes Modell aus einem
>    heruntergeladenen Asset-Paket (Kenney/Quaternius) existiert –
>    wiederverwenden statt neu erzeugen.
> 2. Wenn es sich um eine einfache geometrische Grundform handelt
>    (Box/Zylinder/Kegel – z.B. Tank, Silo, Rohr, Container, Schornstein),
>    diese selbst per Blender-Skript bauen, keine KI-Generierung
>    verschwenden.
> 3. Wenn es ein komplexes/sektor-spezifisches Hauptobjekt ist (Fahrzeug,
>    Hauptmaschine, Person, Referenzprodukt-Baugruppe), **nicht
>    automatisch selbst generieren.** Stattdessen eine klare
>    **Asset-Anfrage** an Silvan stellen (siehe Format unten) und mit
>    diesem Teil des Baus warten, bis die fertige Datei im Projektordner
>    liegt.
> 4. Alle neuen/veränderten Modelle am Ende über das Batch-Blender-Skript
>    zu `.glb` konvertieren und den Katalog (JSON) aktualisieren.
> 5. Ergebnis immer per Screenshot prüfen (Screenshot-Iterationsschleife:
>    Screenshot machen, Silvan zeigt/markiert, was noch nicht passt),
>    bevor ein Modell als fertig übernommen wird.
> 6. Sektor-spezifische Formsprache und Farbgebung gemäss Grafik-&-
>    Aussehen-Abschnitt einhalten – keine generischen, nur umgefärbten
>    Boxen für unterschiedliche Sektoren.

### Asset-Anfrage-Format (Claude Code fragt, Silvan sucht/generiert selbst)
Bewusste Entscheidung: Claude Code generiert 3D-Modelle **nicht eigenständig
im Hintergrund** über Tripo/Meshy (auch wenn die MCP-Server eingerichtet
sind), sondern meldet Bedarf **Schritt für Schritt**, damit Silvan die
Kontrolle behält, was generiert wird, wie viele Credits das kostet, und wie
das Ergebnis aussieht, bevor es ins Projekt kommt. Für jedes benötigte
Hauptobjekt liefert Claude Code eine kurze, strukturierte Anfrage:
- **Was:** Name/Zweck des Objekts (z.B. "Bagger für Erzminen").
- **Kategorie/Sektor:** wo es hingehört (z.B. Bergbau, Formsprache: wuchtig/
  mechanisch, siehe Grafik-&-Aussehen-Abschnitt).
- **Vorschlag für den Generierungs-Prompt** (fertig formuliert, inkl. dem
  gemeinsamen Stil-Suffix aus Tripo-Prompts.md), den Silvan direkt bei
  Tripo/Meshy einfügen oder als Suchbegriff bei Kenney/Quaternius/Sketchfab
  verwenden kann.
- **Zielpfad:** wohin die fertige Datei in den Projektordner gehört.
- **Priorität:** ob dieses Objekt gerade blockierend ist (Bau-Fortschritt
  hängt daran) oder auch später nachgereicht werden kann (Platzhalter-Box
  reicht vorerst).
Silvan sucht/generiert das Modell in eigenem Tempo, legt die Datei ab und
gibt Claude Code Bescheid, sobald es bereit ist – Claude Code arbeitet in
der Zwischenzeit an anderen, nicht-asset-abhängigen Teilen weiter, statt zu
blockieren.

### Zielplattformen: PC zuerst, Handy/Tablet als spätere Ausbaustufe
- Godot unterstützt Android/iOS nativ aus demselben Projekt (eigene
  Export-Vorlagen im selben Projekt) – kein Engine-Wechsel für Mobile nötig,
  das war ein Kriterium bei der Engine-Empfehlung.
- Phase 0-2 werden für Maus/Tastatur entwickelt (PC). Mobile-Support
  (Touch-Steuerung, UI-Skalierung für kleine Screens, mobile-optimierte
  Rendering-Pipeline-Einstellungen) ist explizit **kein** Teil von
  Phase 0-2, sondern eine spätere Ausbaustufe.
- Damit das später kein grosser Umbau wird: Eingabe-Logik (Klicks, Drag,
  Zoom) sollte von Anfang an in einer eigenen Schicht liegen, die sich
  später leicht um Touch-Äquivalente ergänzen lässt, statt Maus-Events
  direkt überall im Code zu verstreuen.
- iOS-Export erfordert einen Mac mit Xcode (Apple-Einschränkung, nicht
  umgehbar) – relevant erst, wenn Mobile tatsächlich angegangen wird.

## Zeitsteuerung

### Pause + feste Geschwindigkeitsstufen
- Spielgeschwindigkeit umschaltbar: Pause, 1x, 2x, 4x.
- Automatische Pause beim Öffnen von Baumenüs ausserhalb des Fabrik-Edit-
  Modus (z.B. Routen-Konfiguration, Landkauf-Menü) – Fabrik-Edit-Modus
  selbst pausiert bereits gemäss Fabrik-Innenleben-Abschnitt.

### Default-Entscheidung für Multiplayer
- Die globale Pause-Taste pausiert für **alle** Spieler in der Session
  (gemeinsamer Zustand, konsistent mit geteilter Wirtschaft).
- Die automatische Pause beim Öffnen eines Baumenüs ist **pro Spieler**
  lokal (nur die eigene Sicht/Interaktion pausiert kurz, nicht die ganze
  Session) – sonst würde ein Spieler ständig alle anderen blockieren.

## Baukosten (Gebäude & Maschinen)

### Einmalige Kaufpreise
- Jede Maschine, jedes Förderband-Segment und jedes Dock hat einen festen,
  einmaligen Kaufpreis beim Platzieren – zusätzlich zu den bereits
  definierten laufenden Kosten (Lohn/Unterhalt, siehe Wirtschaft-Abschnitt).
- Maschinen-Upgrades (Stufe I→II→III) kosten ebenfalls einmalig, mit
  steigendem Preis pro Stufe.

### Default-Entscheidungen
- Konkrete Preise sind Platzhalterwerte, iterativ beim Playtesting
  angepasst (wie andere Balancing-Zahlen).
- Baukosten sollten zum verzeihenden Grundgefühl passen (siehe Balancing-
  Abschnitt): frühe Basis-Maschinen günstig genug, dass Experimentieren
  nicht bestraft wird.

## Speichern & Laden

### Auto-Speichern + manueller Speichern-Knopf
- Automatisches Speichern in festen Intervallen (Platzhalter: alle 5
  Minuten), zusätzlich ein manueller "Speichern"-Knopf für gezielte
  Sicherungspunkte.

### Multiplayer: lokale Kopie pro Spieler
- Da im geteilten Ko-op-Modell jeder Client ohnehin laufend den vollen,
  synchronisierten Spielzustand empfängt (siehe Multiplayer-Abschnitt),
  speichert jeder Spieler eine eigene lokale Kopie – kein zentraler
  Server-Speicherort nötig für Phase 0-2.
- **Default-Entscheidung:** beim erneuten Starten einer Session gilt der
  Spielstand des Hosts als massgeblich (verhindert Konflikte durch leicht
  unterschiedliche lokale Stände); andere Spieler können ihre eigene Kopie
  trotzdem als persönliches Backup behalten.

### Offen für spätere Iteration
- Anzahl/Benennung von Speicherständen (mehrere Slots vs. ein
  fortlaufender Stand) – kleinere UX-Entscheidung, kann beim Bauen einfach
  praktisch gelöst werden.

## Abreissen & Zurückbauen

### Voller Preis zurück
- Maschinen, Bänder, Gebäude können jederzeit abgerissen werden (im
  jeweiligen Edit-Modus), Spieler bekommt den vollen Kaufpreis zurück.
- Bewusst grosszügig, passt zum verzeihenden Grundgefühl (siehe Balancing-
  Abschnitt) – Experimentieren mit dem Layout soll sich nie "falsch"
  anfühlen.
- Bereits investierte laufende Kosten (Lohn/Unterhalt) werden nicht
  rückerstattet, nur der einmalige Kaufpreis.

## Multiplayer: Wie Freunde beitreten

### Einladungscode
- Host startet eine Session und bekommt einen kurzen Code, den er teilt.
  Freunde geben den Code ein, um beizutreten – keine manuelle IP-Adressen-
  Eingabe nötig.

### Technischer Hinweis für Claude Code
- Ein Code-basiertes Beitreten funktioniert in der Praxis nur zuverlässig
  mit einem kleinen Vermittlungsdienst dazwischen (Host und Freunde sitzen
  meist hinter Routern/NAT, eine reine Punkt-zu-Punkt-Verbindung per Code
  reicht technisch oft nicht aus). Das bedeutet: ein leichtgewichtiger
  Relay-/Lobby-Dienst muss mitgeplant werden – Detail zur konkreten Lösung
  (selbst gehosteter kleiner Server vs. fertiger Relay-/Lobby-Dienst,
  angebunden über Godots High-Level Multiplayer) sollte Claude Code bei der Umsetzung in
  Phase 2 mit aktuellen Infos bewerten.
- Für Phase 0-1 (Singleplayer) ist das nicht relevant, aber die
  Architektur-Entscheidung aus dem Multiplayer-Abschnitt (Zustand von
  Darstellung trennen) macht das spätere Nachrüsten einfacher.

## Sound & Musik

### Musik-Richtung: ruhig/entspannt
- Hintergrundmusik ruhig und entspannt, passend zum verzeihenden,
  gemütlichen Grundgefühl (siehe Balancing-Abschnitt) – kein treibender/
  industrieller Soundtrack.

### Soundeffekte schon ab Phase 0/1
- Wichtige Aktionen/Ereignisse bekommen von Anfang an Soundeffekte: Bauen/
  Platzieren, Alarme (siehe Hilfs-Tools-Abschnitt), Lieferung/Verkauf
  abgeschlossen.
- Macht auch den frühen Prototyp direkt spürbar befriedigender –
  Feedback-Sounds sind günstig umzusetzen und lohnen sich früh.

## Einstellungen-Menü

### Umfangreich von Anfang an
- Tastenbelegung (frei umbelegbar), detaillierte Grafikoptionen (Auflösung,
  Qualitätsstufen, Vollbild/Fenster), Sprachauswahl.
- Bewusst nicht nur minimal (Lautstärke/Vollbild), sondern von Beginn an
  vollwertig gedacht.

### Verhältnis zum Phase-0-Bauauftrag
- Phase 0 ist zwar inzwischen der vollständige Fabrik-Modus (siehe
  Bauauftrag ganz oben), aber immer noch ohne Weltkarte/Multiplayer – ein
  einfaches Einstellungen-Menü (Lautstärke, Vollbild/Fenster, grundlegende
  Grafikqualität) reicht dafür völlig aus.
- Volle Tastenbelegung/Sprachauswahl lohnt sich erst, sobald das Spiel über
  den Fabrik-Modus hinausgeht (ab Phase 1: Weltkarte, mehr Steuerungs-
  Kontexte, echte Zielgruppe zum Spielen statt nur Testen).
- Das vollständige Einstellungen-Menü ist ab Phase 1/2 einzuplanen, wenn
  das Spiel tatsächlich gespielt statt nur getestet wird.

## Debug- & Testing-Commands (In-Game-Konsole)

### Zweck
Damit der Fabrik-Editor (Phase 0, die aktuelle Priorität) frei getestet
werden kann, ohne echte Wirtschafts-/Ressourcen-Beschränkungen im Weg zu
haben – Chat-artige Konsole, per Taste umschaltbar (z.B. `~` oder `F1`,
Claude Code kann sinnvolle Taste wählen).

### Ressourcen
- `/spawnbox <ressource> <rate>` – platziert am Cursor/gewählter Zelle eine
  Test-Quelle, die die angegebene Ressource mit fixer Rate liefert (ersetzt
  ein echtes Eingangs-Dock zum Testen, ohne Mine/Lieferkette bauen zu
  müssen). Beispiel: `/spawnbox eisenerz 999`
- `/spawnbox <ressource> infinite` – wie oben, maximale/unbegrenzte Rate

### Wirtschaft
- `/money <betrag>` – setzt den aktuellen Kontostand auf einen Wert
- `/money infinite` – deaktiviert Geld-Beschränkungen komplett (alle
  Baukosten werden ignoriert)

### Fabrik/Bau
- `/freebuild` – Baukosten werden ignoriert, ohne gleich das ganze Geld-
  system zu deaktivieren
- `/clearfactory` – setzt die aktuelle Fabrik komplett zurück (alle
  Maschinen/Bänder entfernt), schneller Neustart zum Ausprobieren
- `/unlockall` – schaltet alle Maschinentypen und Ausbaustufen frei, auch
  die eigentlich per Meilenstein gesperrten

### Zeit
- `/speed <1|2|4>` – setzt Spielgeschwindigkeit direkt per Befehl
- `/pause` / `/resume` – alternative zur UI-Steuerung

### Debug-Anzeige
- `/debugstats` – blendet ein permanentes Overlay mit Live-Zahlen pro
  Maschine ein (Ist-/Soll-Durchsatz, Pufferstand), zusätzlich zum normalen
  Stats-Panel
- `/showbottlenecks` – markiert visuell alle aktuell blockierten/
  gestoppten Maschinen direkt im Fabrik-Editor

### Komfort-Befehl
- `/god` – Kurzform für `/money infinite` + `/freebuild` + `/unlockall`
  gleichzeitig, für reinen Sandbox-Testmodus ohne jede Einschränkung
- `/help` – listet alle verfügbaren Befehle mit kurzer Beschreibung auf

### Technischer Hinweis für Claude Code
Konsole sollte über ein Debug-Flag aktivierbar/deaktivierbar sein (nicht
zwingend im späteren Multiplayer für alle Mitspieler sichtbar/nutzbar) –
Detail zur genauen Umsetzung (z.B. nur Host darf Befehle nutzen) kann beim
Erreichen von Phase 2 (Multiplayer) entschieden werden. Für Phase 0/1
(Singleplayer-Tests) ist das nicht relevant, die Konsole ist einfach immer
verfügbar.

## Vollständige Rezeptliste (kanonisch)
Diese Liste ist die **verbindliche, eindeutige Fassung** aller Produktions-
schritte – sie löst kleinere Uneindeutigkeiten aus den Prosa-Beschreibungen
weiter oben auf (z.B. Chip-Herstellung) und sollte von Claude Code 1:1 als
Rezept-Datenbasis verwendet werden.

### Rohstoffe (Extraktion – jedes über eigenes Standort-Setup, siehe
"Universelles Prinzip: Jede Rohstoffgewinnung ist eine Mini-Fabrik")
| Standort-Setup | Output |
|---|---|
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Eisen) | Eisenerz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Kupfer) | Kupererz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Bauxit) | Bauxit |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Lithium) | Lithium-Erz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Seltene Erden) | Seltene-Erden-Erz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Gold) | Golderz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Silber) | Silbererz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Uran) | Uran-Erz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Titan) | Titan-Erz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Diamant) | Rohdiamanten |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Kohle) | Kohle |
| Ölfeld: Pumpe + Rohrleitung + Tank + Flüssig-Palettierer | Rohöl |
| Gasfeld: Pumpe + Rohrleitung + Tank + Flüssig-Palettierer | Erdgas |
| Grube: Bagger + Werks-Lkw + Lager + Palettierer (Sand/Quarz) | Sand/Quarz |
| Steinbruch: Bagger + Werks-Lkw + Lager + Palettierer (Kalkstein) | Kalkstein |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Kalisalz) | Kalisalz |
| Mine: Bagger + Werks-Lkw + Lager + Palettierer (Schwefel) | Schwefel |
| Grube: Bagger + Werks-Lkw + Lager + Palettierer (Ton) | Ton |
| Wasserfeld: Pumpe + Rohrleitung + Tank + Flüssig-Palettierer | Rohwasser |
| Bauernhof: Traktor + Mähdrescher + Werks-Lkw + Lager + Palettierer | Getreide |
| Bauernhof: Traktor + Heilpflanzen-Erntemaschine + Werks-Lkw + Lager + Palettierer | Heilpflanzen |
| Bauernhof: Traktor + Baumwollpflücker + Werks-Lkw + Lager + Palettierer | Baumwolle |
| Bauernhof: Traktor + Gemüse-Erntemaschine + Werks-Lkw + Lager + Palettierer | Gemüse |
| Bauernhof: Traktor + Kautschuk-Zapfmaschine + Werks-Lkw + Lager + Palettierer | Naturkautschuk |
| Bauernhof: Traktor + Kaffeepflücker + Werks-Lkw + Lager + Palettierer | Kaffeebohnen |
| Bauernhof: Traktor + Kakao-Erntemaschine + Werks-Lkw + Lager + Palettierer | Kakao |
| Sägewerk: Holzfäller-Trupp + Werks-Lkw + Lager + Palettierer | Holz |
| Hafen: Fischkutter + Lager + Palettierer | Fisch |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Rind) | Rinder |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Pferd) | Pferde |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Schwein) | Schweine |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Huhn) | Hühner |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Lamm) | Lämmer |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Milch) | Milch |
| Viehhof: Weide + kleiner Transporter + Lager + Palettierer (Wolle) | Wolle |
| Bauernhof: Traktor + Traubenvollernter + Werks-Lkw + Lager + Palettierer | Trauben |
| Bauernhof: Traktor + Zuckerrohr-/Rübenernter + Werks-Lkw + Lager + Palettierer | Zucker |

### Zwischenprodukte – Stufe 1
| Maschine | Input → Output |
|---|---|
| Hochofen | Eisenerz + Kohle → Eisen |
| Kupferschmelze | Kupererz → Kupfer |
| Aluminiumhütte | Bauxit → Aluminium |
| Lithium-Raffinerie | Lithium-Erz → Lithium |
| Seltene-Erden-Raffinerie | Seltene-Erden-Erz → Seltene Erden |
| Goldschmelze | Golderz → Gold |
| Silberschmelze | Silbererz → Silber |
| Uran-Anreicherungsanlage | Uran-Erz → Angereichertes Uran |
| Silizium-Reiniger | Sand/Quarz → Silizium |
| Raffinerie (Kraftstoff) | Rohöl → Benzin/Diesel |
| Raffinerie (Kunststoff) | Rohöl → Kunststoff-Granulat |
| Zementwerk | Kalkstein → Zement |
| Chemiewerk (Ammoniak) | Erdgas → Ammoniak |
| Chemiewerk (Schwefelsäure) | Schwefel → Schwefelsäure |
| Pflanzenextrakt-Fabrik | Heilpflanzen → Pflanzenextrakt |
| Sägewerk-Verarbeitung | Holz → Schnittholz/Bretter |
| Zellstofffabrik | Holz → Zellstoff |
| Spinnerei | Baumwolle/Wolle → Garn |
| Röstanlage | Kaffeebohnen → Geröstete Kaffeebohnen |
| Kakaopresse | Kakao → Kakaomasse |
| Mühle | Getreide → Mehl |
| Käserei | Milch → Käse |
| Kautschuk-Vulkanisierer | Naturkautschuk → Gummi |
| Ziegelei | Ton → Ziegel |
| Fliesenfabrik | Ton → Fliesen |
| Wasseraufbereitungsanlage | Rohwasser → Trinkwasser |

### Zwischenprodukte – Stufe 2
| Maschine | Input → Output |
|---|---|
| Stahlwerk | Eisen + Kohle → Stahl |
| Kabelzieherei | Kupfer → Kupferkabel |
| Aluminiumwalzwerk | Aluminium → Aluminiumbleche |
| Lithium-Zellen-Fertiger | Lithium → Lithium-Zellen |
| Glaswerk | Sand → Glas |
| Betonmischer | Zement → Beton |
| Düngerfabrik | Ammoniak + Schwefelsäure + Kalisalz → Kunstdünger |
| Pharma-Labor | Pflanzenextrakt + Ammoniak + Schwefelsäure → Pharmazeutische Wirkstoffe |
| Lackfabrik | Schwefelsäure → Schutzlack |
| Weberei | Garn → Stoff |
| Papierfabrik | Zellstoff → Papier |
| Diamantschleiferei | Rohdiamanten → Geschliffene Diamanten |
| Feinkontakt-Fertiger | Gold → Feinkontakte |
| Bäckerei | Mehl → Brot |
| Silizium-Veredler | Silizium → Gereinigtes Silizium |
| Kunststoff-Spritzguss | Kunststoff-Granulat → Kunststoffteile |
| Display-/Sensor-Fertiger | Seltene Erden → Spezialkomponenten |
| Glasfaser-Weberei | Sand + Kunststoff-Granulat → Glasfaser |
| Schraubenpresse | Stahl → Schrauben |
| Blechwalzwerk | Stahl → Stahlbleche |
| Rohrwerk | Stahl → Stahlrohre |
| Werkzeugstahl-Härterei | Stahl → Werkzeugstahl |
| Dämmstoff-Fabrik | Kunststoff-Granulat → Isoliermaterial |
| Linsenschleiferei | Glas → Linsen |
| Kunststoffverpackung-Presse | Kunststoff-Granulat → Kunststoffverpackung |
| Kartonfabrik | Papier → Kartonverpackung |

### Zwischenprodukte – Stufe 3
| Maschine | Input → Output |
|---|---|
| Wafer-Schneider | Gereinigtes Silizium → Wafer |
| Reifenpresse | Gummi + Stahl → Reifen |
| Verbundwerkstoff-Presse | Glasfaser → Rotorblätter |
| Akkupack-Montage | Lithium-Zellen → Akkupack |
| Medikamenten-Fabrik | Pharmazeutische Wirkstoffe → Medikamente |
| Möbelfabrik | Schnittholz/Bretter + Stoff → Möbel |
| Konfektionsfabrik | Stoff → Kleidung |
| Schmuckmanufaktur | Gold + Silber + Geschliffene Diamanten → Schmuck |
| Fischverarbeitung | Fisch → Verarbeitete Meeresfrüchte |
| Kaffeerösterei-Endprodukt | Geröstete Kaffeebohnen → Kaffee |
| Schokoladenfabrik | Kakaomasse → Schokolade |
| Motorenwerk | Stahl + Aluminiumbleche + Kupferkabel → Motor |
| Getriebefabrik | Stahl + Aluminiumbleche → Getriebe |
| Elektromotorenwerk | Kupferkabel + Seltene Erden + Stahl → Elektromotor |
| RAM-Fertiger | Wafer + Kupfer → RAM-Speicher |
| Netzteil-Fertiger | Kupferkabel + Kunststoffteile → Netzteil |
| Gehäusefertigung | Aluminiumbleche + Kunststoffteile → Gehäuse |
| Kamerafabrik | Linsen + Computerchip + Kunststoffteile → Kamera |
| Brillenmanufaktur | Linsen + Kunststoffteile → Brille |
| Fertighaus-Montage | Ziegel + Stahl + Isoliermaterial + Fliesen + Glas → Fertighaus-Modul |

### Zwischenprodukte – Stufe 4
| Maschine | Input → Output |
|---|---|
| Chip-Fertigungsanlage | Wafer + Kupfer → Computerchip |
| Platinenbestücker | Computerchip → Platine (Steuereinheit) |

### Endprodukte (Endmontage)
| Maschine | Input → Output |
|---|---|
| Montageband (Auto) | Stahl + Motor + Getriebe + Kunststoffteile + Glas + Reifen → Auto |
| Montageband (Elektroauto) | Stahl + Aluminiumbleche + Glas + Reifen + Platine + Elektromotor + Akkupack + Kunststoffteile → Elektroauto |
| Montageband (Smartphone) | Computerchip + RAM-Speicher + Netzteil + Gehäuse + Spezialkomponenten + Akkupack + Glas → Smartphone |
| Montageband (PC) | Computerchip + RAM-Speicher + Netzteil + Gehäuse (PC-Variante) + Platine → PC |
| Montageband (Windkraftanlage) | Stahl + Beton + Rotorblätter + Kupferkabel + Spezialkomponenten → Windkraftanlage |
| Montageband (Flugzeug) | Aluminiumbleche + Stahl + Platine + Kupferkabel + Glas + Stoff + Kunststoffteile + Benzin/Diesel → Flugzeug |
| Montageband (Frachtschiff) | Stahl + Schutzlack + Benzin/Diesel + Platine + Kupferkabel + Glas → Frachtschiff |
| Kraftwerk-Montage (Kernkraftwerk) | Angereichertes Uran + Stahl + Beton → Kernkraftwerk |
| Kraftwerk-Montage (Gaskraftwerk) | Erdgas + Stahl → Gaskraftwerk |

### Generische Infrastruktur (kein Rezept, reine Werkzeuge)
Förderband, Rohrleitung, Palettierer (Stücke → Palette), Entpacker
(Palette → Stücke), Flüssig-Palettierer (Rohrleitungs-Fluss →
Flüssigkeits-Palette), Flüssig-Entpacker (Flüssigkeits-Palette →
Rohrleitungs-Fluss) – bewegen/lagern/(ent)packen Güter, produzieren
nichts selbst. Paletten sind unendlich und kostenlos (siehe
Lagersystem-Abschnitt).

## Universelles Prinzip: Jede Rohstoffgewinnung ist eine Mini-Fabrik
Dies ersetzt die frühere, auf drei Sektoren begrenzte Mechanik durch ein **einheitliches Prinzip für wirklich jeden Rohstoff**
im Spiel – Erze, Öl, Gas, Feldfrüchte, Tiere, Holz, Fisch. Nichts liefert
mehr automatisch "aus dem Nichts". Jede Extraktionsstätte wird wie eine
kleine Fabrik aufgebaut: Maschine kaufen, Transport dazwischen, Lager,
Palettierer – die gleichen Bausteine wie bei den grossen Fabriken, nur im
Kleinen.

### Die 5 Bausteine jeder Extraktionsstätte
1. **Standort:** ein entdecktes Vorkommen (Mine, Ölfeld) oder eine vom
   Spieler markierte Fläche (Feld, Weide, Waldgebiet, Meeresgebiet).
2. **Basisgebäude:** Scheune/Depot/Stationsgebäude – lagert und
   beherbergt die Fahrzeuge dieser Stätte, wenn sie nicht im Einsatz sind.
3. **Extraktionsmaschine (rohstoff-spezifisch):** kein generischer
   "Erzbagger für alles" mehr – jeder Rohstoff hat sein eigenes,
   passendes Gerät (siehe Tabelle unten).
4. **Interner Transport (kurze Strecke, eigene Fahrzeuge):** kleine,
   günstige Fahrzeuge nur für diese Stätte – bringen das Rohmaterial von
   der Extraktionsmaschine zum stätteneigenen Lager. Bei Flüssigkeiten/
   Gasen übernimmt eine Rohrleitung diese Rolle statt eines Fahrzeugs.
   **Wichtig:** diese internen Fahrzeuge sind eigenständig und kleiner/
   günstiger als die grossen Lkw/Züge/Flugzeuge des Makro-Transport-
   Netzwerks (siehe Logistik-&-Transport-Abschnitt) – unterschiedliche
   Fahrzeugpools für unterschiedliche Massstäbe.
5. **Lager + Palettierer (bzw. Tank + Flüssig-Palettierer):** das
   stätteneigene Lager sammelt das Rohmaterial, ein Palettierer packt es
   in Paletten – ab hier ist es identisch mit dem bereits etablierten
   Paletten-/Lagersystem und bereit für die Abholung durch das grosse
   Makro-Transport-Netzwerk.

### Kategorien mit ihren spezifischen Maschinen

**Minen & Steinbrüche (feste Rohstoffe): Bagger + Werks-Lkw**
Bagger baut ab → Werks-Lkw bringt Material zum stätteneigenen Lager →
Palettierer. Gilt für: Eisenerz, Kupererz, Bauxit, Lithium-Erz,
Seltene-Erden-Erz, Golderz, Silbererz, Uran-Erz, Titan-Erz, Rohdiamanten,
Kohle, Sand/Quarz, Kalkstein, Kalisalz, Schwefel, Ton.

**Öl-/Gas-/Wasserfelder (flüssig/gasförmig): Pumpe + Rohrleitung**
Pumpe fördert → Rohrleitung bringt Fluss direkt zum stätteneigenen Tank →
Flüssig-Palettierer. Kein Fahrzeug nötig, die Rohrleitung übernimmt die
Rolle des internen Transports. Gilt für: Rohöl, Erdgas, Rohwasser.

**Felder (Pflanzen): Traktor (gemeinsam) + rohstoff-spezifische
Erntemaschine**
Ein Traktor pflügt/sät auf jedem Feld (universell einsetzbar), aber die
**Ernte braucht die zur Feldfrucht passende Maschine**:
| Feldfrucht | Erntemaschine |
|---|---|
| Getreide | Mähdrescher |
| Baumwolle | Baumwollpflücker |
| Gemüse | Gemüse-Erntemaschine |
| Naturkautschuk | Kautschuk-Zapfmaschine |
| Kaffeebohnen | Kaffeepflücker |
| Kakao | Kakao-Erntemaschine |
| Heilpflanzen | Heilpflanzen-Erntemaschine |
| Trauben | Traubenvollernter |
| Zucker (Rohr/Rübe) | Zuckerrohr-/Rübenernter |

Nach der Ernte übernimmt wie bei den Minen ein interner Werks-Lkw (oder
bei kleineren Mengen ein kleiner Erntewagen) den Transport zum Lager der
Hof-Scheune, dann Palettierer.

**Weiden (Tiere): Fläche markieren + kleiner Transporter**
Spieler markiert eine Weide-Fläche (gleiches Werkzeug wie Feld/Wald,
eigenes Gebäude "Viehhof" mit Scheune). Ein **kleiner Transporter** holt
den Ertrag (Wolle, Milch, oder die Tiere selbst zur Schlachterei) von der
Weide ab und bringt ihn ins Lager der Scheune → Palettierer. Gilt für:
Rinder, Pferde, Schweine, Hühner, Lämmer, Milch (Kühe), Wolle (Schafe).

**Wald: Sägewerk + Holzfäller-Trupp** (bereits etabliert, jetzt ergänzt um
internen Transport)
Holzfäller-Trupp fällt Bäume im markierten Waldgebiet → interner Werks-Lkw
(oder der Trupp selbst transportiert kleinere Mengen) bringt Holz zum
Sägewerk-Lager → Palettierer.

**Meer: Hafen + Fischkutter** (bereits etabliert, jetzt ergänzt um internen
Transport)
Fischkutter fischt im markierten Meeresgebiet → bringt Fisch direkt zum
Hafen-Lager (der Kutter selbst übernimmt hier den Transport, kein
zusätzliches Fahrzeug nötig) → Palettierer.

### Ablauf-Beispiel: eine neue Eisenerz-Mine aufbauen
1. Spieler findet (per Scout, siehe Karte-&-Erkundung-Abschnitt) ein
   Eisenerz-Vorkommen und kauft das Land.
2. Spieler baut ein Depot (Basisgebäude) auf dem Vorkommen.
3. Spieler kauft und platziert einen Bagger direkt am Vorkommen.
4. Spieler kauft und platziert 1-2 Werks-Lkw, die zwischen Bagger und
   Depot pendeln (automatisch, sobald beide vorhanden sind).
5. Spieler baut ein kleines Lager + einen Palettierer am Depot.
6. Ab jetzt produziert die Mine automatisch Eisenerz-Paletten, bereit für
   Abholung durch das grosse Transportnetzwerk (Makro-Lkw/Zug, siehe
   Logistik-&-Transport-Abschnitt) – die gleiche Anbindung wie bei einer
   fertigen Fabrik.

### Wie es zusammenhängt: zwei Transport-Massstäbe
- **Standort-intern** (neu, dieser Abschnitt): Extraktionsmaschine →
  Werks-Lkw/Rohrleitung → Lager → Palettierer. Kurze Strecken, kleine
  eigene Fahrzeuge, keine Rasterstrassen nötig.
- **Makro-Transport** (bereits etabliert, siehe Logistik-&-Transport-
  Abschnitt): fertige Paletten von einer Stätte/Fabrik zur nächsten, über
  das globale Strassen-/Schienen-/Flugnetz, mit grossen Lkw/Zügen/
  Flugzeugen.
- Beide Ebenen nutzen dasselbe Paletten-Format (siehe Lagersystem-
  Abschnitt) – der Übergang zwischen "stätteneigen" und "global" ist
  nahtlos, sobald eine Palette im Lager steht.

### Automatische Zuteilung & Sichtbarkeit (gilt für alle Kategorien)
- Spieler steuert die internen Fahrzeuge nicht manuell – sobald Bagger/
  Erntemaschine/Pumpe und mindestens ein Transportfahrzeug vorhanden sind,
  läuft der Zyklus automatisch.
- Reicht die Fahrzeugkapazität nicht aus (z.B. ein Bagger produziert
  schneller, als ein Werks-Lkw abtransportieren kann): Warteschlange am
  Bagger, mehr Werks-Lkw kaufen löst den Engpass – gleiches Prinzip wie
  bei Fabrik-Docks.
- Alle Fahrzeuge (Bagger, Werks-Lkw, Traktor, Mähdrescher & Co.,
  Weide-Transporter, Holzfäller-Trupp, Fischkutter) sind sichtbar auf der
  Karte unterwegs – gleiches Grundprinzip wie überall sonst: sie
  visualisieren den zugrunde liegenden Zyklus/die Rate, sind keine
  einzeln kollidierenden Simulationsagenten (Zoom/LOD-Kernprinzip: Zahlen
  sind Wahrheit, Fahrzeuge sind Playback).

### Default-Entscheidungen
- Konkrete Werte (maximale Flächengrösse, Zykluszeiten, Kosten/Kapazität
  der internen Fahrzeuge) sind Platzhalter, iterativ beim Playtesting
  angepasst.
- Diese Mechanik ersetzt alle bisherigen "ein Gebäude, fixe Rate ohne
  Fahrzeuge"-Abstraktionen vollständig – es gibt keine Rohstoffquelle
  mehr ohne dieses Extraktions-Setup.
- Die kanonische Rezeptliste (siehe eigener Abschnitt) wird entsprechend
  aktualisiert: statt "Erzbagger" steht dort jetzt "Bagger + Werks-Lkw +
  Lager + Palettierer (Standort-Setup)" bzw. die passende Variante.

## Universelles Bauprinzip: Komplexe Standorte selbst geplant
Das beim Lagerhaus etablierte Muster – Gebäude/Zonen einzeln platzieren,
Docks/Schnittstellen dimensionieren, Kapazität festlegen, interne
Fahrzeuge kaufen und ihre Strecke zeichnen, Kapazitäts-Infopanel zeigt den
Engpass – ist kein Einzelfall, sondern das **generische Baumuster für
jeden komplexen Standort im Spiel**. Konkrete Anwendungen:

### Raketenkomplex
Abschussrampe, Produktionshalle für Raketenteile, Montagehalle (10
Baugruppen zusammensetzen, siehe Rakete-Abschnitt), Treibstoff-Tanklager
(mit eigenen Rohrleitungen/Flüssig-Palettierern), Schwerlast-
Transportwege zwischen den Gebäuden (für Baugruppen wie Haupttriebwerk/
Rumpfsegment), Kontrollzentrum als Anzeige-Gebäude – alles einzeln vom
Spieler platziert und dimensioniert.

### Hafen
Mehrere Kai-Liegeplätze, Kräne statt Stapler zum Be-/Entladen von
Schiffen, Lagerflächen für Container/Paletten, interne Hafen-Trucks
zwischen Kai und Lager auf gezeichneten Strecken.

### Flughafen
Start-/Landebahn, Terminal/Frachthalle, Gepäck-/Fracht-Schlepper als
interne Fahrzeuge zwischen Flugzeug und Lagerhalle, Tankwagen für
Kerosin-Betankung.

### Kraftwerk-Komplex (grössere Kraftwerke)
Brennstofflager (Kohle/Gas/Uran), interne Förderung vom Lager zum
Kessel/Reaktor, Kühlwasser-Kreislauf als eigenes Rohrnetz.

### Grosstagebau (statt einfacher Mine)
Mehrere Bagger an verschiedenen Abbaufeldern, interne Schwerlast-
Muldenkipper auf gezeichneten Strecken zur zentralen Aufbereitungsanlage
(Brecher/Sortierung), erst danach Palettierung – mehr Tiefe als die
einfache Mine aus dem Mini-Fabrik-Prinzip.

### Tanklager / Öl-Terminal
Mehrere Tanks, Pump-/Verlade-Docks für Tankwagen/-züge, internes
Rohrleitungsnetz statt Stapler-Strecken (Flüssigkeits-Variante desselben
Prinzips).

### Gemeinsamer Kern
1. Gebäude/Zonen einzeln platzieren, 2. Docks/Schnittstellen
dimensionieren, 3. Kapazität (Fläche/Tanks) festlegen, 4. interne
Fahrzeuge kaufen + Strecke zeichnen (Stapler-Kurse-Prinzip, siehe
Lagersystem-Abschnitt), 5. Kapazitäts-Infopanel zeigt den limitierenden
Faktor. Dieses generische Muster ersetzt für alle genannten Standorttypen
eine eigene, isolierte Mechanik – ein System, viele Anwendungen.

## Strom & Energieversorgung

### Grundprinzip: selbst produzieren oder zukaufen
Strom ist eine eigene Ressourcenkategorie, kein physisches Palettengut.
Zwei Quellen, die sich ergänzen:
- **Selbst produzieren:** Kraftwerke (Windkraftanlage, Kernkraftwerk,
  Gaskraftwerk – siehe Energieerzeugung-Abschnitt; weitere Varianten wie
  Solar-/Kohle-/Wasserkraftwerk denkbar über das Produktfamilien-System)
  speisen Strom ins Netz ein.
- **Zukaufen:** fehlender Strom wird automatisch importiert, zu einem
  festen Preis (wie beim Händler-Verkauf, siehe Wirtschaft-Abschnitt),
  **unbegrenzt verfügbar** – nie ein hartes Blackout durch Kapazitätsmangel,
  nur laufende Kosten. Passt zum verzeihenden Grundgefühl (siehe
  Balancing-Abschnitt).

### Überschuss verkaufen (symmetrisch zum Zukauf)
Produziert ein Kraftwerk mehr Strom, als die angeschlossenen Gebäude
verbrauchen, wird der Überschuss automatisch **ins Netz eingespeist und zu
einem (etwas niedrigeren) Preis vergütet** – spiegelbildlich zum
Import-Zukauf, wie beim Rohstoff-Händler (siehe Wirtschaft-Abschnitt).
Macht Kraftwerksbau zu einer eigenen kleinen Einnahmequelle statt nur
Kostenvermeidung. Erscheint als eigene Position ("Energiehandel": Kosten
Zukauf vs. Erlös Verkauf) im globalen Statistik-Menü. Ein Kraftwerk kann
auch rein als **Investment** betrieben werden – nur Strom verkaufen, ohne
selbst angeschlossene Fabrik (siehe Investitionen-&-Kapitalmarkt-
Abschnitt).

### Eigene Infrastruktur: Stromleitungen
Strom braucht wie Strassen/Schienen/Rohrleitungen eine physische Leitung
zwischen Kraftwerk (bzw. Import-Einspeisepunkt) und Verbraucher – drittes
Infrastruktur-Netz neben Strassen/Schienen/Flugrouten, im selben globalen
Rastersystem gebaut (siehe Logistik-&-Transport-Abschnitt).

### Anschluss auf Gebäude-Ebene, Verbrauch auf Maschinen-Ebene
- Der Spieler muss nur **das Gebäude als Ganzes** ans Stromnetz anschliessen
  (eine Leitung zum Gebäude, ähnlich einem Dock) – keine Verkabelung
  einzelner Maschinen nötig.
- Intern hat aber **jede Maschine ihren eigenen Stromverbrauchswert**
  (Teil ihrer Maschinendaten, wie Durchsatz oder Baukosten), die sich zum
  Gesamtbedarf des Gebäudes aufsummieren. Ein angeschlossenes Gebäude
  versorgt automatisch alle Maschinen darin.
- Reicht das Stromnetz (eigene Produktion + automatischer Import) nicht
  aus: gleicher Bottleneck-Mechanismus wie bei fehlenden Rohstoffen –
  betroffene Maschinen drosseln/stoppen, kein Absturz des ganzen Spiels.

### Verhältnis zu Phase 0
Im isolierten Testareal (siehe Phase-0-Bauauftrag) gibt es noch keine
Weltkarte und damit keine echten Stromleitungen zu verlegen. Für Phase 0
reicht ein vereinfachter Debug-Stromanschluss (z.B. automatisch "verbunden"
im Testareal, oder über die `/god`-Debug-Konsole abgedeckt) – das echte
Leitungsnetz ist Teil von Phase 1/2, sobald die Weltkarte existiert.

### Default-Entscheidungen
- Import-Preis ist ein Platzhalterwert, iterativ beim Playtesting
  angepasst – vermutlich bewusst etwas teurer als Eigenproduktion, damit
  sich Kraftwerksbau langfristig lohnt.
- Genaue Stromverbrauchswerte pro Maschinentyp: Platzhalter, Teil der
  gleichen Balancing-Iteration wie Durchsatz/Kosten.


Mischung aus Anno (Produktionsketten), Factorio (Logistik-Puzzle), mit
einem Rimworld-artigen Zoom-Trick für Detailtiefe.
