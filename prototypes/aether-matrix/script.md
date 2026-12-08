# Aether Matrix: script

Generated from `index.html` by `tools/export-script.js`. Edit the lines in `index.html`, then run the tool again.

Reading guide: `[mood]` is the face shown. `-> label` is where a choice or jump goes. Lines with numbers (recurrence counts) show a sample value.

*Aetheria Hero Lab. Scientists design superheroes here. They type each hero's specs into a form, and a machine builds the powers from those specs.*

*If a spec is wrong, the power comes out wrong. A hero who should turn things into gold turns them into spaghetti.*

**H.E.R.O. (MONITORING BOT)** [happy]: Hi! I'm H.E.R.O., the Hero Error Reporting Officer. I'm a monitoring bot. I watch the lab's data and I shout when something looks off.

**H.E.R.O. (MONITORING BOT)** [happy]: You must be the new Data Manager. Your badge is printing.

*The badge comes out. It says DATA MANGER.*

**H.E.R.O. (MONITORING BOT)** [neutral]: I'll ask the printer to fix it. It will say yes and do nothing. We get a lot of that here.


### first_choice

**MOIRA VAULT** [happy]: Welcome! The last Data Manager lasted nine days.

**MOIRA VAULT** [neutral]: I'm Moira Vault, I've been a senior data manager for 31 years! Oh and this is Gerald.

*She holds up a stapler. Gerald looks like a stapler.*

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

**MOIRA VAULT** [sad]: Midas Jr. should turn things into gold. His spec sheet had an empty field, so he turns things into spaghetti. We'll come back to him.

-> explain


### q3

**YOU, DATA MANAGER** [think]: Is Gerald okay?

**MOIRA VAULT** [smug]: He's fine. Rough quarter. Back to your job.

-> explain


### explain

_[card: pipeline step 0]_

**MOIRA VAULT** [neutral]: Here is how a hero gets made. First, the scientists type the specs into the entry form.

_[card: pipeline step 1]_

**MOIRA VAULT** [neutral]: The form saves the records in the hero registry. That's our database.

_[card: pipeline step 2]_

**MOIRA VAULT** [neutral]: The power engine reads the registry and builds each hero's powers.

_[card: pipeline step 3]_

**MOIRA VAULT** [neutral]: Then the launch report lists every hero for the launch. That's Friday, in front of two thousand people.

_[card: pipeline]_

**MOIRA VAULT** [think]: Each step trusts the one before it. If the form lets an empty field through, the registry stores it, the engine invents a value, and the report shows it like it's normal.

**MOIRA VAULT** [neutral]: Your job is to catch that early. You check the data, find where the error starts, and fix it there. Fixing it further down doesn't work. I'll show you.

_[card: steps]_

**MOIRA VAULT** [neutral]: Four steps, every time. Run a check. Review the rows that fail. Find the origin. Fix it there.

**MOIRA VAULT** [neutral]: When you fix something at the source, you can also set up a monitor. A monitor is a check that runs on its own every night and tells us if the data breaks again.

_[card: rules]_

**MOIRA VAULT** [neutral]: For the checks you start with four rules: completeness, uniqueness, consistency and volume. More unlock later.

**MOIRA VAULT** [neutral]: Two limits. You have 16 hours of spare time this week, and every wrong check or rework uses some. And launch is Friday. We have four days and forty heroes.

**H.E.R.O. (MONITORING BOT)** [shock]: ALERT. Hero Midas Jr. touched the cafeteria. The cafeteria is now spaghetti.

**MOIRA VAULT** [shock]: Oh no. I had a lunch booked.

_[card: hero:midas]_

**MOIRA VAULT** [neutral]: He should turn things into gold. Something in his data is wrong. We start from the symptom and work back.

**MOIRA VAULT** [neutral]: Open the check board for the hero_specs dataset. Pick a rule, pick a column, run it. For required fields the rule is Completeness.

_[CHECK BOARD: case 1, THE SPAGHETTI INCIDENT]_

**MOIRA VAULT** [think]: There it is. Three heroes have no power_type. That's where the report goes wrong, but it's only where we see it. Let's trace it back.

_[TRACE: case 1]_

**MOIRA VAULT** [neutral]: So the form allows blanks. Now you have three ways to deal with it.

> **CHOICE:** The origin is the entry form, where power_type is optional. What do you do?
> 1. Correct the three rows in the launch report. Quick, done by lunch.  -> c1_patch
> 2. Add a rule in the power engine: if power_type is empty, use "gold".  -> c1_guess
> 3. Make power_type required on the entry form, correct the three records with their authors, and add a Completeness monitor.  -> c1_source


