# 0.1.0-beta.5.2.1 RC (2026-12-20)

- Existing tested setup/guide-choice UI, character data, cleanup and UI-colour
  changes retained from RexQuest-5.2-UI-Farbfix.
- Automatic balanced travel scoring: time, live known fares and a nonzero
  fallback for unknown flight/portal prices; no selectable pricing profiles.
  Existing flight, transit, hearth and terrain logic remains.
- Guide / navigation menu: explicitly record an alternative journey by
  travelling to the same target yourself. Compare total duration; valid known
  flight and recognised transit legs can refine time estimates after two
  local measurements or two agreeing current party members. No automatic
  discovery of arbitrary new graph edges, no automatic steering.
- Optional bounded exchange with current party (off by default); no global
  broadcast or relay. Existing timetable estimates remain in force.
- Existing bug icon and report command open a themed category/description
  window. Save and copy text including version and guide context; local
  history (up to 50). No email, webhook or server transmission.
- New release/rights and update notes. Existing notices preserved.

Live in-game verification of the new changes is pending.
