# Aether Matrix: script

Generated from `index.html` by `tools/export-script.js`. Edit the lines in `index.html`, then run the tool again.

Reading guide: `[mood]` is the face shown. `-> label` is where a choice or jump goes. Lines with numbers (recurrence counts) show a sample value.

*Welcome to Hero Lab, where scientists design the superheroes of tomorrow.*

*Here, data is essential. It defines every hero's specs, abilities and even appearance. All of it goes into powerful machines that bring the heroes to life.*

*But what happens when the data is wrong? A hero who was supposed to turn everything into gold might turn everything into spaghetti instead. Golden spaghetti, admittedly. That's still not the plan.*


### first_choice

**MOIRA VAULT** [happy]: Oh, welcome! You must be our new Data Manager. Lovely to meet you.

**MOIRA VAULT** [neutral]: I do hope you stay a bit longer than the last one. Nine days. Poor thing.

**MOIRA VAULT** [happy]: I'm Moira Vault. I've been here for 31 years, so don't worry, I'll help you find your feet. Oh, and this is Gerald.

*She holds up a stapler. Gerald looks like a stapler.*

**MOIRA VAULT** [neutral]: He was meant to be an invincible metal machine. Then there was a mistake in the data. I kept him.

> **CHOICE:** Moira is waiting for your first question.
> 1. "What exactly is my job?"  -> q1
> 2. "What happens when the data is wrong?"  -> q2
> 3. "Is Gerald okay?"  -> q3


### q1

**YOU, DATA MANAGER** [think]: What exactly is my job?

**MOIRA VAULT** [neutral]: Making sure the data is right before anyone builds a hero from it. I'll show you how that works.

-> explain


### q2

**YOU, DATA MANAGER** [shock]: What happens when the data is wrong?

**MOIRA VAULT** [neutral]: You get this.

_[card: hero:midas]_

**MOIRA VAULT** [sad]: Midas Pastas Jr. should turn things into gold. His spec sheet had an empty field, so he turns things into spaghetti. We'll come back to him.

-> explain


### q3

**YOU, DATA MANAGER** [think]: Is Gerald okay?

**MOIRA VAULT** [smug]: He's fine. He's never complained. Right, let me show you around.

-> explain


### explain

_[card: pipeline step 0]_

**MOIRA VAULT** [neutral]: Here's how a hero gets made. First, the scientists type the specs into the entry form.

_[card: pipeline step 1]_

**MOIRA VAULT** [neutral]: The form saves the records in the hero registry. That's our database.

_[card: pipeline step 2]_

**MOIRA VAULT** [neutral]: The power engine reads the registry and builds each hero's powers.

_[card: pipeline step 3]_

**MOIRA VAULT** [neutral]: Then the launch report lists every hero for the launch. That's Friday, in front of two thousand people.

_[card: pipeline]_

**MOIRA VAULT** [think]: Every step trusts the one before it. If the form lets an empty field through, the registry stores it, the engine invents a value, and the report shows it like it's normal.

**MOIRA VAULT** [neutral]: Your job is to catch that early. You check the data, find where the error starts, and fix it there. Fixing it further down doesn't work. I'll show you.

_[card: steps]_

**MOIRA VAULT** [neutral]: Four steps, every time. Run a check. Review the rows that fail. Find the origin. Fix it there.

**MOIRA VAULT** [neutral]: When you fix something at the source, you can also set up a monitor. A monitor is a check that runs on its own every night and tells us if the data breaks again.

**SIFFLET** [happy]: That's where I come in! I'm Sifflet, the lab's data quality tool. I watch the data around the clock. When something looks wrong, I whistle.

**SIFFLET** [neutral]: I can also run your checks. You pick the rule and the column. I do the counting.

_[card: rules]_

**MOIRA VAULT** [neutral]: You start with four rules: completeness, uniqueness, consistency and volume. More unlock later.

**MOIRA VAULT** [neutral]: Two limits. You have 16 hours of spare time this week, and every wrong check or rework uses some. And launch is Friday. Four days, forty heroes.

