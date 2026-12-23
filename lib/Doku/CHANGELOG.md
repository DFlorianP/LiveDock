# Changelog LiveDock

Neueste Version zuerst. Bei Fehlerbehebungen steht die belegte oder vermutete Ursache dabei, dazu was nicht angefasst wurde und was ungetestet ist.

## V2.09 (2026-11-15)

Auftrag von Daniel (2026-11-14/15): Leiste auch unten über der Taskleiste, dazu "alle vier Kanten, wenn du schon mal dabei bist". V2.07 und V2.08 sind von Daniel noch nicht im Praxistest geprüft.

### Änderungen

| Nr. | Wunsch | Umsetzung |
| --- | --- | --- |
| 1 | Vier Kanten | Config.Edge kennt left, right, top, bottom. Neu Config.Edges, NormEdge (ungültig oder leer: left, Groß- und Kleinschreibung egal), IsHorizontal, EdgeIndex. Ini [dock] edge nimmt die vier Werte |
| 2 | Appbar | AppBar.Reserve kennt jetzt die Shell-Kanten 0 links, 1 oben, 2 rechts, 3 unten. Rechts und unten setzen die bewilligte Dicke von der Gegenkante aus |
| 3 | Geometrie | DockGui.ApplyGeometry: ungeheftet liegt die Leiste am Rand des Arbeitsbereichs (unten also über der Taskleiste), geheftet nimmt sie das Ergebnis der Shell. Oben und unten sind waagerecht (Höhe wie bisher bei Oben aus der Breite, im Kompaktmodus 68 DIP). Der Einklapp-Marker sitzt mittig an der gewählten Kante |
| 4 | Vorschau | Die große Vorschau öffnet immer zur Bildschirmmitte hin: rechts einer linken, links einer rechten, unter einer oberen, über einer unteren Leiste. HoverPreview.Show um rechts und unten erweitert, DockGui.ShowPreview reicht quer zur Leiste das ganze Leistenrechteck durch |
| 5 | Bedienung | Tray, Position: Links, Rechts, Oben, Unten mit Haken. Einstellungsfenster, Reiter Leiste: Auswahl mit vier Einträgen, live in der Vorschau, Abbrechen stellt die Kante zurück |
| 6 | Handbuch | Neuer Abschnitt "Position: Links, Rechts, Oben, Unten", Tabellen (Tray, Fenster, Ini) und Kompaktmodus angepasst |

### Entscheidungen von mir (klein)

- Die Vorschau hängt wie bisher an der Leistenkante und nicht an der Kachel, damit sie die Leiste nie überlappt.
- Ungültiger Ini-Wert für edge fällt auf left zurück, wie vorher.
- Layout, Zeichnen, Ziehen und Filtern blieben unverändert, weil die waagerechte Darstellung schon für Oben da war.

### Nicht angefasst

Layout, Windows, Thumbs, Gdi, Dpi, Storage, Logger, Autostart (byte-gleich zu V2.08). LiveDock.ahk nur die Version.

### Ungetestet (nur auf Windows möglich)

Echte Appbar rechts und unten neben der Windows-Taskleiste (Wine hat weder Taskleiste noch DWM), Windows 11 mit zentrierter Taskleiste, automatisch ausgeblendete Taskleiste, Taskleiste auf einem anderen Monitor.

## V2.08 (2026-11-14)

Auftrag von Daniel (2026-11-14, nach Rückfrage zur Freigabe): Blinken, Stummschaltung pro Programm und Kompaktmodus. Alle drei sollen im Rechtsklick-Menü der Kachel schnell schaltbar sein, zusätzlich fest in der Ini und im Einstellungsfenster. V2.07 war zu diesem Zeitpunkt noch nicht von Daniel getestet. Er entschied, V2.08 trotzdem zuerst zu bauen.

### Änderungen

| Nr. | Wunsch | Umsetzung |
| --- | --- | --- |
| 1 | Blinken ein und aus (alle Programme) | Neu Config.Blink (Ini [dock] blink, Standard 1). Aus: keine Kachel zeigt einen Aufmerksamkeitsruf, weder Blinken noch dauerhaftes Orange (neu DockGui.Silenced, geprüft in MarkAttn und AttnTick, laufende Rufe werden beim nächsten Zeitgebertakt abgeräumt) |
| 2 | Stummschaltung pro Programm | Neu Config.Muted (Ini [muted], count und a1 bis aN, höchstens 500, gleicher Programmschlüssel wie beim Ausblenden). Das Programm blinkt nie, alle anderen weiter. Gilt für das ganze Programm, nicht für ein Fenster |
| 3 | Kompaktmodus | Neu Config.Compact (Ini [dock] compact, Standard 0). Leiste nur mit quadratischen Symbolkacheln, Dicke 68 DIP (Config.CompactThickness), keine Programmköpfe, kein Minimieren-Knopf, keine Vorschaubilder in der Leiste. Die große Hover-Vorschau (mit Titel) bleibt die bisherige. Layout.Compact und Layout.CTile, DockGui.DrawCompactTile. Minimierte Fenster tragen einen kleinen blauen Strich unten im Symbol |
| 4 | Rechtsklick-Menü der Kachel | Neue Zeilen nach "Programm dauerhaft ausblenden": "Blinken bei Meldungen (alle Programme)" (Haken), "Blinken stummschalten: <Programm>" (Haken), "Kompaktmodus (nur Symbole)" (Haken). Gilt auch für den Programmkopf |
| 5 | Tray-Menü | "Blinken bei Meldungen (alle Programme)" und "Kompaktmodus (nur Symbole)" als Haken, dazu Untermenü "Stummgeschaltete Programme (Blinken)" mit Einzel- und Gesamtaufhebung. Das war nicht ausdrücklich bestellt, folgt aber dem Wunsch nach schnellem Schalten |
| 6 | Einstellungsfenster | Reiter Verhalten: Haken "Blinken bei Meldungen". Reiter Aussehen: Haken "Kompaktmodus" (Breitenregler im Reiter Leiste wird dabei gesperrt). Reiter Daten: Anzeige "Stummgeschaltete Programme" mit Knopf "Alle wieder aktivieren". Alles live in der Vorschau, Abbrechen stellt auch die Stummliste her (Snapshot und Restore erweitert). Reiterhöhe 330 auf 370 |
| 7 | Ini | Neue Schlüssel blink und compact, neuer Abschnitt [muted]. Eine Ini aus V2.07 ohne diese Einträge lädt mit den Standardwerten. Ungültige Werte: blink schaltet nur "0" aus, compact nur "1" ein |
| 8 | Handbuch | Neuer Abschnitt Kompaktmodus mit Skizze, Blinken um Ausschalten und Stummschaltung erweitert, Tray-, Fenster-, Ini- und Fehlersuche-Tabellen angepasst |

