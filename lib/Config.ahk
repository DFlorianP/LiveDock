; Einstellungen (LiveDock.ini). Der Ordner kommt aus Storage (Benutzerordner oder Programmordner).
; Jeder gelesene Wert wird geprüft. Ein kaputter Wert führt zum Standardwert, nie zum Absturz.
; Breite und Größen sind in DIP angegeben (Pixel bei 100 % Skalierung) und werden pro Monitor umgerechnet.

class Config {
    static Dir := ""
    static Path := ""
    static Width := 220
    static Edge := "left"
    static Edges := ["left", "right", "top", "bottom"]
    static Pinned := false
    static Monitor := 0                 ; 0 = Hauptmonitor, sonst Nummer wie bei MonitorGet
    static PreviewSize := "normal"      ; "normal" | "large"
    static GroupApps := true
    static HideOnFullscreen := true
    static Theme := "auto"              ; "auto" (folgt Windows) | "light" | "dark"
    static Hotkey := "^!a"              ; Tastenkürzel zum Ein- und Ausklappen, AHK-Schreibweise, "" = aus
    static Blink := true                ; Kachel blinkt, wenn ein Programm Aufmerksamkeit verlangt (aus = nie, für alle)
    static Compact := false             ; Kompaktmodus: nur Symbole, Vorschau beim Darüberfahren
    static Muted := Map()               ; stummgeschaltete Programme (Schlüssel, kleingeschrieben) -> true, blinken nie
    static Hidden := Map()              ; Programmschlüssel (kleingeschrieben) -> true
    static HiddenWins := Map()          ; Fensterregeln "<programmschlüssel> :: <titel>" (klein) -> true
    static Order := []                  ; gespeicherte Reihenfolge der Programme (Schlüssel, kleingeschrieben)
    static MaxOrder := 200
    static NoSave := false              ; solange das Einstellungsfenster offen ist, wird nichts gespeichert (Vorschau)

    static CompactThickness := 68       ; Dicke der Leiste im Kompaktmodus in DIP (Kachel 48 plus Ränder)
    static MinWidth := 80
    static MaxWidth := 520
    static CollapseDelay := 450         ; ms bis zum Einklappen
    static HoverDelay := 250            ; ms bis die Vorschau erscheint
    static AttnPulseMs := 6000          ; so lange blinkt eine Kachel, danach bleibt sie orange
    static FilterIdleMs := 12000        ; Filtern endet nach so langer Pause ohne Tastendruck

    static Init(dir := "") {
        this.Dir := dir != "" ? dir : A_AppData "\LiveDock"
        try DirCreate(this.Dir)
        this.Path := this.Dir "\LiveDock.ini"
    }

    ; Höhe der Leiste am oberen Rand in DIP. Ab Breite 186 wie bisher 70 Prozent der Breite. Darunter sinkt sie
    ; langsam bis 110 (kleinste Höhe, die Titelzeile, Vorschau und Ränder noch fassen), damit auch dort jeder
    ; Klick auf "Schmaler" etwas bewirkt.
    static BarThickness(width) {
        t := width >= 186 ? width * 0.7 : 110 + (width - this.MinWidth) * 20 / (186 - this.MinWidth)
        return Max(110, Min(240, t))
    }

    ; Nur die vier gültigen Kanten sind erlaubt, alles andere fällt auf links zurück.
    static NormEdge(v) {
        v := StrLower(Trim(v))
        for e in this.Edges {
            if e = v
                return e
        }
        return "left"
    }

    ; Oben und unten sind waagerechte Leisten, links und rechts senkrechte.
    static IsHorizontal() {
        return this.Edge = "top" || this.Edge = "bottom"
    }

    static EdgeIndex() {
        for i, e in this.Edges {
            if e = this.Edge
                return i
        }
        return 1
    }

    static ReadStr(file, section, key, default) {
        try return IniRead(file, section, key, default)
        return default
    }

    static ReadInt(file, section, key, default, lo, hi) {
        v := Trim(this.ReadStr(file, section, key, default))
        if !IsInteger(v)
            return default
        return Max(lo, Min(hi, Integer(v)))
    }

