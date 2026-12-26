extends Node
## Builds data/jobs/*.tres from content/jobs/*.md
## Run:  godot --headless res://tools/import_jobs.tscn
## Exits 0 on success, 1 with a file-and-line message on malformed input.
## Every sheet is checked before anything is written, as in import_cards.

const CONTENT_DIR := "res://content/jobs"
const JOBS_DIR := "res://data/jobs"
## Story order. The sheet for job N must be content/jobs/N_<job_id>.md.
const JOB_IDS: Array[StringName] = [&"supply_train", &"the_heading",
	&"under_the_bay", &"record_month", &"forty_seven_miles", &"squeezing_ground"]
const META_KEYS := ["job_id", "title", "place", "date_label"]
const TEXT_SECTIONS := ["Task", "Controls", "Real", "Invented"]
const EFFECT_KEYS := ["funds", "support", "readiness", "crew", "time"]
const CREW_IDS := ["dutch", "mateo", "finn"]
const SPEAKERS := ["Dutch", "Mateo", "Finn"]
## The job just before the memorial: nobody may be out when it comes.
const NEVER_LAYS_UP := &"forty_seven_miles"
## The most effects each kind of result may carry. A strong result's fixed
## "readiness: 1" is not counted here.
const MAX_EFFECTS := {"strong": 1, "fair": 0, "poor": 2, "mishap": 1}

var errors: Array[String] = []


func _ready() -> void:
	var dir := DirAccess.open(CONTENT_DIR)
	if dir == null:
		_fail(["no %s" % CONTENT_DIR], "nothing was written")
		return
	var expected: Array[String] = []
	for i in JOB_IDS.size():
		expected.append("%d_%s.md" % [i + 1, JOB_IDS[i]])
	for file in dir.get_files():
		if file.ends_with(".md") and not expected.has(file):
			errors.append("%s: unexpected job sheet -- there must be exactly these six: %s" % [file, ", ".join(expected)])
	# Two passes: nothing is written until all six sheets validate.
	var pending: Dictionary = {}          # output path -> JobSheet
	for i in expected.size():
		var file := expected[i]
		if not dir.file_exists(file):
			errors.append("%s: missing job sheet -- there must be exactly six" % file)
			continue
		var sheet := _parse(CONTENT_DIR + "/" + file, JOB_IDS[i])
		if sheet != null:
			pending[JOBS_DIR + "/" + file.trim_suffix(".md") + ".tres"] = sheet
	if not errors.is_empty():
		_fail(errors, "nothing was written")
		return
	DirAccess.make_dir_recursive_absolute(JOBS_DIR)
	for out in pending:
		var err := ResourceSaver.save(pending[out], out)
		if err != OK:
			errors.append("could not write %s (error %d)" % [out, err])
	if not errors.is_empty():
		_fail(errors, "no partial run is trustworthy")
		return
	print("JOBS OK: built %d job sheets into %s" % [pending.size(), JOBS_DIR])
	get_tree().quit(0)


func _fail(problems: Array[String], verdict: String) -> void:
	for p in problems:
		print("JOBS FAIL: %s" % p)
	print("JOBS FAIL: %d problem(s); %s" % [problems.size(), verdict])
	get_tree().quit(1)


