; Einstellungsfenster mit Reitern. Die Leiste läuft dabei angeheftet mit und zeigt jede Änderung sofort (Vorschau).
; Gespeichert wird erst mit "Übernehmen". "Abbrechen" und das Schließen des Fensters stellen den alten Stand her.
; Beim ersten Start öffnet sich das Fenster von selbst. Schließt der Nutzer es ohne "Übernehmen", gelten die
; Standardwerte, sie werden im Programmordner gespeichert (Storage legt dort beim ersten Start das Profil an).
; Das Fenster hält nur Zustand und Steuerelemente. Alle Werte stehen in Config, die Leiste folgt über DockGui.Changed.

class SettingsGui {
    __New(dock, tracker) {
        this.D := dock
        this.T := tracker
        this.G := 0
        this.First := false
        this.Snap := 0
        this.Busy := false
        this.LastEdge := ""
        this.LastGroup := ""
        this.LastCompact := false
        this.OnManual := 0        ; wird von LiveDock.ahk gesetzt (Handbuch öffnen)
        this.Store := []          ; Zuordnung der Auswahlzeilen im Reiter Daten zu "portable" und "user"
    }

    IsOpen() {
        return this.G != 0
    }

    ; first = true beim ersten Start. tab = Nummer des Reiters, der oben liegen soll.
    Open(first := false, tab := 1) {
        if this.G {
            try {
                this.Tabs.Value := tab
                this.G.Show()
            }
            return
        }
        this.First := first
        this.Snap := Config.Snapshot()
        this.Busy := true
        this.LastEdge := Config.Edge
        this.LastGroup := Config.GroupApps
        this.LastCompact := Config.Compact
        g := Gui("+AlwaysOnTop -MaximizeBox -MinimizeBox", App.Name " " App.Version " Einstellungen")
        g.SetFont("s10", "Segoe UI")
        g.MarginX := 16
        g.MarginY := 12
        this.G := g
        if first {
            g.Add("Text", "BackgroundTrans w500", "Willkommen bei LiveDock. Die Leiste läuft schon mit und zeigt jede Änderung sofort. Mit Übernehmen bleibt alles so. Schließt du das Fenster anders, gelten die Standardwerte.")
        }
        this.Tabs := g.Add("Tab3", "xm w500 h370", ["Leiste", "Verhalten", "Aussehen", "Daten", "Info"])

        ; ----- Reiter 1: Leiste -----
        this.Tabs.UseTab(1)
        g.Add("Text", "Section BackgroundTrans", "Position der Leiste")
        this.cEdge := g.Add("DropDownList", "w220 Choose" Config.EdgeIndex(), ["Links", "Rechts", "Oben", "Unten"])
        g.Add("Text", "xs BackgroundTrans y+14", "Breite (Pixel bei 100 Prozent Skalierung)")
        this.cWidth := g.Add("Slider", "xs w380 Range" Config.MinWidth "-" Config.MaxWidth " TickInterval40", Config.Width)
        this.cWidthTxt := g.Add("Edit", "ReadOnly Center x+8 yp w56", Config.Width)
        g.Add("Text", "xs BackgroundTrans y+14", "Monitor")
        mons := ["Hauptmonitor"]
        loop MonitorGetCount()
            mons.Push("Monitor " A_Index)
        sel := Config.Monitor <= MonitorGetCount() ? Config.Monitor + 1 : 1
        this.cMon := g.Add("DropDownList", "xs w220 Choose" sel, mons)
        this.cPin := g.Add("Checkbox", "xs y+14" (first || Config.Pinned ? " Checked" : ""), "Angeheftet (Platz am Bildschirmrand reservieren)")

        ; ----- Reiter 2: Verhalten -----
        this.Tabs.UseTab(2)
        this.cGroup := g.Add("Checkbox", "Section" (Config.GroupApps ? " Checked" : ""), "Nach Anwendungen gruppieren")
        this.cFull := g.Add("Checkbox", "xs y+10" (Config.HideOnFullscreen ? " Checked" : ""), "Bei Vollbild ausblenden")
        this.cBlink := g.Add("Checkbox", "xs y+10" (Config.Blink ? " Checked" : ""), "Blinken bei Meldungen (Kachel blinkt orange, alle Programme)")
        this.cAuto := g.Add("Checkbox", "xs y+10" (Autostart.Enabled() ? " Checked" : ""), "Mit Windows starten")
        g.Add("Text", "xs BackgroundTrans y+18", "Tastenkürzel zum Ein-/Ausklappen und Filtern")
        parsed := this.ParseKey(Config.Hotkey)
        this.cModStrg := g.Add("Checkbox", "xs y+8" (parsed.ctrl ? " Checked" : ""), "Strg")
        this.cModAlt := g.Add("Checkbox", "x+10 yp" (parsed.alt ? " Checked" : ""), "Alt")
        this.cModShift := g.Add("Checkbox", "x+10 yp" (parsed.shift ? " Checked" : ""), "Umschalt")
        this.cModWin := g.Add("Checkbox", "x+10 yp" (parsed.win ? " Checked" : ""), "Win")
        keys := []
        loop 26
            keys.Push(Chr(64 + A_Index))
        loop 10
            keys.Push(String(A_Index - 1))
        loop 12
            keys.Push("F" A_Index)
        keys.Push("Space")
        kpos := 1
        for i, k in keys {
            if StrLower(k) = StrLower(parsed.key)
                kpos := i
        }
        if parsed.key != "" && StrLower(keys[kpos]) != StrLower(parsed.key) {
            keys.InsertAt(1, parsed.key)
            kpos := 1
        }
        this.Keys := keys
        this.cKey := g.Add("DropDownList", "xs y+8 w120 Choose" kpos, keys)
        this.cKeyOff := g.Add("Checkbox", "xs y+10" (Config.Hotkey = "" ? " Checked" : ""), "Kein Tastenkürzel")
        g.Add("Text", "xs BackgroundTrans y+6 cGray w440", "Das Kürzel gilt erst nach Übernehmen. Mindestens eine der vier Tasten Strg, Alt, Umschalt oder Win ist nötig, nur F-Tasten dürfen allein stehen.")

        ; ----- Reiter 3: Aussehen -----
        this.Tabs.UseTab(3)
        g.Add("Text", "Section BackgroundTrans", "Darstellung")
        th := Config.Theme = "light" ? 2 : (Config.Theme = "dark" ? 3 : 1)
        this.cTheme := g.Add("DropDownList", "xs w260 Choose" th, ["Automatisch (wie Windows)", "Hell", "Dunkel"])
        g.Add("Text", "xs BackgroundTrans y+14", "Größe der Vorschau beim Darüberfahren")
        this.cSize := g.Add("DropDownList", "xs w260 Choose" (Config.PreviewSize = "large" ? 2 : 1), ["Normal", "Groß"])
        this.cCompact := g.Add("Checkbox", "xs y+18" (Config.Compact ? " Checked" : ""), "Kompaktmodus (nur Symbole, Vorschau beim Darüberfahren)")
        g.Add("Text", "xs BackgroundTrans y+4 cGray w440", "Die Leiste ist dann schmal. Die Breite aus dem Reiter Leiste gilt im Kompaktmodus nicht.")

        ; ----- Reiter 4: Daten -----
        this.Tabs.UseTab(4)
        g.Add("Text", "Section BackgroundTrans", "Speicherort für Einstellungen und Protokoll")
        items := []
        this.Store := []
        if Storage.CanWrite(Storage.ScriptDir()) || Storage.Mode = "portable" {
            items.Push("Im Programmordner")
            this.Store.Push("portable")
        }
        items.Push("Im Benutzerordner")
        this.Store.Push("user")
        pos := 1
        for i, v in this.Store {
            if v = Storage.Mode
                pos := i
        }
        this.cStore := g.Add("DropDownList", "xs w260 Choose" pos, items)
        this.cStorePath := g.Add("Edit", "xs ReadOnly y+6 w440 r3 -VScroll", this.StoreInfo())
        this.cStore.OnEvent("Change", (*) => this.cStorePath.Value := this.StoreInfo())
        g.Add("Text", "xs BackgroundTrans y+14", "Ausgeblendete Programme und Fenster")
        this.cHid := g.Add("Edit", "xs ReadOnly y+4 w300", this.HiddenText())
        this.bUnhide := g.Add("Button", "x+8 yp-4 w180", "Alle wieder einblenden")
        this.bUnhide.OnEvent("Click", (*) => this.DoUnhide())
        g.Add("Text", "xs BackgroundTrans y+14", "Stummgeschaltete Programme (blinken nie)")
        this.cMut := g.Add("Edit", "xs ReadOnly y+4 w300", this.MutedText())
        this.bUnmute := g.Add("Button", "x+8 yp-4 w180", "Alle wieder aktivieren")
        this.bUnmute.OnEvent("Click", (*) => this.DoUnmute())
        this.bOrder := g.Add("Button", "xs y+18 w260", "Gespeicherte Reihenfolge löschen")
        this.bOrder.OnEvent("Click", (*) => this.DoClearOrder())
        this.bData := g.Add("Button", "x+8 yp w180", "Datenordner öffnen")
        this.bData.OnEvent("Click", (*) => this.DoOpenData())

        ; ----- Reiter 5: Info -----
        this.Tabs.UseTab(5)
        g.SetFont("s12 bold", "Segoe UI")
        g.Add("Text", "Section BackgroundTrans", App.Name " " App.Version)
        g.SetFont("s10 norm", "Segoe UI")
        g.Add("Text", "xs BackgroundTrans y+6 w440", App.Description)
        g.Add("Text", "xs BackgroundTrans y+14", "Entwickler: " App.Author)
        g.Add("Text", "xs BackgroundTrans y+4", "GitHub: " App.Github)
        g.Add("Text", "xs BackgroundTrans y+14 cGray", "Einstellungen und Protokoll liegen in:")
        g.Add("Edit", "xs y+2 w440 r3 ReadOnly -VScroll", Config.Dir)
        this.bMan := g.Add("Button", "xs y+14 w180", "Handbuch öffnen")
        this.bMan.OnEvent("Click", (*) => this.DoManual())
        this.Tabs.UseTab()

        this.Tabs.GetPos(&tx, &ty, &tw, &tH)
        by := ty + tH + 12
        ok := g.Add("Button", "x" tx " y" by " w150 Default", "Übernehmen")
        ok.OnEvent("Click", (*) => this.Apply())
        no := g.Add("Button", "x+10 yp w150", "Abbrechen")
        no.OnEvent("Click", (*) => this.Cancel())
        g.OnEvent("Close", (*) => this.Cancel())
        g.OnEvent("Escape", (*) => this.Cancel())

        for c in [this.cEdge, this.cMon, this.cTheme, this.cSize]
            c.OnEvent("Change", (*) => this.Live())
        for c in [this.cGroup, this.cFull, this.cBlink, this.cCompact]
            c.OnEvent("Click", (*) => this.Live())
        this.cWidth.OnEvent("Change", (*) => this.Live())
        this.cWidth.Enabled := !Config.Compact

        this.Tabs.Value := tab
        this.Busy := false
        this.Place()
        ; Die Vorschau läuft immer angeheftet, damit die Leiste offen bleibt.
        Config.NoSave := true
        Config.Pinned := true
        this.D.Changed()
        Logger.Write("Einstellungsfenster geöffnet" (first ? " (erster Start)" : ""))
    }

