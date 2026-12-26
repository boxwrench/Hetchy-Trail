extends Node
## Turn conductor: DECIDE -> RESOLVE -> EVENT -> CHECK.
## The only script that calls GameState.advance_turn() and
## EventManager.try_draw_queue().

const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const MAP_SCENE := preload("res://scenes/map/route_map.tscn")
const DECISION_SCENE := preload("res://scenes/ui/decision_panel.tscn")
const EVENT_SCENE := preload("res://scenes/ui/event_panel.tscn")

## work_pace -> raw starting ground stress for a minigame shift. The survey
## subtracts SURVEY_RELIEF; nothing is surveyed until slot 2 exists, so STEADY
## currently opens at 3 rather than the 1 the spec's tables were measured at --
## those are the SURVEYED figures. See 01-the-heading.md finding 5.
const PACE_STRESS := {
	GameState.Pace.REST: 1,
	GameState.Pace.STEADY: 3,
	GameState.Pace.PUSHED: 8,
}
const SURVEY_RELIEF := 2
## Offset by one so a fresh crew at START_CREW 7 opens at the tuned 8.
const STAMINA_OFFSET := 1

# Deliberately untyped: these hold scene instances whose custom methods
# (refresh_affordability, show_card, ...) GDScript can't see on base types.
var hud
var route_map
var decision_panel
var event_panel
var minigame_panel
var current_card: EventCard
var pending: Array[EventCard] = []


func _ready() -> void:
	route_map = MAP_SCENE.instantiate()
	add_child(route_map)
	hud = HUD_SCENE.instantiate()
	add_child(hud)
	decision_panel = DECISION_SCENE.instantiate()
	add_child(decision_panel)
	event_panel = EVENT_SCENE.instantiate()
	add_child(event_panel)
	decision_panel.decisions_confirmed.connect(_on_decisions)
	decision_panel.front_selected.connect(route_map.set_selected)
	route_map.front_selected.connect(decision_panel.select_front)
	event_panel.choice_selected.connect(_on_event_choice)
	GameState.game_ended.connect(_on_game_ended)
	_begin_decide()


func _begin_decide() -> void:
	decision_panel.refresh_affordability()
	route_map.set_selected(decision_panel.front_select.selected)
	decision_panel.set_enabled(true)


func _on_decisions(pace: int, action: StringName, front: int) -> void:
	decision_panel.set_enabled(false)
	GameState.work_pace = pace
	GameState.set_front(front)
	if action != &"none":
		GameState.take_action(action)
	GameState.advance_turn()
	if GameState.game_over:
		return
	pending = EventManager.try_draw_queue()
	_show_next()


func _on_event_choice(index: int) -> void:
	var card := current_card
	current_card = null
	EventManager.resolve_choice(card, index)
	# Resolving a milestone can unlock the next one on the same front. Queue it
	# behind whatever is already pending rather than drawing it up front.
	var followup: EventCard = EventManager.try_draw_followup(card)
	if followup != null:
		pending.append(followup)
	_show_next()


## Shows the next queued card, or hands the turn back to the player when the
## queue is empty. A hazard that ends the game stops the queue here.
func _show_next() -> void:
	if GameState.game_over:
		pending.clear()
		return
	if pending.is_empty():
		_begin_decide()
		return
	current_card = pending.pop_front()
	if not _try_open_minigame(current_card):
		event_panel.show_card(current_card)


## Cards with a registry binding open their minigame instead of showing choice
## buttons. The tier then picks one of the card's own authored choices, so the
## consequence beat and the teaching reveal are the same either way.
func _try_open_minigame(card: EventCard) -> bool:
	if card == null or not MinigameRegistry.has_binding(card.event_id):
		return false
	var cfg := MinigameRegistry.config_for(card.event_id)
	if cfg == null:
		return false
	_fill_runtime_params(cfg)
	var path := MinigameRegistry.scene_for(cfg.minigame_id)
	if not ResourceLoader.exists(path):
		return false
	var packed: Resource = load(path)
	if not (packed is PackedScene):
		return false
	# Built per shift and freed on completion: modules hold shift state, and a
	# reused instance would carry the last shift's ground into the next one.
	if minigame_panel != null and is_instance_valid(minigame_panel):
		minigame_panel.queue_free()
	minigame_panel = (packed as PackedScene).instantiate()
	add_child(minigame_panel)
	minigame_panel.finished.connect(_on_minigame_finished)
	minigame_panel.open(cfg)
	return true


## The live campaign inputs. The module reads no game state, so everything it
## needs about the crew and the pace is handed to it here.
func _fill_runtime_params(cfg: MinigameConfig) -> void:
	var crew: int = GameState.crew_wellbeing
	cfg.params["stamina"] = clampi(crew + STAMINA_OFFSET, 3, 10)
	var pace: int = GameState.work_pace
	var raw: int = int(PACE_STRESS.get(pace, 3))
	# No survey exists until slot 2 lands, so no relief is applied yet.
	var surveyed: bool = false
	cfg.params["surveyed"] = surveyed
	cfg.params["s0"] = maxi(0, raw - SURVEY_RELIEF) if surveyed else raw


func _on_minigame_finished(result: MinigameResult) -> void:
	# A malformed result must never silently resolve as choice 0. Fall back to
	# the ordinary choice buttons instead, so the player still decides.
	if current_card == null:
		return
	if result == null or not result.is_valid():
		event_panel.show_card(current_card)
		return
	var cfg := MinigameRegistry.config_for(current_card.event_id)
	if cfg == null or result.minigame_id != cfg.minigame_id:
		event_panel.show_card(current_card)
		return
	var index := MinigameRegistry.choice_for_tier(current_card.event_id, result.tier)
	if index < 0 or index >= current_card.choices.size():
		event_panel.show_card(current_card)
		return
	# EventPanel has not seen this card: the minigame replaced its choice screen.
	# Load the authored text before requesting the consequence beat.
	event_panel.show_card(current_card)
	event_panel.force_choice(index)


func _on_game_ended(result: StringName) -> void:
	decision_panel.set_enabled(false)
	event_panel.hide()
	if minigame_panel != null and is_instance_valid(minigame_panel):
		minigame_panel.hide()
