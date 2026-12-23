; Die Leiste selbst. Ein Zeitgeber (alle 50 ms) ist der einzige Schreiber: Er liest Fensterliste,
; Monitor und Mauszeiger, rechnet das Layout neu, setzt die Vorschaubilder und löst das Zeichnen aus.
; Die Nachrichtenfunktionen (Zeichnen, Mausrad, Klick) setzen nur Markierungen oder führen eine
; einzelne Aktion aus. So können Layout, Vorschaubilder und Zeichnen nie gegeneinander laufen.
;
; Zustände: Open = Leiste ist ausgeklappt (angeheftet: immer). Suppressed = Vollbild oder per Tastenkürzel
; versteckt, alles unsichtbar. Typing = Filtern per Tastatur (nur über das Tastenkürzel gestartet).
; Das Tastenkürzel setzt nur eine Markierung, den Rest erledigt der Zeitgeber (ein Schreiber).
; Ziehen (Drag): Maustaste auf einer Kachel oder einem Programmkopf merkt den Start (MsgDown, Maus wird
; festgehalten). Der Zeitgeber erkennt die Bewegung und berechnet das Ziel, das Loslassen (MsgUp) legt nur
; die Aktion ab (PendingDrop). Die Reihenfolge selbst ändert wieder der Zeitgeber.