### c1_patch

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [neutral]: The report says gold. The data still says NULL. The next time the form sends a blank, the engine makes noodles again.

**H.E.R.O. (MONITORING BOT)** [happy]: Report quality: 100%. Hero quality: unknown.

-> c1_end


### c1_guess

_[RESULT ANIMATION for the chosen fix]_

**H.E.R.O. (MONITORING BOT)** [happy]: The engine now writes "gold" whenever power_type is empty. Confidence: very high. Evidence: none.

**MOIRA VAULT** [think]: Run Completeness again.

*You do. Zero empty fields. The blanks are still in the form. The engine just fills them in before the check sees them. That includes Dr. Doormat, who opens doors.*

**MOIRA VAULT** [think]: A workaround hides the problem from the check that would have caught it. The data is still wrong. You just can't see it anymore.

-> c1_end


### c1_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: Required field, a dropdown, and a Completeness monitor on hero_specs. The three authors got a call to fill in their heroes. One of them cried. The good kind.

**H.E.R.O. (MONITORING BOT)** [happy]: Midas Jr. has been reprinted. Real gold now. Please don't tell him what gold costs.

**MOIRA VAULT** [happy]: Now an empty field can't get past the form. Everything after it gets cleaner for free.

-> c1_end


### c1_end

*Day one is over. The cafeteria is still spaghetti. The cleaners have made a statement.*


---
## TUESDAY (Three days to launch)

_[if case 1 was not fixed at the source, its error comes back: see "Comebacks"]_

**H.E.R.O. (MONITORING BOT)** [happy]: Good morning! Today's forecast: partly cloudy, with a chance of Captain Earwig.

**H.E.R.O. (MONITORING BOT)** [shock]: ALERT. Captain Earwig has super-hearing, but he only hears toast. He has been standing in the kitchen for six hours.

**MOIRA VAULT** [shock]: Six hours. Nobody should listen to toast for six hours.

_[card: hero:earwig]_

**MOIRA VAULT** [think]: No empty fields this time, I already looked. We need the registry now, dataset hero_registry. Look at the IDs.

_[CHECK BOARD: case 2, THE TOAST LISTENER]_

**MOIRA VAULT** [think]: Two different records share one ID. A hero and a toaster. The report shows the result, but the error starts earlier. Trace it.

_[TRACE: case 2]_

**MOIRA VAULT** [neutral]: So the form was fine. The problem is in how the registry hands out IDs. How do you fix it?

> **CHOICE:** Heroes and facility assets share one ID counter, so a hero and a toaster got the same ID. What do you do?
> 1. Give heroes and facility assets separate ID prefixes, make the registry refuse duplicate IDs, and add a Uniqueness monitor.  -> c2_source
> 2. Hide the toaster in the launch report with a filter.  -> c2_patch
> 3. Add a rule in the power engine: when two records share an ID, keep the first one.  -> c2_guess


### c2_patch

_[RESULT ANIMATION for the chosen fix]_

**H.E.R.O. (MONITORING BOT)** [happy]: Launch report: toaster not found. Toaster: found, in the kitchen, being heroic.

**MOIRA VAULT** [think]: The filter hides the toaster in one report. The registry still thinks it's Captain Earwig. The next report will show it again.

-> c2_end


### c2_guess

_[RESULT ANIMATION for the chosen fix]_

**H.E.R.O. (MONITORING BOT)** [happy]: The engine keeps the first record it sees. This morning that was the toaster. Captain Earwig is now an appliance with excellent hearing.

**MOIRA VAULT** [sad]: We guessed. The coin disagreed.

-> c2_end


### c2_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: Separate prefixes, and the registry now says no to a duplicate ID. A Uniqueness monitor will tell us if one ever gets through.

**H.E.R.O. (MONITORING BOT)** [happy]: The toaster has a new ID: F-0042. It asked for a cape. Request denied.

-> c2_end


### c2_end

*On the way to lunch you meet a man surrounded by clipboards.*

**OTIS QUILL** [sad]: Hi. Otis Quill, data manager for Facilities. I look after the list of lab equipment. Toasters, vending machines, that kind of thing.

**OTIS QUILL** [sad]: Moira says my asset list shares ID numbers with the hero registry. Sorry about the toaster. She also says I need a unique key. What is that?

> **CHOICE:** How do you explain a unique key to Otis?
> 1. "It's a primary key. You know. Primary."  -> o1
> 2. "Every record gets one ID, and no two records share it. Like an employee number."  -> o2
> 3. "Just run the Uniqueness check. It tells you."  -> o3