    ; Das Fenster erscheint in der Mitte des Hauptmonitors, rechts neben der Leiste, falls sie links steht.
    Place() {
        try {
            g := this.G
            g.Show("Hide")
            g.GetPos(, , &w, &h)
            MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
            x := l + (r - l - w) // 2
            y := t + (b - t - h) // 2
            g.Show("x" x " y" y)
        } catch
            this.G.Show()
    }

    ; Liest die Steuerelemente und überträgt alle sofort sichtbaren Werte in Config. Die Leiste folgt.
    Live() {
        if this.Busy || !this.G
            return
        Config.Width := Max(Config.MinWidth, Min(Config.MaxWidth, this.cWidth.Value))
        this.cWidthTxt.Value := Config.Width
        Config.Edge := Config.Edges[Max(1, Min(4, this.cEdge.Value))]
        Config.Monitor := this.cMon.Value - 1
        Config.PreviewSize := this.cSize.Value = 2 ? "large" : "normal"
        Config.GroupApps := this.cGroup.Value ? true : false
        Config.HideOnFullscreen := this.cFull.Value ? true : false
        Config.Blink := this.cBlink.Value ? true : false
        Config.Compact := this.cCompact.Value ? true : false
        this.cWidth.Enabled := !Config.Compact
        Config.Theme := this.cTheme.Value = 2 ? "light" : (this.cTheme.Value = 3 ? "dark" : "auto")
        Config.Pinned := true
        if Config.Edge != this.LastEdge || Config.GroupApps != this.LastGroup || Config.Compact != this.LastCompact {
            this.D.Scroll := 0
            this.LastEdge := Config.Edge
            this.LastGroup := Config.GroupApps
            this.LastCompact := Config.Compact
        }
        this.D.Changed()
    }

