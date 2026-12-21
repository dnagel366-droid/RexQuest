# RexQuest 0.1.0-beta.5.2 · 20.12.2026

Privater Testbuild auf Basis von 0.1.0-beta.5-hotfix.1. Engine.lua bleibt unverändert.

- Nav/Travel.lua verwendet gerichtete Messungen und gewichtet Kupfer getrennt von der Zeit. Drei Profile, bekannte Flugpunkte pro Charakter und Preise aus der geöffneten Flugkarte.
- Community.lua ergänzt /rqbeta, Messwerte, freiwilligen Party-Austausch, Guide-Folgefunktion, Gruppenübersicht und lokale Testberichte. Neue Werte liegen in RexQuestCharDB.community52. Keine Migration bestehender Fortschritte.
- Quests/Party.lua reicht vorhandene Positionsmeldungen weiter und erkennt unterschiedliche Beta- und Hotfix-Versionen. Queststände, Wartefunktion und manuelle Synchronisation verwenden das bestehende Protokoll.
- Deutsche Oberflächentexte ergänzt. Neue Bedienung auf Deutsch und Englisch. Alle 15 Modulversionen aktualisiert.

## Rechte und Verteilung

GPL-3.0-only und vorhandene Urhebervermerke bleiben erhalten. Siehe LICENSE, FORK-NOTICE.txt, LICENSE-NODES.txt, LICENSE-DATA.txt in den Modulen sowie RexQuest_Nav/CREDITS.md. Unveränderte Medien einschließlich Stern und Mütze sind Bestandteil der privaten Arbeitskopie.

Die mitgelieferten Hinweise belegen keine allgemeine Freigabe zur Weitergabe durch RexQuest. Vor externer Verteilung insbesondere QuestieDB, Leffe-Karten, XP-Daten, Client-Daten, Grafiken und die für Polestar erteilten Genehmigungen für den Fork klären. Zugehörige vollständige Quellen und Build-Eingaben beschaffen, Auflagen der einzelnen Daten- und Guide-Lizenzen prüfen. Keine öffentliche Veröffentlichung oder Weitergabe an Dritte bis zur Klärung.

## 6. Taschenbereinigung

- /rqbeta → Questgegenstände aufräumen. Automatische Prüfung nach Taschen-, Quest- und Guideänderungen, im Kampf pausiert. Persönliche Ausnahmen nach Item-ID in RexQuestCharDB.cleanupKeep.
- Die bisherige Einstufung grauer oder abgebrochener Quests entfällt. Nur 31 ausgewählte Trophäen kommen überhaupt infrage. Die Datenbank enthält keine universellen Nachweise für sämtliche Berufs-, Ruf- oder Eventverwendungen. Unbekannte Gegenstände bleiben daher ausgeschlossen. Bekannte Voraussetzungen und Folgequests müssen vollständig erledigt und ausdrücklich nicht wiederholbar sein.
- Der allgemeine Platzschaffen-Button verarbeitet keine Gegenstände der Questklasse mehr. Die separate Auswahl löst selbst keine Entfernung aus. Jeder Stapel erfordert eine Bestätigung, erneute Prüfung und übereinstimmende Cursor-Daten.
- Aktualisierter Syntaxlauf mit 578 Lua-Dateien. Tests mit mitgelieferten Questdaten und simuliertem Taschen- und Bestätigungsdialog bestanden. Kein realer Gegenstand wurde gelöscht.
