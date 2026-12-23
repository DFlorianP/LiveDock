; Tray-Menü. Jede Änderung geht über DockGui.Changed(), das speichert und die Leiste neu aufbaut.
; Die Einträge werden bei jedem Öffnen neu aufgebaut, damit Häkchen und Listen stimmen.

class TrayMenu {
    __New(dock, tracker) {
        this.D := dock
        this.T := tracker
        this.Settings := 0          ; wird von LiveDock.ahk gesetzt
        this.Main := A_TrayMenu
        A_IconTip := App.Name " " App.Version
        ; Beim Skriptlauf das Symbol aus lib\ setzen. Die kompilierte exe trägt es als Hauptsymbol (SetMainIcon).
        if !A_IsCompiled && FileExist(A_ScriptDir "\lib\favicon.ico") {
            try TraySetIcon(A_ScriptDir "\lib\favicon.ico")
            catch as e
                Logger.Write("Tray-Symbol konnte nicht gesetzt werden: " e.Message)
        }
        this.Main.Delete()
        this.Main.Add("Menü wird geladen", (*) => 0)
        OnMessage(0x404, this.MsgTray.Bind(this))
        this.Build()
    }

    ; Das Menü wird beim Herunterdrücken der Maustaste neu gebaut, bevor es beim Loslassen erscheint.
    ; Rechtsklick öffnet es von selbst (AutoHotkey). Beim Loslassen der linken Taste (0x202) zeigen wir es selbst.
    MsgTray(wParam, lParam, msg, hwnd) {
        if lParam = 0x204 || lParam = 0x201
            this.Build()
        else if lParam = 0x202 {
            this.Main.Show()
            return 0
        }
    }

    Build() {
        m := this.Main
        m.Delete()
        m.Add(App.Name " " App.Version, (*) => 0)
        m.Disable(App.Name " " App.Version)
        hkLabel := "Ein-/Ausklappen und Filtern: " Config.HotkeyText()
        m.Add(hkLabel, (*) => 0)
        m.Disable(hkLabel)
        m.Add()
        m.Add("Einstellungen ...", (*) => this.OpenSettings(1))
        m.Add()
        m.Add("Angeheftet (Platz reservieren)", (*) => this.TogglePinned())
        if Config.Pinned
            m.Check("Angeheftet (Platz reservieren)")
        m.Add("Nach Anwendungen gruppieren", (*) => this.ToggleGroup())
        if Config.GroupApps
            m.Check("Nach Anwendungen gruppieren")
        m.Add("Bei Vollbild ausblenden", (*) => this.ToggleFullscreen())
        if Config.HideOnFullscreen
            m.Check("Bei Vollbild ausblenden")
        m.Add("Mit Windows starten", (*) => this.ToggleAutostart())
        if Autostart.Enabled()
            m.Check("Mit Windows starten")
        m.Add("Blinken bei Meldungen (alle Programme)", (*) => this.D.ToggleBlink())
        if Config.Blink
            m.Check("Blinken bei Meldungen (alle Programme)")
        m.Add("Kompaktmodus (nur Symbole)", (*) => this.D.ToggleCompact())
        if Config.Compact
            m.Check("Kompaktmodus (nur Symbole)")
        m.Add()
        m.Add("Position", this.EdgeMenu())
        m.Add("Breite", this.WidthMenu())
        m.Add("Vorschaugröße", this.SizeMenu())
        m.Add("Monitor", this.MonitorMenu())
        m.Add("Darstellung", this.ThemeMenu())
        m.Add()
        m.Add("Ausgeblendete Programme", this.HiddenMenu())
        m.Add("Stummgeschaltete Programme (Blinken)", this.MutedMenu())
        m.Add("Gespeicherte Reihenfolge löschen", (*) => this.ClearOrder())
        m.Add("Datenordner öffnen", (*) => this.OpenData())
        if Storage.Mode != ""
            m.Add("Speicherort ändern ...", (*) => this.OpenSettings(4))
        m.Add()
        m.Add("Handbuch öffnen", (*) => this.OpenManual())
        m.Add("Neu laden", (*) => Reload())
        m.Add("Beenden", (*) => ExitApp())
    }

    ThemeMenu() {
        t := Menu()
        t.Add("Automatisch (wie Windows)", (*) => this.SetTheme("auto"))
        t.Add("Hell", (*) => this.SetTheme("light"))
        t.Add("Dunkel", (*) => this.SetTheme("dark"))
        t.Check(Config.Theme = "light" ? "Hell" : (Config.Theme = "dark" ? "Dunkel" : "Automatisch (wie Windows)"))
        return t
    }

    EdgeMenu() {
        e := Menu()
        e.Add("Links", (*) => this.SetEdge("left"))
        e.Add("Rechts", (*) => this.SetEdge("right"))
        e.Add("Oben", (*) => this.SetEdge("top"))
        e.Add("Unten", (*) => this.SetEdge("bottom"))
        e.Check(["Links", "Rechts", "Oben", "Unten"][Config.EdgeIndex()])
        return e
    }

    WidthMenu() {
        w := Menu()
        w.Add("Schmaler (-30)", (*) => this.AddWidth(-30))
        w.Add("Breiter (+30)", (*) => this.AddWidth(30))
        w.Add("Standard (220)", (*) => this.SetWidth(220))
        w.Add()
        w.Add("Aktuell: " Config.Width, (*) => 0)
        w.Disable("Aktuell: " Config.Width)
        return w
    }

