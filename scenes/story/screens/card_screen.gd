class_name CardScreen
extends StoryScreen
## A history card. ASK puts the choice, TELL says what came of it and what
## really happened, PAGE is history with nothing to decide.

enum Mode { ASK, TELL, PAGE }

const EDGE := Rect2(20, 20, 560, 680)  # the most a card may cover
const X := 44.0
const W := 512.0
const TOP := 156.0
const FLOOR_ASK := 684.0
const FLOOR_TELL := 614.0

var mode := Mode.PAGE
var card: EventCard
var type := 21                       # body size, settled once in build()
var panel := EDGE                     # shrunk to the words, so the picture shows


func build() -> void:
	card = run.card()
	while type > SMALLEST and _lay(false) > _floor():
		type -= 1
	var foot := minf(_lay(false), _floor())
	if mode == Mode.ASK:
		guard = LONG_GUARD
		_lay_choices()
	else:
		var told: bool = mode == Mode.TELL or not run.beat().get("split", false)
		add_button(Rect2(X, foot + 18, W - 190 if told else W, 50), "CARRY ON", -1)
		if told:                     # never before the ending has been told
			add_record_button(Rect2(X + W - 176, foot + 18, 176, 50))
		foot += 72
	panel.size.y = minf(foot + 14, EDGE.size.y + 20) - panel.position.y


func overflows() -> bool:
	return _lay(false) > _floor()


func paint() -> void:
	art.scenes.draw(run.beat().scene)
	art.paper(panel)
	var place := "   " + card.location_name.to_upper()
	art.headline(Vector2(X, 58), run.beat().date + place, 23, art.RED, W, false)
	art.headline(Vector2(X, 122), card.title.to_upper(), 64, art.INK, W, false)
	art.rect(X, 136, W, 4, art.INK)
	_lay(true)


func _floor() -> float:
	return FLOOR_ASK if mode == Mode.ASK else FLOOR_TELL


## Lays the text out, drawing when asked. Returns the y it ended on.
func _lay(show_it: bool) -> float:
	var y := TOP
	if mode == Mode.ASK:
		y += art.para(Vector2(X, y), card.event_description, type, art.INK, W, show_it) + 22
		for c in card.choices:
			y += _choice_height(c) + 12
		return y
	if mode == Mode.PAGE:
		# a split page keeps its ending back until its job is done
		var words := card.event_description if run.beat().get("split", false) else card.historical_fact
		return y + art.para(Vector2(X, y), words, type + 1, art.INK, W, show_it)
	# When the job itself decided the outcome, the crew has already told it.
	var c := run.picked()
	y += art.para(Vector2(X, y), c.label, type + 3, art.RED, W, show_it) + 6
	if not run.beat().has("job"):
		y += art.para(Vector2(X, y), c.outcome_text, type, art.INK, W, show_it) + 10
	var cost := StoryWords.cost(c)
	if cost != "":
		var hh: float = art.para(Vector2.ZERO, cost, SMALLEST, art.INK, W - 20, false) + 12
		if show_it:
			art.rect(X, y, W, hh, Color("d9cdb4"))
		art.para(Vector2(X + 10, y + 6), cost, SMALLEST, art.INK, W - 20, show_it)
		y += hh + 14
	if show_it:
		art.rect(X, y, 262, 32, art.INK)
		art.text(Vector2(X, y + 25), "WHAT REALLY HAPPENED", 26, art.AMBER, 262, true)
	y += 40
	return y + art.para(Vector2(X, y), card.historical_fact, type, art.INK, W, show_it)


func _choice_height(c: EventChoice) -> float:
	return art.para(Vector2.ZERO, c.label, type + 3, art.PAPER, W - 84, false) + 26


func _lay_choices() -> void:
	var y: float = TOP + art.para(Vector2.ZERO, card.event_description, type, art.INK, W, false) + 22
	for i in card.choices.size():
		var hh := _choice_height(card.choices[i])
		add_button(Rect2(X, y, W, hh), card.choices[i].label, i, [KEY_1 + i, KEY_KP_1 + i], type + 3)
		y += hh + 12


func _paint_button(b: Dictionary) -> void:
	if mode != Mode.ASK:
		super(b)
		return
	var over: bool = b.rect.has_point(get_local_mouse_position())
	draw_rect(b.rect, art.RED if over else art.INK)
	art.text(Vector2(b.rect.position.x + 18, b.rect.get_center().y + 14), str(b.answer + 1), 40, art.AMBER)
	art.para(b.rect.position + Vector2(62, 13), b.label, b.size, art.PAPER, W - 84)
