# Six Jobs: story redesign

**Status: APPROVED by the owner 2026-12-25, including the laid-up rule. Reviewed once by a cold reader; its
seven points are settled below. Nothing here is built except the
throwaway tests in `spikes/tunnel/`.** Once approved, this supersedes the
campaign loop in the 2026-07-27 restructure, workfront and overrun specs, and
the five-slot minigame slate.

## Why

The owner's verdict on the current game: "it was not fun, it was like a math
sim". It is a loop of dropdowns and numbers with history attached. Better art
would not fix that. The new game puts the player's hands on six real jobs, with
one crew they get to know, in one story that moves forward in time.

**It works if** someone who opens it cold is driving a train within two minutes,
finishes in about half an hour, and can afterwards say what was hard about
building the aqueduct.

## Goals

- Six hands-on jobs, 1-3 minutes each, each a different kind of play.
- One continuous story, in date order, 1914 to 1934.
- A small fictional crew whose fortunes carry from job to job.
- Choices between jobs that visibly change the next job.
- 1930s poster style throughout, drawn in code.

## Not goals

- No free choice of which front to work, no turns, no "End phase", no economy to
  optimise, no sixth metric, no save files, no difficulty settings.
- No new historical claims. Card text stays the historian's.

**It has failed, even if it all runs, if** the player spends more time reading
than doing, or if any man's injury or death reads as a score.

## Constraints

- Godot 4.7, GDScript, GL Compatibility. No GPL dependencies.
- Five existing metrics only. Consequence numbers live in `content/`, never in
  a job's code.
- Every invented thing is recorded in an `assumption_note` and shown in-game as
  a short "what's real, what's invented" line on each job's order sheet.
- Mitchell Shaft is a memorial: never playable, never a player failure.
- No structure is drawn at Pulgas until the historian answers H5.
- The historian reviews all content before release.

## Approaches considered

| Way | Trade-off |
|---|---|
| Rework the current game in place | One flow, but front and pace logic runs through nearly every file and test, so it would be broken for most of the build |
| **New story beside the old one, sharing the card and metric data (recommended)** | Two flows for a while, but the old game stays working and tested until the new one replaces it, then the old one is deleted in one go |
| Start a fresh project | Cleanest code, but throws away validated cards, the importer and history review |

The owner chose the *game* direction (six jobs, one crew) on 2026-12-24 after
playable tests of the tunnel and the train. The build approach above is a
recommendation, approved with this document.

## The story, in order

The jobs run **by date**, not west along the map as in the style tour. Going
west would jump from 1934 back to 1925 and break the crew's story. By date, the
line on the map fills in out of order, which is how it was really built.

**Choice** cards offer their authored choices. **Page** cards are one picture and
the card's historical fact, two or three sentences, with no choice. They have
only one option, or their other option would cancel a later job (no railroad, no
gravity tunnel, no bond vote). A page still grants its canonical flags and
applies its canonical deltas.

**No card gives away a job.** Cards marked *split* are shown in two halves, with
no rewriting: title, description and choice before the job; outcome text,
historical fact, flags and deltas after it. When the job itself decides the
outcome (card 11), the job's own result text replaces the card's outcome text,
and the historical fact follows as "what really happened".

