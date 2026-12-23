; Zeichenhilfen auf Basis von GDI. Die Leiste und die Vorschau zeichnen sich selbst.
; Gezeichnet wird in einen Zwischenspeicher und dann in einem Zug ins Fenster kopiert (kein Flackern).
; Alle Koordinaten sind echte Pixel. Rechtecke werden als links, oben, rechts, unten angegeben,
; rechts und unten sind exklusiv.

class Gdi {
    ; Hell oder Dunkel laut Windows (Taskleiste und Startmenü). Fällt auf die App-Einstellung zurück.
    static SystemTheme() {
        key := "HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
        for name in ["SystemUsesLightTheme", "AppsUseLightTheme"] {
            v := ""
            try v := RegRead(key, name)
            if v != ""
                return v = 0 ? "dark" : "light"
        }
        return "dark"
    }

    ; "RRGGBB" -> COLORREF (Windows erwartet BBGGRR)
    static Rgb(hex) {
        v := Integer("0x" hex)
        return ((v & 0xFF) << 16) | (v & 0xFF00) | ((v >> 16) & 0xFF)
    }

    static Font(px, weight := 400, face := "Segoe UI") {
        return DllCall("CreateFontW", "Int", -px, "Int", 0, "Int", 0, "Int", 0, "Int", weight
            , "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 5, "UInt", 0
            , "Str", face, "Ptr")
    }

    static Del(handle) {
        if handle
            DllCall("DeleteObject", "Ptr", handle)
    }

    ; Ruft drawFn(hdc, breite, höhe) auf einem Zwischenspeicher auf und kopiert das Ergebnis ins Fenster.
    ; EndPaint wird in jedem Fall aufgerufen, sonst würde Windows endlos neu zeichnen lassen.
    static Paint(hwnd, drawFn) {
        ps := Buffer(72, 0)
        hdc := DllCall("BeginPaint", "Ptr", hwnd, "Ptr", ps, "Ptr")
        if !hdc
            return
        try {
            rc := Buffer(16, 0)
            DllCall("GetClientRect", "Ptr", hwnd, "Ptr", rc)
            w := NumGet(rc, 8, "Int")
            h := NumGet(rc, 12, "Int")
            if w > 0 && h > 0 {
                mem := DllCall("CreateCompatibleDC", "Ptr", hdc, "Ptr")
                bmp := DllCall("CreateCompatibleBitmap", "Ptr", hdc, "Int", w, "Int", h, "Ptr")
                old := DllCall("SelectObject", "Ptr", mem, "Ptr", bmp, "Ptr")
                try {
                    drawFn(mem, w, h)
                    DllCall("BitBlt", "Ptr", hdc, "Int", 0, "Int", 0, "Int", w, "Int", h
                        , "Ptr", mem, "Int", 0, "Int", 0, "UInt", 0x00CC0020)
                } finally {
                    DllCall("SelectObject", "Ptr", mem, "Ptr", old)
                    DllCall("DeleteObject", "Ptr", bmp)
                    DllCall("DeleteDC", "Ptr", mem)
                }
            }
        } finally {
            DllCall("EndPaint", "Ptr", hwnd, "Ptr", ps)
        }
    }
}

class Painter {
    ; Farben als RRGGBB. Beide Paletten haben dieselben Namen.
    static Palettes := Map(
        "dark", Map("bg", "1C1C1E", "card", "555558", "hover", "616166", "area", "202024", "accent", "2A6FDB", "frame", "A0A0A8"
            , "text", "E8E8EA", "muted", "B4B4BC", "danger", "FF6B6B", "edge", "3A3A40", "scroll", "55555C", "pbg", "141416", "attn", "F59E0B", "attnbg", "5A3F0E"),
        "light", Map("bg", "F2F3F6", "card", "DADCE2", "hover", "C4C9D3", "area", "F7F8FA", "accent", "2A6FDB", "frame", "5A5D66"
            , "text", "1B1B1F", "muted", "5F6470", "danger", "D13438", "edge", "CDD1D9", "scroll", "B3B8C2", "pbg", "F7F8FA", "attn", "E08A00", "attnbg", "FFE7B8"))

    __New() {
        this.Rc := Buffer(16, 0)
        this.Pts := Buffer(24, 0)
        this.Col := Map()
        this.Theme := ""
        this.Br := Map()
        this.Pens := Map()
        this.Fonts := Map()
        this.PenW := 2
        this.NullPen := DllCall("GetStockObject", "Int", 8, "Ptr")
        this.NullBrush := DllCall("GetStockObject", "Int", 5, "Ptr")
        this.SetTheme("dark")
    }

    ; Wechselt die Palette ("dark" oder "light"). Gibt true zurück, wenn sich etwas geändert hat.
    SetTheme(name) {
        if name = this.Theme || !Painter.Palettes.Has(name)
            return false
        this.Theme := name
        this.Col := Map()
        for key, hex in Painter.Palettes[name]
            this.Col[key] := Gdi.Rgb(hex)
        for _, b in this.Br
            Gdi.Del(b)
        for _, p in this.Pens
            Gdi.Del(p)
        this.Br := Map()
        this.Pens := Map()
        return true
    }

