; Große Vorschau neben der Leiste, wenn der Mauszeiger auf einer Kachel verweilt.
; Ein eigenes, nie aktiviertes Fenster mit Titel und einem DWM-Vorschaubild des Quellfensters.
; Wiederholte Aufrufe für dieselbe Kachel an derselben Stelle ändern nichts (kein Flackern).

class HoverPreview {
    __New(painter) {
        this.P := painter
        this.G := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000", "LiveDockPreview")
        this.G.BackColor := "141416"
        this.Hwnd := this.G.Hwnd
        this.Thumbs := Thumbnails(this.Hwnd)
        this.Visible := false
        this.Key := ""
        this.PosKey := ""
        this.Cur := 0
        this.S := 1.0
        this.Round := Buffer(4, 0)
        NumPut("Int", 2, this.Round, 0)
        try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", this.Hwnd, "UInt", 33, "Ptr", this.Round, "UInt", 4)
        this.OnPaintFn := this.MsgPaint.Bind(this)
        this.OnEraseFn := this.MsgErase.Bind(this)
        OnMessage(0x000F, this.OnPaintFn)
        OnMessage(0x0014, this.OnEraseFn)
        this.DrawFn := this.Draw.Bind(this)
    }

    Destroy() {
        try OnMessage(0x000F, this.OnPaintFn, 0)
        try OnMessage(0x0014, this.OnEraseFn, 0)
        this.Thumbs.Clear()
        try this.G.Destroy()
    }

    MsgPaint(wParam, lParam, msg, hwnd) {
        if hwnd != this.Hwnd
            return
        try Gdi.Paint(hwnd, this.DrawFn)
        catch as e
            Logger.Write("Vorschau Zeichnen: " e.Message)
        return 0
    }

    MsgErase(wParam, lParam, msg, hwnd) {
        if hwnd = this.Hwnd
            return 1
    }

    ; it: Fenstereintrag. (al, at, ar, ab): Rechteck der Kachel in Bildschirmpixeln. edge: "left", "right", "top" oder "bottom".
    Show(it, al, at, ar, ab, edge, s, large := false) {
        m := Layout.Metrics(s)
        maxW := Round((large ? 480 : 320) * s)
        maxH := Round((large ? 330 : 220) * s)
        f := Layout.Fit(maxW, maxH, it.aspect)
        winW := f.w + 2 * m.pad
        winH := m.pad + m.titleH + m.cp + f.h + m.pad
        area := Dpi.Areas(al + (ar - al) // 2, at + (ab - at) // 2)
        ; Die Vorschau öffnet immer zur Bildschirmmitte hin, weg von der Leiste.
        if edge = "left" {
            x := ar + m.gap
            y := at + (ab - at) // 2 - winH // 2
        } else if edge = "right" {
            x := al - m.gap - winW
            y := at + (ab - at) // 2 - winH // 2
        } else if edge = "bottom" {
            x := al + (ar - al) // 2 - winW // 2
            y := at - m.gap - winH
        } else {
            x := al + (ar - al) // 2 - winW // 2
            y := ab + m.gap
        }
        x := Layout.Clamp(x, area.wl, Max(area.wl, area.wr - winW))
        y := Layout.Clamp(y, area.wt, Max(area.wt, area.wb - winH))
        posKey := x "," y "," winW "," winH
        keyNow := it.hwnd "|" it.title "|" it.min "|" it.icon
        if this.Visible && this.Key = keyNow && this.PosKey = posKey
            return
        this.S := s
        this.Cur := { title: it.title, icon: it.icon, min: it.min, hwnd: it.hwnd, f: f, m: m }
        this.Key := keyNow
        this.PosKey := posKey
        DllCall("SetWindowPos", "Ptr", this.Hwnd, "Ptr", -1, "Int", x, "Int", y, "Int", winW, "Int", winH
            , "UInt", 0x10 | 0x40)
        this.Visible := true
        this.Place()
        DllCall("InvalidateRect", "Ptr", this.Hwnd, "Ptr", 0, "Int", 0)
    }

    Place() {
        c := this.Cur
        if !c
            return
        if c.min {
            this.Thumbs.Clear()
            return
        }
        ox := c.m.pad
        oy := c.m.pad + c.m.titleH + c.m.cp
        this.Thumbs.Sync([{ hwnd: c.hwnd, x: ox, y: oy, w: c.f.w, h: c.f.h }])
    }

    Hide() {
        if !this.Visible
            return
        this.Thumbs.Clear()
        DllCall("ShowWindow", "Ptr", this.Hwnd, "Int", 0)
        this.Visible := false
        this.Key := ""
        this.PosKey := ""
        this.Cur := 0
    }

    Draw(hdc, w, h) {
        p := this.P
        c := this.Cur
        p.Fill(hdc, 0, 0, w, h, "pbg")
        if !c
            return
        m := c.m
        p.RoundStroke(hdc, 0, 0, w, h, m.rad, "edge", p.PenW)
        p.Icon(hdc, c.icon, m.pad, m.pad + (m.titleH - m.icon) // 2, m.icon)
        p.Text(hdc, c.title, m.pad + m.icon + m.gap, m.pad, w - m.pad, m.pad + m.titleH, "bold", "text")
        ay := m.pad + m.titleH + m.cp
        if c.min || !this.Thumbs.Has(c.hwnd) {
            p.RoundFill(hdc, m.pad, ay, m.pad + c.f.w, ay + c.f.h, m.rad, "area")
            sz := m.bigIcon
            p.Icon(hdc, c.icon, m.pad + (c.f.w - sz) // 2, ay + (c.f.h - sz) // 2 - m.gap, sz)
            note := c.min ? "Minimiert" : "Keine Vorschau verfügbar"
            p.Text(hdc, note, m.pad, ay + c.f.h // 2 + sz // 2, m.pad + c.f.w, ay + c.f.h - 2, "small", "muted", 0x8825)
        }
    }
}