**SIFFLET** [shock]: ALERT. Midas Pastas Jr. has turned vehicle number 31 into spaghetti.

**SIFFLET** [neutral]: The owner has been notified and advised to contact their insurer. There is no category for pasta-related damage on the insurance form, so I've asked for one to be added.

**MOIRA VAULT** [neutral]: Thank you, Sifflet. Could someone stop him touching anything else? Cars, doors, sandwiches.

_[card: hero:midas]_

**MOIRA VAULT** [neutral]: He should turn things into gold. So somewhere, his data is wrong. We start from what we can see and work back.

**MOIRA VAULT** [neutral]: Open the check board for the hero_specs dataset. Pick a rule, pick a column, and Sifflet runs it. For required fields, the rule is Completeness. Try that first.

_[CHECK BOARD: case 1, THE SPAGHETTI INCIDENT]_

**MOIRA VAULT** [happy]: There it is. Three heroes have no power_type. That's where the report goes wrong, but it's only where we see it. Let's trace it back.

_[TRACE: case 1]_

**MOIRA VAULT** [neutral]: So the form allows blanks. You have three ways to deal with that.

> **CHOICE:** The origin is the entry form, where power_type is optional. What do you do?
> 1. Correct the three rows in the launch report. Quick, done by lunch.  -> c1_patch
> 2. Add a rule in the power engine: if power_type is empty, use "gold".  -> c1_guess
> 3. Make power_type required on the entry form, correct the three records with their authors, and add a Completeness monitor.  -> c1_source


### c1_patch

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [neutral]: The report says gold. The data still says NULL. Next time the form sends a blank, the engine makes noodles again.

**SIFFLET** [neutral]: Report quality: 100%. Hero quality: unknown. I'd rather not guess.

-> c1_end


### c1_guess

_[RESULT ANIMATION for the chosen fix]_

**SIFFLET** [happy]: The engine now writes "gold" whenever power_type is empty. That's quite clever, actually.

**MOIRA VAULT** [think]: Run Completeness again, Sifflet.

**SIFFLET** [neutral]: Zero empty fields. Although I should say, the blanks are still in the form. The engine fills them in before I look.

**MOIRA VAULT** [think]: That's the problem with workarounds. The data is still wrong. You just can't see it anymore. Not even Sifflet.

-> c1_end


### c1_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: Required field, a dropdown, and a Completeness monitor on hero_specs. The three authors got a call to fill in their heroes. One of them cried. The good kind.

**SIFFLET** [happy]: Midas Pastas Jr. has been reprinted. Real gold this time. I've told the insurer.

**MOIRA VAULT** [happy]: Now an empty field can't get past the form. Everything after it gets cleaner for free.

-> c1_end


### c1_end

*Day one is over. Vehicle number 31 is still spaghetti. The insurer has asked for a photo.*


---
## TUESDAY (Three days to launch)

_[if case 1 was not fixed at the source, its error comes back: see "Comebacks"]_

**SIFFLET** [happy]: Good morning! Overnight I flagged one record for review. And Captain Earwig has been in the kitchen since three.

**SIFFLET** [shock]: ALERT. Captain Earwig has super-hearing, but he can only hear toast. He has been standing by the toaster for six hours. I've booked him a day off.

**MOIRA VAULT** [neutral]: Six hours. I do hope it was good toast.

_[card: hero:earwig]_

**MOIRA VAULT** [think]: No empty fields this time, I already checked. Have a look at the hero_registry. Start with the IDs.

_[CHECK BOARD: case 2, THE TOAST LISTENER]_

**MOIRA VAULT** [think]: Two different records share one ID. A hero and a toaster. The report shows the result, but the error starts earlier. Trace it.

_[TRACE: case 2]_

**MOIRA VAULT** [neutral]: So the form was fine. The problem is in how the registry hands out IDs. How do you want to fix it?

