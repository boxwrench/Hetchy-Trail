class_name JobResult
extends StoryScreen
## How a job went, in the crew's words. Nothing is booked until Carry on.

const CARRY_ON := 0
const AGAIN := 1
const HEADINGS := {&"strong": "A FINE JOB", &"fair": "THE JOB IS DONE", &"poor": "A HARD DAY"}
const X := 340.0
const W := 600.0

var result: MinigameResult
var can_repeat := true


func build() -> void:
	guard = LONG_GUARD               # the work key is also CARRY ON
	var foot := _lay(false) + 24
	if can_repeat:
		add_button(Rect2(X, foot, 290, 56), "CARRY ON", CARRY_ON, [KEY_SPACE, KEY_ENTER], 38)
		add_button(Rect2(X + 310, foot, 290, 56), "R  RUN IT AGAIN", AGAIN, [KEY_R], 30, true)
	else:
		add_button(Rect2(X + 110, foot, 380, 56), "CARRY ON", CARRY_ON, [KEY_SPACE, KEY_ENTER], 38)
	add_record_button(Rect2(X + 110, foot + 66, 380, 40), "H  WHAT THE RECORDS SAY")


func overflows() -> bool:
	return _lay(false) > 536.0


func paint() -> void:
	art.scenes.draw(run.beat().scene)
	art.paper(Rect2(310, 100, 660, _lay(false) + 24 + 56 + 50 + 24 - 100))
	art.text(Vector2(310, 206), HEADINGS[result.tier], 88, art.INK, 660, true)
	art.rect(480, 224, 320, 5, art.RED)
	_lay(true)


func _lay(show_it: bool) -> float:
	var sheet := run.sheet()
	var y := 248.0
	y += art.para(Vector2(X, y), sheet.outcomes[result.tier].outcome_text, 23, art.INK, W, show_it) + 12
	var away: StringName = &""
	for m in result.mishaps:
		if sheet.mishaps.has(m):
			y += art.para(Vector2(X, y), sheet.mishaps[m].outcome_text, 20, art.INK, W, show_it) + 10
			if away == &"" and sheet.lays_up.has(m):
				away = sheet.lays_up[m]
	if away != &"":
		y += art.para(Vector2(X, y), "%s is laid up. He will sit out the next job." % StoryWords.CREW[away].name, 20, art.RED, W, show_it)
	return y
