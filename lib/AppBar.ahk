; Reservierung des Bildschirmrands bei der Windows-Shell (Appbar), nur 64 Bit.
; Ablauf nach Microsoft: anmelden (ABM_NEW), Position erfragen (ABM_QUERYPOS), das angepasste
; Rechteck übernehmen, Breite bzw. Höhe wieder einsetzen, Position setzen (ABM_SETPOS).
; Das Ergebnis der Abfrage wird übernommen, damit die Leiste Taskleiste und andere Leisten respektiert.

class AppBar {
    __New(hwnd) {
        this.Hwnd := hwnd
        this.Registered := false
        this.Msg := DllCall("RegisterWindowMessageW", "Str", "LiveDockAppBar", "UInt")
        this.Buf := Buffer(48, 0)
    }

    Fill(edge, l, t, r, b) {
        abd := this.Buf
        NumPut("UInt", 48, abd, 0)
        NumPut("Ptr", this.Hwnd, abd, 8)
        NumPut("UInt", this.Msg, abd, 16)
        NumPut("UInt", edge, abd, 20)
        NumPut("Int", l, abd, 24)
        NumPut("Int", t, abd, 28)
        NumPut("Int", r, abd, 32)
        NumPut("Int", b, abd, 36)
        NumPut("Ptr", 0, abd, 40)
    }

    ; edge: 0 = links, 1 = oben, 2 = rechts, 3 = unten (ABE_LEFT, ABE_TOP, ABE_RIGHT, ABE_BOTTOM).
    ; thick = Breite bzw. Höhe der Leiste in Pixeln.
    ; Gibt das von der Shell bewilligte Rechteck zurück.
    Reserve(edge, l, t, r, b, thick) {
        this.Fill(edge, l, t, r, b)
        if !this.Registered {
            DllCall("Shell32\SHAppBarMessage", "UInt", 0, "Ptr", this.Buf, "UPtr")
            this.Registered := true
        }
        DllCall("Shell32\SHAppBarMessage", "UInt", 2, "Ptr", this.Buf, "UPtr")
        ql := NumGet(this.Buf, 24, "Int")
        qt := NumGet(this.Buf, 28, "Int")
        qr := NumGet(this.Buf, 32, "Int")
        qb := NumGet(this.Buf, 36, "Int")
        if edge = 0
            qr := ql + thick
        else if edge = 1
            qb := qt + thick
        else if edge = 2
            ql := qr - thick
        else
            qt := qb - thick
        this.Fill(edge, ql, qt, qr, qb)
        DllCall("Shell32\SHAppBarMessage", "UInt", 3, "Ptr", this.Buf, "UPtr")
        return { l: ql, t: qt, r: qr, b: qb }
    }

    Remove() {
        if !this.Registered
            return
        this.Fill(0, 0, 0, 0, 0)
        DllCall("Shell32\SHAppBarMessage", "UInt", 1, "Ptr", this.Buf, "UPtr")
        this.Registered := false
    }
}