    static Load() {
        if this.Dir = ""
            this.Init()
        src := this.Path
        migrate := false
        if !FileExist(src) {
            old := A_ScriptDir "\LiveDock.ini"
            if FileExist(old) {
                src := old
                migrate := true
            }
        }
        if !FileExist(src)
            return
        this.Width := this.ReadInt(src, "dock", "width", this.Width, this.MinWidth, this.MaxWidth)
        this.Edge := this.NormEdge(this.ReadStr(src, "dock", "edge", "left"))
        this.Pinned := this.ReadStr(src, "dock", "pinned", "0") = "1"
        this.Monitor := this.ReadInt(src, "dock", "monitor", 0, 0, 64)
        this.PreviewSize := this.ReadStr(src, "dock", "preview", "normal") = "large" ? "large" : "normal"
        this.GroupApps := this.ReadStr(src, "dock", "group", "1") != "0"
        this.HideOnFullscreen := this.ReadStr(src, "dock", "hideFullscreen", "1") != "0"
        this.Blink := this.ReadStr(src, "dock", "blink", "1") != "0"
        this.Compact := this.ReadStr(src, "dock", "compact", "0") = "1"
        th := StrLower(this.ReadStr(src, "dock", "theme", "auto"))
        this.Theme := (th = "light" || th = "dark") ? th : "auto"
        hk := Trim(this.ReadStr(src, "dock", "hotkey", "^!a"))
        this.Hotkey := (StrLower(hk) = "off" || StrLower(hk) = "aus") ? "" : (hk = "" ? "^!a" : hk)
        if !migrate {
            count := this.ReadInt(src, "hidden", "count", 0, 0, 500)
            this.Hidden := Map()
            loop count {
                v := Trim(this.ReadStr(src, "hidden", "a" A_Index, ""))
                if v != ""
                    this.Hidden[StrLower(v)] := true
            }
            mcount := this.ReadInt(src, "muted", "count", 0, 0, 500)
            this.Muted := Map()
            loop mcount {
                v := Trim(this.ReadStr(src, "muted", "a" A_Index, ""))
                if v != ""
                    this.Muted[StrLower(v)] := true
            }
            wcount := this.ReadInt(src, "hiddenwin", "count", 0, 0, this.MaxOrder)
            this.HiddenWins := Map()
            loop wcount {
                v := Trim(this.Unesc(Trim(this.ReadStr(src, "hiddenwin", "a" A_Index, ""))))
                if v != ""
                    this.HiddenWins[v] := true
            }
            ocount := this.ReadInt(src, "order", "count", 0, 0, this.MaxOrder)
            this.Order := []
            seen := Map()
            loop ocount {
                v := StrLower(Trim(this.ReadStr(src, "order", "a" A_Index, "")))
                if v != "" && !seen.Has(v) {
                    seen[v] := true
                    this.Order.Push(v)
                }
            }
        }
        if migrate {
            Logger.Write("Alte Einstellungen neben dem Skript übernommen (ohne Ausblendungsliste).")
            this.Save()
        }
    }

