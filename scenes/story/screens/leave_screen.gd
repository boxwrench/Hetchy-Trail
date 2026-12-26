class_name LeaveScreen
extends StoryScreen
## Asks before the story is thrown away. Answers 1 to leave, 0 to stay.


func build() -> void:
	add_button(Rect2(370, 400, 260, 56), "KEEP GOING", 0, [KEY_SPACE, KEY_ENTER, KEY_ESCAPE], 34)
	add_button(Rect2(650, 400, 260, 56), "Y  LEAVE", 1, [KEY_Y], 34, true)


func paint() -> void:
	art.rect(0, 0, 1280, 720, Color(art.INK, 0.7))
	art.paper(Rect2(340, 250, 600, 230))
	art.text(Vector2(340, 330), "LEAVE THE STORY?", 60, art.INK, 600, true)
	art.text(Vector2(340, 368), "It is not saved. You would start again from 1914.", 20, art.INK, 600, true, true)
