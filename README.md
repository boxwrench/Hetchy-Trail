# Hetchy Trail

A 2D historical resource-management game for Godot 4.7, inspired by The Oregon
Trail. The player builds the 167-mile Hetch Hetchy aqueduct from the Sierra
Nevada to San Francisco (1914-1934), balancing five metrics: Funds/Bonds,
Public Support, Water Readiness, Crew Wellbeing, and Time/Season.

Hetchy Trail is a teaching game. Every encounter card carries the historical
fact behind it, a source note, and an assumption note recording where gameplay
deviates from the record.

It is built as a showcase piece for internal SFPUC distribution: a short
campaign broken up by Oregon-Trail-style minigames, playable in one sitting.

## Getting started

1. Open the repository folder in Godot 4.7 (the `project.godot` file is
   committed; the editor will import everything on first open).
2. The two autoload singletons (`GameState`, `EventManager`) are registered in
   `project.godot`.
3. Run the project to open the title screen. Start the campaign or play a
   standalone shift of The Heading. The route map lets you choose a construction
   front; the decision bar also provides the same selection.
4. **Read `docs/ROADMAP.md` first** before changing the game. It records the
   current implementation and open design work.
5. Read `docs/technical_design.md` for the full architecture, and
   `docs/Hetchy Trail Historical Game Mapping.pdf` for the historical research
   the campaign data is built from.

## Licence

Code is [MIT](LICENSE) — free use with attribution.

**The MIT grant covers the software only.** SFPUC archival photographs in
`assets/art/archival/` are third-party materials with their own rights, recorded
per file in [CREDITS.md](assets/art/archival/CREDITS.md); they are not
redistributable under MIT. Any font, audio, or artwork added later carries its
own licence alongside it. See the scope note at the bottom of
[LICENSE](LICENSE).

## Layout

- `autoload/` - GameState and EventManager singletons (all game logic)
- `resources/` - custom Resource classes (EventCard, EventChoice, RouteSegment)
- `data/events/` - the encounter deck, one `.tres` per historical event
- `data/segments/` - the six construction divisions of the route
- `scenes/` - title and end flow, journey, route map, UI, and The Heading
- `assets/art/archival/` - SFPUC archival photographs, with credits
- `docs/` - design documents and historical research
