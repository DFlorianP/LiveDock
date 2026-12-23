# Prüfbericht LiveDock V2.08

Stand: 2026-11-14. Geprüft gegen AutoHotkey v2.0.31, 64 Bit, unter Wine mit virtuellem Display (100 Prozent Skalierung, ein Monitor, klassisches Design für Layoutprüfungen). Wine ist ein Ersatz für Windows, nicht Windows selbst. Der Code von LiveDock ist ausschließlich AutoHotkey v2.

## Was geprüft ist (belegt)

| Prüfung | Ergebnis |
| --- | --- |
| Syntaxlauf (AHK2-Sprachserver) | 0 Fehler in Config, Layout, Dock, Tray, Settings |
| Einheitentests der Vorversionen gegen V2.08 | 33 von 33, 26 von 26, 49 von 49, 32 von 32, Storage 27 von 27, Einstellungsfenster 32 von 32 bestanden |
| Neue Tests (54) | 54 von 54. Config: Standardwerte, Schreiben und Laden von blink, compact und [muted], Umschalten, Aufheben, Snapshot und Restore, ungültige Werte, Ini aus V2.07 ohne neue Schlüssel. Layout: Kompakt senkrecht und waagerecht (quadratische Kacheln, keine Köpfe, kein Schließknopf, Abstände, Treffer, Ziehziel, 170 Prozent), normaler Modus unverändert. Leiste mit echten Testfenstern: Umschalten, Leistenbreite und Höhe, keine Vorschaubilder im Kompaktmodus, Ruf bei Blinken an, Stummschaltung einzelner Programme, Blinken aus für alle, Wiedereinschalten, Zeichnen ohne Fehler. Einstellungsfenster: Haken, Live-Vorschau, gesperrter Breitenregler, Ini bleibt bei Vorschau unverändert, Abbrechen stellt Blinken, Kompakt und Stummliste her, Übernehmen speichert, Alle wieder aktivieren |
| Wine-Läufe mit Screenshots | Einstellungsfenster alle Reiter (Haken, Stummliste, Reiterhöhe 370 reicht), Kompaktmodus an (schmale Leiste mit Symbolen), Hover-Vorschau, Rechtsklick-Menü der Kachel, Klick auf Kachel (Vordergrund wird blau markiert), Ziehen einer Kachel ändert die Reihenfolge |
| Compile mit Ahk2Exe | Gelungen, Versionsinfo 2.08.0.0, die EXE startet beim ersten Start und öffnet das Einstellungsfenster, Protokoll ohne Fehler |
| Handbuch | Neu gebaut (Abschnitt Kompaktmodus, Blinken erweitert, Tabellen). Screenshots Desktop 1280 und Handy 390, hell und dunkel, kein horizontaler Überlauf |
| Vergleich mit V2.07 | Byte-gleich: AppBar, Autostart, Dpi, Gdi, Logger, Preview, Storage, Thumbs, Windows. LiveDock.ahk nur Version. Geändert: Config (Load, Save, Snapshot, Restore), Dock (Probe, ApplyGeometry, Relayout, SyncThumbs, MarkAttn, AttnTick, ShowMenu, DrawTile), Layout (Build, Tile), Settings (__New, Open, Live), Tray (Build). Neu: Config.IsMuted, ToggleMute, Unmute, UnmuteAll, Dock.Silenced, ToggleBlink, ToggleMute, ToggleCompact, DrawCompactTile, Layout.Compact, CTile, Settings.MutedText, DoUnmute, Tray.MutedMenu, UnmuteHandler, Unmute, UnmuteAll. Entfallen: keine. Vier weitere "geänderte" Funktionen (Config.ClearOrder, Dock.DrawFilter, Layout.Horizontal, Tray.HiddenMenu) unterscheiden sich nur durch eingefügte Kommentarzeilen am Funktionsende, per Diff gelesen |
| Hygiene | Keine Gedankenstriche, keine unsichtbaren Zeichen, Version nur in class App, keine Ini oder Logdateien im Paket, im Hauptordner nur LiveDock.ahk und lib |