## Stops at the first problem in a file, so one slip is not reported ten times.
func _parse(path: String, job_id: StringName) -> JobSheet:
	var file := path.get_file()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		errors.append("%s: cannot open" % file)
		return null
	var lines := f.get_as_text().split("\n")
	f.close()

	# --- frontmatter ---
	if lines[0].strip_edges() != "---":
		return _bad(file, 1, "must start with ---")
	var meta := {}
	var i := 1
	while i < lines.size() and lines[i].strip_edges() != "---":
		var line := lines[i].strip_edges()
		if line != "":
			var colon := line.find(":")
			if colon < 0:
				return _bad(file, i + 1, "expected 'key: value', got '%s'" % line)
			var key := line.substr(0, colon).strip_edges()
			var val := line.substr(colon + 1).strip_edges()
			if not META_KEYS.has(key):
				return _bad(file, i + 1, "unknown frontmatter key '%s' -- expected one of %s" % [key, ", ".join(META_KEYS)])
			if meta.has(key):
				return _bad(file, i + 1, "'%s' is given twice" % key)
			if val == "":
				return _bad(file, i + 1, "'%s' is empty" % key)
			if key == "job_id" and val != String(job_id):
				return _bad(file, i + 1, "job_id '%s' does not match the file name, which needs '%s'" % [val, job_id])
			meta[key] = val
		i += 1
	if i >= lines.size():
		return _bad(file, lines.size(), "frontmatter is never closed with ---")
	for key in META_KEYS:
		if not meta.has(key):
			return _bad(file, i + 1, "frontmatter is missing required key '%s'" % key)
	i += 1

	var sheet := JobSheet.new()
	sheet.job_id = job_id
	sheet.title = meta["title"]
	sheet.place = meta["place"]
	sheet.date_label = meta["date_label"]

	# --- body: cut into sections, then read each one ---
	var seen := {}                        # section heading -> true
	while i < lines.size():
		if not lines[i].begins_with("## "):
			if lines[i].strip_edges() != "":
				return _bad(file, i + 1, "text before the first '## ' heading")
			i += 1
			continue
		var start := i
		var section := lines[i].substr(3).strip_edges()
		i += 1
		while i < lines.size() and not lines[i].begins_with("## "):
			i += 1
		if seen.has(section):
			return _bad(file, start + 1, "section '## %s' appears twice" % section)
		seen[section] = true
		if not _read_section(sheet, file, section, lines, start, i):
			return null

	for section in TEXT_SECTIONS:
		if not seen.has(section):
			return _bad(file, lines.size(), "the file ends with no '## %s' section" % section)
	for tier in MinigameResult.TIERS:
		if not sheet.outcomes.has(tier):
			return _bad(file, lines.size(), "the file ends with no '## Outcome: %s' section" % tier)
	return sheet


## Reads the section whose heading is lines[start] and whose body stops before
## lines[end]. False when it was malformed.
func _read_section(sheet: JobSheet, file: String, section: String, lines: PackedStringArray, start: int, end: int) -> bool:
	if TEXT_SECTIONS.has(section):
		var text := "\n".join(lines.slice(start + 1, end)).strip_edges()
		if text == "":
			_bad(file, start + 1, "'## %s' is empty" % section)
			return false
		sheet.set(section.to_lower(), text)
		return true
	if section.begins_with("Outcome:"):
		var tier := StringName(section.substr(8).strip_edges())
		if not MinigameResult.TIERS.has(tier):
			_bad(file, start + 1, "unknown outcome '%s' -- expected poor, fair or strong" % tier)
			return false
		var outcome := _read_result(sheet, file, String(tier), &"", lines, start, end)
		sheet.outcomes[tier] = outcome
		return outcome != null
	if section.begins_with("Mishap:"):
		var mishap := StringName(section.substr(7).strip_edges())
		if not String(mishap).is_valid_ascii_identifier():
			_bad(file, start + 1, "'## Mishap:' needs a name like hit_rockslide, got '%s'" % mishap)
			return false
		var result := _read_result(sheet, file, "mishap", mishap, lines, start, end)
		sheet.mishaps[mishap] = result
		return result != null
	_bad(file, start + 1, "unknown section '## %s' -- expected one of %s, '## Outcome: <tier>' or '## Mishap: <name>'" % [section, ", ".join(TEXT_SECTIONS)])
	return false


