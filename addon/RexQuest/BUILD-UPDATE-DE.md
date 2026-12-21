# Datenbanken und zukünftige Updates

RexQuest 0.1.0-beta.5.2.1 RC enthält 15 Addon-Ordner. Datenbestände sind vom
Laufzeitcode getrennt. Die ZIP-Datei ist das Installationspaket, kein vollständiger
Datenbank-Generator und kein selbstaktualisierender Dienst.

## Was wird aktualisiert?
- RexQuest_QuestDB: Aufgaben, NPCs, Objekt-/Questreferenzen.
- RexQuest_Codex, RexQuest_ItemDB: ergänzende Fakten, Itemdaten/Quellen.
- RexQuest_deDE, RexQuest_Language: Namen und Lokalisierung.
- RexQuest_Guides*, RexQuest_FreeMode: Guides und Questplanung.
- RexQuest_Nav*, RexQuest_GroundTrail: Wege und Geometrie; Transportnetz und
  Reisealgorithmus liegen auch in RexQuest/Nav.
- RexQuest: UI, Korrekturen, Report, Lernfunktion und restlicher Kern.

## Empfohlener Release-Prozess
1. Einen eigenen Git-Quellstand mit dem exakt passenden Polestar-Quellstand
   (0.5.0.3), sämtlichen erforderlichen Build-Eingaben, Generatoren und der
   RexQuest-Änderungshistorie anlegen. Rechte und Quellenrevisionen festhalten.
2. Fehler in der passenden Quelldatei oder den Quelldaten beheben, nicht nur in
   einer generierten Datei. Im Spiel aufgezeichnete Reise-/Questdaten manuell
   exportieren, prüfen und erst danach in die zentrale Quelldatenbank übernehmen.
3. Daten mit den Generatoren des passenden Quellstands reproduzieren. Die
   Originalhinweise nennen unter anderem `forge data codex`, `forge nav pack`,
   `forge nav check` und `tools/nav/repack.sh`. Die exakte Toolchain und ihre
   Konfiguration aus diesem Checkout beziehen: die Installations-ZIP allein
   reicht dafür nicht; Befehle hier wurden nicht ausgeführt.
4. Bei einer Generierung die RexQuest-Namensräume, TOC-Dependencies, Ladefolge,
   stabile Quest-/Guide-IDs und eigene Fixes beibehalten. Nicht alte Polestar-
   Ordner einfach über RexQuest kopieren. Änderungen und Lizenzhinweise prüfen.
5. Version in sämtlichen TOCs erhöhen (z.B. 0.1.0-beta.5.2.2).
   Lua-/Datenchecks und Spieltest; vollständige neue ZIP der 15 Addon-Ordner
   erstellen. Quellstand taggen und passendes Quellpaket bereitstellen.
6. Nach Rechteklärung neue Datei im selben CurseForge-Projekt als Update
   veröffentlichen. Keine separate Projektanlage pro Datenbank/Fix nötig.

## Installation eines Updates
WoW beenden. WTF-Ordner sichern. Alle RexQuest-Addon-Ordner durch die neue
Version ersetzen, die SavedVariables RexQuestDB, RexQuestCharDB,
RexQuestLanguage und RexQuestFlightsDB nicht löschen. Vorhandener Fortschritt
bleibt bei unveränderten IDs/Speicherschemata erhalten. Bei Schemaänderungen
Migration mit altem Spielstand testen.

Keine automatische Datenübertragung an den Entwickler: Reports und neue
Messungen sind lokal exportierbar. Der optionale Austausch von bestätigten
Fahrtzeiten ist auf die aktuelle Party beschränkt; er ersetzt keine
veröffentlichte Datenbank.