    static Save() {
        if this.NoSave
            return
        try {
            IniWrite(this.Width, this.Path, "dock", "width")
            IniWrite(this.Edge, this.Path, "dock", "edge")
            IniWrite(this.Pinned ? "1" : "0", this.Path, "dock", "pinned")
            IniWrite(this.Monitor, this.Path, "dock", "monitor")
            IniWrite(this.PreviewSize, this.Path, "dock", "preview")
            IniWrite(this.GroupApps ? "1" : "0", this.Path, "dock", "group")
            IniWrite(this.HideOnFullscreen ? "1" : "0", this.Path, "dock", "hideFullscreen")
            IniWrite(this.Blink ? "1" : "0", this.Path, "dock", "blink")
            IniWrite(this.Compact ? "1" : "0", this.Path, "dock", "compact")
            IniWrite(this.Theme, this.Path, "dock", "theme")
            IniWrite(this.Hotkey = "" ? "off" : this.Hotkey, this.Path, "dock", "hotkey")
            try IniDelete(this.Path, "hidden")
            IniWrite(this.Hidden.Count, this.Path, "hidden", "count")
            i := 0
            for key, _ in this.Hidden {
                i += 1
                IniWrite(key, this.Path, "hidden", "a" i)
            }
            try IniDelete(this.Path, "muted")
            IniWrite(this.Muted.Count, this.Path, "muted", "count")
            i := 0
            for key, _ in this.Muted {
                i += 1
                IniWrite(key, this.Path, "muted", "a" i)
            }
            try IniDelete(this.Path, "hiddenwin")
            IniWrite(this.HiddenWins.Count, this.Path, "hiddenwin", "count")
            i := 0
            for rule, _ in this.HiddenWins {
                i += 1
                IniWrite(this.Esc(rule), this.Path, "hiddenwin", "a" i)
            }
            try IniDelete(this.Path, "order")
            IniWrite(this.Order.Length, this.Path, "order", "count")
            for i, key in this.Order
                IniWrite(key, this.Path, "order", "a" i)
        } catch as e {
            Logger.Write("Einstellungen konnten nicht gespeichert werden: " e.Message)
        }
    }

    ; Stand der Einstellungen sichern und wiederherstellen (Einstellungsfenster: Vorschau, Abbrechen).
    static Snapshot() {
        s := { Width: this.Width, Edge: this.Edge, Pinned: this.Pinned, Monitor: this.Monitor
            , PreviewSize: this.PreviewSize, GroupApps: this.GroupApps, HideOnFullscreen: this.HideOnFullscreen
            , Theme: this.Theme, Hotkey: this.Hotkey, Blink: this.Blink, Compact: this.Compact
            , Muted: Map(), Hidden: Map(), HiddenWins: Map(), Order: [] }
        for k, v in this.Muted
            s.Muted[k] := v
        for k, v in this.Hidden
            s.Hidden[k] := v
        for k, v in this.HiddenWins
            s.HiddenWins[k] := v
        for v in this.Order
            s.Order.Push(v)
        return s
    }

    static Restore(s) {
        this.Width := s.Width
        this.Edge := s.Edge
        this.Pinned := s.Pinned
        this.Monitor := s.Monitor
        this.PreviewSize := s.PreviewSize
        this.GroupApps := s.GroupApps
        this.HideOnFullscreen := s.HideOnFullscreen
        this.Theme := s.Theme
        this.Hotkey := s.Hotkey
        this.Blink := s.Blink
        this.Compact := s.Compact
        this.Muted := Map()
        for k, v in s.Muted
            this.Muted[k] := v
        this.Hidden := Map()
        for k, v in s.Hidden
            this.Hidden[k] := v
        this.HiddenWins := Map()
        for k, v in s.HiddenWins
            this.HiddenWins[k] := v
        this.Order := []
        for v in s.Order
            this.Order.Push(v)
    }

    ; Lesbare Form des Kürzels, zum Beispiel "^!a" -> "Strg+Alt+A".
    static HotkeyText() {
        hk := this.Hotkey
        if hk = ""
            return "aus"
        out := ""
        i := 1
        while i <= StrLen(hk) {
            ch := SubStr(hk, i, 1)
            if ch = "^"
                out .= "Strg+"
            else if ch = "!"
                out .= "Alt+"
            else if ch = "+"
                out .= "Umschalt+"
            else if ch = "#"
                out .= "Win+"
            else if ch = "<" || ch = ">" || ch = "*" || ch = "~" || ch = "$"
                out .= ""
            else
                break
            i += 1
        }
        key := SubStr(hk, i)
        return out (StrLen(key) = 1 ? StrUpper(key) : key)
    }

    ; Platz des Programms in der gespeicherten Reihenfolge (1 = ganz vorn), 0 = nicht gespeichert.
    static RankOf(key) {
        for i, k in this.Order {
            if k = key
                return i
        }
        return 0
    }