## An outcome or mishap: effect lines, then what the crew says. `kind` is a
## tier or "mishap" and decides which effects are allowed.
func _read_result(sheet: JobSheet, file: String, kind: String, mishap: StringName, lines: PackedStringArray, start: int, end: int) -> EventChoice:
	var c := EventChoice.new()
	# A fixed id, or the saver would invent a new one on every run.
	c.resource_scene_unique_id = "outcome_" + kind if mishap == &"" else "mishap_" + mishap
	var seen := {}
	var used := 0
	var prose: Array[String] = []
	var started := false                  # past the effect lines, into the text
	for i in range(start + 1, end):
		var line := lines[i]
		var colon := line.find(":")
		var key := line.substr(0, colon).strip_edges() if colon > 0 else ""
		var is_key := EFFECT_KEYS.has(key) or key == "lays_up"
		if not is_key:
			# Above the text, any "word:" that is not a speaker is a bad key.
			# Inside it only near-misses are, so ordinary sentences stay legal.
			if key != "" and not key.contains(" ") and not SPEAKERS.has(key):
				var near := _near_key(key)
				if not started or near != "":
					return _bad(file, i + 1, "unknown key '%s:'%s" % [key, " -- did you mean '%s:'?" % near if near != "" else " -- expected one of %s, lays_up" % ", ".join(EFFECT_KEYS)])
			started = started or line.strip_edges() != ""
			prose.append(line)
			continue
		var val := line.substr(colon + 1).strip_edges()
		if seen.has(key):
			return _bad(file, i + 1, "'%s' is given twice" % key)
		seen[key] = true
		if key == "lays_up":
			if mishap == &"":
				return _bad(file, i + 1, "only a mishap can lay a man up")
			if not CREW_IDS.has(val):
				return _bad(file, i + 1, "unknown crew id '%s' -- expected one of %s" % [val, ", ".join(CREW_IDS)])
			if sheet.job_id == NEVER_LAYS_UP:
				return _bad(file, i + 1, "this job never lays anyone up: the memorial comes next")
			sheet.lays_up[mishap] = StringName(val)
			continue
		if not val.is_valid_int():
			return _bad(file, i + 1, "'%s' needs a whole number, got '%s'" % [key, val])
		var n := int(val)
		match key:
			"funds": c.funds_delta = n
			"support": c.public_support_delta = n
			"readiness": c.water_readiness_delta = n
			"crew": c.crew_wellbeing_delta = n
			"time": c.time_delta_seasons = n
		if n == 0 or (kind == "strong" and key == "readiness" and n == 1):
			continue
		# Seasons run the other way: a season lost is time: 1.
		var gain := -n if key == "time" else n
		used += 1
		if gain != (1 if kind == "strong" else -1) or used > MAX_EFFECTS[kind]:
			return _bad(file, i + 1, "'%s: %s' is outside what this result may do -- %s" % [key, val, _allowed(kind)])
	if kind == "strong" and c.water_readiness_delta != 1:
		return _bad(file, start + 1, "a strong outcome needs 'readiness: 1'")
	c.outcome_text = "\n".join(prose).strip_edges()
	if c.outcome_text == "":
		return _bad(file, start + 1, "there is nothing for the crew to say here")
	return c


func _allowed(kind: String) -> String:
	match kind:
		"strong": return "strong gives 'readiness: 1' and at most one other gain of 1"
		"fair": return "fair changes nothing"
		"poor": return "poor costs at most 1 on each of two (for time, a cost is 'time: 1')"
		_: return "a mishap costs at most 1 on one (for time, a cost is 'time: 1')"


## The key a word was probably meant to be, or "" if it looks like prose.
func _near_key(token: String) -> String:
	var stem := token.to_lower().left(3)
	for key in EFFECT_KEYS + ["lays_up"]:
		if stem.length() == 3 and String(key).begins_with(stem):
			return key
	return ""


## Records a problem and returns null, so a caller can `return _bad(...)`.
func _bad(file: String, line: int, why: String) -> Variant:
	errors.append("%s line %d: %s" % [file, line, why])
	return null
