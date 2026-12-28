class_name StoryScreen
extends Control
## One poster page. Subclasses override build() to place buttons and paint() to
## draw. A page answers once, through done, and never touches the story itself.

## -1 when there was nothing to choose.
signal done(answer: int)
## The player asked for the real documents. The page stays as it is.
signal record_wanted

const FADE := 0.25
const GUARD := 0.35                  # ignore presses carried over from the last page
const LONG_GUARD := 0.8              # where a stray press would cost the player something
const RECORD := -100                 # a button that opens the records
const SMALLEST := 16                 # px at 1280x720

var art := Poster.new()
var run: StoryRun
## {rect, label, answer, size, keys, quiet}
var buttons: Array[Dictionary] = []
var t := 0.0
var answered := false
var guard := GUARD
var awake := 0.0                     # seconds since the page could last be answered


func open(p_run: StoryRun) -> void:
	run = p_run
	build()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(dt: float) -> void:
	t += dt
	awake += dt
	queue_redraw()


## Starts the guard again, after something has covered the page.
func rearm() -> void:
	awake = 0.0


func _draw() -> void:
	art.ci = self
	art.t = t
	art.off = Vector2.ZERO
	paint()
	for b in buttons:
		_paint_button(b)
	if t < FADE:
		draw_rect(Rect2(0, 0, 1280, 720), Color(art.INK, 1.0 - t / FADE))


## Overridden: place buttons.
func build() -> void:
	pass


## Overridden: draw the page.
func paint() -> void:
	pass


## Overridden where text can run long. True when it does not fit.
func overflows() -> bool:
	return false


## keys: the keycodes that press it. SPACE and ENTER belong only to buttons that
## carry on, never to a choice, so a held key cannot answer for the player.
func add_button(rect: Rect2, label: String, answer: int, keys: Array = [KEY_SPACE, KEY_ENTER], label_size := 32, quiet := false) -> void:
	buttons.append({"rect": rect, "label": label, "answer": answer, "size": label_size, "keys": keys, "quiet": quiet})


## The way to the real documents, the same on every page that tells history.
func add_record_button(rect: Rect2, label := "H  THE RECORD") -> void:
	add_button(rect, label, RECORD, [KEY_H], 24, true)


func has_button(label: String) -> bool:
	return buttons.any(func(b): return b.label == label)


func answer_with(answer: int) -> void:
	if answered or awake < guard:
		return
	if answer == RECORD:
		record_wanted.emit()
		return
	answered = true
	done.emit(answer)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not e.double_click and e.button_index == MOUSE_BUTTON_LEFT:
		for b in buttons:
			if b.rect.has_point(e.position):
				accept_event()
				answer_with(b.answer)
				return


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	for b in buttons:
		if e.keycode in b.keys:
			get_viewport().set_input_as_handled()
			answer_with(b.answer)
			return


func _paint_button(b: Dictionary) -> void:
	var over: bool = b.rect.has_point(get_local_mouse_position())
	var face: Color = art.PAPER if b.quiet else art.RED
	draw_rect(b.rect, art.INK)
	draw_rect(b.rect.grow(-3), art.INK if over else face)
	var ink: Color = art.INK if b.quiet and not over else art.PAPER
	art.text(Vector2(b.rect.position.x, b.rect.get_center().y + b.size * 0.36), b.label, b.size, ink, b.rect.size.x, true)
