class_name CrewHandlesIt
extends JobScreen
## Stands in for a job: a short scene, then a fair result. Also what a player
## gets by skipping, so nobody is ever stuck.

const SECONDS := 2.6

var over := false


func _process(dt: float) -> void:
	super(dt)
	if t >= SECONDS and not over:
		over = true
		finished.emit(MinigameResult.make(cfg.minigame_id, 0, &"fair"))


func paint() -> void:
	art.scenes.draw(run.beat().scene)
	art.rect(0, 610, 1280, 110, art.INK)
	art.text(Vector2(0, 672), "THE CREW HANDLES IT", 54, art.PAPER, 1280, true)
	art.rect(440, 690, 400, 8, art.MID)
	art.rect(440, 690, 400 * clampf(t / SECONDS, 0, 1), 8, art.AMBER)
