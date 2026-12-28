class_name OrderSheet
extends StoryScreen
## The orders for one job: what to do, what the city sent, who is here, and
## what is real. Answers 0 to play it, 1 to let the crew handle it.

const PLAY := 0
const HAND_OVER := 1

var playable := false


func build() -> void:
	add_record_button(Rect2(1054, 42, 176, 38))
	if playable:
		add_button(Rect2(690, 626, 270, 54), "GO TO WORK", PLAY, [KEY_SPACE, KEY_ENTER], 38)
		add_button(Rect2(976, 626, 254, 54), "C  LET THE CREW HANDLE IT", HAND_OVER, [KEY_C], 24, true)
	else:
		add_button(Rect2(690, 626, 540, 54), "LET THE CREW HANDLE IT", HAND_OVER, [KEY_SPACE, KEY_ENTER], 38)


func overflows() -> bool:
	return _left(false) > 676.0 or _right(false) > 616.0


func paint() -> void:
	art.scenes.draw(run.beat().scene)
	art.paper(Rect2(24, 24, 610, 672))
	art.paper(Rect2(666, 24, 590, 672))
	_left(true)
	_right(true)


func _left(show_it: bool) -> float:
	var sheet := run.sheet()
	if show_it:
		art.text(Vector2(50, 66), "ORDERS   " + sheet.date_label, 24, art.RED)
		art.headline(Vector2(50, 134), sheet.title.to_upper(), 72, art.INK, 558, false)
		art.rect(50, 148, 558, 4, art.INK)
	var y := 164.0
	y += art.para(Vector2(50, y), sheet.task, 23, art.INK, 558, show_it) + 14
	for block in [["YOUR HANDS", sheet.controls if playable else "Not playable yet. The crew will handle this one."], ["WHAT IS REAL", sheet.real], ["WHAT IS INVENTED", sheet.invented]]:
		y = _block(50, y, 558, block[0], block[1], show_it)
	return y


func _right(show_it: bool) -> float:
	var p := run.job_config().params
	var y := 48.0
	var lines: Array[String] = [StoryWords.STORES[p.stores], StoryWords.SHIFT[p.shift], StoryWords.PACE[p.pace]]
	for effect in run.effects():
		lines.append(effect.line)
	if show_it:
		art.text(Vector2(690, y + 24), "WHAT YOU HAVE", 28, art.RED)
	y += 40
	for s in lines:
		if show_it:
			art.rect(692, y + 9, 9, 9, art.INK)
		y += art.para(Vector2(712, y), s, 19, art.INK, 516, show_it) + 7
	y += 14
	if show_it:
		art.text(Vector2(690, y + 24), "WHO YOU HAVE", 28, art.RED)
	y += 44
	for id in StoryWords.CREW:
		var c: Dictionary = StoryWords.CREW[id]
		var away: bool = p.out == id
		if show_it:
			art.people.badge(Vector2(722, y + 30), 30, c.who, away)
			art.text(Vector2(768, y + 28), c.name.to_upper(), 32, art.INK)
			art.text(Vector2(768, y + 52), "laid up. Back after this job." if away else c.job, 19, art.RED if away else art.INK, 0, false, true)
		y += 72
	return y


func _block(x: float, y: float, w: float, heading: String, words: String, show_it: bool) -> float:
	if show_it:
		art.text(Vector2(x, y + 22), heading, 24, art.RED)
	y += 28
	return y + art.para(Vector2(x, y), words, 17, art.INK, w, show_it) + 12
