class_name JobSheet
extends Resource
## Everything the story says about one job. Authored in content/jobs/*.md and
## built into data/jobs/ by tools/import_jobs. Outcomes and mishaps reuse
## EventChoice, so a job's costs are the same kind of data as a card's.

@export var job_id: StringName = &""
@export var title: String = ""
@export var place: String = ""
@export var date_label: String = ""
@export_multiline var task: String = ""
@export_multiline var controls: String = ""
@export_multiline var real: String = ""
@export_multiline var invented: String = ""
## tier (&"poor", &"fair", &"strong") -> EventChoice. outcome_text is what the
## crew says about it.
@export var outcomes: Dictionary = {}
## mishap name -> EventChoice.
@export var mishaps: Dictionary = {}
## mishap name -> crew id (&"dutch", &"mateo", &"finn").
@export var lays_up: Dictionary = {}