### o1

**YOU, DATA MANAGER** [think]: It's a primary key. You know. Primary.

**OTIS QUILL** [shock]: I don't know. I'm going to need a bigger clipboard.

-> o_end


### o2

**YOU, DATA MANAGER** [happy]: Every record gets one ID, and no two records share it. Like an employee number.

**OTIS QUILL** [happy]: One record, one ID. Okay. I can do that. I'll watch the entry forms for you, and I'll write down what I find.

-> o_end


### o3

**YOU, DATA MANAGER** [neutral]: Just run the Uniqueness check. It tells you.

**OTIS QUILL** [neutral]: Okay. I'll run it. I won't understand the result, but I'll run it.

-> o_end


### o_end


---
## WEDNESDAY (Two days to launch)

_[if case 2 was not fixed at the source, its error comes back: see "Comebacks"]_

**H.E.R.O. (MONITORING BOT)** [shock]: ALERT. Sunny Sam is invincible at a UV index of exactly 4.2. It's 4.19 outside. Sam is being defeated by a pigeon.

**MOIRA VAULT** [shock]: A pigeon?

**H.E.R.O. (MONITORING BOT)** [happy]: A gentle one.

**H.E.R.O. (MONITORING BOT)** [neutral]: Also, Downdraft Dana can fly, but only down. Her powers were activated two days before she was born. Medical staff are unsure how.

_[card: hero:sam+dana]_

**MOIRA VAULT** [think]: Nothing is empty and nothing is duplicated. Each value looks fine alone. Side by side they don't. There may be more than one problem, so keep checking until the board shows them all.

_if condition: -> c3_otis_

-> c3_go


### c3_otis

**H.E.R.O. (MONITORING BOT)** [happy]: Message from Otis: "UV should go from 0 to 11, and uv_min has to be lower than uv_max. Nobody gets activated before they're born. Also, are you eating?"


### c3_go

_[CHECK BOARD: case 3, ADDS UP TO NOTHING]_

**MOIRA VAULT** [think]: Two broken records, two different rules broken. Both come from the same place. Trace it.

_[TRACE: case 3]_

**MOIRA VAULT** [neutral]: The form accepts anything. Pick your fix.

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

**H.E.R.O. (MONITORING BOT)** [happy]: Date swap done. 14 dates swapped. 12 of them were correct before.

**MOIRA VAULT** [think]: That's a guess. It looks clever until it meets the heroes it was right about.

-> c3_end


### c3_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: Min, max, limits and a calendar. The form now says no before the registry has to say yes.

**H.E.R.O. (MONITORING BOT)** [happy]: Sunny Sam is now invincible from UV 3 to 11, which is most of the sun. He asked to be called Mostly-Sunny Sam.

-> c3_end


### c3_end


---
## THURSDAY (Launch eve)

_[if case 3 was not fixed at the source, its error comes back: see "Comebacks"]_

*Thursday night. Tomorrow forty new heroes walk onto a stage in front of two thousand people and one reviewer named Phil.*

**H.E.R.O. (MONITORING BOT)** [happy]: Pre-launch bulletin! Tonight's import finished successfully!

**MOIRA VAULT** [think]: Successfully. How many heroes did it load?

**H.E.R.O. (MONITORING BOT)** [happy]: Four thousand!

**MOIRA VAULT** [angry]: We make forty heroes.

**H.E.R.O. (MONITORING BOT)** [happy]: Phil will be thrilled.

**MOIRA VAULT** [think]: Before anyone panics: which rule tells us if the right number of rows arrived?

_[CHECK BOARD: case 4, FORTY HEROES, ONE SANDWICH]_

**MOIRA VAULT** [think]: The import ran twice and picked up the cafeteria menu. We see it in the report, but it starts in the registry load. Trace it.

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

**H.E.R.O. (MONITORING BOT)** [happy]: The engine now prints the first 40 rows. That's four heroes and thirty-six sandwiches.

**MOIRA VAULT** [shock]: Phil is going to love the sandwiches.

-> c4_end


### c4_source

_[RESULT ANIMATION for the chosen fix]_

**MOIRA VAULT** [happy]: One job, one run, and a Volume monitor that alerts us when the count looks silly. It never sleeps and never asks for the Wi-Fi password.

**H.E.R.O. (MONITORING BOT)** [happy]: Monitor installed. I'm very proud of it. It looks small and alert.

-> c4_end


### c4_end


