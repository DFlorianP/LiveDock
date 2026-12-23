# Prüfbericht LiveDock V2.07

Stand: 2026-11-14. Geprüft gegen AutoHotkey v2.0.31, 64 Bit, unter Wine mit virtuellem Display (100 Prozent Skalierung, ein Monitor). Wine ist ein Ersatz für Windows, nicht Windows selbst. Der Code von LiveDock ist ausschließlich AutoHotkey v2.

## Was geprüft ist (belegt)

| Prüfung | Ergebnis |
| --- | --- |
| Syntaxlauf (AHK2-Sprachserver) über alle Dateien | 0 Fehler in Settings, Storage, Tray, Dock, Config. Je ein alter Hinweis "unerreichbarer Code" in Storage und Config (seit V2.04). Include-Meldungen der Hauptdatei vom Linux-Pfadtrenner erwartet |
| Einheitentests der Vorversionen gegen V2.07 | 33 von 33, 26 von 26, 49 von 49, 32 von 32 bestanden |
| Storage-Test (angepasst, 27 Prüfungen) | 27 von 27: erster Start legt Standardprofil an und setzt FirstStart, zweiter Start nicht, Übernahme aus altem Ordner Daten, Kopierfehler, MoveTo Programmordner zu Benutzerordner und zurück, Paletten |
| Einstellungsfenster, Test mit echter Leiste und echten Steuerelementen (32 Prüfungen) | 32 von 32. Öffnen (Leiste angeheftet, NoSave), Live-Werte in Config, Leiste folgt (waagerecht, dunkel), Ini bleibt währenddessen unverändert, Abbrechen stellt Config, Leiste und Ini her, Übernehmen speichert (Position, Breite, Angeheftet, Gruppieren, Kürzel) und bindet das Kürzel neu, Kürzelbau (aus, ungültig, F-Taste, Win, fremde Taste), Meldung bei ungültigem Kürzel mit offenem Fenster, Erststart-Abbruch speichert Standardwerte, Ausgeblendete einblenden und bei Abbrechen zurückholen, Speicherort-Auswahl, kein zweites Fenster |
| Fehler beim Bauen: Hotkey-Steuerelement | In Wine dreimal reproduziert (Absturz nach Übernehmen), ohne das Feld nicht mehr. Ersetzt, danach kein Absturz |
| Wine-Läufe mit Screenshots | Erststart (Fenster öffnet sich, Leiste angeheftet), alle fünf Reiter, Live-Vorschau (Leiste springt auf Oben), Übernehmen (Ini mit Breite, Position, Angeheftet, Kürzel), Abbrechen (Standardwerte in Ini), Tray-Menü per Nachricht mit Eintrag "Einstellungen ..." (öffnet das Fenster) |
| Compile mit Ahk2Exe | Gelungen, Versionsinfo 2.07.0.0, die EXE startet beim ersten Start und öffnet das Einstellungsfenster, Protokoll ohne Fehler |
| Handbuch | Neu gebaut: neuer Abschnitt Einstellungsfenster, Erststart und Speicherort angepasst, Tray-Tabelle ergänzt. Screenshots Desktop 1280 und Handy 390, hell und dunkel, kein horizontaler Überlauf |
| Vergleich mit V2.06 | Byte-gleich: Gdi, Layout, Windows, Logger, Dpi, Thumbs, AppBar, Preview, Autostart. LiveDock.ahk: Version, Include, drei Zeilen Verdrahtung, Erststart-Aufruf. Funktionen geändert: Config.Save, Dock (nur neu: RebindHotkey), Storage.Resolve und Kommentare, Tray.__New und Build. Neu: Config.Snapshot, Config.Restore, Dock.RebindHotkey, Storage.MoveTo, Tray.OpenSettings, Klasse SettingsGui. Entfallen: Storage.Ask, Storage.Change, Tray.ChangeStorage. Alle übrigen Funktionen unverändert |
| Hygiene | Keine Gedankenstriche, keine unsichtbaren Zeichen (Code, Generator, Handbuch), Version nur in class App, keine Ini oder Logdateien im Paket, im Hauptordner nur LiveDock.ahk und lib |