> **CHOICE:** Heroes and facility assets share one ID counter, so a hero and a toaster got the same ID. What do you do?
> 1. Give heroes and facility assets separate ID prefixes, make the registry refuse duplicate IDs, and add a Uniqueness monitor.  -> c2_source
> 2. Hide the toaster in the launch report with a filter.  -> c2_patch
> 3. Add a rule in the power engine: when two records share an ID, keep the first one.  -> c2_guess


### c2_patch

_[RESULT ANIMATION for the chosen fix]_

**SIFFLET** [neutral]: Launch report: toaster not found. The toaster is fine, by the way. It's in the kitchen. It seems very happy.

**MOIRA VAULT** [think]: The filter hides it in one report. The registry still thinks it's Captain Earwig. The next report will show it again.

-> c2_end


### c2_guess

_[RESULT ANIMATION for the chosen fix]_

**SIFFLET** [neutral]: The engine keeps the first record it sees. This morning that was the toaster. Captain Earwig is now an appliance with excellent hearing.

**MOIRA VAULT** [sad]: It's a coin toss. Today the coin picked the toaster.

-> c2_end


### c2_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: Separate prefixes, and the registry now refuses a duplicate ID. A Uniqueness monitor will tell us if one ever gets through.

**SIFFLET** [happy]: The toaster has a new ID: F-0042. It asked for a cape. Request denied.

-> c2_end


### c2_end

*On the way to lunch you meet a man surrounded by clipboards.*

**OTIS QUILL** [sad]: Oh, hello. Otis Quill. I'm the data manager for Facilities. I look after the equipment list. Toasters, vending machines, that sort of thing.

**OTIS QUILL** [sad]: Moira says my asset list shares ID numbers with the hero registry. I'm sorry about the toaster. She also says I need a unique key. I'm not sure I know what that is.

> **CHOICE:** How do you explain a unique key to Otis?
> 1. "It's a column in your spreadsheet that identifies things."  -> o1
> 2. "Every record gets one ID, and no two records share it. Like an employee number."  -> o2
> 3. "Just run the Uniqueness check. It tells you."  -> o3


### o1

**YOU, DATA MANAGER** [think]: It's a column in your spreadsheet that identifies things.

**OTIS QUILL** [think]: Right. I think. I have several of those. I'll need a bigger clipboard.

-> o_end


### o2

**YOU, DATA MANAGER** [happy]: Every record gets one ID, and no two records share it. Like an employee number.

**OTIS QUILL** [happy]: One record, one ID. Yes, I can do that. I'll keep an eye on the entry forms for you, and write down anything odd.

-> o_end


### o3

**YOU, DATA MANAGER** [neutral]: Just run the Uniqueness check. It tells you.

**OTIS QUILL** [neutral]: Right. I'll run it. I won't fully understand the result, but I'll run it.

-> o_end


### o_end


---
## WEDNESDAY (Two days to launch)

_[if case 2 was not fixed at the source, its error comes back: see "Comebacks"]_

**SIFFLET** [shock]: ALERT. Sunny Sam is invincible at a UV index of exactly 4.2. The current index is 4.19. He was defeated by a pigeon at 09:12.

**MOIRA VAULT** [shock]: A pigeon?

**SIFFLET** [neutral]: A gentle one. There is a second record. Downdraft Dana can fly, but only down. Her powers were activated two days before she was born. I've flagged both.

_[card: hero:sam+dana]_

**MOIRA VAULT** [think]: Nothing is empty and nothing is duplicated. Each value looks fine alone. Together, they don't. There may be more than one problem, so keep checking until the board shows them all.

**MOIRA VAULT** [neutral]: You lead on this one. I'll stay out of the way unless you ask.

_if condition: -> c3_otis_

-> c3_go


### c3_otis

**SIFFLET** [happy]: A note from Otis, by email: "UV should go from 0 to 11, and uv_min has to be lower than uv_max. Nobody gets activated before they're born. Also, have you eaten?"


### c3_go

_[CHECK BOARD: case 3, ADDS UP TO NOTHING]_

