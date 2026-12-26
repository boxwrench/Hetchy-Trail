class_name JobScreen
extends StoryScreen
## Base for every job. Add one by extending this and listing its script in
## Story.PLAYABLE. Read help and choices from cfg.params, never from run.state.
##
## Keep the rules in a RefCounted beside the screen, so tools can play the job
## without drawing it. The screen reads keys, draws, and calls finish_with().

signal finished(result: MinigameResult)

## No job may run longer than this, whatever help it is given.
const LONGEST := 180.0
const CREW: Array[StringName] = [&"dutch", &"mateo", &"finn"]
## What low, usual and high help multiply by.
const HELP: Array[float] = [0.85, 1.0, 1.15]

var cfg: MinigameConfig
var sounds := JobSounds.new()
var talk := {"who": 0, "text": "", "left": 0.0, "urgent": false}
var _over := false


func open_job(p_run: StoryRun, p_cfg: MinigameConfig) -> void:
	cfg = p_cfg
	add_child(sounds)
	open(p_run)


func _process(dt: float) -> void:
	super(dt)
	talk.left = maxf(0.0, talk.left - dt)


## Ends the job. Safe to call twice; only the first counts.
func finish_with(result: MinigameResult) -> void:
	if not _over:
		_over = true
		finished.emit(result)


## The factor for one kind of help: "stores", "shift" or "pace".
static func help(p_cfg: MinigameConfig, key: String) -> float:
	return HELP[clampi(p_cfg.get_int(key, 1), 0, 2)]


## Whether crewman who (0 Dutch, 1 Mateo, 2 Finn) is on this job.
static func is_here(p_cfg: MinigameConfig, who: int) -> bool:
	return p_cfg.params.get("out", &"") != CREW[who]


## One man speaks at a time. If he is laid up, the next man says it. An urgent
## line is heard out: only another urgent one can cut in.
func say(who: int, text: String, seconds := 3.0, urgent := false) -> void:
	if talk.urgent and talk.left > 0.0 and not urgent:
		return
	while not is_here(cfg, who):
		who = (who + 1) % 3
	talk = {"who": who, "text": text, "left": seconds, "urgent": urgent}


## The current line, centred, its top edge at y.
func paint_talk(y: float) -> void:
	if talk.left <= 0.0:
		return
	var w: float = art.display.get_string_size(talk.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var x := 640.0 - (w + 86) * 0.5
	art.rect(x - 4, y, w + 94, 58, art.INK)
	art.rect(x, y + 4, w + 86, 50, art.PAPER)
	art.people.badge(Vector2(x + 30, y + 29), 30, talk.who)
	art.text(Vector2(x + 70, y + 40), talk.text, 30, art.INK)


## A layer under this page's own drawing, for a world that scrolls or zooms.
func add_stage(painter: Callable) -> Node2D:
	var stage := Node2D.new()
	stage.show_behind_parent = true
	stage.draw.connect(painter)
	add_child(stage)
	return stage
