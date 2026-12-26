class_name JobScreen
extends StoryScreen
## Base for every job. Add one by extending this and listing its script in
## Story.PLAYABLE. Read help and choices from cfg.params, never from run.state,
## and emit finished exactly once.

signal finished(result: MinigameResult)

var cfg: MinigameConfig


func open_job(p_run: StoryRun, p_cfg: MinigameConfig) -> void:
	cfg = p_cfg
	open(p_run)