**MOIRA VAULT** [neutral]: Two broken records, two different rules broken. Both come from the same place. Trace it.

_[TRACE: case 3]_

**MOIRA VAULT** [neutral]: The form accepts anything. Your call.

> **CHOICE:** The entry form has no limits on UV values and no check on dates. What do you do?
> 1. Add a rule in the power engine: if activated is before born, swap the two dates.  -> c3_guess
> 2. Correct the two records by hand: Sam gets 0 to 11, Dana gets a valid birth date.  -> c3_patch
> 3. Split UV into min and max with limits 0 to 11, replace typed dates with a date picker, and add a Consistency monitor.  -> c3_source


### c3_patch

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [sad]: You fixed two heroes. The form fixed none. It will send us another Sam by Thursday.

-> c3_end


### c3_guess

_[RESULT ANIMATION for the chosen fix]_

**SIFFLET** [neutral]: Date swap complete. 14 dates swapped. 12 were correct before. I did mention it.

**MOIRA VAULT** [think]: That's a guess. It looks clever until it meets the heroes it was right about.

-> c3_end


### c3_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: Min, max, limits and a calendar. The form now says no before the registry has to say yes.

**SIFFLET** [happy]: Sunny Sam is now invincible from UV 3 to 11, which is most of the sun. He'd like to be called Mostly-Sunny Sam.

-> c3_end


### c3_end


---
## THURSDAY (Launch eve)

_[if case 3 was not fixed at the source, its error comes back: see "Comebacks"]_

*Thursday night. Tomorrow forty new heroes walk onto a stage in front of two thousand people and one reviewer named Phil.*

**SIFFLET** [happy]: Pre-launch bulletin. Tonight's import finished successfully. It loaded 4,000 records.

**MOIRA VAULT** [angry]: We make forty heroes.

**SIFFLET** [neutral]: Yes. That's why I whistled.

**MOIRA VAULT** [neutral]: Right. This one's yours. I'll be next door if you need me. Gerald stays with you.

_[CHECK BOARD: case 4, FORTY HEROES, ONE SANDWICH]_

**MOIRA VAULT** [think]: Which rule tells you if the right number of rows arrived? Take your time. Actually, don't. It's Thursday.

_[TRACE: case 4]_

**MOIRA VAULT** [neutral]: Launch is in the morning. What do you do?

> **CHOICE:** The nightly import ran twice and loaded the cafeteria feed. Launch is tomorrow morning. What do you do?
> 1. Delete the extra rows from the launch report before Phil sees them.  -> c4_patch
> 2. Fix the import job: one run per night, hero entry form only, and a Volume monitor that alerts when the row count is far from usual.  -> c4_source
> 3. Add a rule in the power engine: only process the first 40 rows.  -> c4_guess


### c4_patch

_[RESULT ANIMATION for the chosen fix]_

*You delete 3,960 sandwiches by hand. It takes all night. One of them waves goodbye.*

**MOIRA VAULT** [sad]: Nothing stops the import from running twice next week. You cleaned one night. The job is still broken.

-> c4_end


### c4_guess

_[RESULT ANIMATION for the chosen fix]_

**SIFFLET** [neutral]: The engine now prints the first 40 rows. That's four heroes and thirty-six sandwiches.

**MOIRA VAULT** [shock]: Phil is going to love the sandwiches.

-> c4_end


### c4_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: One job, one run, and a Volume monitor that alerts us when the count looks silly. It never sleeps and never asks for the Wi-Fi password.

**SIFFLET** [happy]: Monitor installed. I'll keep an eye on it. I'll keep an eye on everything.

-> c4_end


### c4_end


---
## FRIDAY (Launch day)

*Director Bellweather's office. The chair is too big for the room and the plant is too small for the chair.*

**DIRECTOR BELLWEATHER** [neutral]: Data Manager. Sit down. I'm told you've been busy.

**DIRECTOR BELLWEATHER** [neutral]: I own this data, and I sign off the budget. All week I've been hearing the word "monitor". You have one minute. Start with what you found.

