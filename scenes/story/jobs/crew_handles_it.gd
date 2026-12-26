class_name CrewHandlesIt
extends StoryScreen
## Stands in for a job: a short scene, then a fair result. Also what a player
## gets by skipping, so nobody is ever stuck.

signal finished(result: MinigameResult)

const SECONDS := 2.6

var cfg: MinigameConfig
var over := false


func open_job(p_run: StoryRun, p_cfg: MinigameConfig) -> void:
	cfg = p_cfg
	open(p_run)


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
