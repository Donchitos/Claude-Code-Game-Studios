# Game Brief: Aether Matrix: Guardians of the Core

## In your words
un visual novel basé sur le modele du serious game comme celui ci : https://taxheaven3000.com/ l'idée clé est de montrer en quoi il est important de surveiller la qualité des données pour un data manager au sein d'une entreprise pharmaceutique, Voici une proposition de scénario pour un Visual Novel, entièrement anonymisée, qui met en avant la Data Quality comme enjeu vital et élève le rôle du Data Manager (DM) de tâche administrative à celui de « Gardien du Noyau ».
Concept: Aether Matrix – Guardians of the Core. La mégastructure de recherche Aetheria repose sur une immense matrice de données connectées (la Business View). La menace, "l'incendie silencieux": une corruption lente dans le système source (le Noyau Master-Vault) — une date invalide, une valeur manquante, un doublon d'identifiant — qui s'effondre en cascade vers les rapports, tableaux de bord et IA en aval. Protagoniste: un jeune chercheur promu Data Warden (Data Manager), dans une équipe débordée et à fort turnover. "Corriger à la source" est la règle d'or: nettoyer un rapport ne sert à rien si la donnée d'origine reste défaillante. Les 8 rituels de contrôle (Volume, Unicité, Nulls, Cohérence...) sont les outils de défense. Arc en 3 actes (subit son rôle / mentor, Monitors / interlocuteur incontournable). Casting: le Champion mentor, le Data Owner sceptique, l'Archiviste débordé. Mécaniques: enquête sur les lignes défaillantes (Failing Rows), compte à rebours stratégique (100 % du périmètre critique sous contrôle avant le jalon), dialogues de conviction avec tableaux de bord.
Palette: Bleu Nuit #24226A, Bleu Royal #323C8E, Bleu Clair #D4DEF2, Orange #F55B41, Blanc #FFFFFF, Violet #9C7DCC, Turquoise #47BFD9, Jaune #FDC400, Vert #91C461. Style visuel simple, humour absurde apprécié, tout en anglais; l'utilisateur peut réécrire les dialogues ou juger les lignes.
1. Cadre: "ok avec le ton, pour le cadre, on peut faire un truc sur un super labo qui bosse sur créer des super héros par ex, et donc les erreurs ça fait des pouvoirs pourris (type transformer ce qu'on touche en spaghetti, plutot que de l'or), la super ouie selective, invincible uniquement au soleil avec un taux d'uv ultra specifique ... pour le reste invente"
2. Liberté: "pitch isn't revolving around the exemple, the names and rituals are ideas, if something seems like it will have more impact and be funnier / will allow people to learn and retain more about why data quality is key then go for it. ok for the rest, build it"

After play: pour le style visuel, c'est très bleu bleu, possible de nuancer un peu plus avec le bleu clair pour éviter la surcharge ?

After play (2): "ok, après essai, le scenario et le dialogue sont assez étranges, l'humour fonctionne à peu près mais ça manque de logique et d'explications, il n'y a pas d'explications sur qui ont est ce qu'on fait la et dans l'ensemble c'est complexe à suivre. pour les exercices, pareils, gros manque de clarté je trouve, il faudrait peut etre revoir pour qu'ils soient bien plus sérieux er proche d'une strucutre réelle. On va enlever le terme data warden et remettre data manager, dont le but est d'aider les scientifiques qui créent des super héros et les erreurs entrainent des faux pouvoirs pourris comme mis en avant précédemment. Pour le style d'écriture, tu peux regarder comment j'écris pour t'en inspirer, évitons les phrases qui font trop ia notamment"