## Ersatzobjekte und Grenzen der Sandbox (offen gesagt)

- Wine hat keine DWM-Vorschau: die Hover-Vorschau zeigt "Keine Vorschau verfügbar" mit Programmsymbol.
- Das Rechtsklick-Menü wurde als Screenshot unter Wine angesehen. Die Haken in den neuen Zeilen habe ich dort nicht einzeln geprüft, die Schaltlogik dahinter ist über die Tests abgedeckt.
- Ein zweiter Klick auf eine andere Kachel aktivierte in Wine das Fenster nicht. Das passiert in Wine ebenso im normalen Modus und ist daher nicht vom Kompaktmodus verursacht. Ursache nicht untersucht.
- In Wine erscheint nach "Übernehmen" ein kleines weißes Rechteck neben der Leiste. Es war schon in V2.07 so und ist vermutlich ein Wine-Artefakt. Nicht untersucht.
- Testfenster sind AutoHotkey-Fenster. Echtes Blinken (Windows-Meldung) ist in Wine nicht verfügbar, der Ruf wurde über MarkAttn ausgelöst.

## Zweiter Durchgang

Alle geänderten Zeilen gegen V2.07 als Diff gelesen, dazu Randfälle durchgedacht (Ini ohne neue Schlüssel, kaputte Werte, Kompakt mit Filterfeld, Stummschaltung während laufendem Ruf, Abbrechen mit geänderter Stummliste). Das ist ein zweiter Durchgang mit anderer Methode, kein getrennter Prüfer. Ein getrennter Prüf-Agent lief nicht.

## Ungetestet, nur auf dem Zielsystem möglich

- Aussehen des Kompaktmodus unter Windows, bei 170 Prozent und auf QHD (Symbolgröße, Rand, Abstand)
- Echtes Blinken eines Programms (zum Beispiel ein Chat) und die Wirkung der Stummschaltung darauf
- Filtern per Tastenkürzel im Kompaktmodus, besonders das kleine Eingabefeld in der schmalen senkrechten Leiste
- Mittelklick, Strg+Klick und Minimieren-Verhalten im Kompaktmodus (Code liest nur den Treffer, nicht live ausprobiert)
- Menü-Haken in den neuen Zeilen unter Windows

## Praxistest für dich

1. Rechtsklick auf eine Kachel. Erwartet: unten drei neue Zeilen mit Haken: "Blinken bei Meldungen (alle Programme)" (an), "Blinken stummschalten: <Programm>" (aus), "Kompaktmodus (nur Symbole)" (aus).
2. "Kompaktmodus" anklicken. Erwartet: Leiste wird schmal und zeigt nur Symbole. Maus auf ein Symbol: große Vorschau mit Titel. Klick holt das Fenster, Ziehen sortiert, Rechtsklick öffnet dasselbe Menü. Sag mir, ob Symbolgröße und Abstände passen.
3. Position Oben im Einstellungsfenster. Erwartet: schmale Reihe. Tippen zum Filtern: Feld und Treffer ansehen.
4. Programm mit echten Meldungen nehmen (Chat). Erwartet: Kachel blinkt orange. Rechtsklick, "Blinken stummschalten": blinkt nicht mehr, andere Programme weiter. Nochmal anklicken: blinkt wieder.
5. "Blinken bei Meldungen (alle Programme)" ausschalten. Erwartet: nichts blinkt mehr.
6. Tray: zwei Haken und "Stummgeschaltete Programme (Blinken)". Stummschaltung dort aufheben.
7. Einstellungsfenster: Verhalten (Blinken), Aussehen (Kompaktmodus, Breitenregler wird gesperrt), Daten (Stummliste, Alle wieder aktivieren). Abbrechen stellt alles zurück. Ini ansehen: blink, compact, [muted].
