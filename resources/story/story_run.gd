class_name StoryRun
extends RefCounted
## Walks StoryBeats and keeps the books. No drawing and no input, so the whole
## story can be played headlessly by tools/story_check.

const CARDS_DIR := "res://data/events"
const JOBS_DIR := "res://data/jobs"

var state := StoryState.new()
var index := 0
var cards := {}                      # event_id -> EventCard
var sheets := {}                     # job_id -> JobSheet


func _init() -> void:
	for file in ResourceLoader.list_directory(CARDS_DIR):
		if file.ends_with(".tres"):
			var card: EventCard = load(CARDS_DIR + "/" + file)
			cards[card.event_id] = card
	for file in ResourceLoader.list_directory(JOBS_DIR):
		if file.ends_with(".tres"):
			var sheet: JobSheet = load(JOBS_DIR + "/" + file)
			sheets[sheet.job_id] = sheet


func beat() -> Dictionary:
	return StoryBeats.BEATS[index]


func is_last() -> bool:
	return index == StoryBeats.BEATS.size() - 1


func card() -> EventCard:
	return cards.get(beat().get("id", &""))


func sheet() -> JobSheet:
	return sheets.get(beat().get("id", &""))


## The choice this card stands on: the player's, or what really happened.
func picked() -> EventChoice:
	var c := card()
	return c.choices[state.picks.get(c.event_id, c.canonical_choice)]


## Answers a choice card. Returns false when that answer does not exist.
func choose(answer: int) -> bool:
	if beat().kind != &"choice" or answer < 0 or answer >= card().choices.size():
		return false
	state.picks[card().event_id] = answer
	if not beat().get("split", false):
		state.apply(picked())
	return true


## Books what the current beat costs or grants, then moves on. Choices are
## booked by choose() and jobs by keep(), so neither can be paid twice.
func advance() -> void:
	match beat().kind:
		&"page":
			if not beat().get("split", false):
				state.apply(picked())
		&"after":
			state.apply(picked())
		&"memorial":
			for flag in card().choices[card().canonical_choice].granted_flags:
				state.flags[flag] = true
	if not is_last():
		index += 1


## Keeps a finished run of the current job. Runs that are thrown away never
## reach the state.
func keep(result: MinigameResult) -> void:
	state.finish_job(sheet(), result)


## What the job is handed: help in three levels, who is missing, and whatever
## the player's choices set up.
func job_config() -> MinigameConfig:
	var cfg := MinigameConfig.new()
	cfg.minigame_id = sheet().job_id
	var p := {"stores": state.stores(), "shift": state.shift(), "pace": state.pace(), "out": state.laid_up}
	for effect in effects():
		for key in effect:
			if key == "pace_change":
				p["pace"] = clampi(p["pace"] + effect[key], 0, 2)
			elif key != "job" and key != "line":
				p[key] = effect[key]
	cfg.params = p
	return cfg


## The choices already made that bear on the current job.
func effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for event_id in StoryBeats.EFFECTS:
		var by_choice: Dictionary = StoryBeats.EFFECTS[event_id]
		var pick: int = state.picks.get(event_id, -1)
		if by_choice.has(pick) and by_choice[pick].job == beat().get("id", &""):
			out.append(by_choice[pick])
	return out


## Seasons the player's choices ran longer (+) or shorter (-) than the choices
## actually made, plus the time won or lost on the jobs.
func seasons_against_history() -> int:
	var late := state.job_seasons
	for event_id in state.picks:
		var c: EventCard = cards[event_id]
		late += c.choices[state.picks[event_id]].time_delta_seasons - c.choices[c.canonical_choice].time_delta_seasons
	return late