### Entscheidungen von mir (klein)

- Blinken aus heißt: gar kein Ruf mehr, auch kein dauerhaftes Orange. Wer nur ein Programm bremsen will, nutzt die Stummschaltung.
- Im Kompaktmodus entfallen die Programmköpfe. Damit lassen sich Gruppen dort nicht per Kopf ziehen. Kacheln lassen sich weiter innerhalb ihrer Gruppe ziehen.
- Der Kompaktmodus hat eine feste Dicke (68 DIP). Die Breite aus dem Reiter Leiste gilt dort nicht.

### Bekannte Grenzen

- Das Filterfeld (Tastenkürzel) ist in der schmalen senkrechten Kompaktleiste klein, bei Position Oben ist es breiter. Filtern selbst arbeitet unverändert, wurde im Kompaktmodus aber nicht in Wine ausprobiert.
- Ein Programm, das unter dem Stummschaltungsschlüssel eines anderen läuft (gleicher Programmschlüssel), wird mit stummgeschaltet. Der Schlüssel ist derselbe wie beim Ausblenden.

### Nicht angefasst

AppBar, Autostart, Dpi, Gdi, Logger, Preview, Storage, Thumbs und Windows sind byte-gleich zu V2.07. In Config, Dock, Layout, Settings und Tray sind nur die oben genannten Funktionen berührt (Vergleich im Prüfbericht).

## V2.07 (2026-11-14)

Auftrag von Daniel (2026-11-13, freigegeben 2026-11-14): eigenständiges Einstellungsfenster mit Reitern, das das bisherige Konfigurationsfenster ersetzt, beim ersten Start automatisch erscheint, die Leiste angeheftet mit Live-Vorschau mitlaufen lässt und nach "Übernehmen" so bleibt. Dazu der Wunsch, im Tray-Menü einen Eintrag "Einstellungen" zu haben. Blinken stummschalten und Kompaktmodus folgen als V2.08.

### Änderungen

| Nr. | Wunsch | Umsetzung |
| --- | --- | --- |
| 1 | Eigenes Einstellungsfenster mit Reitern | Neues Modul lib\Settings.ahk, Klasse SettingsGui. Reiter Leiste (Position, Breite, Monitor, Angeheftet), Verhalten (Gruppieren, Vollbild, Autostart, Tastenkürzel), Aussehen (Darstellung, Vorschaugröße), Daten (Speicherort, Ausgeblendete, Reihenfolge, Datenordner), Info (Version, Pfade, Handbuch) |
| 2 | Leiste läuft angeheftet mit, Änderungen live | Beim Öffnen wird die Leiste angeheftet. Jede Änderung geht sofort in Config und über DockGui.Changed an die Leiste. Gespeichert wird währenddessen nichts (neues Config.NoSave) |
| 3 | Übernehmen behält die Leiste so | Übernehmen speichert, setzt Angeheftet wie im Haken gewählt, bindet das Tastenkürzel neu (neu: DockGui.RebindHotkey), ändert den Autostart und verschiebt auf Wunsch den Speicherort (dann Neustart) |
| 4 | Abbrechen, Esc und Schließen | Stellen den Stand vom Öffnen wieder her (neu: Config.Snapshot und Config.Restore, auch Ausgeblendete und Reihenfolge) |
| 5 | Erster Start öffnet das Fenster von selbst | Storage legt beim ersten Start oder für einen neuen Nutzer sofort ein Standardprofil im Programmordner an (Benutzerordner, wenn dort nicht geschrieben werden darf) und setzt Storage.FirstStart. LiveDock.ahk öffnet danach das Fenster. Wird es ohne Übernehmen geschlossen, gelten die Standardwerte und stehen im Programmordner (Daniels Entscheidung) |
| 6 | Alter Auswahldialog entfällt | Storage.Ask und Storage.Change sind entfernt, ersetzt durch Storage.MoveTo(pick). Der Speicherort wird jetzt im Reiter Daten gewählt |
| 7 | Tray-Eintrag "Einstellungen ..." | Steht oben im Tray-Menü. "Speicherort ändern ..." öffnet das Fenster beim Reiter Daten |