---
## FRIDAY (Launch day)

*Director Bellweather's office. The chair is too big for the room and the plant is too small for the chair.*

**DIRECTOR BELLWEATHER** [angry]: So you're the new Data Manager. I hear you've been stopping things all week.

**DIRECTOR BELLWEATHER** [neutral]: I'm the Director, and I own this data. That makes the budget mine. You have one minute to tell me what I'm paying for. You already used six seconds looking at my plant.

_[ISSUE LOG screen]_

**DIRECTOR BELLWEATHER** [shock]: That's a lot of rows. I'll ask three questions.

> **CHOICE:** "Fixing the source takes days. Correcting a report takes minutes. Why would I pay for days?"
> 1. "Our upstream lineage lacks governance semantics, Director."  -> b1a
> 2. "Corrections came back 2 times and cost 12 hours this week. A source fix is paid for once."  -> b1b  (good answer)
> 3. "Because I'm the Data Manager and I said so."  -> b1c


### b1a

**YOU, DATA MANAGER** [smug]: Our upstream lineage lacks governance semantics, Director.

**DIRECTOR BELLWEATHER** [blank]: I stopped listening at "upstream".

-> b2


### b1b

**YOU, DATA MANAGER** [smug]: A correction fixes one report, and then the error comes back. That cost us 12 hours this week. A source fix is paid for once.

**DIRECTOR BELLWEATHER** [think]: Hours are my favourite currency. Go on.

-> b2


### b1c

**YOU, DATA MANAGER** [angry]: Because I'm the Data Manager and I said so.

**DIRECTOR BELLWEATHER** [smug]: You have a nice voice. The budget doesn't have ears.

-> b2


### b2

**DIRECTOR BELLWEATHER** [neutral]: Second question. The dashboard is green. Green means fine. Why would I pay for monitors?

> **CHOICE:** The Director leans back. The chair does not.
> 1. "Monitors are good vibes on a schedule."  -> b2a
> 2. "You don't. Close your eyes. It'll be fine."  -> b2b
> 3. "Green only means the report ran. A monitor checks the data itself, before the report repeats it."  -> b2c  (good answer)


### b2a

**YOU, DATA MANAGER** [happy]: Monitors are good vibes on a schedule.

**DIRECTOR BELLWEATHER** [sad]: My vibes are already over budget.

-> b3


### b2b

**YOU, DATA MANAGER** [smug]: You don't. Close your eyes. It'll be fine.

**DIRECTOR BELLWEATHER** [angry]: I close my eyes in meetings. It has not been fine.

-> b3


### b2c

**YOU, DATA MANAGER** [think]: Green only means the report ran. A monitor checks the data itself, before the report repeats it.

**DIRECTOR BELLWEATHER** [shock]: So a report repeats whatever it's told. Like a parrot in a tie. I don't like that.

-> b3


### b3

**DIRECTOR BELLWEATHER** [smug]: Last question. Next quarter we train an AI on this data to design heroes. A clever AI can ignore the bad parts, right?

> **CHOICE:** He is smiling. That is never good.
> 1. "No. An AI learns from what it's given. If the data says spaghetti touch is normal, it learns that."  -> b3a  (good answer)
> 2. "AI is magic. It will fix everything."  -> b3b
> 3. "Then we go back to abacuses."  -> b3c


### b3a

**YOU, DATA MANAGER** [smug]: No. An AI learns from what it's given. If the data says spaghetti touch is normal, it learns that.

**DIRECTOR BELLWEATHER** [shock]: A confident machine that is confidently wrong. I already have a deputy director like that.

-> verdict


### b3b

**YOU, DATA MANAGER** [happy]: AI is magic. It will fix everything.

**DIRECTOR BELLWEATHER** [happy]: Wonderful. I'll put "magic" in the budget.

-> verdict


### b3c

**YOU, DATA MANAGER** [think]: Then we go back to abacuses.

**DIRECTOR BELLWEATHER** [shock]: I'm not paying for abacuses!

-> verdict


### verdict

_if condition: -> won_

**DIRECTOR BELLWEATHER** [angry]: Interesting. And no. Request denied. Back to your desk, Data Manager.

-> launch


### won

**DIRECTOR BELLWEATHER** [happy]: Fine. I'll fund the monitors. One question. Why did you keep saying "early"?

**YOU, DATA MANAGER** [smug]: Fixing it early is cheaper.

**DIRECTOR BELLWEATHER** [happy]: Put it on a mug.


### launch

_[END: see "Endings"]_


---
## Case data

### Case 1: THE SPAGHETTI INCIDENT

