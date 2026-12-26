# Jobs 1 and 2 Implementation Plan

**Goal:** The Supply Train and The Heading playable inside the story.

**Architecture:** Each job is a rules class (RefCounted, no drawing, no input,
steps at a fixed input dictionary) and a `JobScreen` that reads keys and draws.
A scripted driver in `tools/` plays the rules headlessly. Rebuilt from the
approved tests in `spikes/tunnel/`, not copied: the rules carry over, the numbers
are retuned.

**Spec:** `docs/superpowers/specs/2026-12-25-six-jobs-story-design.md`

## Global Constraints

- An end within 180 s at the highest help. `JobScreen.LONGEST`.
- Text at least 16 px at 1280x720. Nothing told by colour alone.
- Config in, result out: score, tier, mishap names that exist on the job sheet.
- Careful play beats timid and reckless play. The lowest help on all three
  counts, and any one man out, still allows a fair result.
- Callouts one at a time, by a fictional crewman who is on the job.
- `spikes/` is never loaded.

## Tasks

- [x] **0. Shared:** `job_screen.gd` (help factors, callouts, stage), `job_sounds.gd`.
- [x] **1. The Supply Train:** `jobs/supply_train/{train_line,train_run,supply_train}.gd`,
  `tools/{train_driver,train_check}.gd`. Stores set sand, shift sets daylight,
  pace sets how fast the crew fires, ties down and clears rock.
- [x] **2. The Heading:** `jobs/heading/{heading_run,heading}.gd`,
  `tools/{heading_driver,heading_check}.gd`. Stores set timber, shift sets the
  whistle, pace sets how fast the crew works. `bonus_seconds`, `extra_timber`.
- [x] **3. Together:** `Story.PLAYABLE`, the walk plays and hands over real jobs,
  CI, docs, review, a clip of each for the owner.
