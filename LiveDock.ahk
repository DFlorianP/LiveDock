; LiveDock: Leiste mit Live-Vorschau aller geöffneten Fenster, gruppiert nach Anwendung.
; Nur AutoHotkey v2, nur 64 Bit. Die Version steht in class App.
;
; Änderungen siehe CHANGELOG.md. Die Version steht nur hier in class App.
; Aufbau: Hauptdatei (Start, Aufräumen) und die Module in lib\ (jeweils nur Klassen und Funktionen).

#Requires AutoHotkey v2.0 64-bit
#SingleInstance Force
#Warn
Persistent
SetWinDelay(0)

; Programmdaten. Die Ahk2Exe-Zeilen darunter lesen die Werte aus dem Quelltext (A_PriorLine), damit
; Version, Name und Entwickler nur hier stehen. Werte ohne Komma halten, sie gehen durch die Ahk2Exe-Variablen.
class App {
    static Name := "LiveDock"
    ;@Ahk2Exe-Let U_name = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
    static Version := "2.09"
    ;@Ahk2Exe-Let U_version = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
    static Description := "Dock mit Live-Vorschau geöffneter Fenster"
    ;@Ahk2Exe-Let U_desc = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
    static Author := "DFP"
    ;@Ahk2Exe-Let U_author = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
    static Github := "github.com/DFlorianP"
    ;@Ahk2Exe-Let U_github = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
    static Year := "2026"
    ;@Ahk2Exe-Let U_year = %A_PriorLine~U)^(.+"){1}(.+)".*$~$2%
}

; Einstellungen für Ahk2Exe (Kompilieren zu LiveDock.exe). Das Symbol favicon.ico liegt in lib\.
;@Ahk2Exe-SetMainIcon lib\favicon.ico
;@Ahk2Exe-SetName %U_name%
;@Ahk2Exe-SetProductName %U_name%
;@Ahk2Exe-SetDescription %U_desc%
;@Ahk2Exe-SetVersion %U_version%.0.0
;@Ahk2Exe-SetCompanyName %U_author%
;@Ahk2Exe-SetCopyright © %U_year% %U_author%`, %U_github%
;@Ahk2Exe-SetOrigFilename %U_name%.exe
;@Ahk2Exe-SetLanguage 0x0407

#Include lib\Logger.ahk
#Include lib\Config.ahk
#Include lib\Dpi.ahk
#Include lib\Storage.ahk
#Include lib\Autostart.ahk
#Include lib\Gdi.ahk
#Include lib\Layout.ahk
#Include lib\Windows.ahk
#Include lib\Thumbs.ahk
#Include lib\AppBar.ahk
#Include lib\Preview.ahk
#Include lib\Dock.ahk
#Include lib\Settings.ahk
#Include lib\Tray.ahk

; Datenordner: Startparameter (für Tests), sonst Auswahl über Storage. Beim ersten Start oder für einen neuen
; Nutzer legt Storage ein Standardprofil an, danach öffnet sich das Einstellungsfenster (siehe unten).
dataDir := ""
if A_Args.Length && A_Args[1] != "" {
    dataDir := A_Args[1]
} else {
    try dataDir := Storage.Resolve()
    catch
        dataDir := ""
}
Config.Init(dataDir)
Logger.Init(Config.Dir)
OnError(ObjBindMethod(Logger, "Handle"))
Logger.Write("Start " App.Name " " App.Version " (AutoHotkey " A_AhkVersion ")")
Logger.Write("Speicherort: " (Storage.Mode != "" ? Storage.Mode : "Testordner") ", " Config.Dir)
if Storage.Note != ""
    Logger.Write(Storage.Note)
Dpi.Init()
Config.Load()
Autostart.Refresh()

tracker := WindowTracker()
dock := DockGui(tracker)
tray := TrayMenu(dock, tracker)
settings := SettingsGui(dock, tracker)
settings.OnManual := ObjBindMethod(tray, "OpenManual")
tray.Settings := settings
Logger.Write("DPI-Modus: " Dpi.Mode ", Skalierung " Round(dock.S * 100) " Prozent")
OnExit(Cleanup)
; Erster Start oder neuer Nutzer: Einstellungsfenster öffnet sich von selbst, die Leiste läuft angeheftet mit.
if Storage.FirstStart
    settings.Open(true)

Cleanup(reason, code) {
    global dock, tracker
    try dock.Destroy()
    try tracker.Destroy()
    Logger.Write("Ende (" reason ")")
}