    ; Verbindet die gespeicherte Reihenfolge mit der aktuellen Reihenfolge der offenen Programme.
    ; Programme, die gerade nicht laufen, behalten ihren Platz hinter dem Programm, nach dem sie bisher kamen.
    static MergeOrder(saved, open) {
        openSet := Map()
        for k in open
            openSet[k] := true
        after := Map()
        last := ""
        done := Map()
        for k in saved {
            if done.Has(k)
                continue
            done[k] := true
            if openSet.Has(k) {
                last := k
                continue
            }
            if !after.Has(last)
                after[last] := []
            after[last].Push(k)
        }
        out := []
        if after.Has("")
            for k in after[""]
                out.Push(k)
        for k in open {
            out.Push(k)
            if after.Has(k)
                for a in after[k]
                    out.Push(a)
        }
        while out.Length > this.MaxOrder
            out.Pop()
        return out
    }

    static SetOrder(open) {
        this.Order := this.MergeOrder(this.Order, open)
        this.Save()
    }

    static ClearOrder() {
        this.Order := []
        this.Save()
    }

    ; Stummschaltung: Programme in dieser Liste blinken nie (der Schlüssel ist derselbe wie beim Ausblenden).
    static IsMuted(key) {
        return this.Muted.Has(StrLower(key))
    }

    static ToggleMute(key) {
        k := StrLower(key)
        if this.Muted.Has(k)
            this.Muted.Delete(k)
        else if this.Muted.Count < 500
            this.Muted[k] := true
        this.Save()
    }

    static Unmute(key) {
        if this.Muted.Has(key)
            this.Muted.Delete(key)
        this.Save()
    }

    static UnmuteAll() {
        this.Muted := Map()
        this.Save()
    }

    static Hide(key) {
        this.Hidden[StrLower(key)] := true
        this.Save()
    }

    static Unhide(key) {
        if this.Hidden.Has(key)
            this.Hidden.Delete(key)
        this.Save()
    }

    static UnhideAll() {
        this.Hidden := Map()
        this.HiddenWins := Map()
        this.Save()
    }

    ; Regel für ein einzelnes Fenster: Programm und Titel (ohne Beachtung der Groß- und Kleinschreibung).
    static WinRule(key, title) {
        return StrLower(key) " :: " Trim(StrLower(title))
    }

    static HideWin(rule) {
        if this.HiddenWins.Has(rule)
            return true
        if this.HiddenWins.Count >= this.MaxOrder
            return false
        this.HiddenWins[rule] := true
        this.Save()
        return true
    }

    static UnhideWin(rule) {
        if this.HiddenWins.Has(rule)
            this.HiddenWins.Delete(rule)
        this.Save()
    }

    ; Die Ini ist eine ANSI-Datei. Damit beliebige Fenstertitel (Sonderzeichen, Emoji) unversehrt bleiben,
    ; werden alle Zeichen außer einfachem ASCII als %XX der UTF-8-Bytes gespeichert.
    static Esc(s) {
        n := StrPut(s, "UTF-8") - 1
        if n <= 0
            return ""
        buf := Buffer(n + 1, 0)
        StrPut(s, buf, "UTF-8")
        out := ""
        loop n {
            b := NumGet(buf, A_Index - 1, "UChar")
            out .= (b >= 32 && b < 127 && b != 37 && b != 59 && b != 34) ? Chr(b) : Format("%{:02X}", b)
        }
        return out
    }

    static Unesc(s) {
        if !InStr(s, "%")
            return s
        len := StrLen(s)
        buf := Buffer(len * 4 + 4, 0)
        n := 0
        i := 1
        while i <= len {
            c := SubStr(s, i, 1)
            if c = "%" && i + 2 <= len && RegExMatch(SubStr(s, i + 1, 2), "^[0-9A-Fa-f]{2}$") {
                NumPut("UChar", Integer("0x" SubStr(s, i + 1, 2)), buf, n)
                n += 1
                i += 3
            } else {
                n += StrPut(c, buf.Ptr + n, 4, "UTF-8") - 1
                i += 1
            }
        }
        return StrGet(buf, n, "UTF-8")
    }
}