    StoreInfo() {
        pick := this.Store.Has(this.cStore.Value) ? this.Store[this.cStore.Value] : "user"
        if pick = "portable"
            return Storage.DataRoot() "\" Storage.Id() "`nEin Profil je Rechner und Benutzer, liegt neben dem Programm."
        return Storage.UserDir() "`nGilt für dein Windows-Konto und folgt dir nicht auf andere Rechner."
    }

    HiddenText() {
        return Config.Hidden.Count " Programme, " Config.HiddenWins.Count " Fenster"
    }

    MutedText() {
        return Config.Muted.Count " Programme"
    }

    DoUnmute() {
        Config.UnmuteAll()
        this.D.Changed()
        this.cMut.Value := this.MutedText()
    }

    DoUnhide() {
        Config.UnhideAll()
        this.T.Rev += 1
        this.D.Changed()
        this.cHid.Value := this.HiddenText()
    }

    DoClearOrder() {
        Config.ClearOrder()
        TrayTip("Die gespeicherte Reihenfolge ist gelöscht. Sie gilt ab dem nächsten Start von LiveDock.", App.Name, 1)
    }

    DoOpenData() {
        try Run('explorer.exe "' Config.Dir '"')
    }

    DoManual() {
        if this.OnManual
            this.OnManual.Call()
    }

