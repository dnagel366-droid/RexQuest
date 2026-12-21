# RexQuest 1.0.2


![RexQuest Logo](assets/RexQuest-Logo.png)


Independent World of Warcraft Forever fork of Polestar 0.5.0.3 by Fitz and contributors. Maintained by Rexus. Interface 16001. English and German.

## Installation

Back up WTF, exit WoW, and extract the 15 folders from RexQuest-1.0.2.zip directly into Interface/AddOns. Keep SavedVariables. Do not install the Source ZIP. Restart the game. Support https://discord.gg/reBdECkDMh

## Source and verification

Use PowerShell 7 and Node.js 24. No npm dependencies or network access required. Run in a fresh extracted source tree.

1. Run node tools/verify.cjs to verify all 930 installation files, TOC versions, references and the navigation transformations in memory.
2. To regenerate the three RexQuest_Nav folders, run ./tools/Import-Navigation.ps1 in a disposable copy. It writes the pinned outputs and replaces any local changes to those files.
3. Run ./tools/Build.ps1 -OutDir ../dist with an empty output directory. It verifies the tree and creates both ZIPs. SOURCE-FILES.txt lists the source archive entries. Build uses the supplied textures. Optional Windows scripts tools/Logo.ps1 and tools/Santa.ps1 regenerate them from assets/. Rendering can vary with platform.
4. SOURCE-MANIFEST.json pins the inputs and expected outputs with SHA-256. For navigation the import uses original Polestar 0.5.0.3 release files, three TOC templates and line-preserving namespace substitutions. Retained line indices are zero-based. The original source archive in sources/ preserves the upstream toolchain at d178df706058302b341d8660d93bc5a94e835cff. It is a historical reference. Do not install it or deploy upstream workflows.

## Scope of the build

This reproduces the RexQuest distribution from supplied files. It does not bake new terrain from client data or regenerate all historical database inputs. The upstream regional importer references three TerminalGround.lua inputs and NAV_GRID outside that checkout. No private format-4 maps are included. See addon/RexQuest/THIRD_PARTY.md and addon/RexQuest/Notices/Polestar-THIRD_PARTY.md.

## Licensing

GPL-3.0-only for forked code. The three navigation modules retain GPL-3.0-or-later. See LICENSE, addon/RexQuest_Nav/LICENSE, module notices, credits, font licences and licenses/. Credits include Leffe's navigation maps, Cillian Berragan, Yendi, QuestieDB and contributors. No affiliation with Polestar or Blizzard. Third-party rights remain with their holders.