_[ISSUE LOG screen]_

**DIRECTOR BELLWEATHER** [think]: Right. I have three questions.

> **CHOICE:** "Fixing the source takes days. Correcting a report takes an afternoon. Why would I pay for days?"
> 1. "Our upstream lineage lacks governance semantics, Director."  -> b1a
> 2. "Corrections came back 2 times and cost 12 hours this week. A source fix is paid for once."  -> b1b  (good answer)
> 3. "Because it's my job, and I know what's right."  -> b1c


### b1a

**YOU, DATA MANAGER** [smug]: Our upstream lineage lacks governance semantics, Director.

**DIRECTOR BELLWEATHER** [blank]: I stopped listening at "upstream".

-> b2


### b1b

**YOU, DATA MANAGER** [smug]: A correction fixes one report, and then the error comes back. That cost us 12 hours this week. A source fix is paid for once.

**DIRECTOR BELLWEATHER** [think]: Hours I understand. Go on.

-> b2


### b1c

**YOU, DATA MANAGER** [angry]: Because it's my job, and I know what's right.

**DIRECTOR BELLWEATHER** [neutral]: That's not a number. I need numbers.

-> b2


### b2

**DIRECTOR BELLWEATHER** [neutral]: Second question. The dashboard is green. Green means fine. Why would I pay for monitors?

> **CHOICE:** The Director leans back. The chair does not.
> 1. "Monitors are good vibes on a schedule."  -> b2a
> 2. "You don't. Nothing has gone wrong yet."  -> b2b
> 3. "Green only means the report ran. A monitor checks the data itself, before the report repeats it."  -> b2c  (good answer)


### b2a

**YOU, DATA MANAGER** [happy]: Monitors are good vibes on a schedule.

**DIRECTOR BELLWEATHER** [sad]: My vibes are already over budget.

-> b3


### b2b

**YOU, DATA MANAGER** [smug]: You don't. Nothing has gone wrong yet.

**DIRECTOR BELLWEATHER** [angry]: Yet. That's your argument? Yet?

-> b3


### b2c

**YOU, DATA MANAGER** [think]: Green only means the report ran. A monitor checks the data itself, before the report repeats it.

**DIRECTOR BELLWEATHER** [shock]: So a report repeats whatever it's told. Like a parrot in a tie. I don't like that.

-> b3


### b3

**DIRECTOR BELLWEATHER** [smug]: Last question. Next quarter we train an AI on this data to design heroes. A clever AI can ignore the bad parts, surely?

> **CHOICE:** He is smiling. That is never good.
> 1. "No. An AI learns from what it's given. If the data says spaghetti touch is normal, it learns that."  -> b3a  (good answer)
> 2. "AI is magic. It will sort it out."  -> b3b
> 3. "Then we go back to abacuses."  -> b3c


### b3a

**YOU, DATA MANAGER** [smug]: No. An AI learns from what it's given. If the data says spaghetti touch is normal, it learns that.

**DIRECTOR BELLWEATHER** [shock]: A confident machine that is confidently wrong. I already have a deputy director like that.

-> verdict


### b3b

**YOU, DATA MANAGER** [happy]: AI is magic. It will sort it out.

**DIRECTOR BELLWEATHER** [neutral]: Wonderful. I'll put "magic" in the budget.

-> verdict


### b3c

**YOU, DATA MANAGER** [think]: Then we go back to abacuses.

**DIRECTOR BELLWEATHER** [shock]: I'm not paying for abacuses.

-> verdict


### verdict

_if condition: -> won_

**DIRECTOR BELLWEATHER** [neutral]: I see. The answer is no. Thank you for your time, Data Manager.

-> launch


### won

**DIRECTOR BELLWEATHER** [happy]: All right. I'll fund the monitors. One question. Why did you keep saying "early"?

**YOU, DATA MANAGER** [smug]: Fixing it early is cheaper.

**DIRECTOR BELLWEATHER** [happy]: Put it on a mug.