| # | Beat | Date | Effect on the next job |
|---|---|---|---|
| 1 | Title, then meet the crew | 1914 | |
| 2 | Choice 01 Cut the First Road | 1914 | Full road: +15 s daylight in Job 1 |
| 3 | Page 02 Build the Railroad | 1915-17 | |
| 4 | **Job 1: The Supply Train** (Priest Hill, No. 6) | 1922 | |
| 5 | Page 04 Power Before Water, page 05 Find Bedrock, choice 03 Bring the Public | to 1923 | Through support only |
| 6 | Choice 06 Twelve Faces, One Line (*split*) | to 1925 | Every heading: 30 s shorter shift, 2 more timber sets |
| 7 | **Job 2: The Heading** (Mountain Tunnel) | to 1925 | |
| 8 | Page 07 Protect the Reservoir | 1925 | |
| 9 | Choice 20 Mud, Bay and Bridge Finance (*split*) | 1924-25 | Refuse the money: lean stores in Job 3 |
| 10 | **Job 3: Under the Bay** | 1925 | |
| 11 | Choice 09 Six Camps | 1925-26 | Bare camps: crew tires faster in Job 4 |
| 12 | Choice 11 The 803-Foot Month (*split*) | 1926 | Sets the job's target: the record, or steady footage |
| 13 | **Job 4: The 803-Foot Month** (Foothill Tunnel) | 1926 | |
| 14 | Page 15 Gravity or Pumps? | 1927 | |
| 15 | Choice 12 Leave Room for Four Pipes | 1930-31 | None now. Drawn on the final map, which keeps a promise the current game breaks |
| 16 | **Job 5: Forty-Seven Miles** (San Joaquin) | 1931 | |
| 17 | Page 13, then **Mitchell Shaft memorial** (17) | July 1931 | None, by design |
| 18 | Page 18 Sell the Bonds (*split*) | May 1932 | |
| 19 | Choice 16 Crane Ridge Closes In (*split*) | to 1933 | Gunite or timber: which support you hold in Job 6 |
| 20 | **Job 6: Squeezing Ground** (Coast Range) | to Jan 1934 | |
| 21 | Page 19 Across Sunol Valley | 1934 | |
| 22 | Choice 21 First Drop at Pulgas | Oct 1934 | |
| 23 | Finished map, then crew roll call | 1934 | |

Cards 08, 10, 14 and the five hazards are not shown. Their files stay in
`content/` untouched.

**The opening is the tightest part:** title, one crew screen, one choice, one page,
one order sheet, then driving, inside two minutes at a normal reading pace.

**The memorial has no choice.** It shows card 17's historical fact on a still
screen, grants its flag, changes no metric, and mentions neither of the card's
options. The card file is unchanged.

The dates overlap in places, as the real work did. Each beat stamps its own
date; the order never claims one thing caused the next unless the card does.

