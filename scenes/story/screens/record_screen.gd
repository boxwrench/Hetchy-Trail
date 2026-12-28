class_name RecordScreen
extends StoryScreen
## The real documents behind the game. Laid over another page, which waits.
## With a subject it shows what the records say about that card or job; without
## one it is a shelf of every record, each of which can be read right through.

const BACK := 0
const NEXT := 1
const PREVIOUS := 2
const SHELF := 3
const READ := 10                      # READ + n reads record n
const VISIT := 20                     # VISIT + n opens record n's document
const X := 70.0
const W := 1140.0
const TOP := 150.0
const FOOT := 604.0
const TYPE := 21

## Opens an address in the player's browser. Tools put a stand-in here.
static var visit: Callable = func(url: String): OS.shell_open(url)

var subject: StringName = &""
var heading := ""
var reading := -1                    # the record taken off the shelf
var leaf := 0
var leaves: Array[Array] = []        # each a list of {kind, text, y, record}
var told := ""                       # what the last button did


## Lays the records over page, inside parent. page waits until they are closed.
static func over(parent: Node, page: StoryScreen, p_run: StoryRun, p_subject: StringName = &"", p_heading := "") -> RecordScreen:
	page.process_mode = Node.PROCESS_MODE_DISABLED
	var screen := RecordScreen.new()
	screen.subject = p_subject
	screen.heading = p_heading
	parent.add_child(screen)
	screen.open(p_run)
	screen.done.connect(func(_a):
		screen.queue_free()
		page.process_mode = Node.PROCESS_MODE_INHERIT
		page.rearm())
	return screen


func build() -> void:
	_turn_to(0)


## Turning a leaf or opening a document is not an answer; only going back is.
func answer_with(answer: int) -> void:
	if answer == BACK:
		super(answer)
	elif awake < guard:
		return
	elif answer >= VISIT:
		var record := RecordSheet.all()[answer - VISIT]
		visit.call(record.url)
		told = "Opening it in your web browser."
	elif answer >= READ:
		reading = answer - READ
		_turn_to(0)
	elif answer == SHELF:
		reading = -1
		_turn_to(0)
	else:
		_turn_to(leaf + (1 if answer == NEXT else -1))


func overflows() -> bool:
	return leaves.any(func(l): return l.any(func(item): return item.y + _height(item) > FOOT))


func paint() -> void:
	art.sky(Color("27444c"), Color("2f505a"), Vector2(640, 760), 0)
	art.paper(Rect2(36, 30, 1208, 660))
	var on_shelf := subject == &"" and reading < 0
	art.text(Vector2(X, 72), "THE RECORDS" if subject == &"" else "WHAT THE RECORDS SAY", 26, art.RED)
	var top := "THE REAL DOCUMENTS BEHIND THIS STORY" if on_shelf else (heading if subject != &"" else RecordSheet.all()[reading].title).to_upper()
	art.headline(Vector2(X, 124), top, 52, art.INK, W, false)
	art.rect(X, 136, W, 4, art.INK)
	for item in leaves[leaf]:
		_item(item)
	if leaves.size() > 1:
		art.text(Vector2(X, 656), "%d of %d" % [leaf + 1, leaves.size()], 22, art.INK)
	if told != "":
		art.text(Vector2(500, 624), told, 17, art.RED, 280, true, true)


func _turn_to(n: int) -> void:
	awake = 0.0
	told = ""
	leaves = _lay_out()
	leaf = clampi(n, 0, leaves.size() - 1)
	buttons.clear()
	for item in leaves[leaf]:
		if item.kind == &"record":
			var at: float = item.y + 4
			if subject == &"" and reading < 0:
				add_button(Rect2(X + W - 330, at, 150, 44), "%d  READ" % (item.record + 1), READ + item.record, [KEY_1 + item.record, KEY_KP_1 + item.record], 26)
			add_button(Rect2(X + W - 170, at, 170, 44), "OPEN IT ONLINE", VISIT + item.record, [], 22, true)
	add_button(Rect2(500, 630, 280, 42), "BACK", BACK, [KEY_SPACE, KEY_ENTER, KEY_ESCAPE, KEY_H], 28)
	if reading >= 0:
		add_button(Rect2(180, 630, 200, 42), "S  ALL RECORDS", SHELF, [KEY_S], 24, true)
	if leaf > 0:
		add_button(Rect2(800, 630, 200, 42), "<  EARLIER", PREVIOUS, [KEY_LEFT], 24, true)
	if leaf < leaves.size() - 1:
		add_button(Rect2(1010, 630, 200, 42), "MORE  >", NEXT, [KEY_RIGHT], 24, true)


## Every item in order, cut into leaves. A record's heading stays with the
## first thing it says.
func _lay_out() -> Array[Array]:
	var out: Array[Array] = [[]]
	var y := TOP
	for group in _groups():
		var hh := 0.0
		for item in group:
			hh += _height(item)
		if y + hh > FOOT and not out[-1].is_empty():
			out.append([])
			y = TOP
		for item in group:
			item.y = y
			y += _height(item)
			out[-1].append(item)
	return out


func _groups() -> Array[Array]:
	var out: Array[Array] = []
	var all := RecordSheet.all()
	for i in all.size():
		if reading >= 0 and i != reading:
			continue
		var head := {"kind": &"record", "text": all[i].title, "record": i, "y": 0.0}
		var says: Array[Dictionary] = all[i].findings if reading >= 0 else all[i].about_beat(subject)
		if subject == &"":
			out.append([head, {"kind": &"says", "text": all[i].about, "page": "", "record": i, "y": 0.0}])
		for f in says:
			var item := {"kind": &"says", "text": f.text, "page": f.page, "record": i, "y": 0.0}
			out.append([item] if head.is_empty() or subject == &"" else [head, item])
			head = {}
	return out


func _height(item: Dictionary) -> float:
	if item.kind == &"record":
		return 74.0
	return art.para(Vector2.ZERO, item.text, TYPE, art.INK, W - 110, false) + 20


func _item(item: Dictionary) -> void:
	var record := RecordSheet.all()[item.record]
	if item.kind == &"record":
		art.headline(Vector2(X, item.y + 34), record.title.to_upper(), 30, art.INK, W - 350, false)
		art.text(Vector2(X, item.y + 58), record.credit(), 17, art.INK, 0, false, true)
		return
	art.rect(X, item.y + 2, 4, _height(item) - 20, art.AMBER)
	art.para(Vector2(X + 18, item.y), item.text, TYPE, art.INK, W - 110)
	if item.page != "":
		art.text(Vector2(X + W - 86, item.y + 20), ("pages " if item.page.contains("-") else "page ") + item.page, 17, art.RED, 86, true, true)