### Fehler, den ich beim Bauen gefunden habe

Das Windows-Eingabefeld für Tastenkürzel (Hotkey-Steuerelement) ließ das Programm unter Wine nach "Übernehmen" abstürzen ("Invalid memory read/write", dreimal hintereinander, ohne das Feld nicht mehr). Ob es unter Windows auch passiert, ist nicht geprüft. Ich habe das Feld nicht benutzt, sondern durch Haken für Strg, Alt, Umschalt und Win plus eine Tastenauswahl (A bis Z, 0 bis 9, F1 bis F12, Leertaste) ersetzt. Ein Kürzel aus der Ini mit anderer Taste bleibt erhalten und steht dann an erster Stelle der Liste. Ein Kürzel ohne Umschalttaste ist nur bei F-Tasten erlaubt, sonst kommt eine Meldung und das Fenster bleibt offen.

### Entscheidungen von mir (klein)

- Beim ersten Start ist "Angeheftet" vorgewählt (du wolltest die Leiste angeheftet), bei Abbruch gelten aber die Standardwerte der Ini (nicht angeheftet).
- Die Werte für Tastenkürzel, Autostart und Speicherort wirken erst mit Übernehmen, alles andere sofort als Vorschau.
- Das Fenster öffnet auf dem Hauptmonitor, damit die Skalierung stimmt.
- Rechtsklick-Aktionen an der Leiste (Programm ausblenden) werden während der Vorschau erst mit Übernehmen gespeichert und bei Abbrechen verworfen.
- Die schreibgeschützten Anzeigefelder (Breite, Pfade, Zähler) sind Eingabefelder ohne Bearbeitung, damit sich Text beim Ändern nicht überlagert.

### Bekannte Grenzen

- Ein Kürzel mit Zusatzzeichen wie ~ oder $ aus einer von Hand bearbeiteten Ini wird beim Übernehmen ohne diese Zeichen gespeichert.
- Das Fenster ist nicht in der Größe veränderbar.

### Nicht angefasst

Gdi, Layout, Windows, Logger, Dpi, Thumbs, AppBar, Preview, Autostart sind byte-gleich zu V2.06. In Config, Dock, Storage und Tray sind nur die oben genannten Funktionen berührt.

## V2.06 (2026-11-14)

Auftrag von Daniel (2026-11-13): Rahmen um die Leiste, mehr Kontrast zwischen Leiste und Kacheln, Ordnerumbau, Tray-Symbol, Tray-Menü auch mit Linksklick. Das Einstellungsfenster (Reiter, Live-Vorschau, Erststart) folgt als V2.07, Blinken stummschalten und Kompaktmodus als V2.08. Nur AutoHotkey v2, 64 Bit, die Version steht nur in class App.

### Änderungen

| Nr. | Wunsch | Umsetzung |
| --- | --- | --- |
| 1 | Die Leiste braucht einen Rahmen, hell im Dunkelmodus, dunkel im Hellmodus | Neue Funktion DockGui.DrawFrame: Rahmen auf allen vier Seiten, Stärke 2 DIP mal Skalierung. Dunkel A0A0A8, hell 5A5D66. Die alte dünne Kantenlinie entfällt |
| 2 | Mehr Kontrast innerhalb der Leiste zu den Kacheln | Dunkel: Kachel 555558 (vorher dunkler), Hover 616166, Zusatztext B4B4BC. Hell: Kachel DADCE2, Hover C4C9D3 (Daniel wählte "Kacheln dort etwas dunkler"), Vorschaubereich F7F8FA |
| 3 | Nur LiveDock.ahk und lib im Hauptordner | Handbuch, Tools, Doku (Changelog, Prüfbericht) und favicon.ico liegen jetzt in lib. Das Profil im Programmordner liegt in lib\Daten\<Kennung> |
| 4 | favicon.ico als Tray-Symbol | Tray.__New setzt lib\favicon.ico per TraySetIcon (nur im Skriptlauf, in der EXE trägt sie das eingebettete Symbol). Fehler werden gefangen und protokolliert. Autostart-Verknüpfung und Ahk2Exe zeigen auf den neuen Pfad |
| 5 | Tray-Menü auch mit Linksklick | MsgTray: Beim Loslassen der linken Taste (Meldung 0x202) zeigt das Programm selbst das Menü, das vorher beim Herunterdrücken frisch gebaut wird. Rechtsklick unverändert |

### Datenübernahme beim Ordnerumbau

Hat jemand ein Profil im alten Ordner Daten\<Kennung> (V2.02 bis V2.05), kopiert Storage.Resolve es beim ersten Start nach lib\Daten\<Kennung> und meldet das im Protokoll. Der alte Ordner wird weder verändert noch gelöscht. Scheitert das Kopieren, wird das alte Profil weiter benutzt, nichts geht verloren.

### Entscheidungen von mir (klein)

Rahmenstärke 2 DIP. Die Zusatztextfarbe im Dunkelmodus wurde angehoben, weil sie auf der helleren Kachel sonst zu schwach war.

### Bekannte Grenzen

- Das Symbol favicon.ico ist weiter mein Platzhalter.
- Ältere Verknüpfungen im Autostart zeigen auf den alten Symbolpfad, bis das Programm das nächste Mal startet (die Verknüpfung wird beim Start aufgefrischt).

