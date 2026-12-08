# Game Brief: Aether Matrix: Guardians of the Core

## In your words
un visual novel basé sur le modele du serious game comme celui ci : https://taxheaven3000.com/ l'idée clé est de montrer en quoi il est important de surveiller la qualité des données pour un data manager au sein d'une entreprise pharmaceutique, Voici une proposition de scénario pour un Visual Novel, entièrement anonymisée, qui met en avant la Data Quality comme enjeu vital et élève le rôle du Data Manager (DM) de tâche administrative à celui de « Gardien du Noyau ».
Concept: Aether Matrix – Guardians of the Core. La mégastructure de recherche Aetheria repose sur une immense matrice de données connectées (la Business View). La menace, "l'incendie silencieux": une corruption lente dans le système source (le Noyau Master-Vault) — une date invalide, une valeur manquante, un doublon d'identifiant — qui s'effondre en cascade vers les rapports, tableaux de bord et IA en aval. Protagoniste: un jeune chercheur promu Data Warden (Data Manager), dans une équipe débordée et à fort turnover. "Corriger à la source" est la règle d'or: nettoyer un rapport ne sert à rien si la donnée d'origine reste défaillante. Les 8 rituels de contrôle (Volume, Unicité, Nulls, Cohérence...) sont les outils de défense. Arc en 3 actes (subit son rôle / mentor, Monitors / interlocuteur incontournable). Casting: le Champion mentor, le Data Owner sceptique, l'Archiviste débordé. Mécaniques: enquête sur les lignes défaillantes (Failing Rows), compte à rebours stratégique (100 % du périmètre critique sous contrôle avant le jalon), dialogues de conviction avec tableaux de bord.
Palette: Bleu Nuit #24226A, Bleu Royal #323C8E, Bleu Clair #D4DEF2, Orange #F55B41, Blanc #FFFFFF, Violet #9C7DCC, Turquoise #47BFD9, Jaune #FDC400, Vert #91C461. Style visuel simple, humour absurde apprécié, tout en anglais; l'utilisateur peut réécrire les dialogues ou juger les lignes.
1. Cadre: "ok avec le ton, pour le cadre, on peut faire un truc sur un super labo qui bosse sur créer des super héros par ex, et donc les erreurs ça fait des pouvoirs pourris (type transformer ce qu'on touche en spaghetti, plutot que de l'or), la super ouie selective, invincible uniquement au soleil avec un taux d'uv ultra specifique ... pour le reste invente"
2. Liberté: "pitch isn't revolving around the exemple, the names and rituals are ideas, if something seems like it will have more impact and be funnier / will allow people to learn and retain more about why data quality is key then go for it. ok for the rest, build it"

After play: pour le style visuel, c'est très bleu bleu, possible de nuancer un peu plus avec le bleu clair pour éviter la surcharge ?

**Pitch:** In a lab that manufactures superheroes, you are the new Data Warden, and every bad value that slips into the source vault comes out the other end as a hero with a useless power. *(inferred (strong))*

**Genre:** visual novel with an investigation board (a short scene, choices, 3+ endings).

**Controls:** click or Space/Enter to advance, click or keys 1-3 to choose, click rows and tool buttons on the investigation board, `L` for the log, a text-speed setting, `P` or Esc for pause.

**Question:** does a short, absurd scene make "fix it at the source, not in the report" stick, because the player watches the damage travel downstream? *(guessed)*

**Hooks:** every data error is a visibly ruined superhero (golden touch becomes spaghetti touch); polishing the report never fixes the hero, only fixing the source does. The joke is the lesson.

**Intent:** none.

