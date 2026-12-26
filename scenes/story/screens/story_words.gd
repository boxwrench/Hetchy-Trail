class_name StoryWords
extends RefCounted
## Plain words for the numbers. The player is never shown a delta.

const CREW := {
	&"dutch": {"name": "Dutch", "job": "driller", "who": 0, "bio": "The oldest hand. Knows rock by the sound it makes."},
	&"mateo": {"name": "Mateo", "job": "timberman", "who": 1, "bio": "Trusts nothing overhead that he did not wedge himself."},
	&"finn": {"name": "Finn", "job": "mucker", "who": 2, "bio": "First job out. Shovels like he has something to prove."},
}
const STORES := ["Stores are lean. Money is tight.", "Fair stores: enough if you are careful.", "Full stores. The city did you proud."]
const SHIFT := ["A short shift. The public is losing patience.", "The usual shift.", "A long shift. The city is behind you."]
const PACE := ["The crew is worn out.", "The crew is steady.", "The crew is fresh."]


## What a choice cost, as a short line, or "" when it cost nothing.
static func cost(c: EventChoice) -> String:
	var out: Array[String] = []
	_say(out, c.funds_delta, "Money in", "Money spent", "A great deal of money spent")
	_say(out, c.public_support_delta, "The public is pleased", "The public grumbles", "The public is angry")
	_say(out, c.crew_wellbeing_delta, "The crew is better for it", "The crew feels it", "The crew is worn down")
	_say(out, -c.time_delta_seasons, "Time gained", "Time lost", "A lot of time lost")
	return "  \u00b7  ".join(out)


static func _say(out: Array[String], delta: int, up: String, down: String, far_down: String) -> void:
	if delta > 0:
		out.append(up)
	elif delta < 0:
		out.append(down if delta > -3 else far_down)