### Nicht angefasst

Config, Windows, Layout, Logger, Dpi, Thumbs, AppBar, Preview sind byte-gleich zu V2.05.

## V2.05 (2026-11-09)

Auftrag von Daniel: vier Fehler aus seinem Test von V2.04. Nur AutoHotkey v2, 64 Bit, die Version steht nur in class App. Blinken pro Programm stummschalten und Kompaktmodus (waren für V2.05 vorgesehen) rücken wegen der Versionsregel auf V2.06.

### Fehlerbehebungen

| Nr. | Meldung von Daniel | Ursache | Behebung | Beleg |
| --- | --- | --- | --- | --- |
| 1 | Im Erststart-Dialog bleiben beide Knöpfe markiert, egal ob Programmordner oder Benutzerordner | Belegt: Die Textzeile zwischen den beiden Radioknöpfen startet für AutoHotkey eine neue Radiogruppe, beide lassen sich unabhängig anhaken | Jeder Klick setzt selbst genau einen Knopf (Storage.Ask) | In V2.04 unter Wine nachgestellt (beide markiert), in V2.05 beide Richtungen geklickt: immer nur ein Knopf |
| 2 | Nach etwa drei Schritten "Schmaler" wird die Leiste nicht schmaler, er will sie noch schmaler | Belegt per Rechnung und Wine: links lag die Untergrenze bei 120 DIP. Oben war die Höhe max(130, Breite mal 0,7), die Untergrenze 130 war schon nach zwei bis drei Schritten erreicht | Untergrenze der Breite 80 (vorher 120). Neue Config.BarThickness: ab Breite 186 wie bisher 70 Prozent, darunter sinkt die Höhe langsam bis 110 (kleinste Höhe, die Layout noch fasst) | Einheitentests, Wine-Screenshots links Breite 80, oben Breite 80 gegen 220 (etwa 110 gegen 154 Pixel) |
| 3 | Ein einzelnes Fenster dauerhaft ausblenden blendet das ganze Programm aus | Kein Fehler im Code, sondern fehlende Funktion: das Menü kannte nur "Programm dauerhaft ausblenden" | Neuer Menüpunkt "Dieses Fenster dauerhaft ausblenden (gleicher Titel)". Regel = Programm plus Titel, ohne Beachtung der Groß- und Kleinschreibung, Ini-Abschnitt [hiddenwin] (höchstens 200), Titel mit Sonderzeichen als %XX gespeichert. Tray "Ausgeblendete Programme" listet sie als "Fenster n: ...", "Alle wieder einblenden" leert beides | Einheitentests (Rundlauf mit Sonderzeichen und Emoji, Schwester-Fenster bleibt sichtbar, Obergrenze), Wine: Blau verschwindet, Gelb bleibt in der Gruppe, Ini enthält die Regel |
| 4 | Der Minimieren-Knopf ist bei bereits minimierten Fenstern kaum erkennbar, nach dem Minimieren schwer zu finden | Belegt: Für minimierte Kacheln wurde der Knopf gar nicht gezeichnet. Der Klick darauf holte das Fenster zwar zurück, aber ohne sichtbares Zeichen | Minimierte Kacheln zeigen immer ein blaues Quadrat als "wiederherstellen". Beim Darüberfahren wird es blau gefüllt | Wine-Screenshots: ruhig, Hover, Klick holt das Fenster zurück |

Entscheidungen von mir (klein, im Bericht genannt): Fensterregel passt nur bei gleichem Programm und gleichem Titel. Ändert ein Fenster seinen Titel (zum Beispiel ein Browser-Tab), erscheint es wieder. Die Obergrenze der Höhe bleibt 240, die Höhe unten 110, weil darunter die Kachelgeometrie geändert werden müsste.

### Bei der Prüfung gefundene Fehler

Nur in Testskripten: falsches Escape (`\"` statt Gravis-Anführungszeichen), alte Erwartung "Breite untere Grenze 120", Erwartung 130 für Höhe bei Breite 186 (tatsächlich 130,2). Kein Programmfehler.

### Bekannte Grenzen

- Ist der Regelspeicher voll (200), tut der Menüpunkt nichts und meldet das nicht.
- Hat ein Fenster einen leeren Titel, trifft die Regel alle titellosen Fenster des Programms.
- Bei Breite 80 links entfällt der Titeltext der Kacheln, Symbol, Vorschau und Knopf bleiben.

### Nicht angefasst

AppBar, Autostart, Dpi, Gdi, Layout, Logger, Preview und Thumbs sind byte-gleich mit V2.04, LiveDock.ahk unterscheidet sich nur in der Version. Geändert: Config (Load, Save, UnhideAll, neu: BarThickness, WinRule, HideWin, UnhideWin, Esc, Unesc), Windows (IsHidden, neu: HideWindowAlways), Dock (ApplyGeometry, ShowMenu, DrawTile), Tray (HiddenMenu, neu: UnhideWinHandler, UnhideWin), Storage (Ask).

## V2.04 (2026-11-08)

Auftrag von Daniel: Reihenfolge merken und per Ziehen sortieren (Punkt 3 meiner Vorschläge). Nur AutoHotkey v2, 64 Bit. Die Version steht nur in class App.

### Neu

