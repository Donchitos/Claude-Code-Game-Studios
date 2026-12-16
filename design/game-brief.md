# Game Brief: Globaler Wirtschafts-Gott-Simulator – Phase 0: Fabrik-Modus

## In your words
Das vollständige Konzept, Wort für Wort und unverändert: `design/CONCEPT.md`
(von Silvan, Dezember 2026, ca. 2'360 Zeilen). Dieser Brief fasst nur den
Teil "🎯 PHASE 0 – BAUAUFTRAG" zusammen; bei Widerspruch gilt das Konzept.

**Pitch:** Ein Fabrik-Editor, in dem du von Rohstoff-Docks bis zur Endmontage komplette Industrieketten planst – bis hin zu Smartphone, Elektroauto und Flugzeug – und an den Zahlen siehst, wo dein Layout bremst.

**Genre:** Fabrik-Automatisierung / Aufbau-Simulation (Phase 0 eines späteren Wirtschafts-Gott-Simulators)

**Controls:** Maus und Tastatur (PC). Linksklick platziert, Ziehen zeichnet Bänder, Rohre und Stapler-Strecken; R dreht; Rechtsklick/Entf reisst ab; freie Dreh-/Neige-Kamera (Scrollen = Zoom, Mitteltaste = Drehen); Tab wechselt Live-/Edit-Modus; Pfeil-Buttons wechseln Stockwerk; Taste für die Debug-Konsole. *(inferred (strong))* bei den genauen Tasten.

**Question:** Bleibt der Editor auch bei den sieben tiefen Referenzketten gut bedienbar, und macht das Finden und Lösen von Engpässen Spass?

**Hooks:** Layout-Qualität bestimmt den echten Durchsatz (Weglänge, Kreuzungen, Puffer); jeder Engpass ist diagnostizierbar (Stats, `/showbottlenecks`); Blueprints machen eine gute Fabrik beliebig oft platzierbar; alles datengetrieben, neue Produkte ohne Code.

**Intent:** no goal to reach (you said: Sandbox-Testareal, Meilensteine erst später) · soft or no failure (you said: verzeihend, Abriss gibt vollen Preis zurück)

## Look and references
- Look: Sauberes, realistischeres Low-Poly in 3D; Maschinen sehen sektor-spezifisch aus (keine umgefärbten Boxen). GUI dunkel, Glassmorphism-Karten mit runden Ecken; Anthrazit-Hintergrund, Petrolblau als Akzent, Türkis als zweite Diagrammfarbe, Ampel Grün/Gelb/Rot für Zustände, Violett für Besonderes, Grau für inaktiv. Tooltips mit Mini-Grafik.
- References: Factorio (Logistik-Puzzle, Layout bestimmt Durchsatz); Anno (Produktionsketten); Google Earth 3D (freie Dreh-/Neige-Kamera).
- View: 3D · Camera: frei dreh- und neigbare Kamera über dem Raster (2×2 m pro Zelle), wie Google-Earth-3D.

## First minute
Das Testareal ist leer. Der Spieler platziert ein Fabrik-Grundstück (Klein 10×10), wechselt in den Edit-Modus (Zeit pausiert), setzt ein Eingangs-Dock für Eisenerz und Kohle, einen Hochofen und ein Ausgangs-Dock und verbindet sie mit Förderbändern. Zurück im Live-Modus laufen Stücke über die Bänder, das Stats-Panel zeigt Ist- gegen Soll-Durchsatz. Ein zu langes Band oder eine Kreuzung drückt die Zahl sichtbar – der Hook greift.

## Challenge
Ab der ersten zweistufigen Kette (z. B. Stahl → Bleche) reichen Puffer und Bandwege nicht mehr: Maschinen stehen still, `/showbottlenecks` färbt sie rot. Später verlangen die Referenzprodukte mehrere gekoppelte Grundstücke, Lagerhäuser mit Regalen und Staplern und Rohrleitungen für Flüssigkeiten. Scheitern kostet nichts ausser Zeit: Abriss gibt den vollen Preis zurück.

## Core loop
- Kette planen und im Edit-Modus bauen (Maschinen, Bänder, Rohre, Docks, Lager)
- Im Live-Modus laufen lassen und Stats/Engpässe lesen
- Layout umbauen, bis der Durchsatz stimmt; gute Fabrik als Blueprint sichern
- Nächstes, tieferes Produkt angehen, ggf. über mehrere gekoppelte Fabriken

## Goal & fail state
- Ziel: jedes der sieben Referenz-Endprodukte (Elektroauto, Auto, Smartphone, PC, Windkraftanlage, Flugzeug, Frachtschiff) von den Rohstoff-Docks bis zur Endmontage bauen; Stats zeigen nachvollziehbar die Engpässe, Layout-Änderungen haben messbaren Effekt.
- Kein Scheitern: Sandbox. Eine Sitzung fühlt sich fertig an, wenn eine Kette mit Soll-Durchsatz läuft.

## Features
- [x] Testareal mit Raster und Fabrik-Grundstücken (10×10 / 20×20 / 30×30), Live-/Edit-Modus
- [ ] Datengetriebene Produkte, Rezepte und Maschinen (Stufen I–III) aus JSON; alle Rezepte der kanonischen Liste *(Schritt 2: alle 84 Maschinen und 121 Produkte als Daten, Stufen I–III ausbaubar; Schritt 3: auch die 12 Maschinen mit Flüssigkeiten laufen über Rohrleitungen)*
- [ ] Förderbänder, Rohrleitungen, Palettierer/Entpacker (fest und flüssig); Layout beeinflusst Durchsatz *(Schritt 1: Bänder mit Kurven-Malus; Schritt 3: Rohrnetze mit Durchfluss-Grenze und Längenverlust, alle vier Paletten-Umwandler, Docks verladen Paletten mit eigener Rate)*
- [ ] Docks (Lkw/Zug) mit fixer Rohstoffrate; Dock-zu-Dock-Kopplung benachbarter Fabriken *(Lkw-Docks fertig; Eingangs-Docks liefern jedes Produkt, auch Zwischenprodukte; Schritt 4: Kopplung Ausgang → Eingang zwischen Fabriken; Zug-Docks fehlen noch)*
- [x] Lagerhaus mit Regalen, Stapler-Strecken und kollisionsfreien Staplern; Maschinenpuffer *(Schritt 1: Maschinenpuffer; Schritt 5: Regale, Strecken, Stapler, Lager-Infofeld mit Engpass)*
- [x] Stats-Panel pro Maschine und Fabrik, Tooltips, Debug-Konsole mit allen Befehlen
- [ ] Blueprints speichern und platzieren; mehrstöckige Fabriken; Speichern/Laden; Soundeffekte *(Schritt 4: Blueprints ganzer Fabriken fertig)*

## Your systems
- Testareal & Fabrik-Grundstücke · in the slice
- Datengetriebenes Rezept-/Maschinen-System · in the slice
- Förderbänder & Layout-Durchsatz · in the slice
- Stats-Panel & Engpass-Anzeige · in the slice
- Debug-Konsole · in the slice
- Docks mit fixer Rate · thin stand-in
- Rohrleitungen & Flüssigkeiten · in the slice
- Palettierer/Entpacker · in the slice
- Lagerhaus, Regale & Stapler · in the slice
- Dock-Kopplung mehrerer Fabriken · in the slice
- Blueprint-System · in the slice
- Mehrstöckige Fabriken · later
- Maschinen-Stufen I–III · in the slice
- Baukosten (rudimentär) · later
- Speichern & Laden · later
- Soundeffekte · later
- GUI im Glassmorphism-Stil · thin stand-in *(guessed)*
- Sektor-spezifische 3D-Modelle · thin stand-in *(guessed)* (Baukasten-Formen pro Sektor bis echte Modelle da sind)

## Keep
-

## Avoid
- Hart codierte Produkte, Rezepte oder Maschinen
- Godot-3-API; nur Godot 4 (typisiertes GDScript)
- Simulation mit Darstellung vermischt (Multiplayer kommt später)
- Komplexe 3D-Modelle selbst per KI generieren; stattdessen Asset-Anfrage an Silvan
- Engpässe ohne Diagnosemöglichkeit
- Generische, nur umgefärbte Boxen als "fertige" Maschinen

## Out of scope
- Weltkarte, Zoom/LOD-System, Landkauf, Städte
- Echte Wirtschaft (Preise, Einnahmen, laufende Kosten), Kapitalmarkt
- Echtes Makro-Transportsystem und automatischer Routenplaner
- Multiplayer (nur die Architektur bleibt vorbereitet)
- Tutorial, Meilensteine/Freischaltungen, Skilltree
- Mobile/Touch

## Build order
1. Vertikaler Schnitt: Testareal + ein Grundstück, Edit-/Live-Modus, JSON-Datenschicht, Bänder, Dock mit fixer Rate, eine Kette Eisenerz + Kohle → Eisen → Stahl, Stats-Panel und `/showbottlenecks`, Debug-Konsole (`/spawnbox`, `/god`, `/help`). Beweist: Layout ändert den Durchsatz messbar.
2. Alle festen Rezepte und Maschinen (Stufen I–III) aus den Daten, unterschiedliche Rastergrössen; erstes Referenzprodukt (PC) baubar. *(gebaut; Kunststoff-Granulat kommt bis Schritt 3 per Dock, weil es aus Rohöl entsteht. Ergänzt: Gehäusefertigung (PC) aus Aluminium- und Stahlblechen für das PC-Gehäuse.)*
3. Rohrleitungen, Flüssigkeiten, Palettierer/Entpacker. *(gebaut; Flüssigkeiten in Litern, ein Netz = eine Flüssigkeit, 1200 L/min pro Netz, ab 16 Rohrstücken Verlust. Rohre dürfen über Bänder laufen. Docks: 6 Paletten/min zusätzlich zu 90 Stück/min. Platzhalter: 50 L pro Raffinerie-Zyklus, 1000 L pro Tank-Palette.)*
4. Mehrere Grundstücke mit Dock-Kopplung; Blueprints. *(gebaut; Kopplung: 8 s Fahrzeit, höchstens 30 Ladungen unterwegs, Stau beim Sender wenn der Empfänger steht. Blueprint = ganze Fabrik nach Konzept, als neues Grundstück platziert, voller Baupreis, ohne Kopplungen; gespeichert in user://blueprints.json.)*
5. Lagerhaus mit Regalen, Stapler-Strecken und Staplern. *(gebaut; das Lager ist kein eigenes Gebäude, sondern wird im Fabrik-Raster gebaut. Jeder Stapler wird im Infofeld von Hand eingestellt (wie im Konzept): Abholen bei (Eingangs-Dock ohne Band, Palettierer oder Regale) und Bringen zu (Regale, Ausgangs-Dock oder Entpacker). Ohne Einstellung steht er. Verkehr: Gegenverkehr erlaubt, gleiche Richtung reiht sich ein, an Kreuzungen warten, nach 2.5 s Umweg suchen. Platzhalter: Stapler 1.5 Zellen/s, 1.5 s Auf-/Abladen, 2'500 $; Regal 8 Plätze, 300 $. Händler-Notausgang bei vollem Lager fehlt noch, weil es noch keine Wirtschaft gibt.)*
6. Mehrstöckige Fabriken, Speichern/Laden, Baukosten, Sound, GUI-Feinschliff; alle sieben Referenzprodukte durchspielen. *(in Teilen: 6a Stockwerke gebaut; jedes Stockwerk ein eigenes Raster, Pfeil-Buttons und Bild auf/ab wechseln, Stockwerke darüber ausgeblendet. Docks nur im EG. Verbindungen Vertikal-Förderband (Stückgut 60/min), Lastenaufzug (Paletten 4/min, auch für Stapler) und Steigleitung (1'200 L/min), Richtung rauf/runter einstellbar. Platzhalter: höchstens 4 Stockwerke, 20 $ pro Zelle. 6b Speichern/Laden gebaut: ein fortlaufender Spielstand (user://savegame.json), Knopf und /save, /load, automatisch alle 5 Minuten; speichert Layout und Inhalt aller Fabriken und Kopplungen, nicht die Ware unterwegs. 6c gebaut, nur das Nötige: Meldungsliste nach Schwere mit Sprung zur Stelle, Platzhalter-Töne (Bauen, Abreissen, Alarm, erste Lieferung) und ruhige Musik aus Zahlen erzeugt, einfaches Einstellungen-Menü, "Zuletzt verwendet". Grafik-, Sound- und GUI-Feinschliff macht Silu bewusst erst, wenn alle Funktionen drin sind (2026-12-16). 6d gebaut: `/demo referenz <produkt>` baut für jedes der sieben Referenzprodukte die ganze Kette ab Rohstoff-Docks, eine Fabrik pro Maschine, gekoppelt; ein Test lässt alle sieben laufen, jedes wird nach 146–226 s Spielzeit geliefert. 6e (fehlende Konzept-Funktionen): Zug-Dock als Bahnsteig über 4 Randzellen, Band-Kreuzung (Ware fährt geradeaus, 70 % Tempo, damit Kreuzungen Durchsatz kosten), Stromwert pro Maschine mit Summe pro Fabrik, im Testareal automatisch angeschlossen. Händler-Notausgang bei vollem Lager braucht die Wirtschaft und bleibt für Phase 1.)*

---
**Kill condition:** Wenn das Verbinden einer dreistufigen Kette nach zwei Bedien-Runden noch umständlich wirkt, Editor-Steuerung überdenken, bevor weitere Systeme dazukommen.

**Who it's for / what they feel:** Aufbau- und Optimierungsfans; das Gefühl, aus Chaos eine saubere, laufende Produktionskette zu machen.

**Games you love / don't:** Anno (Produktionsketten), Factorio (Logistik-Puzzle).
