class_name MemorialScreen
extends StoryScreen
## Mitchell Shaft. A still page: no choice, no cost, nothing that reads as play.

const X := 110.0
const W := 640.0


func build() -> void:
	add_button(Rect2(X, 560, 240, 46), "CONTINUE", -1, [KEY_SPACE, KEY_ENTER], 28, true)


func _process(dt: float) -> void:
	super(dt)
	art.t = 0.0


func overflows() -> bool:
	return art.para(Vector2.ZERO, run.card().historical_fact, 22, art.PAPER, W, false) > 200.0


func paint() -> void:
	art.t = 0.0                      # nothing on this page moves
	art.scenes.draw(&"memorial")
	art.text(Vector2(X, 250), "MITCHELL SHAFT", 72, art.PAPER)
	art.text(Vector2(X, 290), str(run.card().historical_year_start), 30, art.PAPER)
	art.rect(X, 312, 120, 3, art.PAPER)
	art.para(Vector2(X, 336), run.card().historical_fact, 22, art.PAPER, W)