| Nr. | Was | Umsetzung | Beleg |
| --- | --- | --- | --- |
| 1 | Programmkopf ziehen ändert die Reihenfolge der Programme, sie wird gespeichert | Neuer Ini-Abschnitt [order] (count, a1 bis aN, höchstens 200, kleingeschrieben). Beim Start sortiert die Leiste neue Programme nach ihrem gespeicherten Platz ein, unbekannte kommen ans Ende. Programme, die gerade nicht laufen, behalten beim Speichern ihren Platz hinter dem Programm, nach dem sie bisher kamen (Config.MergeOrder) | Einheitentests, Wine-Lauf mit Ini-Vorgabe und nicht laufendem Programm |
| 2 | Kachel ziehen ändert die Reihenfolge der Fenster in ihrem Programm | Nur für diese Sitzung, weil Fenster keine feste Kennung über Neustarts hinweg haben. Ungruppiert sind alle Fenster frei verschiebbar | Wine-Lauf |
| 3 | Darstellung beim Ziehen | Blaue Einfügelinie an der Zielposition, die gezogene Kachel (bei Köpfen die ganze Gruppe) ist abgehoben: dunkle Fläche, blauer Rand, nur Symbol statt Vorschaubild, weil DWM-Vorschaubilder sich nicht abdunkeln lassen | Screenshots während des Ziehens |
| 4 | Ablauf | Linke Taste unten merkt den Start und hält die Maus fest (SetCapture). Ab etwa 8 DIP Bewegung beginnt das Ziehen. Loslassen legt nur eine Aktion ab, den Umbau erledigt wie bisher der 50-ms-Zeitgeber (ein Schreiber). Beim Ziehen klappt die Leiste nicht zu, am Rand scrollt sie mit, die Vorschau ist aus. Loslassen außerhalb der Leiste, Kürzel, Filtern oder ein Menü brechen ab. Ablegen ohne echte Änderung meldet nichts und speichert nichts | Wine-Lauf, Einheitentests |
| 5 | Tray-Menü: "Gespeicherte Reihenfolge löschen" | Leert [order], gilt ab dem nächsten Start (kein stilles Umsortieren im laufenden Betrieb) | Einheitentest ClearOrder, Menüeintrag im Quelltext |
| 6 | Handbuch | Neuer Abschnitt "Reihenfolge ändern", Bedienung, Tray, Ini und Fehlersuche ergänzt | Screenshots Desktop und Handy, hell und dunkel |

Entscheidungen von mir (kleine, im Bericht genannt): Kacheln lassen sich nur innerhalb ihres Programms verschieben. Zieht man darüber hinaus, landet die Kachel am Anfang oder Ende des eigenen Programms. Klicks ohne Bewegung (unter etwa 8 DIP) bleiben normale Klicks, auch auf dem Programmkopf. Beim Filtern ist Ziehen aus.

### Bei der Prüfung gefundene Fehler

- **Namenskonflikt in DrawDock:** Die lokale Variable hieß `ln`, das ist in AutoHotkey v2 eine eingebaute Funktion. Wine zeigte beim ersten Lauf die Warnung (Dock startete nicht). Der Sprachserver meldete nichts. Behoben (neuer Name), alle neuen Variablennamen gegen die Liste der eingebauten Funktionen geprüft. Der Fehler trat nur in der Entwicklung auf, nie in einer gelieferten Version.
- Meine erste Testannahme zur Kachelposition war falsch (Testskript, kein Programmfehler).

### Nicht angefasst

Logger, Dpi, Storage, Autostart, Gdi, Thumbs, AppBar und Preview sind byte-gleich mit V2.03. In Dock, Windows, Config, Layout und Tray sind alle bisherigen Funktionen unverändert, außer den hier genannten (Dock: __New, Destroy, TickCore, PointerLogic, UpdateHover, Collapse, Suppress, SyncThumbs, MsgUp, ToggleByKey, StartTyping, DrawDock, DrawTile. Windows: Refresh, Update. Config: Load, Save. Tray: Build).

### Ungetestet, nur auf dem Zielsystem möglich

Ziehen mit echter Hardware (Touchpad, Maus), Verhalten bei 170 Prozent und gemischter Skalierung, Mitscrollen am Rand bei langer Liste (im Test passte alles auf den Schirm), waagerechte Leiste beim Ziehen (nur die Rechnung ist getestet), Verhalten mit DWM-Vorschaubildern, Abbruch durch ein Kontextmenü, Ziehen bei sehr vielen Fenstern. Siehe Prüfbericht.

## V2.03 (2026-11-08)

Auftrag von Daniel nach dem Lob für V2.02. Nur AutoHotkey v2, 64 Bit. Die Version steht nur in class App.

### Geändert und neu