## Look and references
- Look: 2D flat vector, static scenes, a bright lab-corporate-comic feel. Light Blue #D4DEF2 and White are the ground (walls, HUD, board, trace and report screens); Night Blue #24226A and Royal Blue #323C8E are accents only (outlines, headers, a few anchor panels, the pipeline's idle steps); Orange #F55B41 = alerts, failing rows and corruption; Turquoise #47BFD9 = the checks/tools; Green #91C461 = validated; Yellow #FDC400 = deadline and warnings; Violet #9C7DCC = the mentor's accent. Characters are drawn from flat shapes with big expressive faces that change per line, each with a different silhouette. Signature: every hero has a "power label" tag that visibly corrupts (a noodle scribble where the gold should be). No emoji, no plain circles standing in for figures. *(palette: you said; rest: guessed)*
- References: the taxheaven3000-style serious game (short scenes, a point to prove, humour carries it), described by you; the link itself was not opened. *(inferred)*
- View: 2D · Camera: static (renderer: dom).

## First minute
The Warden's badge prints, misspelled. A cheerful intercom welcomes them to the Hero Factory. The mentor hands over a coffee and the first alert goes off: a newly released hero, "Golden Touch", has turned the cafeteria into spaghetti. The player clicks the red alert, the board opens on 6 rows of hero records, and the first check (look for blanks) lights one row orange. The hook pays off when that blank is traced to the intake form: one missing field made a whole superpower.

## Challenge
Real trouble arrives at minute 3-4: three more heroes fail at once (hearing only the wrong sounds, invincible only at one exact UV level, a flight that works only downwards) and the launch clock starts ticking. Patching a report downstream feels fast and works for one scene, then the same error comes back bigger, with the Director louder. A wrong call never ends the game: it sends you to a worse ending. What grows later: more checks, more feeds, more owners.

## Core loop
- An alert fires on a hero → open the failing rows and run a check to find the pattern.
- Trace the pattern to the point of entry in the source vault.
- Choose: patch the report downstream (fast, dull, comes back) or fix it at the source (slower, holds).
- The story answers at once (faces, a sound, a dashboard that changes) → next alert, until the launch.

## Goal & fail state
- Win: get the critical datasets under an automated check before the launch milestone and convince the Director to fund the source fix. Three or more named endings; bad choices lead to worse endings, never a dead end. A session feels complete at an ending screen that says how many endings exist and offers play again.

## Features
- [x] Dialogue box with speaker names, faces that change with the line, a soft blip per speaker, a text-speed setting and a log
- [x] Failing-rows investigation board where the player runs 4+ checks and flags suspect records
- [x] A trace from the failing hero back through the pipeline to the source, shown as a cascade on screen
- [x] Source-vs-patch choices, with consequences visible in the dashboards
- [x] A conviction scene with the sceptic Director, won by showing the dashboard
- [x] 3+ named endings, an end screen, play again from the first choice
- [x] Save at every choice and from pause
- [x] Launch deadline counter (thin stand-in)

## Your systems
- failing-rows investigation board · in the slice
- control checks (the rituals): 4 in the slice · in the slice *(guessed)*
- launch deadline countdown · thin stand-in *(guessed)*
- cascade view from source to reports · in the slice *(guessed)*
- automated sentinels (Monitors) · later
- Acts 2 and 3, the full cast, the other checks · later

## Keep
-

## Avoid
- No lecture: no wall of text explaining data quality; the player learns by seeing the damage.
- No emoji as art.
- No dead-end game over.
- Never a copy of taxheaven3000's name, art or text.

## Out of scope
- Acts 2 and 3, the full cast and the other 4 checks: grow it
- Automated sentinels (Monitors): grow it
- A skip key for lines already read: change it after play
- A gallery of art and endings: grow it

## Build order
1. One complete session: alert → investigate with 4 checks → trace to source → patch-or-source choice → Director scene → one of 3+ endings.

---
**Kill condition:** if the source-vs-patch choice does not feel meaningful after two rewrites of the scene. *(guessed)*

**Who it's for / what they feel:** data managers and their colleagues, in a short funny sitting; they should leave quoting "fix it at the source". *(inferred (strong))*

**Games you love / don't:** the taxheaven3000 serious-game format (described, not opened). *(you said)*