After play (3): direction narrative retravaillée avec une autre IA et validée: jeu = Aether Matrix, labo = Hero Lab. Moira = mentor compétente, chaleureuse, un peu désabusée, jamais sarcastique par défaut, qui laisse de plus en plus d'autonomie. Le robot s'appelle Sifflet (le nom de l'outil de data quality): compétent, enthousiaste, utile, drôle par sa logique. Gerald = une agrafeuse issue d'une expérience ratée; il s'éveille peu à peu à chaque correction à la source (bruit, tentative de parler, quelques mots, petites jambes), s'enfuit en criant "I'M ALIVE!" dans la bonne fin, dit "I'm..." puis se tait dans la fin intermédiaire, reste agrafeuse dans les mauvaises fins. Univers absurde, personnages sérieux; anglais britannique simple; ne pas mettre une blague dans chaque réplique. L'utilisateur laisse le ton du Directeur et d'Otis à ma main; l'écriture s'inspire de sa façon d'écrire (simple, directe).

**Pitch:** In a lab that manufactures superheroes, you are the new Data Manager at Hero Lab. Scientists type each hero's specs into a form, a machine builds the powers from them, and every bad value that gets in comes out as a hero with a rotten power. You help the scientists by running data quality checks, finding where each error starts, and fixing it there. *(inferred (strong))*

**Genre:** visual novel with an investigation board (a short scene, choices, 3+ endings).

**Controls:** click or Space/Enter to advance, click or keys 1-3 to choose, on the check board: keys 1-4 pick a rule, Left/Right pick a column, `R` runs the check, Up/Down + Enter inspect a row, `E` logs the issues, `L` for the log, a text-speed setting, `P` or Esc for pause.

**Question:** does a short, absurd scene make "fix it at the source, not in the report" stick, because the player watches the damage travel downstream? *(guessed)*

**Hooks:** every data error is a visibly ruined superhero (golden touch becomes spaghetti touch); polishing the report never fixes the hero, only fixing the source does. The joke is the lesson.

**Intent:** none.

## Look and references
- Look: 2D flat vector, static scenes, a bright lab-corporate-comic feel. Light Blue #D4DEF2 and White are the ground (walls, HUD, board, trace and report screens); Night Blue #24226A and Royal Blue #323C8E are accents only (outlines, headers, a few anchor panels, the pipeline's idle steps); Orange #F55B41 = alerts, failing rows and corruption; Turquoise #47BFD9 = the checks/tools; Green #91C461 = validated; Yellow #FDC400 = deadline and warnings; Violet #9C7DCC = the mentor's accent. Characters are drawn from flat shapes with big expressive faces that change per line, each with a different silhouette. Signature: every hero has a "power label" tag that visibly corrupts (a noodle scribble where the gold should be). No emoji, no plain circles standing in for figures. *(palette: you said; rest: guessed)*
- References: the taxheaven3000-style serious game (short scenes, a point to prove, humour carries it), described by you; the link itself was not opened. *(inferred)*
- View: 2D · Camera: static (renderer: dom).

## First minute
Moira, the senior data manager, welcomes the new Data Manager, introduces Gerald the stapler, and explains in plain words what the lab does, how a hero moves from entry form to registry to power engine to launch report, and what the four steps of the job are. Sifflet, the data quality tool, introduces itself, then the first alert goes off: Midas Pastas Jr. has turned vehicle number 31 into spaghetti. The board opens on the hero_specs dataset, the player runs a Completeness check on power_type, and 3 of 8 rows fail. The hook pays off when the blank is traced to the entry form, where the field is optional.

## Challenge
Four cases arrive on four days, one at a time (an empty required field, a duplicate ID, values that disagree with each other, a load of 4,000 rows instead of 40), each needing a different rule and a different column, and the launch clock keeps ticking. Correcting a report downstream feels fast and works for one scene, then the same error comes back, with the Director louder. A wrong call never ends the game: it sends you to a worse ending. What grows later: more checks, more feeds, more owners.

## Core loop
- An alert fires on a hero → pick a rule and a column on the check board, run it, and read the report (rows that pass, threshold, pass or fail).
- Review the failing rows, then trace the error through entry form, registry, power engine and report to the first step where the data is wrong.
- Choose: correct the report (fast, comes back), add a workaround rule in the engine (hides it), or fix the origin and add a monitor (slower, holds).
- The story answers at once (faces, a sound, a dashboard that changes) → next alert, until the launch.

## Goal & fail state
- Win: get the critical datasets under an automated check before the launch milestone and convince the Director to fund the source fix. Three or more named endings; bad choices lead to worse endings, never a dead end. A session feels complete at an ending screen that says how many endings exist and offers play again.

## Features
- [x] Dialogue box with speaker names, faces that change with the line, a soft blip per speaker, a text-speed setting and a log
- [x] Check board on a real dataset: the player picks a rule (completeness, uniqueness, consistency, volume) and a column, reads a monitor-style report, and logs every issue the case contains
- [x] A trace from the failing hero back through the pipeline to the source, shown as a cascade on screen
- [x] Fix choices (correct the report, workaround, fix the origin), with consequences visible in an issue log and a data quality meter
- [x] A conviction scene with the sceptic Director, won by showing the dashboard
- [x] 3+ named endings, an end screen, play again from the first choice
- [x] Save at every choice and from pause
- [x] Launch deadline counter, spare time hours, and a count of monitors set up
- [x] Gerald the stapler: drawn on a table next to Moira, changes with each source fix, and reacts differently in each ending

## Your systems
- failing-rows investigation board · in the slice
- data quality rules (completeness, uniqueness, consistency, volume): 4 in the slice, 4 more shown locked · in the slice *(guessed)*
- launch deadline countdown · thin stand-in *(guessed)*
- cascade view from source to reports · in the slice *(guessed)*
- monitors: counted when a source fix adds one; they do not run as a system · thin stand-in
- Acts 2 and 3, the full cast, the other checks · later

## Keep
-

## Avoid
- No wall of text: the job, the pipeline and the four steps are explained in short plain steps with a picture each, and after that the player learns by doing and by seeing the damage.
- No emoji as art.
- No dead-end game over.
- Never a copy of taxheaven3000's name, art or text.

## Out of scope
- Acts 2 and 3, the full cast and the other 4 checks: grow it
- Monitors as a running system: grow it
- A skip key for lines already read: change it after play
- A gallery of art and endings: grow it

## Build order
1. One complete session: alert → investigate with 4 checks → trace to source → patch-or-source choice → Director scene → one of 3+ endings.

---
**Kill condition:** if the source-vs-patch choice does not feel meaningful after two rewrites of the scene. *(guessed)*

**Who it's for / what they feel:** data managers and their colleagues, in a short funny sitting; they should leave quoting "fix it at the source". *(inferred (strong))*

**Games you love / don't:** the taxheaven3000 serious-game format (described, not opened). *(you said)*
