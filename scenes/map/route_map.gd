extends Control
## A read-only picture of the six parallel construction fronts. Selection is
## sent to the DecisionPanel; the map never changes campaign state itself.

signal front_selected(index: int)

const COMPLETE := Color("319b79")
const ACTIVE := Color("e69f00")
const WAITING := Color("66717a")

var _buttons: Array[Button] = []
var _bars: Array[ProgressBar] = []
var _statuses: Array[Label] = []
var _selected: int = 0
var _heading: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.anchor_left = 0.035
	frame.anchor_top = 0.18
	frame.anchor_right = 0.965
	frame.anchor_bottom = 0.76
	frame.offset_left = 0
	frame.offset_top = 0
	frame.offset_right = 0
	frame.offset_bottom = 0
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	frame.add_child(column)
	var heading := Label.new()
	_heading = heading
	heading.text = "THE ROUTE  ·  SIERRA TO SAN FRANCISCO"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var hint := Label.new()
	hint.text = "Schematic, not to scale. Real places; rounded game miles. Construction ran on parallel fronts."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var fronts := HBoxContainer.new()
	fronts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fronts.add_theme_constant_override("separation", 6)
	column.add_child(fronts)
	for i in GameState.front_count():
		if i > 0:
			var link := Label.new()
			link.text = "→"
			link.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			fronts.add_child(link)
		var card := VBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override("separation", 10)
		fronts.add_child(card)
		var segment: RouteSegment = GameState.segments[i]
		var name := Label.new()
		name.text = "%d  %s" % [i + 1, segment.segment_name]
		name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name.custom_minimum_size = Vector2(148, 62)
		card.add_child(name)
		var geography := Label.new()
		geography.text = segment.blurb.get_slice(":", 0)
		geography.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		geography.add_theme_font_size_override("font_size", 12)
		card.add_child(geography)
		var years := Label.new()
		years.text = "%d–%d" % [segment.year_start, segment.year_end]
		card.add_child(years)
		var mileage := Label.new()
		mileage.text = "%d game mi" % [segment.end_mile - segment.start_mile]
		card.add_child(mileage)
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.show_percentage = true
		card.add_child(bar)
		_bars.append(bar)
		var status := Label.new()
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.add_child(status)
		_statuses.append(status)
		var button := Button.new()
		button.text = "Work here"
		button.pressed.connect(_choose.bind(i))
		card.add_child(button)
		_buttons.append(button)
	GameState.miles_changed.connect(func(_m: float): refresh())
	GameState.flag_granted.connect(func(_f: StringName): refresh())
	GameState.turn_advanced.connect(func(_y: int, _p: int): refresh())
	refresh()


func set_selected(index: int) -> void:
	_selected = index
	refresh()


func _choose(index: int) -> void:
	_selected = index
	refresh()
	front_selected.emit(index)


func refresh() -> void:
	for i in _buttons.size():
		var progress: float = GameState.front_progress[i]
		var owed: bool = EventManager.front_has_pending_fixed(i)
		var open: bool = GameState.front_is_open(i)
		var complete: bool = progress >= 1.0 and not owed
		var linked: bool = GameState.has_flag(GameState.segments[i].completion_flag)
		_bars[i].value = roundi(progress * 100.0)
		_buttons[i].disabled = not open or complete or GameState.game_over
		_buttons[i].text = "Selected" if i == _selected else "Work here"
		if linked:
			_statuses[i].text = "✓ Linked"
			_statuses[i].add_theme_color_override("font_color", COMPLETE)
		elif complete:
			_statuses[i].text = "Built · awaiting connection"
			_statuses[i].add_theme_color_override("font_color", WAITING)
		elif progress >= 1.0:
			_statuses[i].text = "Finish the remaining milestone"
			_statuses[i].add_theme_color_override("font_color", ACTIVE)
		elif not open:
			_statuses[i].text = "Waiting on power"
			_statuses[i].add_theme_color_override("font_color", WAITING)
		else:
			_statuses[i].text = "Active front" if i == _selected else "Ready for work"
			_statuses[i].add_theme_color_override("font_color", ACTIVE if i == _selected else WAITING)
	_heading.text = "THE LINE IS CONNECTED  ·  SIERRA TO SAN FRANCISCO" if GameState.is_system_connected() else "THE ROUTE  ·  SIERRA TO SAN FRANCISCO"