### launch

*Launch day, late afternoon. Moira is at her desk. Gerald is next to her keyboard, as usual.*

_if condition: -> g_good_

_if condition: -> g_mid_

-> g_bad


### g_good

*Gerald shakes. Two tiny metal legs unfold under him.*

*"I'M ALIVE!" shouts Gerald. He jumps off the desk, runs across the floor and out of the door.*

**MOIRA VAULT** [neutral]: Well. That's new.

-> g_end


### g_mid

*Gerald trembles. "I'm..." he says. Then he goes quiet.*

**MOIRA VAULT** [sad]: He was so close. We needed those monitors.

-> g_end


### g_bad

*Gerald sits there. He is a stapler.*

*Moira gives him a long, disappointed look. It's not clear who it's for.*

-> g_end


### g_end

_[END: see "Endings"]_


---
## Case data

### Case 1: THE SPAGHETTI INCIDENT

Dataset: `hero_specs`

| hero_id | hero_name | power_type | power_level | activated |
|---|---|---|---|---|
| H-0031 | Midas Pastas Jr. | NULL | 9 | 2031-04-07 |
| H-0032 | Blaze Betty | fire | 7 | 2031-04-07 |
| H-0033 | Gus the Gust | wind | 6 | 2031-04-08 |
| H-0034 | Dr. Doormat | NULL | 5 | 2031-04-08 |
| H-0035 | Prof. Pulse | electric | 8 | 2031-04-09 |
| H-0036 | Lady Lumen | light | 7 | 2031-04-09 |
| H-0037 | Brick Norris | NULL | 6 | 2031-04-10 |
| H-0038 | Tidy Tina | magnet | 4 | 2031-04-10 |

**Checks that find something:**
- compl on power_type: power_type is not empty. 3 heroes have no power_type: Midas Pastas Jr., Dr. Doormat and Brick Norris.

**Hint:** Some cells are empty. Which rule checks that required fields are filled in?

**Trace, step by step:**
1. ENTRY FORM (ORIGIN): The form lets scientists leave power_type empty, because it is an optional field. Midas Pastas Jr. was submitted on a Friday at 4:55 pm with that field blank.
2. HERO REGISTRY: The registry received power_type = NULL and stored it as it came. It has no rule to refuse an empty value.
3. POWER ENGINE: The power engine found an empty power_type and used its default value: "noodle".
4. LAUNCH REPORT: Report: Midas Pastas Jr. | power: noodle | status: READY. The report matches the data. The data is wrong.

Root cause: power_type is optional on the entry form, so blanks get in.

### Case 2: THE TOAST LISTENER

Dataset: `hero_registry`

| hero_id | name | record_type | power |
|---|---|---|---|
| H-0040 | Blaze Betty | hero | fire |
| H-0041 | Gus the Gust | hero | wind |
| H-0042 | Captain Earwig | hero | super-hearing |
| H-0042 | Toaster T-2000 | appliance | popping |
| H-0043 | Prof. Pulse | hero | electric |
| H-0044 | Lady Lumen | hero | light |
| H-0045 | Tidy Tina | hero | magnet |
| H-0045 | Vending Machine VM-9 | appliance | snacks |

**Checks that find something:**
- uniq on hero_id: hero_id has no duplicate value. 2 IDs are used twice: H-0042 (Earwig and a toaster) and H-0045 (Tina and a vending machine).

**Hint:** Two rows share one hero_id. Which rule checks that a key is used only once?

**Trace, step by step:**
1. ENTRY FORM: Entry form (heroes): Captain Earwig gets hero_id H-0042. The ID is unique among heroes. The form works.
2. HERO REGISTRY (ORIGIN): Facilities assets (toasters, vending machines) are loaded into the same ID counter as the heroes. Two records end up with hero_id H-0042.
3. POWER ENGINE: The power engine joins records on hero_id. For H-0042 it merged the hero and the toaster, so Earwig got the toaster's hearing: "listens for popping".
4. LAUNCH REPORT: Report: Captain Earwig | hearing: toast. The report matches the data. The data is wrong.

