class_name TitleScreen
extends StoryScreen

const STORY := 0
const OLD_CAMPAIGN := 1
const OLD_HEADING := 2


func build() -> void:
	add_button(Rect2(420, 584, 440, 60), "BEGIN THE STORY", STORY, [KEY_SPACE, KEY_ENTER], 40)
	add_record_button(Rect2(876, 588, 212, 52), "H  THE RECORDS")
	add_button(Rect2(420, 656, 212, 38), "Old campaign", OLD_CAMPAIGN, [], 22, true)
	add_button(Rect2(648, 656, 212, 38), "Old Heading practice", OLD_HEADING, [], 22, true)


func paint() -> void:
	art.scenes.draw(&"title")
	art.rect(0, 36, 1280, 190, art.INK)
	art.rect(0, 44, 1280, 174, art.PAPER)
	art.rect(0, 52, 1280, 3, art.INK)
	art.rect(0, 207, 1280, 3, art.INK)
	art.text(Vector2(0, 178), "HETCHY TRAIL", 142, art.INK, 1280, true)
	art.text(Vector2(0, 202), "ONE HUNDRED SIXTY-SEVEN MILES OF WATER   1914 - 1934", 24, art.RED, 1280, true)