class DockGui {
    __New(tracker) {
        this.T := tracker
        this.P := Painter()
        this.S := 0.0
        this.Lay := 0
        this.Rect := { x: 0, y: 0, w: 100, h: 100 }
        this.MRect := { x: 0, y: 0, w: 10, h: 10 }
        this.Horizontal := false
        this.Open := false
        this.Suppressed := false
        this.WasPinned := false
        this.MenuOpen := false
        this.Busy := false
        this.Errors := 0
        this.Scroll := 0
        this.HoverKey := ""
        this.HoverZone := ""
        this.HoverSince := 0
        this.LeftSince := 0
        this.Fg := 0
        this.GeoKey := ""
        this.SeenRev := -1
        this.NextSlow := 0
        this.SlowCount := 0
        this.NeedGeom := true
        this.NeedLayout := true
        this.NeedThumbs := true
        this.NeedPaint := true
        this.CurBuf := Buffer(8, 0)
        this.ClsBuf := Buffer(520, 0)
        this.LastSt := -1
        this.FullWhy := ""
        this.FullNow := false
        this.SuppFull := false
        this.ManualHide := false
        this.PendingToggle := false
        this.Attn := Map()             ; Fenster -> Startzeit des Aufmerksamkeitsrufs
        this.AttnSig := ""
        this.AttnQueue := []           ; Rufe aus Nachrichtenfunktionen, der Zeitgeber arbeitet sie ab
        this.Typing := false
        this.Filter := ""
        this.Hook := 0
        this.TypeLast := 0
        this.HotkeyName := ""
        this.Drag := 0                 ; laufendes Ziehen: { kind, id, gkey, sx, sy, active, drop, sig, up }
        this.PendingDrop := 0          ; losgelassenes Ziehen, wartet auf den Zeitgeber

        this.G := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "LiveDock")
        this.G.BackColor := "1C1C1E"
        this.Hwnd := this.G.Hwnd
        this.M := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "LiveDockMarker")
        this.M.BackColor := "2A6FDB"
        this.MHwnd := this.M.Hwnd
        this.Thumbs := Thumbnails(this.Hwnd)
        this.Bar := AppBar(this.Hwnd)
        this.Preview := HoverPreview(this.P)
        this.ApplyTheme()
        this.DrawFn := this.DrawDock.Bind(this)

        this.TaskbarMsg := DllCall("RegisterWindowMessageW", "Str", "TaskbarCreated", "UInt")
        this.Fns := [[0x000F, this.MsgPaint.Bind(this)], [0x0014, this.MsgErase.Bind(this)]
            , [0x020A, this.MsgWheel.Bind(this)], [0x0202, this.MsgUp.Bind(this)]
            , [0x0205, this.MsgRightUp.Bind(this)], [this.Bar.Msg, this.MsgBar.Bind(this)]
            , [this.TaskbarMsg, this.MsgTaskbar.Bind(this)], [0x02E0, this.MsgDpi.Bind(this)]
            , [0x0208, this.MsgMid.Bind(this)], [0x0201, this.MsgDown.Bind(this)]
            , [0x0215, this.MsgCapture.Bind(this)]]
        this.ShellMsg := DllCall("RegisterWindowMessageW", "Str", "SHELLHOOK", "UInt")
        this.Fns.Push([this.ShellMsg, this.MsgShell.Bind(this)])
        for f in this.Fns
            OnMessage(f[1], f[2])
        ; Meldung "Fenster blinkt" (HSHELL_FLASH) kommt über den Shell-Hook, ohne dass die Leiste den Fokus braucht.
        this.HookOk := DllCall("RegisterShellHookWindow", "Ptr", this.Hwnd, "Int")
        this.T.OnAlert := this.Alert.Bind(this)
        this.BindHotkey()

        this.T.Refresh()
        this.ApplyGeometry()
        Logger.Write("Aufmerksamkeitsmeldungen von Windows: " (this.HookOk ? "angemeldet" : "nicht verfügbar"))
        this.PollFn := this.Tick.Bind(this)
        SetTimer(this.PollFn, 50)
    }

    Destroy() {
        try SetTimer(this.PollFn, 0)
        try this.CancelDrag()
        try this.EndTyping(false)
        if this.HotkeyName != ""
            try Hotkey(this.HotkeyName, "Off")
        try DllCall("DeregisterShellHookWindow", "Ptr", this.Hwnd)
        for f in this.Fns
            try OnMessage(f[1], f[2], 0)
        try this.Thumbs.Clear()
        try this.Bar.Remove()
        try this.Preview.Destroy()
        try this.G.Destroy()
        try this.M.Destroy()
        try this.P.Free()
    }

    ; ---------- Zeitgeber ----------

    Tick() {
        if this.Busy
            return
        this.Busy := true
        try {
            this.TickCore()
            this.Errors := 0
        } catch as e {
            this.Errors += 1
            Logger.Write("Zeitgeber: " e.Message " (Zeile " e.Line ", " e.What ")")
            if this.Errors >= 25 {
                SetTimer(this.PollFn, 0)
                Logger.Write("Zeitgeber nach 25 Fehlern in Folge angehalten. Bitte über das Tray-Menü neu laden.")
                try TrayTip("LiveDock wurde angehalten. Details stehen in der Protokolldatei.", App.Name, 3)
            }
        } finally {
            this.Busy := false
        }
    }

    TickCore() {
        now := A_TickCount
        if this.PendingToggle {
            this.PendingToggle := false
            this.ToggleByKey()
        }
        if now >= this.NextSlow {
            this.NextSlow := now + 500
            this.SlowChecks()
        }
        if this.Suppressed
            return
        if this.PendingDrop
            this.ApplyDrop()
        fg := DllCall("GetForegroundWindow", "Ptr")
        if fg != this.Fg {
            this.Fg := fg
            this.NeedPaint := true
        }
        cur := this.Cursor()
        this.AttnTick(now, fg)
        if this.Drag
            this.DragTick(cur, now)
        if this.Typing
            this.TypingTick(now, cur)
        this.PointerLogic(cur, now)
        if this.NeedGeom {
            this.NeedGeom := false
            this.ApplyGeometry()
        }
        if this.Open {
            if this.NeedLayout || this.T.Rev != this.SeenRev {
                this.NeedLayout := false
                this.Relayout()
            }
            if this.NeedThumbs {
                this.NeedThumbs := false
                if this.SyncThumbs()
                    this.NeedPaint := true
            }
            if this.NeedPaint {
                this.NeedPaint := false
                DllCall("InvalidateRect", "Ptr", this.Hwnd, "Ptr", 0, "Int", 0)
            }
        }
    }

    ; Alle 500 ms: Vollbild, Monitoränderung, Fensterliste, Vorschaubilder erneuern, Vordergrund halten.
    SlowChecks() {
        this.ApplyTheme()
        this.UpdateSuppress()
        if this.Suppressed
            return
        if this.Probe().key != this.GeoKey
            this.NeedGeom := true
        this.SlowCount += 1
        if this.Open || Config.Pinned || Mod(this.SlowCount, 4) = 0
            this.T.Refresh()
        if this.Open {
            this.NeedThumbs := true
            this.EnsureTopmost()
        }
    }

    ; Versteckt die Leiste bei Vollbild oder wenn sie per Tastenkürzel eingeklappt wurde (angeheftet),
    ; und holt sie zurück, wenn beides nicht mehr zutrifft.
    UpdateSuppress() {
        full := Config.HideOnFullscreen ? this.IsFullscreen() : false
        this.FullNow := full
        want := full || this.ManualHide
        if want = this.Suppressed
            return
        if want {
            this.SuppFull := full
            Logger.Write(full ? "Vollbild erkannt, Leiste versteckt: " this.FullWhy : "Leiste per Tastenkürzel versteckt")
        } else {
            Logger.Write(this.SuppFull ? "Vollbild beendet, Leiste wieder da" : "Leiste per Tastenkürzel wieder eingeblendet")
        }
        this.Suppress(want)
    }

    ; Vollbild: erstens meldet Windows es selbst (SHQueryUserNotificationState 2, 3 oder 4),
    ; zweitens füllt das aktive Fenster ohne Titelleiste den ganzen Monitor (F11 im Browser,
    ; Videoplayer, Präsentation, Spiel im Fenstermodus ohne Rand). Maximierte Fenster haben eine
    ; Titelleiste und zählen deshalb nicht. Der Grund der Erkennung steht in FullWhy und im Protokoll.
    ; Gewählte Darstellung bestimmen und, falls sie sich geändert hat, Farben und Hintergrund umstellen.
    ApplyTheme() {
        name := Config.Theme = "auto" ? Gdi.SystemTheme() : Config.Theme
        if !this.P.SetTheme(name)
            return
        this.G.BackColor := this.P.Hex("bg")
        this.Preview.G.BackColor := this.P.Hex("pbg")
        this.Preview.Hide()
        this.NeedPaint := true
        DllCall("InvalidateRect", "Ptr", this.Hwnd, "Ptr", 0, "Int", 0)
    }

    IsFullscreen() {
        st := 0
        try DllCall("shell32\SHQueryUserNotificationState", "Int*", &st)
        if st != this.LastSt {
            Logger.Write("Benachrichtigungszustand von Windows: " st)
            this.LastSt := st
        }
        if st = 2 || st = 3 || st = 4 {
            this.FullWhy := "Windows meldet Zustand " st
            return true
        }
        why := this.CoversMonitor()
        if why != "" {
            this.FullWhy := why
            return true
        }
        return false
    }

    CoversMonitor() {
        fg := DllCall("GetForegroundWindow", "Ptr")
        if !fg || DllCall("IsIconic", "Ptr", fg, "Int")
            return ""
        pid := 0
        DllCall("GetWindowThreadProcessId", "Ptr", fg, "UInt*", &pid, "UInt")
        if pid = this.T.Own
            return ""
        n := DllCall("GetClassNameW", "Ptr", fg, "Ptr", this.ClsBuf, "Int", 256, "Int")
        cls := StrGet(this.ClsBuf, n, "UTF-16")
        if this.T.SkipClass.Has(cls)
            return ""
        style := DllCall("GetWindowLongPtrW", "Ptr", fg, "Int", -16, "Ptr")
        if (style & 0xC00000) = 0xC00000
            return ""
        rc := Buffer(16, 0)
        if !DllCall("GetWindowRect", "Ptr", fg, "Ptr", rc)
            return ""
        hMon := DllCall("MonitorFromWindow", "Ptr", fg, "UInt", 2, "Ptr")
        mi := Buffer(40, 0)
        NumPut("UInt", 40, mi, 0)
        if !hMon || !DllCall("GetMonitorInfoW", "Ptr", hMon, "Ptr", mi, "Int")
            return ""
        if NumGet(rc, 0, "Int") <= NumGet(mi, 4, "Int") && NumGet(rc, 4, "Int") <= NumGet(mi, 8, "Int")
            && NumGet(rc, 8, "Int") >= NumGet(mi, 12, "Int") && NumGet(rc, 12, "Int") >= NumGet(mi, 16, "Int")
            return "Fenster '" this.T.TitleOf(fg) "' (" cls ") füllt den Monitor ohne Titelleiste"
        return ""
    }

    Cursor() {
        DllCall("GetCursorPos", "Ptr", this.CurBuf)
        return { x: NumGet(this.CurBuf, 0, "Int"), y: NumGet(this.CurBuf, 4, "Int") }
    }

    InRect(cur, r) {
        return cur.x >= r.x && cur.x < r.x + r.w && cur.y >= r.y && cur.y < r.y + r.h
    }

    ; ---------- Maus: Aufklappen, Einklappen, Hover ----------

    PointerLogic(cur, now) {
        if !this.Open {
            if this.InRect(cur, this.MRect) && !GetKeyState("LButton")
                this.Expand()
            return
        }
        if this.InRect(cur, this.Rect) {
            this.LeftSince := 0
            this.UpdateHover(cur, now)
            return
        }
        this.SetHover("", "", now)
        if Config.Pinned || this.MenuOpen || this.Typing || this.Drag
            return
        if !this.LeftSince
            this.LeftSince := now
        else if now - this.LeftSince >= Config.CollapseDelay
            this.Collapse()
    }

    SetHover(key, zone, now) {
        if key = this.HoverKey && zone = this.HoverZone
            return
        this.HoverKey := key
        this.HoverZone := zone
        this.HoverSince := now
        this.NeedPaint := true
        this.Preview.Hide()
    }

    UpdateHover(cur, now) {
        lay := this.Lay
        if !lay || (this.Drag && this.Drag.active) {
            this.SetHover("", "", now)
            return
        }
        r := this.Rect
        hit := Layout.Hit(lay.items, cur.x - r.x, cur.y - r.y, this.Scroll, this.Horizontal)
        if !hit {
            this.SetHover("", "", now)
            return
        }
        this.SetHover(hit.key, hit.zone, now)
        if hit.it.kind = "tile" && hit.zone = "body" && now - this.HoverSince >= Config.HoverDelay
            this.ShowPreview(hit.it)
    }

    ShowPreview(it) {
        r := this.Rect
        ; Die Vorschau hängt an der Leistenkante, nicht an der Kachel, damit sie die Kante nie überlappt.
        ; Quer zur Leiste gilt das ganze Leistenrechteck, längs der Leiste die Kachel.
        if this.Horizontal {
            l := r.x + it.x - this.Scroll
            rr := l + it.w
            t := r.y
            bb := r.y + r.h
        } else {
            t := r.y + it.y - this.Scroll
            bb := t + it.h
            l := r.x
            rr := r.x + r.w
        }
        this.Preview.Show(it.src, l, t, rr, bb, Config.Edge, this.S, Config.PreviewSize = "large")
    }

    Expand() {
        if this.Open || this.Suppressed
            return
        this.Open := true
        this.LeftSince := 0
        this.T.Refresh()
        DllCall("ShowWindow", "Ptr", this.MHwnd, "Int", 0)
        this.Relayout()
        this.PlaceDock()
        if this.SyncThumbs()
            this.NeedPaint := true
    }

    Collapse() {
        if !this.Open || Config.Pinned
            return
        this.CancelDrag()
        this.Open := false
        this.Preview.Hide()
        this.Thumbs.Clear()
        this.HoverKey := ""
        this.HoverZone := ""
        DllCall("ShowWindow", "Ptr", this.Hwnd, "Int", 0)
        if !this.Suppressed
            this.PlaceMarker()
    }

    Suppress(on) {
        this.Suppressed := on
        if on {
            this.CancelDrag()
            this.EndTyping(false)
            this.Preview.Hide()
            this.Thumbs.Clear()
            DllCall("ShowWindow", "Ptr", this.Hwnd, "Int", 0)
            DllCall("ShowWindow", "Ptr", this.MHwnd, "Int", 0)
            this.Bar.Remove()
        } else {
            this.NeedGeom := true
            if this.Open {
                this.PlaceDock()
                this.NeedLayout := true
                this.NeedThumbs := true
                this.NeedPaint := true
            } else {
                this.PlaceMarker()
            }
        }
    }

    PlaceDock() {
        r := this.Rect
        DllCall("SetWindowPos", "Ptr", this.Hwnd, "Ptr", -1, "Int", r.x, "Int", r.y, "Int", r.w, "Int", r.h
            , "UInt", 0x10 | 0x40)
    }

    PlaceMarker() {
        r := this.MRect
        DllCall("SetWindowPos", "Ptr", this.MHwnd, "Ptr", -1, "Int", r.x, "Int", r.y, "Int", r.w, "Int", r.h
            , "UInt", 0x10 | 0x40)
    }

    ; Hält die Leiste im Vordergrund, falls ein anderes Fenster sie verdeckt.
    EnsureTopmost() {
        if !this.Open || this.Suppressed
            return
        r := this.Rect
        px := r.x + r.w // 2
        py := r.y + r.h // 2
        top := DllCall("WindowFromPoint", "Int64", (py << 32) | (px & 0xFFFFFFFF), "Ptr")
        if !top
            return
        root := DllCall("GetAncestor", "Ptr", top, "UInt", 2, "Ptr")
        if root != this.Hwnd && root != this.Preview.Hwnd
            DllCall("SetWindowPos", "Ptr", this.Hwnd, "Ptr", -1, "Int", 0, "Int", 0, "Int", 0, "Int", 0
                , "UInt", 0x1 | 0x2 | 0x10)
    }

    ; ---------- Geometrie ----------

    ; Liest Monitor und Arbeitsbereich. key ändert sich, wenn die Leiste neu positioniert werden muss.
    ; Bei angeheftet fehlt der Arbeitsbereich im Schlüssel, weil die Leiste ihn selbst verkleinert.
    Probe() {
        n := Config.Monitor
        if n < 1 || n > MonitorGetCount()
            n := MonitorGetPrimary()
        l := 0
        t := 0
        r := 0
        b := 0
        wl := 0
        wt := 0
        wr := 0
        wb := 0
        MonitorGet(n, &l, &t, &r, &b)
        MonitorGetWorkArea(n, &wl, &wt, &wr, &wb)
        s := Dpi.ForRect(l, t, r, b)
        work := Config.Pinned ? "" : wl "," wt "," wr "," wb
        key := n "|" l "," t "," r "," b "|" work "|" Config.Edge "|" Config.Pinned "|" Config.Width "|" Round(s * 100) "|" Config.Compact
        return { key: key, n: n, l: l, t: t, r: r, b: b, wl: wl, wt: wt, wr: wr, wb: wb, s: s }
    }

    ApplyGeometry() {
        pr := this.Probe()
        if pr.s != this.S {
            this.S := pr.s
            this.P.Build(pr.s)
        }
        s := this.S
        edge := Config.Edge
        horizontal := Config.IsHorizontal()
        if Config.Compact
            thick := Round(Config.CompactThickness * s)
        else
            thick := horizontal ? Round(Config.BarThickness(Config.Width) * s) : Round(Config.Width * s)
        if Config.Pinned {
            abe := edge = "left" ? 0 : (edge = "top" ? 1 : (edge = "right" ? 2 : 3))
            rc := this.Bar.Reserve(abe, pr.l, pr.t, pr.r, pr.b, thick)
            rect := { x: rc.l, y: rc.t, w: Max(1, rc.r - rc.l), h: Max(1, rc.b - rc.t) }
        } else {
            if this.Bar.Registered
                this.Bar.Remove()
            if edge = "top"
                rect := { x: pr.wl, y: pr.wt, w: Max(1, pr.wr - pr.wl), h: thick }
            else if edge = "bottom"
                rect := { x: pr.wl, y: pr.wb - thick, w: Max(1, pr.wr - pr.wl), h: thick }
            else if edge = "right"
                rect := { x: pr.wr - thick, y: pr.wt, w: thick, h: Max(1, pr.wb - pr.wt) }
            else
                rect := { x: pr.wl, y: pr.wt, w: thick, h: Max(1, pr.wb - pr.wt) }
        }
        mt := Round(18 * s)
        ml := Round(120 * s)
        if edge = "top"
            mrect := { x: pr.wl + (pr.wr - pr.wl - ml) // 2, y: pr.wt, w: ml, h: mt }
        else if edge = "bottom"
            mrect := { x: pr.wl + (pr.wr - pr.wl - ml) // 2, y: pr.wb - mt, w: ml, h: mt }
        else if edge = "right"
            mrect := { x: pr.wr - mt, y: pr.wt + (pr.wb - pr.wt - ml) // 2, w: mt, h: ml }
        else
            mrect := { x: pr.wl, y: pr.wt + (pr.wb - pr.wt - ml) // 2, w: mt, h: ml }
        this.Rect := rect
        this.MRect := mrect
        this.Horizontal := horizontal
        this.GeoKey := pr.key
        if Config.Pinned && !this.Open {
            this.Open := true
            DllCall("ShowWindow", "Ptr", this.MHwnd, "Int", 0)
        } else if !Config.Pinned && this.WasPinned && this.Open {
            this.Open := false
            this.Preview.Hide()
            this.Thumbs.Clear()
            DllCall("ShowWindow", "Ptr", this.Hwnd, "Int", 0)
        }
        this.WasPinned := Config.Pinned
        if this.Suppressed
            return
        if this.Open {
            this.Relayout()
            this.PlaceDock()
            this.NeedThumbs := true
        } else {
            this.PlaceMarker()
        }
    }

    ; Wird vom Tray-Menü nach jeder Einstellungsänderung aufgerufen.
    Changed() {
        Config.Save()
        this.ManualHide := false
        this.ApplyTheme()
        this.NeedGeom := true
        this.NeedLayout := true
        this.NeedThumbs := true
        this.NeedPaint := true
        this.NextSlow := 0
    }

    ; ---------- Layout ----------

    Relayout() {
        r := this.Rect
        groups := this.FilteredGroups()
        o := { s: this.S, w: r.w, h: r.h, horizontal: this.Horizontal, grouped: Config.GroupApps
            , large: Config.PreviewSize = "large", top: this.Typing ? this.FilterBox() : 0, compact: Config.Compact }
        this.Lay := Layout.Build(groups, o)
        this.SeenRev := this.T.Rev
        this.ClampScroll()
        this.NeedThumbs := true
        this.NeedPaint := true
    }

    ClampScroll() {
        if !this.Lay {
            this.Scroll := 0
            return
        }
        view := this.Horizontal ? this.Rect.w : this.Rect.h
        mx := Max(0, this.Lay.total - view)
        this.Scroll := Layout.Clamp(this.Scroll, 0, mx)
    }

    SyncThumbs() {
        if !this.Open || this.Suppressed || !this.Lay {
            this.Thumbs.Clear()
            return false
        }
        r := this.Rect
        ox := this.Horizontal ? this.Scroll : 0
        oy := this.Horizontal ? 0 : this.Scroll
        places := []
        for it in this.Lay.items {
            if it.kind != "tile" || it.compact || it.src.min || this.Lifted(it)
                continue
            x := it.fx - ox
            y := it.fy - oy
            if x >= r.w || y >= r.h || x + it.fw <= 0 || y + it.fh <= 0
                continue
            places.Push({ hwnd: it.src.hwnd, x: x, y: y, w: it.fw, h: it.fh })
        }
        return this.Thumbs.Sync(places)
    }

    ; ---------- Nachrichten ----------

    SignedLo(v) {
        x := v & 0xFFFF
        return x >= 0x8000 ? x - 0x10000 : x
    }

    SignedHi(v) {
        x := (v >> 16) & 0xFFFF
        return x >= 0x8000 ? x - 0x10000 : x
    }

    MsgPaint(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        try Gdi.Paint(hwnd, this.DrawFn)
        catch as e
            Logger.Write("Zeichnen: " e.Message " (Zeile " e.Line ")")
        return 0
    }

    MsgErase(wParam, lParam, msg, hwnd) {
        if hwnd = this.Hwnd
            return 1
    }

    MsgWheel(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd || !this.Lay || this.Typing
            return
        delta := this.SignedHi(wParam)
        step := Round(this.Lay.m.step * delta / 120)
        old := this.Scroll
        this.Scroll := this.Scroll - step
        this.ClampScroll()
        if this.Scroll != old {
            this.NeedThumbs := true
            this.NeedPaint := true
            this.Preview.Hide()
        }
        return 0
    }

    HitAt(lParam) {
        if !this.Lay
            return false
        return Layout.Hit(this.Lay.items, this.SignedLo(lParam), this.SignedHi(lParam), this.Scroll, this.Horizontal)
    }

    MsgUp(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        d := this.Drag
        if d {
            DllCall("ReleaseCapture")
            this.Drag := 0
            if d.active {
                ; Losgelassen: Ziel am Loslassort neu berechnen. Außerhalb der Leiste gilt es als abgebrochen.
                cx := this.SignedLo(lParam)
                cy := this.SignedHi(lParam)
                drop := false
                if this.Lay && cx >= 0 && cy >= 0 && cx < this.Rect.w && cy < this.Rect.h
                    drop := Layout.DropTarget(this.Lay, d, cx, cy, this.Scroll, this.Horizontal)
                if drop
                    this.PendingDrop := { drag: d, drop: drop }
                this.NeedThumbs := true
                this.NeedPaint := true
                return 0
            }
        }
        hit := this.HitAt(lParam)
        if hit {
            if hit.it.kind = "tile" {
                h := hit.it.src.hwnd
                if GetKeyState("Ctrl")
                    this.CloseWin(h)
                else if hit.zone = "close" && !hit.it.src.min
                    this.MinimizeWin(h)
                else
                    this.ClickTile(h)
            } else if hit.it.src.items.Length {
                this.Activate(hit.it.src.items[1].hwnd)
            }
            this.EndTyping(true)
        }
        return 0
    }

    ; Linke Taste unten auf einer Kachel (nicht auf dem Minimieren-Knopf) oder einem Programmkopf:
    ; mögliches Ziehen. Die Maus wird festgehalten, damit das Loslassen auch außerhalb der Leiste ankommt.
    MsgDown(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd || this.Typing || this.MenuOpen || !this.Lay
            return
        hit := this.HitAt(lParam)
        if !hit
            return
        it := hit.it
        if it.kind = "tile" {
            if hit.zone != "body"
                return
            id := it.src.hwnd
        } else {
            id := it.gkey
        }
        this.Drag := { kind: it.kind, id: id, gkey: it.gkey, sx: this.SignedLo(lParam), sy: this.SignedHi(lParam)
            , active: false, drop: false, sig: "", up: 0 }
        DllCall("SetCapture", "Ptr", this.Hwnd)
    }

    ; Die Maus wurde von einem anderen Fenster übernommen (zum Beispiel ein Menü): Ziehen abbrechen.
    MsgCapture(wParam, lParam, msg, hwnd) {
        if hwnd = this.Hwnd && lParam != this.Hwnd
            this.Drag := 0
    }

    ; Mittelklick auf eine Kachel schließt das Fenster.
    MsgMid(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        hit := this.HitAt(lParam)
        if hit && hit.it.kind = "tile"
            this.CloseWin(hit.it.src.hwnd)
        return 0
    }

    ; Meldung des Shell-Hooks: wParam = Ereignis, lParam = Fenster. 0x8006 = HSHELL_FLASH (Fenster blinkt).
    MsgShell(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        if wParam = 0x8006
            this.AttnQueue.Push([lParam, "Windows meldet Blinken"])
        return 0
    }

    MsgRightUp(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        hit := this.HitAt(lParam)
        if hit
            this.ShowMenu(hit)
        return 0
    }

    MsgBar(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        if wParam = 1
            this.NeedGeom := true
        return 0
    }

    ; WM_DPICHANGED: Größe und Lage rechnet das Programm selbst (Probe, ApplyGeometry). Mit Rückgabe 0
    ; wird verhindert, dass Windows das Fenster auf den vorgeschlagenen Wert umskaliert.
    MsgDpi(wParam, lParam, msg, hwnd) {
        if hwnd = this.Hwnd || hwnd = this.MHwnd || hwnd = this.Preview.Hwnd {
            this.NeedGeom := true
            return 0
        }
    }

    ; Die Taskleiste wurde neu gestartet (zum Beispiel nach einem Explorer-Absturz): Appbar neu anmelden.
    MsgTaskbar(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        this.Bar.Registered := false
        this.NeedGeom := true
        return 0
    }

    ; ---------- Ziehen und Sortieren ----------

    ; Zeitgeber: erkennt den Beginn des Ziehens (ab etwa 8 DIP Bewegung), scrollt am Rand und berechnet das Ziel.
    DragTick(cur, now) {
        d := this.Drag
        if !d || !this.Lay
            return
        r := this.Rect
        cx := cur.x - r.x
        cy := cur.y - r.y
        if !GetKeyState("LButton") {
            ; Sicherheitsnetz: Das Loslassen kommt normalerweise als Nachricht. Bleibt sie aus, wird abgebrochen.
            if !d.up
                d.up := now
            else if now - d.up > 1500
                this.CancelDrag()
            return
        }
        d.up := 0
        if !d.active {
            thr := Round(8 * this.S)
            if Abs(cx - d.sx) < thr && Abs(cy - d.sy) < thr
                return
            d.active := true
            this.Preview.Hide()
            this.SetHover("", "", now)
            this.NeedThumbs := true
            this.NeedPaint := true
        }
        edge := Round(36 * this.S)
        pos := this.Horizontal ? cx : cy
        view := this.Horizontal ? r.w : r.h
        old := this.Scroll
        if pos < edge
            this.Scroll := this.Scroll - Round(14 * this.S)
        else if pos > view - edge
            this.Scroll := this.Scroll + Round(14 * this.S)
        this.ClampScroll()
        if this.Scroll != old {
            this.NeedThumbs := true
            this.NeedPaint := true
        }
        drop := this.InRect(cur, r) ? Layout.DropTarget(this.Lay, d, cx, cy, this.Scroll, this.Horizontal) : false
        sig := drop ? drop.dst "|" (drop.after ? 1 : 0) "|" this.Scroll : "|" this.Scroll
        if sig != d.sig {
            d.sig := sig
            d.drop := drop
            this.NeedPaint := true
        }
    }

    CancelDrag() {
        d := this.Drag
        if !d
            return
        this.Drag := 0
        DllCall("ReleaseCapture")
        if d.active {
            this.NeedThumbs := true
            this.NeedPaint := true
        }
    }

    ; Führt ein losgelassenes Ziehen aus. Programme: Reihenfolge wird gespeichert. Fenster: nur diese Sitzung.
    ApplyDrop() {
        pd := this.PendingDrop
        this.PendingDrop := 0
        d := pd.drag
        drop := pd.drop
        if d.kind = "tile" {
            ok := this.T.MoveWindow(d.id, drop.dst, drop.after)
            if ok
                Logger.Write("Reihenfolge geändert: Fenster verschoben (gilt bis zum Schließen)")
        } else {
            ok := this.T.MoveGroup(d.id, drop.dst, drop.after)
            if ok {
                Config.SetOrder(this.T.GroupOrder)
                Logger.Write("Reihenfolge geändert: Programm '" d.id "' " (drop.after ? "hinter '" : "vor '") drop.dst "' (gespeichert)")
            }
        }
        this.NeedLayout := true
        this.NeedThumbs := true
        this.NeedPaint := true
    }

    ; Ist dieses Element gerade "abgehoben" (wird gezogen)? Bei einem Programmkopf gilt das für die ganze Gruppe.
    Lifted(it) {
        d := this.Drag
        if !d || !d.active
            return false
        if d.kind = "tile"
            return it.kind = "tile" && it.src.hwnd = d.id
        return it.gkey = d.id
    }

    ; ---------- Aktionen ----------

    Activate(hwnd) {
        try {
            if DllCall("IsIconic", "Ptr", hwnd, "Int")
                DllCall("ShowWindow", "Ptr", hwnd, "Int", 9)
            WinActivate("ahk_id " hwnd)
        } catch as e {
            Logger.Write("Fenster konnte nicht aktiviert werden: " e.Message)
        }
        this.NextSlow := 0
        this.NeedPaint := true
    }

    ; Erster Klick holt das Fenster nach vorn. Ein Klick auf das Fenster, das gerade vorn liegt,
    ; legt es hinter alle anderen und gibt den Fokus an das nächste Fenster weiter.
    ClickTile(hwnd) {
        if this.IsFront(hwnd)
            this.SendBack(hwnd)
        else
            this.Activate(hwnd)
    }

    ; Liegt das Fenster vorn? Entweder hat es den Fokus (auch über ein zugehöriges Fenster), oder der Fokus
    ; liegt bei der Leiste selbst (nach dem Klick) und es ist das oberste sichtbare Fenster der Stapelreihenfolge.
    IsFront(hwnd) {
        if DllCall("IsIconic", "Ptr", hwnd, "Int")
            return false
        fg := DllCall("GetForegroundWindow", "Ptr")
        if fg = hwnd
            return true
        if fg {
            root := DllCall("GetAncestor", "Ptr", fg, "UInt", 3, "Ptr")
            if root = hwnd
                return true
            pid := 0
            DllCall("GetWindowThreadProcessId", "Ptr", fg, "UInt*", &pid, "UInt")
            if pid != this.T.Own
                return false
        }
        this.T.Refresh()
        for h in this.T.Raw {
            if !this.T.Items.Has(h)
                continue
            it := this.T.Items[h]
            if it.min || this.T.IsHidden(it)
                continue
            return h = hwnd
        }
        return false
    }

    SendBack(hwnd) {
        this.T.Refresh()
        nxt := this.NextBelow(hwnd)
        DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", 1, "Int", 0, "Int", 0, "Int", 0, "Int", 0
            , "UInt", 0x1 | 0x2 | 0x10)
        if nxt
            this.Activate(nxt)
        this.NextSlow := 0
        this.NeedPaint := true
    }

    ; Nächstes sichtbares, nicht minimiertes und nicht ausgeblendetes Fenster in Stapelreihenfolge.
    NextBelow(hwnd) {
        for h in this.T.Raw {
            if h = hwnd || !this.T.Items.Has(h)
                continue
            it := this.T.Items[h]
            if it.min || this.T.IsHidden(it)
                continue
            return h
        }
        return 0
    }

    CloseWin(hwnd) {
        DllCall("PostMessageW", "Ptr", hwnd, "UInt", 0x10, "Ptr", 0, "Ptr", 0)
        this.NextSlow := 0
    }

    ; Minimiert ohne zu warten (ShowWindowAsync blockiert nicht, wenn das Programm hängt).
    MinimizeWin(hwnd) {
        DllCall("ShowWindowAsync", "Ptr", hwnd, "Int", 6)
        this.NextSlow := 0
        this.NeedPaint := true
    }

    ; ---------- Aufmerksamkeit (blinkende Fenster) ----------

    ; Welche Kachel gehört zu diesem Fenster? Das Fenster selbst, sonst sein Besitzer, sonst ein Fenster desselben Prozesses.
    TileFor(h) {
        if !h || !DllCall("IsWindow", "Ptr", h, "Int")
            return 0
        if this.T.Items.Has(h)
            return h
        root := DllCall("GetAncestor", "Ptr", h, "UInt", 3, "Ptr")
        if root && this.T.Items.Has(root)
            return root
        pid := 0
        DllCall("GetWindowThreadProcessId", "Ptr", h, "UInt*", &pid, "UInt")
        for hw, it in this.T.Items {
            if it.pid = pid
                return hw
        }
        return 0
    }

    Alert(root, dlg) {
        this.AttnQueue.Push([dlg, "neues Meldungsfenster '" this.T.TitleOf(dlg) "'"])
    }

    MarkAttn(h, why) {
        tile := this.TileFor(h)
        if !tile || this.Silenced(tile)
            return
        fg := DllCall("GetForegroundWindow", "Ptr")
        if fg = tile || DllCall("GetAncestor", "Ptr", fg, "UInt", 3, "Ptr") = tile
            return
        if !this.Attn.Has(tile)
            Logger.Write("Aufmerksamkeit: '" this.T.Items[tile].title "' (" why ")")
        this.Attn[tile] := A_TickCount
        this.AttnSig := ""
    }

    ; Blinken aus (für alle) oder Programm stummgeschaltet: die Kachel zeigt keinen Aufmerksamkeitsruf.
    Silenced(tile) {
        if !Config.Blink
            return true
        return this.T.Items.Has(tile) && Config.Muted.Has(this.T.Items[tile].key)
    }

    ToggleBlink() {
        Config.Blink := !Config.Blink
        this.Changed()
    }

    ToggleMute(key) {
        Config.ToggleMute(key)
        this.Changed()
    }

    ToggleCompact() {
        Config.Compact := !Config.Compact
        this.Scroll := 0
        this.Changed()
    }

    ; Räumt erledigte Rufe ab (Fenster bedient oder geschlossen) und löst das Neuzeichnen beim Blinktakt aus.
    AttnTick(now, fg) {
        while this.AttnQueue.Length {
            q := this.AttnQueue.RemoveAt(1)
            this.MarkAttn(q[1], q[2])
        }
        if this.Attn.Count {
            fgRoot := fg ? DllCall("GetAncestor", "Ptr", fg, "UInt", 3, "Ptr") : 0
            gone := []
            for h, _ in this.Attn {
                if h = fg || h = fgRoot || !this.T.Items.Has(h) || this.Silenced(h)
                    gone.Push(h)
            }
            for h in gone
                this.Attn.Delete(h)
        }
        pulsing := false
        steady := 0
        for _, t in this.Attn {
            if now - t < Config.AttnPulseMs
                pulsing := true
            else
                steady += 1
        }
        phase := pulsing ? Mod(now // 500, 2) : -1
        sig := phase "|" steady "|" this.Attn.Count
        if sig = this.AttnSig
            return
        this.AttnSig := sig
        this.NeedPaint := true
        orange := this.Attn.Count && (phase != 0)
        try this.M.BackColor := this.P.Hex(orange ? "attn" : "accent")
    }

    ; Blinktakt: während der ersten Sekunden wechselt die Kachel, danach bleibt sie orange.
    AttnTinted(h) {
        if !this.Attn.Has(h)
            return false
        if A_TickCount - this.Attn[h] >= Config.AttnPulseMs
            return true
        return Mod(A_TickCount // 500, 2) = 1
    }

    ; ---------- Tastenkürzel und Filtern ----------

    ; Nach einer Änderung im Einstellungsfenster: altes Kürzel lösen, neues setzen.
    RebindHotkey() {
        if this.HotkeyName != "" {
            try Hotkey(this.HotkeyName, "Off")
            this.HotkeyName := ""
        }
        this.BindHotkey()
    }

    BindHotkey() {
        hk := Config.Hotkey
        if hk = "" {
            Logger.Write("Tastenkürzel ist abgeschaltet (hotkey=off in der Ini)")
            return
        }
        try {
            Hotkey(hk, (*) => this.PendingToggle := true, "On")
            this.HotkeyName := hk
            Logger.Write("Tastenkürzel zum Ein- und Ausklappen: " Config.HotkeyText())
        } catch as e {
            Logger.Write("Tastenkürzel '" hk "' konnte nicht gesetzt werden: " e.Message)
        }
    }

    ; Wer sichtbar ist, wird eingeklappt (angeheftet: versteckt). Wer eingeklappt ist, klappt auf und
    ; nimmt Tastatureingaben zum Filtern an.
    ToggleByKey() {
        this.CancelDrag()
        if this.FullNow {
            Logger.Write("Tastenkürzel ignoriert: Vollbild aktiv")
            return
        }
        if this.ManualHide {
            this.ManualHide := false
            this.UpdateSuppress()
            this.StartTyping()
            return
        }
        if !this.Open {
            this.Expand()
            this.StartTyping()
            return
        }
        this.EndTyping(false)
        if Config.Pinned {
            this.ManualHide := true
            this.UpdateSuppress()
        } else {
            this.Collapse()
        }
    }

    StartTyping() {
        if this.Typing || this.Suppressed || !this.Open
            return
        this.CancelDrag()
        this.Typing := true
        this.Filter := ""
        this.Scroll := 0
        this.TypeLast := A_TickCount
        ; Ohne Visible werden die Tasten abgefangen und erreichen kein anderes Programm.
        this.Hook := InputHook("L100", "{Esc}{Enter}")
        this.Hook.Start()
        this.Preview.Hide()
        this.NeedLayout := true
        this.NeedPaint := true
    }

    EndTyping(collapse) {
        if !this.Typing
            return
        this.Typing := false
        try this.Hook.Stop()
        this.Hook := 0
        this.Filter := ""
        this.Scroll := 0
        this.NeedLayout := true
        this.NeedPaint := true
        if collapse && !Config.Pinned
            this.Collapse()
    }

    TypingTick(now, cur) {
        ih := this.Hook
        if !ih {
            this.EndTyping(true)
            return
        }
        txt := ih.Input
        if txt != this.Filter {
            this.Filter := txt
            this.TypeLast := now
            this.Scroll := 0
            this.Preview.Hide()
            this.NeedLayout := true
            this.NeedPaint := true
        }
        if !ih.InProgress {
            if ih.EndKey = "Enter"
                this.ActivateFirst()
            this.EndTyping(true)
            return
        }
        if now - this.TypeLast > Config.FilterIdleMs
            || (GetKeyState("LButton") && !this.InRect(cur, this.Rect))
            this.EndTyping(true)
    }

    ; Enter: das erste gefundene Fenster nach vorn holen.
    ActivateFirst() {
        if !this.Lay
            return
        for it in this.Lay.items {
            if it.kind = "tile" {
                this.Activate(it.src.hwnd)
                return
            }
        }
    }

    Matches(it) {
        f := this.Filter
        return InStr(it.title, f) || InStr(it.name, f) || InStr(it.exe, f)
    }

    FilteredGroups() {
        groups := this.T.Groups(Config.GroupApps)
        if !this.Typing || this.Filter = ""
            return groups
        out := []
        for g in groups {
            items := []
            for it in g.items {
                if this.Matches(it)
                    items.Push(it)
            }
            if items.Length
                out.Push({ key: g.key, name: g.name, icon: g.icon, items: items })
        }
        return out
    }

    ; Platz, den das Filterfeld vorn im Inhalt braucht (senkrecht: Höhe, waagerecht: Breite).
    FilterBox() {
        return Round((this.Horizontal ? 150 : 40) * this.S)
    }

    ShowMenu(hit) {
        it := hit.it
        if it.kind = "tile" {
            h := it.src.hwnd
            key := it.src.key
            name := it.src.name
        } else {
            h := it.src.items.Length ? it.src.items[1].hwnd : 0
            key := it.src.key
            name := it.src.name
        }
        label := StrReplace(name, "&", "&&")
        m := Menu()
        if h {
            m.Add("Fenster in den Vordergrund", (*) => this.Activate(h))
            m.Add("Fenster minimieren", (*) => this.MinimizeWin(h))
            m.Add("Fenster schließen", (*) => this.CloseWin(h))
            m.Add()
            m.Add("Dieses Fenster ausblenden (bis es schließt)", (*) => this.T.HideWindow(h))
            m.Add("Dieses Fenster dauerhaft ausblenden (gleicher Titel)", (*) => this.T.HideWindowAlways(h))
        }
        m.Add("Programm dauerhaft ausblenden: " label, (*) => this.T.HideProgram(key))
        m.Add()
        m.Add("Blinken bei Meldungen (alle Programme)", (*) => this.ToggleBlink())
        if Config.Blink
            m.Check("Blinken bei Meldungen (alle Programme)")
        m.Add("Blinken stummschalten: " label, (*) => this.ToggleMute(key))
        if Config.IsMuted(key)
            m.Check("Blinken stummschalten: " label)
        m.Add("Kompaktmodus (nur Symbole)", (*) => this.ToggleCompact())
        if Config.Compact
            m.Check("Kompaktmodus (nur Symbole)")
        this.MenuOpen := true
        try {
            m.Show()
        } finally {
            this.MenuOpen := false
            this.LeftSince := 0
        }
    }

    ; ---------- Zeichnen ----------

    DrawDock(hdc, w, h) {
        p := this.P
        lay := this.Lay
        p.Fill(hdc, 0, 0, w, h, "bg")
        top := 0
        if this.Typing {
            top := this.FilterBox()
            this.DrawFilter(hdc, w, h)
        }
        if !lay || !lay.items.Length {
            msg := this.Typing && this.Filter != "" ? "Keine Treffer" : "Keine Fenster"
            if this.Horizontal
                p.Text(hdc, msg, top, 0, w, h, "body", "muted", 0x8825)
            else
                p.Text(hdc, msg, 0, top, w, h, "body", "muted", 0x8825)
            this.DrawFrame(hdc, w, h)
            return
        }
        ox := this.Horizontal ? this.Scroll : 0
        oy := this.Horizontal ? 0 : this.Scroll
        for it in lay.items {
            if it.x - ox >= w || it.y - oy >= h || it.x - ox + it.w <= 0 || it.y - oy + it.h <= 0
                continue
            if it.kind = "tile"
                this.DrawTile(hdc, it, ox, oy, lay.m)
            else
                this.DrawHeader(hdc, it, ox, oy, lay.m)
        }
        d := this.Drag
        if d && d.active && d.drop {
            mk := d.drop
            p.RoundFill(hdc, mk.x - ox, mk.y - oy, mk.x - ox + mk.w, mk.y - oy + mk.h, Max(1, Min(mk.w, mk.h) // 2), "accent")
        }
        this.DrawScrollbar(hdc, w, h, lay)
        this.DrawFrame(hdc, w, h)
    }

    ; Rahmen rund um die ganze Leiste (hellgrau im dunklen, dunkelgrau im hellen Design). Er wird zuletzt
    ; gezeichnet, damit nichts darüber liegt. Die Randabstände (pad) sind größer als der Rahmen.
    DrawFrame(hdc, w, h) {
        p := this.P
        fw := Max(2, Round(2 * this.S))
        p.Fill(hdc, 0, 0, w, fw, "frame")
        p.Fill(hdc, 0, h - fw, w, h, "frame")
        p.Fill(hdc, 0, 0, fw, h, "frame")
        p.Fill(hdc, w - fw, 0, w, h, "frame")
    }

    DrawFilter(hdc, w, h) {
        p := this.P
        m := Layout.Metrics(this.S)
        if this.Horizontal {
            x2 := m.pad + Round(140 * this.S)
            y1 := m.pad
            y2 := h - m.pad
        } else {
            x2 := w - m.pad
            y1 := m.pad
            y2 := m.pad + Round(30 * this.S)
        }
        p.RoundFill(hdc, m.pad, y1, x2, y2, m.rad, "area")
        p.RoundStroke(hdc, m.pad, y1, x2, y2, m.rad, "accent", p.PenW)
        if this.Filter = ""
            p.Text(hdc, "Tippen zum Filtern", m.pad + m.cp * 2, y1, x2 - m.cp, y2, "body", "muted")
        else
            p.Text(hdc, this.Filter "|", m.pad + m.cp * 2, y1, x2 - m.cp, y2, "bold", "text")
    }

    ; Kompaktmodus: quadratische Kachel mit Symbol. Zustände wie bei der großen Kachel (Hover, Vordergrund, Ruf).
    ; Minimiert: kleiner Strich unten im Akzent.
    DrawCompactTile(hdc, it, ox, oy, m) {
        p := this.P
        src := it.src
        x := it.x - ox
        y := it.y - oy
        hov := this.HoverKey = it.key
        attn := this.Attn.Has(src.hwnd) && src.hwnd != this.Fg
        tint := attn && this.AttnTinted(src.hwnd)
        lift := this.Lifted(it)
        p.RoundFill(hdc, x, y, x + it.w, y + it.h, m.rad, lift ? "area" : (tint ? "attnbg" : (hov ? "hover" : "card")))
        if lift
            p.RoundStroke(hdc, x, y, x + it.w, y + it.h, m.rad, "accent", p.PenW)
        else if attn
            p.RoundStroke(hdc, x, y, x + it.w, y + it.h, m.rad, "attn", p.PenW)
        else if src.hwnd = this.Fg
            p.RoundStroke(hdc, x, y, x + it.w, y + it.h, m.rad, "accent", p.PenW)
        sz := Min(m.bigIcon, it.w)
        p.Icon(hdc, src.icon, x + (it.w - sz) // 2, y + (it.h - sz) // 2, sz)
        if src.min {
            th := Max(2, Round(2 * this.S))
            dw := Max(8, it.w // 3)
            dx := x + (it.w - dw) // 2
            dy := y + it.h - m.cp - th
            p.Fill(hdc, dx, dy, dx + dw, dy + th, "accent")
        }
    }

    DrawTile(hdc, it, ox, oy, m) {
        if it.compact {
            this.DrawCompactTile(hdc, it, ox, oy, m)
            return
        }
        p := this.P
        src := it.src
        x := it.x - ox
        y := it.y - oy
        hov := this.HoverKey = it.key
        attn := this.Attn.Has(src.hwnd) && src.hwnd != this.Fg
        tint := attn && this.AttnTinted(src.hwnd)
        lift := this.Lifted(it)
        p.RoundFill(hdc, x, y, x + it.w, y + it.h, m.rad, lift ? "area" : (tint ? "attnbg" : (hov ? "hover" : "card")))
        if lift
            p.RoundStroke(hdc, x, y, x + it.w, y + it.h, m.rad, "accent", p.PenW)
        else if attn
            p.RoundStroke(hdc, x, y, x + it.w, y + it.h, m.rad, "attn", p.PenW)
        else if src.hwnd = this.Fg
            p.RoundStroke(hdc, x, y, x + it.w, y + it.h, m.rad, "accent", p.PenW)
        p.Icon(hdc, src.icon, it.ix - ox, it.iy - oy, m.icon)
        p.Text(hdc, src.title, it.tx - ox, it.ty - oy, it.tx - ox + it.tw, it.ty - oy + it.th, "body", "text")
        ; Knopf rechts oben (Zone "close" im Layout). Normal: grauer Strich beim Darüberfahren, minimiert das Fenster.
        ; Minimiertes Fenster: immer sichtbarer blauer Rahmen (Symbol für "wiederherstellen"), holt es zurück.
        bx := it.bx - ox
        by := it.by - oy
        on := hov && this.HoverZone = "close"
        th := Max(2, Round(2 * this.S))
        if src.min {
            if on
                p.RoundFill(hdc, bx, by, bx + it.bw, by + it.bh, m.rad - 2, "accent")
            sq := Max(8, it.bw // 2)
            sx := bx + (it.bw - sq) // 2
            sy := by + (it.bh - sq) // 2
            col := on ? "bg" : "accent"
            p.Fill(hdc, sx, sy, sx + sq, sy + th, col)
            p.Fill(hdc, sx, sy + sq - th, sx + sq, sy + sq, col)
            p.Fill(hdc, sx, sy, sx + th, sy + sq, col)
            p.Fill(hdc, sx + sq - th, sy, sx + sq, sy + sq, col)
        } else if hov {
            if on
                p.RoundFill(hdc, bx, by, bx + it.bw, by + it.bh, m.rad - 2, "accent")
            lw := it.bw // 2
            lx := bx + (it.bw - lw) // 2
            ly := by + (it.bh - th) // 2
            p.Fill(hdc, lx, ly, lx + lw, ly + th, on ? "bg" : "muted")
        }
        ax := it.ax - ox
        ay := it.ay - oy
        p.RoundFill(hdc, ax, ay, ax + it.aw, ay + it.ah, m.rad - 2, "area")
        if src.min || !this.Thumbs.Has(src.hwnd) {
            sz := Min(m.bigIcon, it.ah - m.gap)
            p.Icon(hdc, src.icon, ax + (it.aw - sz) // 2, ay + (it.ah - sz) // 2 - (src.min ? m.gap : 0), sz)
            if src.min && it.ah >= m.bigIcon + 2 * m.titleH
                p.Text(hdc, "Minimiert", ax, ay + it.ah // 2 + sz // 2, ax + it.aw, ay + it.ah - 2, "small", "muted", 0x8825)
        }
    }

    DrawHeader(hdc, it, ox, oy, m) {
        p := this.P
        g := it.src
        x := it.x - ox
        y := it.y - oy
        thin := Max(1, Round(this.S))
        if it.horizontal {
            p.RoundFill(hdc, x, y, x + it.w, y + it.h, m.rad, "area")
            p.Icon(hdc, g.icon, x + (it.w - m.bigIcon) // 2, y + m.cp * 2, m.bigIcon)
            p.Text(hdc, g.name, x + m.cp, y + m.cp * 3 + m.bigIcon, x + it.w - m.cp, y + it.h - m.cp, "bold", "text", 0x8811)
            return
        }
        p.Icon(hdc, g.icon, x + m.cp, y + (it.h - m.icon) // 2, m.icon)
        cnt := g.items.Length
        cw := Round(28 * this.S)
        p.Text(hdc, g.name, x + m.cp + m.icon + m.gap, y, x + it.w - cw, y + it.h, "bold", "text")
        p.Text(hdc, String(cnt), x + it.w - cw, y, x + it.w - m.cp, y + it.h, "small", "muted", 0x8826)
        p.Fill(hdc, x, y + it.h - thin, x + it.w, y + it.h, "edge")
    }

    DrawScrollbar(hdc, w, h, lay) {
        view := this.Horizontal ? w : h
        if lay.total <= view
            return
        p := this.P
        m := lay.m
        thumb := Max(Round(24 * this.S), Round(view * view / lay.total))
        track := view - thumb
        mx := lay.total - view
        pos := mx > 0 ? Round(this.Scroll / mx * track) : 0
        if this.Horizontal
            p.RoundFill(hdc, pos, h - m.bar - 2, pos + thumb, h - 2, m.bar // 2, "scroll")
        else
            p.RoundFill(hdc, w - m.bar - 3, pos, w - 3, pos + thumb, m.bar // 2, "scroll")
    }
}
