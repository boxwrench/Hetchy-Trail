class_name RecordSheet
extends Resource
## One real document behind the game, and what it says. Authored in
## content/records/*.md and built into data/records/ by tools/import_records.

const DIR := "res://data/records"

static var _all: Array[RecordSheet] = []

@export var record_id: StringName = &""
@export var title: String = ""
@export var by: String = ""
@export var year: String = ""
@export var url: String = ""
@export_multiline var about: String = ""
## {beats: Array of card and job ids, page: String, text: String}
@export var findings: Array[Dictionary] = []


## Every record, in file order.
static func all() -> Array[RecordSheet]:
	if _all.is_empty():
		var files := Array(ResourceLoader.list_directory(DIR)).filter(func(f): return f.ends_with(".tres"))
		files.sort()
		for f in files:
			_all.append(load(DIR + "/" + f))
	return _all


## What this record says about one card or job.
func about_beat(id: StringName) -> Array[Dictionary]:
	return findings.filter(func(f): return id in f.beats)


## Where it can be looked up, in one line.
func credit() -> String:
	return "%s, %s" % [by, year]
