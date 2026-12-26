# Story Spine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The whole six-job story plays from title to roll call in the poster style, with every job standing in as "Let the crew handle it", and the repo tidied.

**Architecture:** A data list of beats drives one runner scene. The runner owns a `StoryState` (five metrics, flags, crew) and swaps display-only screens. Jobs keep the config-in, result-out module contract; consequences live in `content/jobs/`. The old campaign is untouched and still reachable.

**Tech Stack:** Godot 4.7, GDScript, GL Compatibility.

**Spec:** `docs/superpowers/specs/2026-12-25-six-jobs-story-design.md` (covers its steps 0 and 1; jobs get their own plans)

## Global Constraints

- No GPL dependencies. Five metrics, never a sixth.
- Consequence numbers live in `content/`, never in a job or screen script.
- Do not edit `content/cards/`, `data/events/`, `autoload/`, or `scenes/journey/`.
- Text at least 16 px at 1280x720. Nothing told by colour alone.
- Mitchell memorial: no choice, no metric change, options never mentioned.
- No structure drawn at Pulgas (H5 is open).
- Fictional crew labelled fictional. Real people never get invented lines.
- `spikes/` is reference only: never loaded by the game, never committed.
- Stage files by name, never `git add -A`. No pushing.

**Running a check** (local Godot is the 4.8 Flatpak; use a copy so the repo stays clean):
`tools/<name>.tscn` run with `--headless`, expected exit 0 and the PASS line given. Import once first.

## Review Focus

- Holding or double-tapping SPACE must not skip a card or answer a choice: one press, one step, and choices never answer to SPACE. (Task 5)
- "Run it again" must not apply the abandoned run's costs. (Task 5)
- Longest card text must fit its panel without overflow. (Task 5)
- Metrics driven to zero must not end or break the story. (Task 2)
- Starting a second story after finishing must begin clean. (Task 5)

---

### Task 1: Tidy

**Files:** Modify `.github/workflows/verify.yml`, `.gitignore`, `docs/technical_design.md`, `docs/art_assets.md`, `docs/superpowers/plans/2026-07-28-late-viability-probe.md`, `docs/superpowers/plans/2026-07-28-docs-reference-check.md`, `docs/superpowers/specs/2026-07-27-minigames-and-campaign-restructure-design.md`. Create the four missing `.uid` files (`tools/minigame_sim`, `tools/main_flow_test`, `tools/docs_check`, `scenes/minigames/the_heading/the_heading`).

- [ ] Add `docs_check`, `minigame_check`, `minigame_sim`, `main_flow_test` steps to CI after Layout, and correct its "same four checks" comment.
- [ ] Ignore `spikes/**/*.png`, `*.mp4`, `*.avi` and `spikes/**/.godot/`.
- [ ] Correct `technical_design.md` against the code: `CALENDAR_PHASES` 32, `BOND_FUNDS_GAIN` 18, no `_build_miles()` or `current_segment()`, availability by front and flags, up to two fixed cards a turn. Confirm each in `autoload/` first.
- [ ] Correct the stale statuses in the other four docs (probe complete; docs check shipped in `55e6a27`; restructure approved, and now superseded by the six-jobs spec; credits table already widened).
- [ ] Run all eight harnesses. Expected: SMOKE 354, SIM matched_history, LAYOUT 265, DOCS PASS, MINIGAME 17, MINIGAME SIM 7, MAIN FLOW 22.
- [ ] Commit `chore: run every check in CI, correct stale docs`.

### Task 2: Story state

**Files:** Create `resources/story/story_state.gd`. Modify `resources/minigame_result.gd`. Test: `tools/story_check.gd` + `.tscn`.

