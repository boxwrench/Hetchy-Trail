class_name LeaveScreen
extends StoryScreen
## Asks before the story is thrown away. During a job it also offers to hand
## the job over, so nobody is ever stuck.

const STAY := 0
const LEAVE := 1
const HAND_OVER := 2

var in_job := false


func build() -> void:
	add_button(Rect2(370, 400, 260, 56), "KEEP GOING", STAY, [KEY_SPACE, KEY_ENTER, KEY_ESCAPE], 34)
	add_button(Rect2(650, 400, 260, 56), "Y  LEAVE", LEAVE, [KEY_Y], 34, true)
	if in_job:
		add_button(Rect2(370, 472, 540, 46), "C  LET THE CREW HANDLE THIS JOB", HAND_OVER, [KEY_C], 28, true)


func paint() -> void:
	art.rect(0, 0, 1280, 720, Color(art.INK, 0.7))
	art.paper(Rect2(340, 250, 600, 290 if in_job else 230))
	art.text(Vector2(340, 330), "LEAVE THE STORY?", 60, art.INK, 600, true)
	art.text(Vector2(340, 368), "It is not saved. You would start again from 1914.", 20, art.INK, 600, true, true)