| Nr. | Was | Ursache oder Umsetzung | Beleg |
| --- | --- | --- | --- |
| 1 | Blinken: Ein Fenster, das Aufmerksamkeit verlangt, wird in der Leiste orange. Auch ein neues Meldungsfenster, das zu einem Programm gehört | Zwei Quellen. a) Shell-Hook (RegisterShellHookWindow, SHELLHOOK, HSHELL_FLASH 0x8006). b) Neues sichtbares Fenster mit Titelleiste, das einem anderen Fenster gehört (GW_OWNER), nicht vom eigenen Prozess, nicht im Vordergrund, nach dem ersten Durchlauf neu. Die Kachel pulsiert 6 Sekunden (Config.AttnPulseMs) und bleibt dann orange, bis das Fenster bedient wird oder verschwindet. Eingeklappt wird der blaue Marker orange und pulsiert. Die Leiste klappt nicht von selbst auf. Vordergrundfenster blinken nie | Wine-Test mit nachgebautem Windows-Signal und mit echtem Meldungsfenster eines Testprogramms, siehe Prüfbericht |
| 2 | Mittelklick auf eine Kachel schließt das Fenster. Strg+Klick schließt ebenfalls | Laptop hat keine Mitteltaste, deshalb zusätzlich Strg+Klick (Daniels Entscheidung) | Beide Wege in Wine getestet |
| 3 | Das rote x wird zum "-" und minimiert das Fenster | Neutral grau, blau beim Darüberfahren. Bei schon minimierten Fenstern kein Knopf, ein Klick auf die Stelle holt das Fenster zurück. Rechtsklick-Menü neu: "Fenster minimieren". "Fenster schließen" bleibt | Minimieren und Zurückholen in Wine belegt |
| 4 | Tastenkürzel Strg+Alt+A klappt ein und aus | Nicht Strg+Umschalt+S, weil das oft "Speichern unter" ist. Einstellbar in der Ini unter [dock] hotkey, off schaltet ab. Eingeklappt: klappt auf. Offen und lose: klappt ein. Angeheftet: versteckt die Leiste samt Platz und zeigt sie wieder. Bei Vollbild ignoriert | Alle Fälle in Wine, ungültiger Wert ohne Absturz mit Protokollzeile |
| 5 | Filtern per Tastatur | Nur nach dem Kürzel. Unsichtbarer InputHook nimmt 1 bis 100 Zeichen systemweit an, ohne Fokus. Treffer in Titel, Programmname oder Exe ohne Beachtung der Groß- und Kleinschreibung. Enter holt den ersten Treffer, Esc beendet. Endet auch nach 12 Sekunden Ruhe und bei Klick außerhalb | Filter, Enter, Esc und Treffer-Anzeige in Wine, Logik per Einheitentest |
| 6 | Handbuch erweitert | Neue Abschnitte Blinken und Filtern, Bedienung, Tray, Ini und Fehlersuche ergänzt. Das Kürzel kommt aus dem Quelltext | Screenshots Desktop und Handy, hell und dunkel |

Ein Hauptdock für alle Monitore bleibt (Daniels Entscheidung): kein Dock je Monitor, kein Monitorfilter.

### Bei der Prüfung gefundene Fehler

Keine Programmfehler. Fehler in Testskripten (siehe STATUS, Testhinweise): xdotool-Tasten erreichen Wine nicht, ein unsichtbarer Warndialog hielt den Test an, falscher Fenstertreffer im Hook-Skript. Alle im Test behoben.

### Nicht angefasst

Logger, Dpi, Storage, Autostart, Thumbs, AppBar und Preview sind byte-gleich mit V2.02 (per Vergleich belegt). Geändert sind LiveDock.ahk (nur Version), Config, Gdi (Farben attn, attnbg), Layout (optionaler Versatz oben), Windows (Meldungsfenster erkennen), Dock und Tray.

### Ungetestet, nur auf dem Zielsystem möglich

Echtes Blinken von Teams, Outlook oder anderen Programmen, echte Meldungsfenster fremder Programme, Kürzel-Konflikte mit anderen Programmen, Verhalten des InputHook unter echtem Windows, DWM-Vorschaubilder, Appbar-Platz beim Verstecken, gemischte Skalierung, Mittelklick am Touchpad. Bei Programmen mit mehreren Fenstern kann die Zuordnung auf das erste Fenster desselben Programms zurückfallen. Siehe Prüfbericht.

## V2.02 (2026-11-07)

Auftrag von Daniel nach dem Test von V2.01. Regel ab jetzt: Jede Programmänderung und jede neue ZIP bekommt die nächsthöhere Version. Nur AutoHotkey v2, 64 Bit. Die Version steht nur in class App.

### Geändert und neu