**Produces:**
```gdscript
class_name StoryState extends RefCounted
var funds := 30; var support := 6; var readiness := 0; var crew := 7; var seasons := 0
var flags := {}                      # StringName -> true
var laid_up: StringName = &""        # &"dutch", &"mateo", &"finn" or none
var picks := {}                      # event_id -> choice index
var tiers := {}                      # job_id -> tier
func apply(c: EventChoice) -> void   # clamps: funds >= 0; support, crew 0..10
func finish_job(sheet: JobSheet, r: MinigameResult) -> void
func stores() -> int                 # 0 lean, 1 fair, 2 full: funds < 8, < 20
func shift() -> int                  # support < 4, < 7
func pace() -> int                   # crew < 4, < 7
func ending() -> StringName          # strong 2, fair 1, poor 0: >= 9 proud, >= 5 steady, else hard_won
```
`MinigameResult` gains `@export var mishaps: Array[StringName] = []`; `make()` keeps its signature. Update its doc comment: names only, never numbers.

- [ ] Write failing checks: `apply` with -5 funds twelve times leaves 0 and keeps accepting; support and crew stop at 0 and 10; six fairs end `steady`, six strongs `proud`, six poors `hard_won`; a mishap that lays up Finn sets `laid_up`, and the next `finish_job` without one clears it; two such mishaps in one job lay up only the first.
- [ ] Implement. `finish_job` applies the tier outcome, then each known mishap once, then sets `laid_up` and `tiers`. An unknown mishap is reported with `push_error` and ignored.
- [ ] `story_check` prints `STORY PASS (N checks)` and exits 0. Commit `feat: story state`.

### Task 3: Job sheets

**Files:** Create `resources/story/job_sheet.gd`, `content/jobs/1_supply_train.md` ... `6_squeezing_ground.md`, `tools/import_jobs.gd` + `.tscn`, `data/jobs/*.tres`. Modify `content/README.md`, `verify.yml` (round-trip step also covers jobs).

**Produces:**
```gdscript
class_name JobSheet extends Resource
@export var job_id: StringName       # supply_train, the_heading, under_the_bay, record_month, forty_seven_miles, squeezing_ground
@export var title: String
@export var place: String
@export var date_label: String
@export var task: String             # one sentence
@export var controls: String
@export var real: String
@export var invented: String
@export var outcomes: Dictionary     # tier -> EventChoice (outcome_text is what the crew says)
@export var mishaps: Dictionary      # name -> EventChoice
@export var lays_up: Dictionary      # name -> crew id
```
File format follows the cards: frontmatter (`job_id`, `title`, `place`, `date_label`), then `## Task`, `## Controls`, `## Real`, `## Invented`, `## Outcome: poor|fair|strong`, `## Mishap: <name>` with the same effect keys plus `lays_up:`. No `grants` in jobs: cards grant flags.

Effect sizes: strong +1 readiness and at most +1 one other; fair 0; poor at most -1 on two metrics; mishap at most -1 on one. Job 1 has mishap `hit_rockslide` (lays up finn); Job 2 `caught_by_blast` (dutch), `roof_fall` (mateo); Job 5 lays up nobody.

- [ ] Write `import_jobs` to fail with file and line, writing nothing, on: missing section, unknown key, effect outside the sizes above, unknown crew id, any `lays_up` in Job 5, or not exactly six jobs.
- [ ] Write the six files. Only claim as Real what a card or `docs/SOURCES.md` already states, and name the source in the text of the `## Real` section only where a card does. Jobs 3-6 are placeholders in content too: keep them short.
- [ ] Import twice: `JOBS OK: built 6`, byte-identical. Commit `feat: job sheets`.

### Task 4: Poster kit

**Files:** Create `scenes/story/art/poster.gd` (`class_name Poster`), `poster_people.gd`, `poster_train.gd`, `poster_scenes.gd`, `grain.gdshader`, `assets/fonts/` (League Gothic, Zilla Slab, their OFL text), credits row for each font. Test: `tools/poster_check.gd` + `.tscn`.

Source: `spikes/tunnel/art.gd`. Rewrite cleanly: typed, commented, split by subject, no behaviour change.

**Produces:**
```gdscript
class_name Poster extends RefCounted
var ci: CanvasItem; var t: float; var off: Vector2
# primitives keep their spike names: rect line dot poly text headline para paper sky ridge hills pine box cut at home
var people: PosterPeople             # man(...), portrait(rect, who, hurt, age), badge(c, r, who, out)
var trains: PosterTrain              # train(...), engine(...), car(...)
var scenes: PosterScenes             # draw(id: StringName) and IDS: Array[StringName]
```
Scene ids: `title sierra headings foothills valley coast bay memorial vote finale idle`. `age` is 0.0 (1914) to 1.0 (1934): greys Dutch and Mateo; Finn gains a moustache and a heavier jaw.