Dataset: `hero_specs`

| hero_id | hero_name | power_type | power_level | activated |
|---|---|---|---|---|
| H-0031 | Midas Jr. | NULL | 9 | 2031-04-07 |
| H-0032 | Blaze Betty | fire | 7 | 2031-04-07 |
| H-0033 | Gus the Gust | wind | 6 | 2031-04-08 |
| H-0034 | Dr. Doormat | NULL | 5 | 2031-04-08 |
| H-0035 | Prof. Pulse | electric | 8 | 2031-04-09 |
| H-0036 | Lady Lumen | light | 7 | 2031-04-09 |
| H-0037 | Brick Norris | NULL | 6 | 2031-04-10 |
| H-0038 | Tidy Tina | magnet | 4 | 2031-04-10 |

**Checks that find something:**
- compl on power_type: power_type is not empty. 3 heroes have no power_type: Midas Jr., Dr. Doormat and Brick Norris.

**Hint:** Some cells are empty. Which rule checks that required fields are filled in?

**Trace, step by step:**
1. ENTRY FORM (ORIGIN): The form lets scientists leave power_type empty, because it is an optional field. Midas Jr. was submitted on a Friday at 4:55 pm with that field blank.
2. HERO REGISTRY: The registry received power_type = NULL and stored it as it came. It has no rule to refuse an empty value.
3. POWER ENGINE: The power engine found an empty power_type and used its default value: "noodle".
4. LAUNCH REPORT: Report: Midas Jr. | power: noodle | status: READY. The report matches the data. The data is wrong.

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
- H.E.R.O. (MONITORING BOT) [happy]: ALERT. Midas Sr., cousin of Midas Jr., touched the lobby. The lobby is spaghetti.
- MOIRA VAULT [sad]: Same empty field, same form, same spaghetti. We corrected the report, and the form kept sending blanks.

**Case 1, workaround:**
- H.E.R.O. (MONITORING BOT) [happy]: Good news. The engine is sure every hero has the power gold. Dr. Doormat turned the front door into solid gold. It weighs eleven tonnes.
- MOIRA VAULT [think]: Completeness now shows zero empty fields, because the engine fills them in before the check runs. The problem is still there. It's just hidden.

**Case 2, corrected report:**
- H.E.R.O. (MONITORING BOT) [happy]: ALERT. A toaster joined the hero registry again. It calls itself Toasterman.
- MOIRA VAULT [sad]: The filter hid it in one report. Every other report that uses hero_id H-0042 still gets both records.

**Case 2, workaround:**
- H.E.R.O. (MONITORING BOT) [happy]: Update: the engine keeps the first record for each ID. This morning that was the vending machine. Earwig has been replaced by snacks.
- MOIRA VAULT [think]: A rule like that is a coin toss. Today the coin picked a vending machine.

**Case 3, corrected report:**
- H.E.R.O. (MONITORING BOT) [happy]: ALERT. Solid Sal is invincible from UV 6.0 to UV 6.0. Priya Premiere was activated before the universe existed.
- MOIRA VAULT [sad]: We fixed two rows. The form made six new ones.

**Case 3, workaround:**
- H.E.R.O. (MONITORING BOT) [happy]: Date swap done. 14 dates swapped. 12 of them were correct before.
- MOIRA VAULT [think]: The rule swaps dates it shouldn't. It's just as confident when it's wrong, and that's the danger.

## Endings

**SOURCE FIXED**: Launch day. Forty heroes walk on stage and every power matches its spec sheet. Midas Jr. turns a pencil into gold. Phil the reviewer cries. The Director funds a monitor on every pipeline and orders a mug that says FIX IT EARLY. Moira promotes you to senior data manager. Gerald gets a gold star. It's a sticker.

**BORROWED TIME**: Your source fixes hold, so the launch goes well. But the Director didn't fund the monitors, so nobody checks the next import. It will break quietly, and someone will notice on a Friday. The errors you fixed stay fixed. The ones you can't see yet are already there.

**DUCT-TAPE HERO**: The launch goes ahead. The corrected heroes work, mostly, until Thursday, when the same blanks come back. The ones fixed with a workaround work with great confidence and the wrong powers. You are on call every weekend now. Gerald is concerned. He is a stapler, but he is concerned.

**THE SILENT FIRE**: You corrected every report and every report looked fine. At launch, Midas Jr. turns the stage into spaghetti, Earwig hears only toast, Sam loses to Phil's umbrella and Dana flies straight down. The errors were never fixed. They were only out of sight.