Root cause: heroes and facility assets share one ID counter in the registry, and nothing blocks a duplicate ID.

### Case 3: ADDS UP TO NOTHING

Dataset: `hero_specs`

| hero_id | hero_name | uv_min | uv_max | born | activated |
|---|---|---|---|---|---|
| H-0050 | Blaze Betty | 0 | 11 | 1998-03-02 | 2031-04-10 |
| H-0051 | Sunny Sam | 4.2 | 4.2 | 1994-02-14 | 2031-04-11 |
| H-0052 | Gus the Gust | 0 | 11 | 2001-01-30 | 2031-04-11 |
| H-0053 | Downdraft Dana | 0 | 11 | 2031-04-12 | 2031-04-10 |
| H-0054 | Prof. Pulse | 2 | 11 | 1989-06-19 | 2031-04-12 |
| H-0055 | Lady Lumen | 0 | 11 | 1996-05-05 | 2031-04-12 |
| H-0056 | Tidy Tina | 1 | 10 | 1999-12-01 | 2031-04-13 |
| H-0057 | Brick Norris | 0 | 11 | 1992-08-23 | 2031-04-13 |

**Checks that find something:**
- cons on uv_min / uv_max: uv_min is lower than uv_max. Sunny Sam: uv_min 4.2 and uv_max 4.2. The range has no width.
- cons on born / activated: born is before activated. Downdraft Dana: born 2031-04-12, activated 2031-04-10.

**Hint:** Each value looks fine alone. Try Consistency on the UV columns, then on the date columns.

**Trace, step by step:**
1. ENTRY FORM (ORIGIN): The form has one box for the UV range and free text for the dates. It accepts "4.2 to 4.2" and a birth date after the activation date.
2. HERO REGISTRY: The registry stores both records as typed. Sam: uv_min 4.2, uv_max 4.2. Dana: born 2031-04-12, activated 2031-04-10.
3. POWER ENGINE: The engine reads Sam's range literally: invincible at exactly 4.2. Dana's flight starts before she exists, so it defaults to "down".
4. LAUNCH REPORT: Report: Sunny Sam | shield: UV 4.2 only. Downdraft Dana | flight: down only. Both marked READY FOR LAUNCH.

Root cause: the entry form has no limits on UV values and no check on dates.

### Case 4: FORTY HEROES, ONE SANDWICH

Dataset: `hero_registry`

| hero_id | name | source | loaded_at |
|---|---|---|---|
| H-0001 | Blaze Betty | entry_form | 02:00 |
| H-0002 | Gus the Gust | entry_form | 02:00 |
| H-0003 | Prof. Pulse | entry_form | 02:00 |
| H-0004 | Lady Lumen | entry_form | 02:00 |
| H-0005 | Tue Lunch Special | cafeteria_feed | 02:00 |
| H-0006 | Tue Lunch Special | cafeteria_feed | 02:00 |
| H-0007 | Tue Lunch Special | cafeteria_feed | 02:01 |
| ... | 3,993 more rows | ... | ... |

**Checks that find something:**
- volume on the dataset: row count is between 38 and 41. Tonight's load is 100 times the usual size.
- uniq on name: name has no duplicate value (optional, shows a symptom). Good check, but it only shows a symptom. Ask why so many rows arrived.

**Hint:** The import says it succeeded. Check how many rows arrived: that is Volume.

**Trace, step by step:**
1. ENTRY FORM: Entry form: 4 new heroes this week. Cafeteria feed: 1 menu file for Tuesday. Both are normal.
2. HERO REGISTRY (ORIGIN): The nightly import is scheduled twice, and both runs also picked up the cafeteria feed. The registry accepted everything.
3. POWER ENGINE: The engine received 4,000 records and built 4,000 heroes. Nothing tells it that the usual volume is about 40.
4. LAUNCH REPORT: Report: 4,000 heroes READY FOR LAUNCH, including 3,960 lunch specials. Phil the reviewer is on his way.

