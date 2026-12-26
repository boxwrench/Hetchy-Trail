class_name StoryState
extends RefCounted
## One playthrough of the story: the five metrics, the flags, and how the crew
## is doing. Nothing here can end the story -- metrics stop at zero and the
## work goes on. Jobs never see this object; the runner turns it into params.

const METER_MAX := 10
const LEAN_FUNDS := 8
const FULL_FUNDS := 20
const LOW_METER := 4
const HIGH_METER := 7
const TIER_POINTS := {&"poor": 0, &"fair": 1, &"strong": 2}
const PROUD_POINTS := 9
const STEADY_POINTS := 5

var funds := 30
var support := 6
var readiness := 0
var crew := 7
var seasons := 0                     # net seasons lost (+) or gained (-)
var job_seasons := 0                 # the part of that from how jobs went
var flags := {}                      # StringName -> true
## The one crewman sitting out the next job, or empty. Never a list, never a
## total: people are not an output variable.
var laid_up: StringName = &""
var picks := {}                      # event_id -> choice index
var tiers := {}                      # job_id -> tier


func apply(c: EventChoice) -> void:
	funds = maxi(0, funds + c.funds_delta)
	support = clampi(support + c.public_support_delta, 0, METER_MAX)
	readiness = maxi(0, readiness + c.water_readiness_delta)
	crew = clampi(crew + c.crew_wellbeing_delta, 0, METER_MAX)
	seasons += c.time_delta_seasons
	for flag in c.granted_flags:
		flags[flag] = true


## Books the run the player chose to keep.
func finish_job(sheet: JobSheet, r: MinigameResult) -> void:
	var before := seasons
	apply(sheet.outcomes[r.tier])
	laid_up = &""
	var seen := {}
	for m in r.mishaps:
		if seen.has(m):
			continue
		seen[m] = true
		if not sheet.mishaps.has(m):
			push_error("%s reported unknown mishap '%s'" % [sheet.job_id, m])
			continue
		apply(sheet.mishaps[m])
		if laid_up == &"" and sheet.lays_up.has(m):
			laid_up = sheet.lays_up[m]
	job_seasons += seasons - before
	tiers[sheet.job_id] = r.tier


## 0 lean, 1 fair, 2 full.
func stores() -> int:
	return _level(funds, LEAN_FUNDS, FULL_FUNDS)


## 0 short, 1 usual, 2 long.
func shift() -> int:
	return _level(support, LOW_METER, HIGH_METER)


## 0 worn, 1 steady, 2 fresh.
func pace() -> int:
	return _level(crew, LOW_METER, HIGH_METER)


func ending() -> StringName:
	var points := 0
	for job in tiers:
		points += TIER_POINTS[tiers[job]]
	if points >= PROUD_POINTS:
		return &"proud"
	return &"steady" if points >= STEADY_POINTS else &"hard_won"


func _level(value: int, low: int, high: int) -> int:
	return 0 if value < low else (1 if value < high else 2)
