# Prüfbericht LiveDock V2.09

Stand: 2026-11-15. Geprüft gegen AutoHotkey v2.0.31, 64 Bit, unter Wine mit virtuellem Display (1920x1080, 100 Prozent Skalierung, ein Monitor). Wine ist ein Ersatz für Windows, nicht Windows selbst. Der Code von LiveDock ist ausschließlich AutoHotkey v2.

## Was geprüft ist (belegt)

| Prüfung | Ergebnis |
| --- | --- |
| Compile mit Ahk2Exe (Parser) | Gelungen, Versionsinfo 2.09.0.0. Die EXE startet beim ersten Start, öffnet das Einstellungsfenster, Protokoll ohne Fehler |
| Neue Tests (61) | 61 von 61. Config: Standard links, Schreiben und Laden aller vier Werte, ungültig, leer und groß geschrieben, Snapshot und Restore. Geometrie ungeheftet je Kante (Rechteck am richtigen Rand, volle Länge, Marker mittig an der richtigen Kante, alles im Arbeitsbereich). Kompakt je Kante (Dicke 68, Unterkante und Rechtskante am Arbeitsbereich). Treffer auf der ersten Kachel je Kante. Vorschau je Kante an der erwarteten Seite und im Bildschirm. Einstellungsfenster: vier Einträge, jeder setzt die Kante live, Abbrechen stellt zurück |
| Tests der Vorversionen gegen V2.09 | 33, 26, 49, 32 und Storage 27 bestanden, V2.08-Suite 54 von 54, Einstellungsfenster-Suite 32 von 32. In der Einstellungsfenster-Suite musste der Test angepasst werden: Auswahl Nummer 2 hieß vorher "Oben", jetzt "Rechts", Oben ist Nummer 3. Das ist eine Testannahme, kein Programmfehler |
| Wine-Läufe mit Screenshots | Links, rechts, oben, unten, dazu unten und rechts kompakt: Leiste am richtigen Rand. Mit Maus auf einer Kachel: Vorschau rechts neben, links neben, unter beziehungsweise über der Leiste |
| Handbuch | Neu gebaut, neuer Abschnitt Position, Tabellen angepasst. Screenshots Desktop 1280 und Handy 390, hell und dunkel, kein horizontaler Überlauf |
| Vergleich mit V2.08 | Byte-gleich: Autostart, Dpi, Gdi, Layout, Logger, Storage, Thumbs, Windows. LiveDock.ahk nur Version. Geändert: AppBar.Reserve, Config.Load (NormEdge), Dock.ApplyGeometry, Dock.ShowPreview, HoverPreview.Show, Settings (Dropdown, Live), Tray.EdgeMenu. Neu: Config.NormEdge, IsHorizontal, EdgeIndex. Entfallen: keine. Als "geändert" gemeldete Funktionen AppBar.Fill, Config.BarThickness, HoverPreview.MsgErase und Settings.Open unterscheiden sich nur durch eingefügte Kommentarzeilen am Funktionsende, per Diff gelesen |
| Hygiene | Keine Gedankenstriche, keine unsichtbaren Zeichen, Version nur in class App, keine Ini oder Logdateien im Paket |

## Ersatzobjekte und Grenzen der Sandbox (offen gesagt)

- Wine hat keine Windows-Taskleiste. Ob Windows eine angeheftete Leiste unten tatsächlich direkt über die Taskleiste setzt, ist hier nicht prüfbar. Die Appbar-Anfrage unten und rechts (Kanten 2 und 3) ist nach Microsofts Ablauf gebaut, aber nicht gegen die echte Shell gelaufen.
- Die Appbar-Antwort der Shell wird unter Wine nicht wie unter Windows geliefert. Die Tests decken deshalb die ungeheftete Geometrie ab. Geheftet ist nur der Code gelesen.
- Wine hat keine DWM-Vorschau: die Hover-Vorschau zeigt "Keine Vorschau verfügbar".
- Weiter offen aus V2.08: zweiter Klick auf eine andere Kachel unter Wine, weißes Rechteck nach "Übernehmen" (vermutlich Wine).

## Zweiter Durchgang

Alle geänderten Zeilen gegen V2.08 als Diff gelesen. Die Richtungsrechnung der Vorschau und die Appbar-Rechnung (Dicke von der Gegenkante) nachgerechnet. Das ist ein zweiter Durchgang mit anderer Methode, kein getrennter Prüfer. Ein getrennter Prüf-Agent lief nicht.

## Ungetestet, nur auf dem Zielsystem möglich

- Angeheftete Leiste unten und rechts neben der echten Taskleiste (Reihenfolge, kein Überlappen, reservierter Platz)
- Windows 11 mit zentrierter Taskleiste, automatisch ausgeblendete Taskleiste, Taskleiste auf anderem Monitor
- Verhalten von Startmenü und Taskleisten-Vorschauen neben der Leiste unten
- Aussehen bei 170 Prozent und QHD an allen vier Kanten
- Weiter offen aus V2.07 und V2.08: siehe deren Prüfberichte

## Praxistest für dich

1. Tray, Position, Unten. Erwartet: Leiste liegt am unteren Rand direkt über der Taskleiste, nicht dahinter. Maus auf eine Kachel: Vorschau erscheint über der Leiste.
2. Unten angeheftet (Tray, Angeheftet): maximiertes Fenster darf die Leiste nicht überdecken, die Taskleiste bleibt nutzbar. Hinweis an mich, wie es aussieht.
3. Taskleiste einmal ausblenden lassen (Windows-Einstellung). Erwartet: Leiste bleibt nutzbar. Wenn sie falsch sitzt, bitte beschreiben.
4. Position Rechts: Leiste am rechten Rand, Vorschau links daneben. Startmenü oder Benachrichtigungsfeld dürfen nicht verdeckt werden.
5. Position Oben: wie vorher.
6. Kompaktmodus an jeder Kante: dünn, nur Symbole.
7. Einstellungsfenster, Reiter Leiste: vier Einträge, Vorschau live, Abbrechen stellt zurück. Ini: edge=left, right, top oder bottom.
8. Zweiter Monitor, falls vorhanden: Kante und Taskleiste prüfen.