    SizeMenu() {
        z := Menu()
        z.Add("Normal", (*) => this.SetSize("normal"))
        z.Add("Groß", (*) => this.SetSize("large"))
        z.Check(Config.PreviewSize = "large" ? "Groß" : "Normal")
        return z
    }

    MonitorMenu() {
        mm := Menu()
        mm.Add("Hauptmonitor", (*) => this.SetMonitor(0))
        if Config.Monitor = 0
            mm.Check("Hauptmonitor")
        loop MonitorGetCount() {
            label := "Monitor " A_Index
            mm.Add(label, this.MonitorHandler(A_Index))
            if Config.Monitor = A_Index
                mm.Check(label)
        }
        return mm
    }

    ; Eigene Methode, damit jeder Menüpunkt seine eigene Nummer behält.
    MonitorHandler(n) {
        return (*) => this.SetMonitor(n)
    }

    HiddenMenu() {
        hm := Menu()
        if !Config.Hidden.Count && !Config.HiddenWins.Count {
            hm.Add("Keine", (*) => 0)
            hm.Disable("Keine")
            return hm
        }
        for key, _ in Config.Hidden
            hm.Add(StrReplace(key, "&", "&&"), this.UnhideHandler(key))
        if Config.HiddenWins.Count {
            if Config.Hidden.Count
                hm.Add()
            n := 0
            for rule, _ in Config.HiddenWins {
                n += 1
                hm.Add("Fenster " n ": " StrReplace(SubStr(rule, 1, 70), "&", "&&"), this.UnhideWinHandler(rule))
            }
        }
        hm.Add()
        hm.Add("Alle wieder einblenden", (*) => this.UnhideAll())
        return hm
    }

    ; Liste der stummgeschalteten Programme, ein Klick hebt die Stummschaltung auf.
    MutedMenu() {
        mm := Menu()
        if !Config.Muted.Count {
            mm.Add("Keine", (*) => 0)
            mm.Disable("Keine")
            return mm
        }
        for key, _ in Config.Muted
            mm.Add(StrReplace(key, "&", "&&"), this.UnmuteHandler(key))
        mm.Add()
        mm.Add("Alle wieder aktivieren", (*) => this.UnmuteAll())
        return mm
    }

    UnmuteHandler(key) {
        return (*) => this.Unmute(key)
    }

    Unmute(key) {
        Config.Unmute(key)
        this.D.Changed()
    }

    UnmuteAll() {
        Config.UnmuteAll()
        this.D.Changed()
    }

    UnhideWinHandler(rule) {
        return (*) => this.UnhideWin(rule)
    }

    UnhideWin(rule) {
        Config.UnhideWin(rule)
        this.T.Rev += 1
        this.D.Changed()
    }

    UnhideHandler(key) {
        return (*) => this.Unhide(key)
    }

    ClearOrder() {
        Config.ClearOrder()
        TrayTip("Die gespeicherte Reihenfolge der Programme ist gelöscht. Sie gilt ab dem nächsten Start von LiveDock.", App.Name, 1)
    }

    TogglePinned() {
        Config.Pinned := !Config.Pinned
        this.D.Changed()
    }

    ToggleGroup() {
        Config.GroupApps := !Config.GroupApps
        this.D.Scroll := 0
        this.D.Changed()
    }

    ToggleFullscreen() {
        Config.HideOnFullscreen := !Config.HideOnFullscreen
        this.D.Changed()
    }

    SetEdge(e) {
        Config.Edge := e
        this.D.Scroll := 0
        this.D.Changed()
    }

    AddWidth(delta) {
        this.SetWidth(Config.Width + delta)
    }

    SetWidth(v) {
        Config.Width := Max(Config.MinWidth, Min(Config.MaxWidth, v))
        this.D.Changed()
    }

    SetSize(v) {
        Config.PreviewSize := v
        this.D.Changed()
    }

    SetMonitor(n) {
        Config.Monitor := n
        this.D.Changed()
    }

    Unhide(key) {
        Config.Unhide(key)
        this.T.Rev += 1
        this.D.Changed()
    }

    UnhideAll() {
        Config.UnhideAll()
        this.T.Rev += 1
        this.D.Changed()
    }

    SetTheme(v) {
        Config.Theme := v
        this.D.Changed()
    }

    ToggleAutostart() {
        try {
            if Autostart.Enabled()
                Autostart.Disable()
            else
                Autostart.Enable()
        } catch as e {
            Logger.Write("Autostart ändern fehlgeschlagen: " e.Message)
            MsgBox("Der Autostart konnte nicht geändert werden:`n" e.Message, App.Name, "Iconx")
        }
    }

    ; Das Handbuch ist in die exe eingebettet (FileInstall), beim Skriptlauf wird es aus dem Ordner kopiert.
    ; Es landet im Temp-Ordner und öffnet sich im Standardbrowser.
    OpenManual() {
        target := A_Temp "\LiveDock_Handbuch.html"
        try {
            FileInstall("lib\Handbuch\LiveDock_Handbuch.html", target, 1)
            Run('"' target '"')
        } catch as e {
            Logger.Write("Handbuch konnte nicht geöffnet werden: " e.Message)
            MsgBox("Das Handbuch konnte nicht geöffnet werden:`n" e.Message, App.Name, "Iconx")
        }
    }

    OpenSettings(tab) {
        if this.Settings
            this.Settings.Open(false, tab)
    }

    OpenData() {
        try Run('explorer.exe "' Config.Dir '"')
    }
}