Root cause: the nightly import runs twice and loads a feed it should not, and nothing checks the row count.

## Comebacks (when an error was only corrected or worked around)

**Case 1, corrected report:**
- SIFFLET [happy]: ALERT. Midas Pastas Sr., cousin of Midas Pastas Jr., has touched the lobby. The lobby is spaghetti. I've informed the insurer. They were expecting me.
- MOIRA VAULT [sad]: Same empty field, same form, same spaghetti. We corrected the report, and the form kept sending blanks.

**Case 1, workaround:**
- SIFFLET [happy]: Update: the engine is now sure every hero has the power gold. Dr. Doormat has turned the front door into solid gold. It weighs eleven tonnes.
- MOIRA VAULT [think]: Completeness now shows zero empty fields, because the engine fills them in before the check runs. The problem is still there. It's just hidden.

**Case 2, corrected report:**
- SIFFLET [happy]: ALERT. A toaster joined the hero registry again. It calls itself Toasterman.
- MOIRA VAULT [sad]: The filter hid it in one report. Every other report that uses hero_id H-0042 still gets both records.

**Case 2, workaround:**
- SIFFLET [happy]: The engine keeps the first record for each ID. This morning that was the vending machine. Earwig has been replaced by snacks.
- MOIRA VAULT [think]: A rule like that is a coin toss. Today the coin picked a vending machine.

**Case 3, corrected report:**
- SIFFLET [happy]: ALERT. Solid Sal is invincible from UV 6.0 to UV 6.0. Priya Premiere was activated before the universe existed.
- MOIRA VAULT [sad]: We fixed two rows. The form made six new ones.

**Case 3, workaround:**
- SIFFLET [happy]: Date swap done. 14 dates swapped. 12 of them were correct before. I did say.
- MOIRA VAULT [think]: The rule swaps dates it shouldn't. It's just as confident when it's wrong, and that's the danger.

## Gerald, step by step (by number of source fixes so far)

**After fix 1:**
- Narration: Gerald makes a small noise. It sounds like "i...".
- MOIRA VAULT [think]: Did you hear that? ...Gerald?

**After fix 2:**
- Narration: Gerald's stapling arm twitches. He seems to be trying to say something.
- MOIRA VAULT [think]: Gerald, are you trying to tell me something?

**After fix 3:**
- Narration: Gerald says a few words. "Th... thank... you." Moira puts her coffee down.
- MOIRA VAULT [shock]: Thirty-one years, and he's never said a word.

**After fix 4:**
- Narration: Tiny metal legs unfold from under Gerald. He doesn't seem to know what to do with them.
- MOIRA VAULT [shock]: Right. I'm going to sit down.

## Endings

**SOURCE FIXED**: Launch day. Forty heroes walk on stage and every power matches its spec sheet. Midas Pastas Jr. turns a pencil into gold. Phil the reviewer cries. The Director funds a monitor on every pipeline and orders a mug that says FIX IT EARLY. Moira promotes you to senior data manager. Gerald gets up, shouts "I'M ALIVE!" and runs out of the building.

**BORROWED TIME**: Your source fixes hold, so the launch goes well. But the Director didn't fund the monitors, so nobody checks the next import. It will break quietly, and someone will notice on a Friday. Gerald gets as far as "I'm..." and then goes quiet. Moira keeps him on her desk, just in case.

**DUCT-TAPE HERO**: The launch goes ahead. The corrected heroes work, mostly, until Thursday, when the same blanks come back. The ones fixed with a workaround work with great confidence and the wrong powers. You are on call every weekend now. Gerald is still a stapler. Moira looks at him, then at you.

**THE SILENT FIRE**: You corrected every report and every report looked fine. At launch, Midas Pastas Jr. turns the stage into spaghetti, Earwig hears only toast, Sam loses to Phil's umbrella and Dana flies straight down. The errors were never fixed. They were only out of sight. Gerald is still a stapler.