## Ersatzobjekte und Grenzen der Sandbox (offen gesagt)

- Wine zeichnet manche Steuerelemente in Reitern mit schwarzem Hintergrund (Schieber, Eingabefelder, Haken), wenn das Wine-Design aktiv ist. Für die Layoutprüfung habe ich das klassische Windows-Design in Wine eingeschaltet. Ich vermute, dass das ein Wine-Fehler ist und unter Windows nicht auftritt. Das ist nicht belegt.
- Klicks im Fenster und Auswahlen per Maus sind in Wine nur teilweise automatisierbar. Die Steuerelemente habe ich deshalb im Test direkt gesetzt und die Ereignisse ausgelöst. Der Tray-Klick wurde als Windows-Nachricht gesendet.
- Das Tray-Symbol und die Leistenvorschau sind unter Wine nur eingeschränkt prüfbar (Programmsymbol statt DWM-Vorschau).

## Zweiter Durchgang

Settings.ahk und alle geänderten Zeilen gegen V2.06 als Diff gelesen, dazu Randfälle durchgedacht (Erststart mit nicht beschreibbarem Programmordner, Speicherortwechsel, Tastenkürzel von Hand in der Ini, zweites Öffnen). Das ist ein zweiter Durchgang mit anderer Methode, kein getrennter Prüfer. Ein getrennter Prüf-Agent lief nicht.

## Ungetestet, nur auf dem Zielsystem möglich

- Aussehen und Abstände des Fensters unter Windows und bei 170 Prozent Skalierung (Laptop) und auf den QHD-Monitoren
- Ob die Steuerelemente in den Reitern unter Windows sauber gezeichnet werden (siehe schwarze Flächen unter Wine)
- Das Fenster öffnet sich auf dem Hauptmonitor. Bei verschiedenen Skalierungen je Monitor nicht geprüft
- Speicherortwechsel per Übernehmen mit anschließendem Neustart (die Verschiebefunktion selbst ist getestet, der Neustart nicht)
- Autostart ändern über das Fenster (Funktion aus V2.02, hier nur eingebunden)
- Tastenkürzel-Änderung im Betrieb: gebunden ist getestet, der Tastendruck selbst unter Windows nicht
- Verhalten mit der Firmensoftware, die LiveDock als verdächtig meldete (siehe Status, Geplant)

## Praxistest für dich

1. Starte LiveDock mit frischem Profil (Ordner lib\Daten und %AppData%\LiveDock löschen oder die ZIP in einen neuen Ordner entpacken). Erwartet: das Einstellungsfenster öffnet sich, die Leiste läuft angeheftet links mit.
2. Ändere Position, Breite (Schieber), Darstellung, Vorschaugröße. Erwartet: die Leiste folgt sofort. Sag mir, ob das Fenster sauber aussieht (Abstände, Beschriftungen, keine schwarzen Flächen).
3. Klicke Abbrechen. Erwartet: Leiste zurück auf Standard (nicht angeheftet), nichts bleibt von deinen Änderungen. Im Programmordner liegt lib\Daten\<Kennung> mit den Standardwerten.
4. Tray, Einstellungen ... öffnen, etwas ändern, Übernehmen. Erwartet: die Leiste bleibt so, auch nach Neu laden.
5. Reiter Verhalten: Tastenkürzel ändern (zum Beispiel Strg, Umschalt, K), Übernehmen, Kürzel drücken. Erwartet: die Leiste klappt ein oder aus. Versuche eine Taste ohne Strg, Alt, Umschalt, Win: Erwartet ist eine Meldung.
6. Reiter Daten: Speicherort auf Benutzerordner stellen, Übernehmen. Erwartet: das Programm startet neu, Einstellungen sind noch da. Zurück auf Programmordner.
7. Rechtsklick auf ein Programm in der Leiste, ausblenden, dann im Reiter Daten wieder einblenden.
8. Tray, Speicherort ändern ... Erwartet: das Fenster öffnet beim Reiter Daten.
