extends Node
## Builds data/records/*.tres from content/records/*.md
## Run:  godot --headless res://tools/import_records.tscn
## Exits 0 on success, 1 with a file-and-line message on malformed input.
## Every file is checked before anything is written, as in import_cards. It also
## refuses to build while any card or job in the story has no record behind it.

const CONTENT_DIR := "res://content/records"
const META_KEYS := ["record_id", "title", "by", "year", "url"]

var errors: Array[String] = []


func _ready() -> void:
	var told := {}                        # beat id -> true once a record speaks of it
	for b in StoryBeats.BEATS:
		if b.has("id"):
			told[b.id] = false
	var pending := {}                     # output path -> RecordSheet
	var ids := {}
	var files := Array(DirAccess.get_files_at(CONTENT_DIR)).filter(func(f): return f.ends_with(".md"))
	files.sort()
	for file in files:
		var sheet := _parse(file, told)
		if sheet == null:
			continue
		if ids.has(sheet.record_id):
			errors.append("%s: record_id '%s' is already used by %s" % [file, sheet.record_id, ids[sheet.record_id]])
		ids[sheet.record_id] = file
		pending[RecordSheet.DIR + "/" + file.trim_suffix(".md") + ".tres"] = sheet
	if errors.is_empty():
		for id in told:
			if not told[id]:
				errors.append("no record has a '## Finding:' for '%s'" % id)
	if errors.is_empty():
		DirAccess.make_dir_recursive_absolute(RecordSheet.DIR)
		for out in pending:
			if ResourceSaver.save(pending[out], out) != OK:
				errors.append("could not write %s" % out)
	for e in errors:
		print("RECORDS FAIL: ", e)
	if errors.is_empty():
		print("RECORDS OK: built %d records into %s" % [pending.size(), RecordSheet.DIR])
	get_tree().quit(0 if errors.is_empty() else 1)


## Stops at the first problem in a file, so one slip is not reported ten times.
func _parse(file: String, told: Dictionary) -> RecordSheet:
	var lines := FileAccess.get_file_as_string(CONTENT_DIR + "/" + file).split("\n")
	if lines[0].strip_edges() != "---":
		return _bad(file, 1, "must start with ---")
	var sheet := RecordSheet.new()
	var seen := {}
	var i := 1
	while i < lines.size() and lines[i].strip_edges() != "---":
		var key := lines[i].get_slice(":", 0).strip_edges()
		var val := lines[i].substr(lines[i].find(":") + 1).strip_edges()
		if not META_KEYS.has(key) or seen.has(key) or val == "":
			return _bad(file, i + 1, "expected each of %s once, as 'key: value', got '%s'" % [", ".join(META_KEYS), lines[i]])
		seen[key] = true
		sheet.set(key, val)
		i += 1
	if i >= lines.size() or seen.size() != META_KEYS.size():
		return _bad(file, mini(i + 1, lines.size()), "the settings need all of %s, closed with ---" % ", ".join(META_KEYS))
	if not sheet.url.begins_with("https://") or sheet.url.contains(" "):
		return _bad(file, i + 1, "url must be one https:// address")
	i += 1
	while i < lines.size():
		if not lines[i].begins_with("## "):
			if lines[i].strip_edges() != "":
				return _bad(file, i + 1, "text before the first '## ' heading")
			i += 1
			continue
		var start := i
		var heading := lines[i].substr(3).strip_edges()
		i += 1
		while i < lines.size() and not lines[i].begins_with("## "):
			i += 1
		if not _section(sheet, file, heading, lines.slice(start + 1, i), start + 1, told):
			return null
	if sheet.about == "" or sheet.findings.is_empty():
		return _bad(file, lines.size(), "needs '## About' and at least one '## Finding: <id>'")
	return sheet


func _section(sheet: RecordSheet, file: String, heading: String, body: PackedStringArray, line: int, told: Dictionary) -> bool:
	var page := ""
	if heading.begins_with("Finding:") and not body.is_empty() and body[0].begins_with("page:"):
		page = body[0].substr(5).strip_edges()
		body = body.slice(1)
	var text := "\n".join(body).strip_edges()
	if text == "":
		_bad(file, line, "'## %s' is empty" % heading)
		return false
	if heading == "About":
		if sheet.about != "":
			_bad(file, line, "'## About' appears twice")
			return false
		sheet.about = text
		return true
	if not heading.begins_with("Finding:"):
		_bad(file, line, "unknown section '## %s' -- expected '## About' or '## Finding: <id>'" % heading)
		return false
	var beats: Array[StringName] = []
	for part in heading.substr(8).split(","):
		var id := StringName(part.strip_edges())
		if not told.has(id):
			_bad(file, line, "'%s' is not a card or job in the story" % id)
			return false
		told[id] = true
		beats.append(id)
	sheet.findings.append({"beats": beats, "page": page, "text": text})
	return true


func _bad(file: String, line: int, why: String) -> RecordSheet:
	errors.append("%s line %d: %s" % [file, line, why])
	return null