    Hex(key) {
        return Painter.Palettes[this.Theme][key]
    }

    ; Schriften und Strichstärke für den Skalierungsfaktor s (1.0 = 100 %) neu anlegen.
    Build(s) {
        for _, f in this.Fonts
            Gdi.Del(f)
        for _, p in this.Pens
            Gdi.Del(p)
        this.Pens := Map()
        this.Fonts := Map("body", Gdi.Font(Round(12 * s)), "bold", Gdi.Font(Round(12 * s), 600)
            , "small", Gdi.Font(Round(11 * s)), "glyph", Gdi.Font(Round(17 * s)))
        this.PenW := Max(1, Round(2 * s))
    }

    Free() {
        for _, f in this.Fonts
            Gdi.Del(f)
        for _, b in this.Br
            Gdi.Del(b)
        for _, p in this.Pens
            Gdi.Del(p)
        this.Fonts := Map()
        this.Br := Map()
        this.Pens := Map()
    }

    Brush(name) {
        if !this.Br.Has(name)
            this.Br[name] := DllCall("CreateSolidBrush", "UInt", this.Col[name], "Ptr")
        return this.Br[name]
    }

    Pen(name, width) {
        key := name "|" width
        if !this.Pens.Has(key)
            this.Pens[key] := DllCall("CreatePen", "Int", 0, "Int", width, "UInt", this.Col[name], "Ptr")
        return this.Pens[key]
    }

    SetRect(l, t, r, b) {
        NumPut("Int", l, this.Rc, 0)
        NumPut("Int", t, this.Rc, 4)
        NumPut("Int", r, this.Rc, 8)
        NumPut("Int", b, this.Rc, 12)
    }

    Fill(hdc, l, t, r, b, name) {
        if r <= l || b <= t
            return
        this.SetRect(l, t, r, b)
        DllCall("FillRect", "Ptr", hdc, "Ptr", this.Rc, "Ptr", this.Brush(name))
    }

    RoundFill(hdc, l, t, r, b, rad, name) {
        if r <= l || b <= t
            return
        oldB := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.Brush(name), "Ptr")
        oldP := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.NullPen, "Ptr")
        DllCall("RoundRect", "Ptr", hdc, "Int", l, "Int", t, "Int", r, "Int", b, "Int", rad * 2, "Int", rad * 2)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldP)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldB)
    }

    ; Umriss innerhalb des Rechtecks (Linie wird um die halbe Stärke nach innen gerückt).
    RoundStroke(hdc, l, t, r, b, rad, name, width) {
        if r <= l || b <= t
            return
        inset := width // 2
        oldB := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.NullBrush, "Ptr")
        oldP := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.Pen(name, width), "Ptr")
        DllCall("RoundRect", "Ptr", hdc, "Int", l + inset, "Int", t + inset, "Int", r - inset, "Int", b - inset
            , "Int", rad * 2, "Int", rad * 2)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldP)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldB)
    }

    ; flags: 0x8824 = einzeilig, senkrecht zentriert, Auslassung am Ende, ohne &-Kürzel
    Text(hdc, str, l, t, r, b, font, color, flags := 0x8824) {
        if r <= l || b <= t || str = ""
            return
        this.SetRect(l, t, r, b)
        old := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.Fonts[font], "Ptr")
        DllCall("SetBkMode", "Ptr", hdc, "Int", 1)
        DllCall("SetTextColor", "Ptr", hdc, "UInt", this.Col[color])
        DllCall("DrawTextW", "Ptr", hdc, "Str", str, "Int", -1, "Ptr", this.Rc, "UInt", flags)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", old)
    }

    Icon(hdc, hIcon, x, y, size) {
        if hIcon
            DllCall("DrawIconEx", "Ptr", hdc, "Int", x, "Int", y, "Ptr", hIcon
                , "Int", size, "Int", size, "UInt", 0, "Ptr", 0, "UInt", 3)
    }

    Triangle(hdc, x1, y1, x2, y2, x3, y3, name) {
        NumPut("Int", x1, this.Pts, 0)
        NumPut("Int", y1, this.Pts, 4)
        NumPut("Int", x2, this.Pts, 8)
        NumPut("Int", y2, this.Pts, 12)
        NumPut("Int", x3, this.Pts, 16)
        NumPut("Int", y3, this.Pts, 20)
        oldB := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.Brush(name), "Ptr")
        oldP := DllCall("SelectObject", "Ptr", hdc, "Ptr", this.NullPen, "Ptr")
        DllCall("Polygon", "Ptr", hdc, "Ptr", this.Pts, "Int", 3)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldP)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldB)
    }
}
