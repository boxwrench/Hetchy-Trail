extends Node
## Checks the new entry, map selection, end, replay and standalone Heading flow.

var passed := 0
var failures: Array[String] = []


func _ready() -> void:
	var main = load("res://scenes/main/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	_check(main.get_child(0).has_button("BEGIN THE STORY"), "title has story entry")
	_check(main.get_child(0).has_button("Old campaign"), "title has campaign entry")
	_check(main.get_child(0).has_button("Old Heading practice"), "title has arcade entry")
	main._start_story()
	await get_tree().process_frame
	_check(main.get_child(0) is Story, "story opens")
	main.get_child(0).closed.emit()
	await get_tree().process_frame
	_check(main.get_child(0) is TitleScreen, "leaving the story returns to the title")
	main._start_campaign()
	await get_tree().process_frame
	var journey = main.get_child(0)
	_check(journey.name == "Journey", "campaign opens Journey")
	_check(journey.route_map != null, "campaign includes route map")
	_check(_on_screen(journey.route_map.get_child(0)), "route map fits viewport")
	_check(_contents_fit(journey.route_map.get_child(0)), "route labels and controls fit map")
	journey.route_map._choose(3)
	_check(journey.decision_panel.front_select.selected == 3, "map selects a front")
	var heading_card: EventCard
	for card in EventManager.deck:
		if card.event_id == &"the_803_foot_month":
			heading_card = card
			break
	_check(heading_card != null, "Heading driving card exists")
	journey.current_card = heading_card
	_check(journey._try_open_minigame(heading_card), "Heading card opens its module")
	journey.minigame_panel.take(&"bank")
	_check(journey.event_panel.current_card == heading_card
		and _contains_button(journey.event_panel, "Continue"),
		"Heading result opens the authored consequence")
	GameState._end_game(&"bond_crisis")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_contains_button(main, "Play again"), "loss shows replay")
	_check(_on_screen(main.get_child(0).get_child(0)), "end panel fits viewport")
	main._start_campaign()
	_check(GameState.turn == 0 and not GameState.game_over, "replay resets game state")
	_check(EventManager.drawn_ids.is_empty(), "replay resets deck")
	for flag in GameState.SYSTEM_FLAGS:
		GameState.grant_flag(flag)
	var replay_journey = main.get_child(0)
	_check(replay_journey.route_map._heading.text.begins_with("THE LINE IS CONNECTED"),
		"map shows connected system after all flags")
	GameState._end_game(&"system_complete")
	await get_tree().process_frame
	await get_tree().process_frame
	_check(_contains_button(main, "Play again"), "win shows replay")
	_check(_on_screen(main.get_child(0).get_child(0)), "win panel fits viewport")
	main._show_title()
	var campaign_turn: int = GameState.turn
	var campaign_over: bool = GameState.game_over
	var campaign_flags: int = GameState.flags.size()
	main._start_arcade()
	await get_tree().process_frame
	var heading = main.get_child(0)
	_check(_on_screen(heading.get_child(0)), "arcade panel fits viewport")
	_check(heading.stamina == 8 and heading.stress == 2,
		"arcade opens with recorded default inputs")
	heading.take(&"bank")
	_check(_contains_button(main, "Try another shift"), "arcade result offers replay")
	_check(GameState.turn == campaign_turn and GameState.game_over == campaign_over
		and GameState.flags.size() == campaign_flags, "arcade leaves campaign state alone")
	if failures.is_empty():
		print("MAIN FLOW PASS (%d checks)" % passed)
	else:
		print("MAIN FLOW FAIL (%d failures)" % failures.size())
		for failure in failures:
			print("  " + failure)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failures.append(label)


func _contains_button(root: Node, label: String) -> bool:
	if root is Button and root.text == label:
		return true
	for child in root.get_children():
		if _contains_button(child, label):
			return true
	return false


func _on_screen(node: Node) -> bool:
	if not node is Control:
		return false
	var control := node as Control
	var viewport_size := get_viewport().get_visible_rect().size
	var pos := control.global_position
	return control.size.x > 0 and control.size.y > 0 \
		and pos.x >= -1 and pos.y >= -1 \
		and pos.x + control.size.x <= viewport_size.x + 1 \
		and pos.y + control.size.y <= viewport_size.y + 1


func _contents_fit(root: Node) -> bool:
	var bounds := (root as Control).get_global_rect()
	for child in root.get_children():
		if child is Control:
			var rect := (child as Control).get_global_rect()
			if rect.position.x < bounds.position.x - 1 or rect.position.y < bounds.position.y - 1 \
					or rect.end.x > bounds.end.x + 1 or rect.end.y > bounds.end.y + 1:
				return false
		if not _contents_fit(child):
			return false
	return true
