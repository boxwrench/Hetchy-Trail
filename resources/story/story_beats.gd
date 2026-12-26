class_name StoryBeats
extends RefCounted
## The story, in order. Data only: StoryRun walks it and the screens draw it.
##
## Order is by DATE, not west along the map, so the crew's story runs forward.
## A card marked split is asked before its job and answered after it (the
## "after" beat), so no card gives away how a job went.

## kind: crew, choice, page, job, after, memorial, map, roll_call.
## scene: a Poster scene id. Jobs name the map stop they light.
const BEATS: Array[Dictionary] = [
	{"kind": &"crew", "date": "1914", "scene": &"idle"},
	{"kind": &"choice", "id": &"cut_the_first_road", "date": "1914", "scene": &"sierra"},
	{"kind": &"page", "id": &"hetch_hetchy_railroad", "date": "1915-1917", "scene": &"sierra"},
	{"kind": &"job", "id": &"supply_train", "date": "1922", "scene": &"sierra", "stop": 0},
	{"kind": &"page", "id": &"power_before_water", "date": "1917-1918", "scene": &"sierra"},
	{"kind": &"page", "id": &"find_bedrock", "date": "1919-1923", "scene": &"sierra"},
	{"kind": &"choice", "id": &"railroad_excursions", "date": "1916-1923", "scene": &"title"},
	{"kind": &"choice", "id": &"twelve_faces_one_line", "date": "1917-1925", "scene": &"headings", "split": true},
	{"kind": &"job", "id": &"the_heading", "date": "1917-1925", "scene": &"headings", "stop": 1},
	{"kind": &"after", "id": &"twelve_faces_one_line", "date": "1925", "scene": &"headings"},
	{"kind": &"page", "id": &"protect_the_reservoir", "date": "1923-1925", "scene": &"headings"},
	{"kind": &"choice", "id": &"mud_bay_and_bridge_finance", "date": "1924-1925", "scene": &"bay", "split": true},
	{"kind": &"job", "id": &"under_the_bay", "date": "1925", "scene": &"bay", "stop": 5},
	{"kind": &"after", "id": &"mud_bay_and_bridge_finance", "date": "1925", "scene": &"bay"},
	{"kind": &"choice", "id": &"six_camps_in_the_foothills", "date": "1925-1926", "scene": &"idle"},
	{"kind": &"choice", "id": &"the_803_foot_month", "date": "1926", "scene": &"foothills", "split": true},
	{"kind": &"job", "id": &"record_month", "date": "1926", "scene": &"foothills", "stop": 2},
	{"kind": &"after", "id": &"the_803_foot_month", "date": "1926-1929", "scene": &"foothills", "job": &"record_month"},
	{"kind": &"page", "id": &"gravity_or_pumps", "date": "1927", "scene": &"coast"},
	{"kind": &"choice", "id": &"room_for_four_pipes", "date": "1930-1931", "scene": &"valley"},
	{"kind": &"job", "id": &"forty_seven_miles", "date": "1931", "scene": &"valley", "stop": 3},
	{"kind": &"page", "id": &"forty_seven_miles_of_steel", "date": "1931-1932", "scene": &"valley"},
	{"kind": &"memorial", "id": &"mitchell_shaft_memorial", "date": "17 July 1931", "scene": &"memorial"},
	{"kind": &"page", "id": &"sell_the_bonds_finish_the_bore", "date": "May 1932", "scene": &"vote", "split": true},
	{"kind": &"choice", "id": &"crane_ridge_closes_in", "date": "1928-1933", "scene": &"coast", "split": true},
	{"kind": &"job", "id": &"squeezing_ground", "date": "1932-1934", "scene": &"coast", "stop": 4},
	{"kind": &"after", "id": &"crane_ridge_closes_in", "date": "1933", "scene": &"coast"},
	{"kind": &"after", "id": &"sell_the_bonds_finish_the_bore", "date": "January 1934", "scene": &"coast"},
	{"kind": &"page", "id": &"across_sunol_valley", "date": "1933-1934", "scene": &"valley"},
	{"kind": &"choice", "id": &"first_drop_at_pulgas", "date": "October 1934", "scene": &"finale"},
	{"kind": &"map", "date": "1934", "scene": &"idle"},
	{"kind": &"roll_call", "date": "1934", "scene": &"finale"},
]

## What a choice does to the job that follows it. "line" is what the order
## sheet tells the player, so no choice ever works in secret.
const EFFECTS := {
	&"cut_the_first_road": {0: {"job": &"supply_train", "bonus_seconds": 15, "line": "The good road got you loaded early: more daylight."}},
	&"twelve_faces_one_line": {0: {"job": &"the_heading", "bonus_seconds": -30, "extra_timber": 2, "line": "Every heading is open: a shorter shift here, but extra timber."}},
	&"mud_bay_and_bridge_finance": {1: {"job": &"under_the_bay", "stores": 0, "line": "You turned the money down: stores are lean."}},
	&"six_camps_in_the_foothills": {1: {"job": &"record_month", "pace_change": -1, "line": "The bare camps are telling: the crew tires sooner."}},
	&"the_803_foot_month": {
		0: {"job": &"record_month", "target": &"record", "line": "You are chasing the record."},
		1: {"job": &"record_month", "target": &"steady", "line": "Steady footage, no records."}},
	&"crane_ridge_closes_in": {
		0: {"job": &"squeezing_ground", "support": &"gunite", "line": "You have gunite rings: few, but they hold."},
		1: {"job": &"squeezing_ground", "support": &"timber", "line": "You have timber sets: plenty, but they crush."}},
}