    ; Zerlegt ein Kürzel in AHK-Schreibweise ("^!a") in Tasten und Hauptstaste.
    ParseKey(hk) {
        r := { ctrl: false, alt: false, shift: false, win: false, key: "" }
        i := 1
        while i <= StrLen(hk) {
            ch := SubStr(hk, i, 1)
            if ch = "^"
                r.ctrl := true
            else if ch = "!"
                r.alt := true
            else if ch = "+"
                r.shift := true
            else if ch = "#"
                r.win := true
            else if ch = "<" || ch = ">" || ch = "*" || ch = "~" || ch = "$"
                i += 0
            else
                break
            i += 1
        }
        r.key := SubStr(hk, i)
        return r
    }

    ; Baut das Kürzel aus den Steuerelementen. "" = aus, "!" = ungültig (keine Umschalttaste und keine F-Taste).
    BuildKey() {
        if this.cKeyOff.Value
            return ""
        key := this.Keys[this.cKey.Value]
        mods := (this.cModStrg.Value ? "^" : "") (this.cModAlt.Value ? "!" : "") (this.cModShift.Value ? "+" : "") (this.cModWin.Value ? "#" : "")
        if mods = "" && !RegExMatch(key, "i)^F\d{1,2}$")
            return "!"
        return mods (StrLen(key) = 1 ? StrLower(key) : key)
    }

    Apply() {
        if !this.G
            return
        newKey := this.BuildKey()
        if newKey = "!" {
            this.Tabs.Value := 2
            MsgBox("Für das Tastenkürzel brauchst du mindestens eine der Tasten Strg, Alt, Umschalt oder Win. Nur F-Tasten dürfen allein stehen.", App.Name, "Icon!")
            return
        }
        this.Live()
        Config.Pinned := this.cPin.Value ? true : false
        oldKey := this.Snap.Hotkey
        Config.Hotkey := newKey
        want := this.cAuto.Value ? true : false
        pick := this.Store.Has(this.cStore.Value) ? this.Store[this.cStore.Value] : Storage.Mode
        this.Close()
        Config.NoSave := false
        this.D.Changed()
        if Config.Hotkey != oldKey
            this.D.RebindHotkey()
        if want != Autostart.Enabled() {
            try {
                if want
                    Autostart.Enable()
                else
                    Autostart.Disable()
            } catch as e {
                Logger.Write("Autostart ändern fehlgeschlagen: " e.Message)
                MsgBox("Der Autostart konnte nicht geändert werden:`n" e.Message, App.Name, "Iconx")
            }
        }
        Logger.Write("Einstellungen übernommen" (this.First ? " (erster Start)" : ""))
        this.First := false
        Storage.FirstStart := false
        if Storage.Mode != "" && pick != Storage.Mode {
            if Storage.MoveTo(pick)
                Reload()
        }
    }

    ; Verwirft alle Änderungen. Beim ersten Start bleiben damit die Standardwerte, sie werden gespeichert.
    Cancel() {
        if !this.G
            return
        this.Close()
        Config.Restore(this.Snap)
        Config.NoSave := false
        this.D.Changed()
        this.T.Rev += 1
        Logger.Write(this.First ? "Einstellungsfenster geschlossen ohne Übernehmen, Standardwerte gespeichert" : "Einstellungsfenster abgebrochen, alter Stand wiederhergestellt")
        this.First := false
        Storage.FirstStart := false
    }

    Close() {
        g := this.G
        this.G := 0
        if g
            try g.Destroy()
    }
}