**Before each job** comes the map (where, when) and an order sheet: the task,
what the city sent you, who is on the crew, real versus invented.
**The records** (added 2026-12-27 at the owner's request): players can open the
real documents behind any card or job, and all of them from the title page and
the roll call.
**After each job**: a short result in the crew's words, then "Run it again" or
"Carry on". Only the kept run counts.

## The six jobs

Jobs 1, 2 and 3 are built. Job 3 (2026-12-28): stores set the spare pipes, shift
the length of the day, pace how fast joints are made; it has no mishaps, so
nobody is laid up by it. **Jobs 4-6 are directions, not finished designs.** Each gets its own throwaway
test and a clip for the owner before it is built properly.

| Job | What your hands do | What goes wrong | Kind of play |
|---|---|---|---|
| 1 Supply Train | Steam, brakes, sand, whistle; every car loose on its coupling | Bangs throw sacks and part couplings; rockslide; dark | Driving with weight |
| 2 The Heading | Drill, load, blast, timber the roof | Bit seizes, roof works, standing too close | Plan and hurry |
| 3 Under the Bay | Lower a hanging pipe section from a barge onto its joint | Tide swings the load; mud clouds the view | Timing and a steady hand |
| 4 803-Foot Month | Keep the drill, blast, muck and track cycle on the beat as it speeds up | Missed beats pile up; tired crew slows | Rhythm; push or ease off |
| 5 Forty-Seven Miles | Run between trench, pipe and riveting gangs so none stands idle | One gang catches another and the line stalls | Juggling |
| 6 Squeezing Ground | Set rings where the bore is closing; stop and air it when the lamp warns | Ground shuts behind you; time lost to gas | Triage under pressure |

Job 6 follows the memorial, so its gas is only ever a reason to **stop and
ventilate**. Testing is rewarded. There is no explosion in the game. Timber there
is deliberately the worse choice: sets crush and must be replaced, but you carry
more of them, and careful play still reaches a fair result.

**Every job must have:** controls learnable from the order sheet alone; one
clear thing to protect; mistakes you can recover from; an end within three
minutes; and "Let the crew handle it", which skips to the fair result so nobody
is ever stuck.

## How it connects

**The five metrics become help, not a spreadsheet.** Jobs show their help in
plain words on the order sheet. No spending screens.

| Metric | What it does in a job |
|---|---|
| Funds | Stores: timber, sand, spare parts (lean / fair / full) |
| Public support | Time: a longer or shorter shift |
| Crew wellbeing | How fast the crew works and tires |
| Water readiness | Fills the line on the map; no effect in jobs |
| Time | Seasons gained or lost, told at the ending. Beat dates stay historical |

Stores, time and pace each have three levels, about 15% apart: noticeable,
never decisive. A player at the lowest level of all three can still get a fair
result.

**Nothing ends the story.** The money, support and crew numbers stop at zero;
the crew says what it means ("The city sent half a wagon"). The ending has three
tones. Score strong 2, fair 1, poor 0 across six jobs: proud (9 or more), steady
(5-8), hard-won (4 or less). The number is never shown. Water arrives in all.

**Results.** A job reports `score`, `tier` (poor / fair / strong) and a list of
named mishaps such as `hit_rockslide`. It never reads or writes game state and
never reports numbers of people or money. A content file per job says what each
tier and mishap costs and what the crew says about it.

**When a man is laid up.** Some mishaps leave one named, fictional crewman laid
up. He sits out the next job, his help is missing, and then he is back. This is
a consequence the player feels, **not a count**: never totalled, never part of a
score, never fatal, never more than one man at a time, so every job has at least
two helpers. Job 5 never lays anyone up, so nobody is out when the memorial
comes. This softens, and partly overturns, the written rule
"Hazards cost footage, funds and time, never bodies", so it needs the owner's
explicit yes. **If no:** the man is "sent to another heading" instead, and
everything else here stands.

## The crew

Dutch (driller, the oldest hand), Mateo (timberman, careful) and Finn (mucker,
first job). Fictional, and labelled so on the crew page. Each helps in every
job in his own way. They age across twenty years: grey hair, Finn grown up by
1934. They speak in short callouts, one at a time, never over each other. Real
people never get invented lines.

## Look and sound

The poster style from the tour: flat inks, hatching, paper grain, League Gothic
and Zilla Slab, everything drawn in code. Engine No. 6 as drawn from the Park
Service record. Sound is synthesised, and needs the owner's ear before release.
Text at least 16 px at 1280x720. Keyboard for jobs; mouse or keyboard for cards.
Nothing told by colour alone.

## Building it

Everything is rebuilt cleanly from the tests, not copied in; `spikes/` is
removed at the end, after asking.

- **Story runner** plays the list of beats, which is data, not code.
- **Job contract** extends today's config-in, result-out one with `mishaps`.
- **Card and map screens** are display only.
- **Story state** is a new small class holding the same five metrics, flags and
  crew: it stops at zero and has no early endings, fronts or pace. The old
  `GameState` is left alone and deleted with the old loop in step 4.
- **Drawing kit** is the poster art, split by subject (people, engine, scenery).

Order, each step playable from title to ending:

0. Tidy (below), and commit the owner's waiting work.
1. The whole story with cards, map, crew and ending; jobs are "Let the crew
   handle it" placeholders.
2. Job 1, then Job 2, rebuilt properly.
3. Jobs 3, 4, 5, 6, one at a time: test, clip, owner's yes, build.
4. The new story becomes the main game; old loop, its tests and its docs are
   deleted together.
5. Historian review, sound, packaging.

**Checks:** the story can be finished on all-poor, all-fair and all-strong runs,
and by skipping every job, reaching the hard-won, steady, proud and steady
endings in turn; every beat's card exists and every system flag is
granted; no text overflows; scripted drivers for each job show careful play
beating reckless and timid play. Whether a job is *fun* is judged by a person.

## Tidy first

The repo is healthy: almost no dead code, small files, no refactor needed.

- Add the four missing checks to CI (`docs_check`, `minigame_check`,
  `minigame_sim`, `main_flow_test`) after running each.
- Ignore generated pictures and video under `spikes/`.
- Correct statements in `technical_design.md` that no longer match the code, and
  the stale plan statuses. Skip lines about systems step 4 deletes.

## Rules this changes

Update these where they are written, when the matching step lands:

| Written rule | Becomes |
|---|---|
| Player works fronts in any order | Fixed order, by date |
| No action minigames; five-slot slate | Six jobs |
| Result is score and tier only | Plus named mishaps |
| Never bodies | Laid up: one man, one job, never counted |
| Four ways to lose | None |

Unchanged: skipping never blocks progress, five metrics, content owns the
numbers, and the historian has the last word on history.

## Left to the builder

File layout, exact numbers, beat data format, callout wording (historian
reviews), map drawing, and how each skip looks.
