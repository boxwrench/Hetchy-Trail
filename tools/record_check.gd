extends Node
## Every card and job in the story has a real document behind it, and every page
## of the records fits: godot --headless res://tools/record_check.tscn

var passed := 0
var failures: Array[String] = []


func _ready() -> void:
	var opened: Array[String] = []
	var real := RecordScreen.visit
	RecordScreen.visit = func(url: String): opened.append(url)
	var records := RecordSheet.all()
	_check(records.size() >= 4, "the records load")
	_check(records.size() <= 9, "each record has a number key")
	for b in StoryBeats.BEATS:
		if b.has("id"):
			_check(records.any(func(r): return not r.about_beat(b.id).is_empty()), "%s has a record" % b.id)
			var s := _open(b.id)
			_leaves(s, String(b.id))
			s.free()
	var shelf := _open(&"")
	_leaves(shelf, "the shelf")
	var asked := [0]
	shelf.done.connect(func(_a): asked[0] += 1)
	for i in records.size():
		_press(shelf, RecordScreen.READ + i)
		_check(shelf.reading == i, "record %d can be taken off the shelf" % i)
		_leaves(shelf, records[i].title)
		var shown := 0
		for leaf in shelf.leaves:
			shown += leaf.filter(func(item): return item.kind == &"says").size()
		_check(shown == records[i].findings.size() + 1, "%s is shown in full" % records[i].title)
		_press(shelf, RecordScreen.PREVIOUS)
		while shelf.leaf > 0:
			_press(shelf, RecordScreen.PREVIOUS)
		_press(shelf, RecordScreen.VISIT + i)
		_check(opened.size() == i + 1 and opened[-1] == records[i].url, "%s opens its own address" % records[i].title)
		_press(shelf, RecordScreen.SHELF)
	_check(asked[0] == 0, "reading is not an answer")
	_press(shelf, RecordScreen.BACK)
	_check(asked[0] == 1, "BACK closes the records")
	for f in failures:
		print("RECORD FAIL: ", f)
	if failures.is_empty():
		print("RECORD PASS (%d checks)" % passed)
	RecordScreen.visit = real            # a stand-in left here crashes Godot 4.7 as it quits
	get_tree().quit(0 if failures.is_empty() else 1)


func _open(id: StringName) -> RecordScreen:
	var s := RecordScreen.new()
	s.subject = id
	s.heading = "Test"
	add_child(s)
	s.open(null)
	return s


func _press(s: RecordScreen, answer: int) -> void:
	s.awake = 9.0
	s.answer_with(answer)


func _leaves(s: RecordScreen, what: String) -> void:
	_check(not s.overflows(), "%s fits" % what)
	for i in s.leaves.size():
		_check(s.leaf == i, "%s turns to leaf %d" % [what, i + 1])
		_check(not s.leaves[i].is_empty(), "%s leaf %d is not blank" % [what, i + 1])
		for a in s.buttons.size():
			for b in a:
				_check(not s.buttons[a].rect.intersects(s.buttons[b].rect), "%s: buttons stay apart" % what)
		if i < s.leaves.size() - 1:
			_press(s, RecordScreen.NEXT)


func _check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failures.append(what)
