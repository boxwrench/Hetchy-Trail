extends Control
## Owns the title and starts the story. The old campaign and its standalone
## Heading stay reachable from here until the story replaces them.

const JOURNEY_SCENE := preload("res://scenes/journey/journey.tscn")
const STORY_SCENE := preload("res://scenes/story/story.tscn")
const HEADING_SCENE := preload("res://scenes/minigames/the_heading/the_heading.tscn")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.game_ended.connect(func(result: StringName): _show_end.call_deferred(result))
	_show_title()


func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _screen(title: String, subtitle: String) -> VBoxContainer:
	_clear()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(650, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	box.add_child(heading)
	var detail := Label.new()
	detail.text = subtitle
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(detail)
	return box


func _button(box: VBoxContainer, label: String, action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size.y = 48
	button.pressed.connect(action)
	box.add_child(button)


func _show_title() -> void:
	_clear()
	var title := TitleScreen.new()
	add_child(title)
	title.open(null)
	title.done.connect(_on_title)
	title.record_wanted.connect(func(): RecordScreen.over(self, title, null))


func _on_title(answer: int) -> void:
	match answer:
		TitleScreen.STORY:
			_start_story()
		TitleScreen.OLD_CAMPAIGN:
			_start_campaign()
		TitleScreen.OLD_HEADING:
			_start_arcade()


func _start_story() -> void:
	_clear()
	var story := STORY_SCENE.instantiate()
	add_child(story)
	story.closed.connect(_show_title)


func _start_campaign() -> void:
	_clear()
	GameState.new_game()
	EventManager.reset()
	add_child(JOURNEY_SCENE.instantiate())


func _show_end(result: StringName) -> void:
	var won := result == &"system_complete"
	var heading := "THE LINE IS CONNECTED" if won else "THE WORK STOPS"
	var explanation := "Hetch Hetchy water can reach the city." if won else _loss_text(result)
	var box := _screen(heading, explanation)
	var grade: String = GameState.completion_grade().replace("_", " ") if won else "unfinished"
	var summary := Label.new()
	summary.text = "Year %d  ·  %d construction turns  ·  %s\n%.1f of 167 miles built  ·  Water readiness %d/%d\nFunds %d  ·  Public support %d/10  ·  Crew %d/10" % [
		GameState.current_year(), GameState.turn, grade,
		GameState.miles_built, GameState.water_readiness, GameState.READINESS_TARGET,
		GameState.funds, GameState.public_support, GameState.crew_wellbeing]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(summary)
	if won:
		var reflection := Label.new()
		reflection.text = "The first delivery connects structures built across decades. The system continued to expand after 1934."
		reflection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reflection.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(reflection)
	_button(box, "Play again", _start_campaign)
	_button(box, "Return to title", _show_title)


func _loss_text(result: StringName) -> String:
	match result:
		&"bond_crisis":
			return "The project ran out of funds before the line could be connected."
		&"project_cancelled":
			return "Public support fell away before the line could be connected."
		&"work_halted":
			return "Crew wellbeing fell too low for construction to continue."
		&"city_moves_on":
			return "The work ran beyond the final deadline."
		_:
			return "The line was left unfinished."


func _start_arcade() -> void:
	_clear()
	var heading = HEADING_SCENE.instantiate()
	add_child(heading)
	heading.finished.connect(_on_arcade_finished)
	var cfg := MinigameConfig.new()
	cfg.minigame_id = &"the_heading"
	cfg.params = {"target_feet": 803, "stamina": 8, "s0": 2, "surveyed": true}
	heading.open(cfg)


func _on_arcade_finished(result: MinigameResult) -> void:
	var box := _screen("SHIFT COMPLETE", "%d feet credited  ·  %s result" % [result.score, result.tier])
	var note := Label.new()
	note.text = "Standalone practice. Campaign resources and history remain unchanged."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	_button(box, "Try another shift", _start_arcade)
	_button(box, "Return to title", _show_title)