- [ ] Check: every id in `IDS` draws one frame with no error, `portrait` at ages 0, 0.5, 1 for all three crew. Expected `POSTER PASS`.
- [ ] Save a contact sheet of all scenes to the scratch folder and compare with the spike by eye.
- [ ] Commit `feat: poster drawing kit`.

### Task 5: The story

**Files:** Create `resources/story/story_beats.gd`, `scenes/story/story.gd` + `.tscn`, `scenes/story/screens/{story_screen,crew_screen,card_screen,memorial_screen,map_screen,order_sheet,job_result,ending_screen}.gd`, `scenes/story/jobs/crew_handles_it.gd`. Modify `scenes/main/main.gd` (first button "Begin the story"; old campaign moves below as "Old campaign"), `tools/main_flow_test.gd`, `tools/story_check.gd`, `verify.yml`.

**Consumes:** Tasks 2-4 interfaces; `EventCard` from `data/events/`; `MinigameConfig`.

**Produces:**
```gdscript
class_name StoryBeats
const BEATS: Array[Dictionary]       # {kind, id, date, scene}; kind: crew choice page job after memorial map roll_call
const EFFECTS: Dictionary            # event_id -> choice index -> job params
class_name StoryScreen extends Control
signal done(answer: int)             # -1 when there was nothing to choose
```
Order, exactly:
`crew, choice 01, page 02, job 1, page 04, page 05, choice 03, choice 06 (split), job 2, after 06, page 07, choice 20 (split), job 3, after 20, choice 09, choice 11 (split), job 4, after 11, page 15, choice 12, job 5, page 13, memorial 17, page 18 (split), choice 16 (split), job 6, after 16, after 18, page 19, choice 21, map, roll_call`

Job params: `stores`, `shift`, `pace` (0-2), `out` (crew id), plus `EFFECTS`: 01/0 `bonus_seconds 15`; 06/0 `bonus_seconds -30, extra_timber 2`; 20/1 `stores 0`; 09/1 `pace` one lower, not below 0; 11/0 `target record`, 11/1 `target steady`; 16/0 `support gunite`, 16/1 `support timber`.

Rules: a split card applies nothing until its `after`; `after 11` shows the kept job's crew line instead of the card's outcome text, then the fact headed "What really happened". A job runs map, order sheet, module, result; nothing reaches `StoryState` until "Carry on". Every job uses `crew_handles_it`, which returns `fair` with no mishaps after a short animated scene.

- [ ] Extend `story_check`, failing first: walk all beats headlessly with all-poor, all-fair, all-strong and all-skipped results; each run reaches `roll_call`, tones are hard_won, steady, proud, steady; at every shown card its `required_flags` are held; all eight `SYSTEM_FLAGS` are held at the end; cards 08, 10, 14 and hazards never appear; the memorial changes no metric; choosing index 1 on every choice also finishes; abandoning a poor run then keeping a strong one leaves the same state as strong alone; a second story starts equal to `StoryState.new()`.
- [ ] Build the runner and screens. SPACE, ENTER or click advances pages; choices take 1, 2 or click only; echoes ignored; 0.25 s guard after each change. ESC asks before leaving.
- [ ] Extend `layout`-style checks inside `story_check`: for every card and job sheet, measured text height fits its panel at 16 px or larger.
- [ ] Press real keys through the whole story in a visible run; save one picture per beat; look at every one.
- [ ] Run all harnesses, including MAIN FLOW. Commit `feat: the story, title to roll call`.

### Task 6: Docs and review

- [ ] `docs/ROADMAP.md`: active design is the six-jobs spec; add the new checks; apply the spec's "Rules this changes" rows that have landed. `docs/technical_design.md`: a short "Story" section naming the files above.
- [ ] Fresh reviewer reads the whole branch against the spec; fix what is confirmed.
- [ ] All harnesses pass. Commit `docs: story spine landed`.
