class_name CrewScreen
extends StoryScreen
## Meets the crew in 1914, and calls the roll in 1934.

const LAST_WORDS := {
	&"proud": ["Went home with both ears still ringing, and told everyone why.", "Went back once to look at his timber. It was holding.", "Runs his own crew now. They say he fusses."],
	&"steady": ["Hung up his drill the week the water came in.", "Walked the last mile of the line on foot.", "Runs his own crew now."],
	&"hard_won": ["Says he would not do it again. Nobody believes him.", "Counted every man out of the last shift himself.", "Runs his own crew now, and sends them home on time."],
}
const HEADINGS := {
	&"proud": "THE WATER CAME IN, AND THEY WERE PROUD",
	&"steady": "THE WATER CAME IN",
	&"hard_won": "THE WATER CAME IN, THE HARD WAY",
}

var final := false


func build() -> void:
	final = run.beat().kind == &"roll_call"
	add_button(Rect2(450, 640, 380, 54), "BACK TO THE TITLE" if final else "GO TO WORK", -1)
	if final:
		add_record_button(Rect2(850, 640, 312, 54), "H  THE RECORDS")


func paint() -> void:
	art.sky(Color("27444c"), Color("2f505a"), Vector2(640, 760), 0)
	var tone := run.state.ending()
	art.headline(Vector2(40, 74), HEADINGS[tone] if final else "YOUR CREW", 68, art.PAPER, 1200)
	art.text(Vector2(0, 106), _under(), 20, art.AMBER, 1280, true, true)
	var i := 0
	for id in StoryWords.CREW:
		var c: Dictionary = StoryWords.CREW[id]
		var x := 118.0 + i * 362.0
		art.paper(Rect2(x, 134, 320, 480))
		art.people.portrait(Rect2(x + 24, 158, 272, 250), c.who, false, 1.0 if final else 0.0)
		art.text(Vector2(x, 470), c.name.to_upper(), 58, art.INK, 320, true)
		art.text(Vector2(x, 498), c.job.to_upper(), 24, art.RED, 320, true)
		art.para(Vector2(x + 28, 514), LAST_WORDS[tone][i] if final else c.bio, 19, art.INK, 264)
		i += 1


func _under() -> String:
	if not final:
		return "Invented men, standing in for the real crews who did the work."
	var late := run.seasons_against_history()
	if late == 0:
		return "Your choices kept about the pace the real job kept."
	return "Your choices took about %d season%s %s than the real job did." % [absi(late), "" if absi(late) == 1 else "s", "longer" if late > 0 else "less"]