| Nr. | Was | Ursache oder Umsetzung | Beleg |
| --- | --- | --- | --- |
| 1 | Vollbild blendet die Leiste wirklich aus, auch angeheftet. Maximierte Fenster mit Titelleiste lassen die angeheftete Leiste stehen | Ursache in V2.01: Die Erkennung stützte sich nur auf die Windows-Meldung (SHQueryUserNotificationState), die bei F11 im Browser und bei Videos oft nicht kommt, und der reservierte Platz der Appbar blieb bestehen. Jetzt zwei Wege: Meldung von Windows (Zustand 2, 3, 4) und Vergleich des Vordergrundfensters mit dem Monitor (füllt ihn ohne Titelleiste, nicht Shell, nicht eigener Prozess). Beim Ausblenden wird der Appbar-Platz freigegeben, beim Zurückkehren neu reserviert. Das Protokoll nennt den Grund | Weg 2 in Wine mit Testfenster belegt (Ausblenden, Rückkehr, Protokollzeilen). Echte F11-Browser und Windows-Meldung nicht prüfbar |
| 2 | Blauer Marker im eingeklappten Zustand doppelt so groß | 9x60 wird 18x120 DIP, skaliert pro Monitor | Code, Wine-Screenshot |
| 3 | Speicherort beim ersten Start wählbar: Benutzerordner oder Programmordner | Neues Modul Storage. Kennung aus SHA-256 von MachineGuid und Benutzername (ohne Administratorrechte lesbar). Fremdes Konto oder fremder Rechner ohne Profil im Programmordner: Dialog mit Standardwerten. Anderes Konto mit eigenem Profil behält seine Einstellungen. Schreibprobe, bei Fehlschlag Rückfall auf den Benutzerordner mit Hinweis im Protokoll. Tray: Speicherort ändern (Kopie, erst dann Löschen des alten Orts) | 28 Tests (Erststart, zweiter Start, anderer Rechner, anderes Konto, Rückkehr, nicht beschreibbar, Wechsel, Abbruch, SHA-256 gegen Referenzwert) und Start-Test mit Dialog unter Wine |
| 4 | Zweiter Klick auf die Kachel des vorderen Fensters legt es hinter alle anderen | Fenster bleibt offen, Fokus geht an das nächste sichtbare Fenster der Stapelreihenfolge. Erster Klick wie bisher. "Vorn" gilt, wenn das Fenster oder ein zugehöriges Fenster den Fokus hat, oder wenn die Leiste den Fokus hat und das Fenster oben liegt | Nach-hinten-Legen per SetWindowPos in Wine belegt (Stapelreihenfolge A, B, C wird zu C, B, A). Klickfolge auf der Leiste unter Wine nicht belegbar, siehe Prüfbericht |
| 5 | Handbuch als eine HTML-Datei, aus dem Tray abrufbar | Generator tools\build_handbuch.py liest Name, Version, Autor, Werte und Menütexte aus dem Quelltext. Hell, Dunkel, Auto, feste Leiste mit Symbolen, Nach oben, Skizzen, Fußzeile, versionsneutral (2.xx). In die EXE per FileInstall eingebettet | Screenshots Desktop und Handy, hell und dunkel, Schalter getestet, kein Überlauf, keine Skriptfehler |
| 6 | Darstellung im Tray: Automatisch, Hell, Dunkel | Automatisch liest SystemUsesLightTheme (dann AppsUseLightTheme) und wechselt zur Laufzeit. Zwei Paletten mit identischen Schlüsseln | Tests (Ini-Rundlauf, ungültiger Wert wird auto, Paletten), Wine-Screenshot. Echtes Windows-Umschalten ungeprüft |
| 7 | Autostart über Verknüpfung in shell:startup | A_Startup, FileCreateShortcut, ohne Administratorrechte. Verknüpfung wird beim Start aufgefrischt, solange aktiv | 7 Prüfzeilen (anlegen, entfernen, auffrischen, Fehlerfälle) |
| 8 | Ahk2Exe-Angaben und Entwickler im Quelltext | favicon.ico, Name, Beschreibung, Version, Firma, Copyright, Originaldateiname, Sprache. Werte stehen nur in class App, die Ahk2Exe-Zeilen lesen sie per A_PriorLine. Entwickler DFP, GitHub github.com/DFlorianP | Echter Compile unter Wine, Versionsinfo und Symbol in der EXE gelesen, EXE startet |

### Bei der Prüfung gefundene und behobene Fehler (in V2.02, nicht in V2.01)

- Ahk2Exe lehnte die Copyright-Zeile ab: Kommas trennen dort Parameter. Ursache belegt im Quelltext von Ahk2Exe (Directives.ahk). Behebung: Komma mit Gravis maskiert.
- Die Dateiversion wurde als unlesbarer Wert in die EXE geschrieben, weil Ahk2Exe x.x.x.x erwartet. Behebung: Version wird als 2.02.0.0 gesetzt. Die numerische Windows-Version lautet dadurch 2.2.0.0.
- Schreibprüfung des Programmordners fehlte beim Übernehmen der Wahl (Test hat es gezeigt). Behebung: Rückfall auf den Benutzerordner mit Hinweis im Protokoll.
- Die Fensterprüfung des zweiten Klicks verließ sich allein auf GetForegroundWindow. Unter Wine blieb die Leiste im Vordergrund. Behebung: IsFront, siehe Punkt 4.

### Nicht angefasst

Logger, Dpi, Layout, Windows, Thumbs, AppBar und Preview sind byte-gleich mit V2.01 (per Vergleich belegt). Geändert sind Config (Schlüssel theme), Gdi (Paletten hell und dunkel, Systemthema), Dock (Vollbild, zweiter Klick, Marker, Theme) und Tray (neue Menüpunkte). Neu sind Storage und Autostart.

### Bewusst anders als gewünscht

Fremde Profile im Programmordner werden nie gelöscht, auch nicht beim Rechnerwechsel. Daniel hatte "Löschen und neu fragen" gewählt, gemeint war der Neuanfang für den neuen Nutzer. Löschen würde dem anderen Konto die Einstellungen nehmen, die Daniel selbst behalten wollte. Es gilt: neuer Nutzer bekommt den Dialog und Standardwerte, das alte Profil bleibt liegen.

### Ungetestet, nur auf dem Zielsystem möglich

DWM-Vorschaubilder, Appbar, gemischte Skalierung, echte Vollbilderkennung (F11 im Browser, Video, Präsentation), Wechsel Hell/Dunkel bei laufendem Windows, Autostart nach echtem Windows-Neustart, Symbol der EXE im Explorer, Klickfolge des zweiten Klicks auf echten Fenstern. Siehe Prüfbericht.

## V2.01 (2026-11-07)

Neufassung von V2.0 als Arbeitsgrundlage, aufgeteilt in eine Hauptdatei und elf Module in lib\. Nur AutoHotkey v2.0, nur 64 Bit. Die Version steht nur in class App in LiveDock.ahk.

