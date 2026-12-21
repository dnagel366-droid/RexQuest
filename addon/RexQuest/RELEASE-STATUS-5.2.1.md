# RexQuest 0.1.0-beta.5.2.1 – Release Candidate / Veröffentlichungskandidat

Stand / Date: 2026-12-20. **Not cleared for public redistribution yet.**
Prepared for the CurseForge upload workflow; do not publish until the open checks
below are resolved. No permission is assumed or fabricated. This is a private
review candidate, not an actual public release. The original notices remain.

## Attribution and outstanding verification

- Polestar 0.5.0.3 — Fitz and contributors, GPL-3.0-only for the forked code.
  Repository: https://github.com/fitzforge/polestar . Confirm the exact original
  release, matching corresponding source, included graphics and sounds, and any
  separate permissions for bundled data. Fitz's reply is pending.
- QuestieDB — Questie maintainers. A user-supplied Discord reply states that
  GPLv3 applies and no additional permission is needed if the addon complies;
  they recommend the API rather than a snapshot. Our bundle contains generated
  snapshots, not a dependency on the API. Preserve all original notices, check
  the exact historical revision and reconcile the older notice in
  RexQuest_QuestDB/LICENSE-DATA.txt before release. See
  https://github.com/Questie/QuestieDB .
- Leffe's navigation maps — permission given to Polestar is recorded in
  RexQuest_Nav/CREDITS.md. Confirm coverage of RexQuest before publishing.
- Shortest Path Forever — Cillian Berragan, GPL-3.0-or-later; original credits,
  revisions and copyright notices retained in the navigation package.
- pfQuest — Eric Mauser (Shagu), MIT; notices retained. German data also includes
  a DingDB-derived lookup (Yendi), original notices retained. Check separate
  source/permission statements for the exact data used, or independently
  regenerate from permitted sources. No claim that Blizzard game text is owned
  by this fork.
- Blizzard game names, game-derived geometry, other web and source datasets,
  media and sounds: review original notices and applicable separate rights;
  no independent clearance of every asset has been completed.

The GPL code license does not itself clear third-party materials. Keep the
original LICENSE, LICENSE-NODES.txt, per-module LICENSE-DATA.txt, CREDITS.md and
FORK-NOTICE.txt. Add confirmations with scope and dates, do not erase existing
notices. Obtain and make available the complete corresponding source of the
actual RexQuest release (including its changes and applicable data-generation/
build inputs/scripts). The supplied install ZIP does not contain all original
build sources; it must not be presented as a verified complete source release.

## Before publishing
- [ ] Fitz and Leffe confirmations reviewed; remaining exact-source/rights checks done.
- [ ] Complete matching source and notices made available, release/tag recorded.
- [ ] RC tested in a live WoW Forever client (see TEST-5.2.1-DE.md).
- [ ] Verify correct interface version, dependencies, addon folders and CurseForge
      game version/category and license metadata. Publish only after clearance.
- [ ] Record release notes and archive the previous version.