### Behobene Befunde (Zählung aus Befundliste_V2.0.md)

| Nr. | Ursache | Behebung | Beleg |
| --- | --- | --- | --- |
| F-01 | Ausblendliste wurde als ein mehrzeiliger Ini-Wert gespeichert, IniRead liefert nur die erste Zeile | Eigener Abschnitt [hidden] mit count und a1..aN, ein Eintrag pro Zeile | In V2.0 nachgestellt, in V2.01 Rundlauf mit 4 Einträgen (auch mit Sonderzeichen) bestanden |
| F-02 | TrayTip mit v1-Argumentreihenfolge | Text zuerst, Titel danach | Doku, Code |
| F-03 | Fenster mit Titel "LiveDock" wurden fälschlich ausgeblendet | Titelprüfung entfernt, eigene Fenster nur über Prozess-ID | Code, an V2.0 nicht nachgestellt |
| F-04 | Appbar verwarf die Antwort der Shell | Ergebnis von ABM_QUERYPOS wird übernommen, Rückmeldung der Shell (Positionswechsel, Taskleiste neu gestartet) wird ausgewertet | Code, nur auf Windows prüfbar |
| F-05 | 32-Bit-Struktur nicht abgesichert | `#Requires AutoHotkey v2.0 64-bit` | Code |
| F-06 | Integer("abc") warf TypeError beim Start | Alle Ini-Werte werden geprüft, begrenzt und fallen auf Standardwerte zurück. Globales Fehlerprotokoll LiveDock.log | In V2.0 nachgestellt, in V2.01 mit kaputter Ini bestanden |
| F-07 | Einstellungen neben dem Skript | %AppData%\LiveDock\LiveDock.ini, alte Ini neben dem Skript wird einmal übernommen | Code, Test mit eigenem Datenordner |
| F-08 | Mausrad-Prüfung mit fester Koordinate | Entfällt, weil keine Steuerelemente mehr im Dock liegen | Code |
| F-09 (neu) | Lokale Variable `min` verdeckte die Funktion `Min()`, der Fehler wurde von try verschluckt. Folge in V2.0: Seitenverhältnis blieb immer 1,6, hochkant stehende Fenster erschienen verzerrt | Keine Schattenvariablen, Seitenverhältnis wird berechnet | In V2.0 mit Minimalbeispiel nachgestellt (Error: Integer has no method named Call) |

### Risiken aus der Befundliste

R-01 (DPI): Per-Monitor-DPI zur Laufzeit, alle Fenster ohne AHK-Skalierung, Maße in DIP mal Faktor des Zielmonitors. R-02: Nach oben holen nur, wenn die Leiste verdeckt ist. R-03: Vorschau ändert sich nur bei neuer Kachel oder Position. R-04: Neuzeichnen nur bei Änderung. R-05: EnumWindows mit Alt-Tab-Regeln, verdeckte und zugehörige Fenster werden übersprungen. R-06: ein Klickweg über Koordinaten. R-07: ein einziger Zeitgeber ändert den Zustand. R-08: Fenster werden nicht mehr verschoben, Platz kommt über die echte Appbar. R-09: Monitorlage wird alle 500 ms geprüft. R-11: minimierte Fenster zeigen Programmsymbol und "Minimiert". R-10 (höher berechtigte Fenster) bleibt offen, Vorschau fällt dann auf das Symbol zurück.

### Neu

- Gruppierung nach Anwendung mit Kopfzeile, Programmsymbol, Anzahl (schaltbar im Tray-Menü)
- Selbst gezeichnete Oberfläche (GDI, doppelt gepuffert): Karten, runde Ecken, Hover, Markierung des aktiven Fensters, Schließen-Symbol erst beim Hover, schlanker Scrollbalken
- Große Vorschau neben der Leiste nach kurzer Verweildauer, ohne Flackern, an der Leistenkante ausgerichtet
- Rechtsklickmenü je Kachel: in den Vordergrund, schließen, Fenster ausblenden bis es schließt, Programm dauerhaft ausblenden
- Ausblenden pro Programm statt pro Fenstertitel
- Vollbilderkennung (Leiste versteckt sich bei Spiel oder Präsentation, schaltbar)
- Tray-Menü mit Titelzeile und Version, Häkchen, Liste der ausgeblendeten Programme, Datenordner öffnen
- Protokoll LiveDock.log im Datenordner (rotiert ab 256 KB), Zeitgeber stoppt nach 25 Fehlern in Folge mit Hinweis

### Unverändert aus V2.0 übernommen (Werte)

Breite 220 (120 bis 520), Position links oder oben, Vorschau normal 320x220 und groß 480x330, Einklappverzögerung 450 ms, Anheften über Appbar, Monitorwahl.

### Bewusst anders als V2.0

Kachelhöhe 44 bis 140 statt 40 bis 110 (größere Vorschau, bessere Lesbarkeit). Obere Leiste hat eine Höhe von 70 Prozent der Breiteneinstellung. Mehr dazu im Prüfbericht.

### Ungetestet, nur auf dem Zielsystem möglich

DWM-Vorschaubilder, Appbar-Reservierung, gemischte Skalierung (170 Prozent plus QHD), Mehrmonitor, Vollbilderkennung, Flackern, Symbole von Store-Apps, höher berechtigte Fenster. Siehe Testliste im Prüfbericht.
