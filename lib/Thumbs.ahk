; DWM-Vorschaubilder (Live-Miniaturen). Setzt Positionen nur neu, wenn sie sich geändert haben.
; Schlägt die Anmeldung für ein Fenster fehl (zum Beispiel bei höher berechtigten Fenstern),
; wird sie erst nach einigen Sekunden erneut versucht. Die Leiste zeigt dann das Programmsymbol.

class Thumbnails {
    __New(destHwnd) {
        this.Dest := destHwnd
        this.Ids := Map()          ; Quellfenster -> Thumbnail-Handle
        this.Last := Map()         ; Quellfenster -> zuletzt gesetztes Rechteck als Text
        this.Failed := Map()       ; Quellfenster -> Zeitpunkt des letzten Fehlschlags
        this.Props := Buffer(48, 0)
    }

    Has(hwnd) {
        return this.Ids.Has(hwnd)
    }

    ; placements: Liste von { hwnd, x, y, w, h } in Client-Pixeln des Zielfensters.
    ; Gibt true zurück, wenn sich geändert hat, für welche Fenster ein Vorschaubild aktiv ist.
    Sync(placements) {
        changed := false
        wanted := Map()
        for p in placements
            wanted[p.hwnd] := p
        for hwnd, _ in this.Ids.Clone() {
            if !wanted.Has(hwnd) || !DllCall("IsWindow", "Ptr", hwnd, "Int") {
                this.Drop(hwnd)
                changed := true
            }
        }
        for hwnd, p in wanted {
            if !this.Ids.Has(hwnd) {
                if this.Failed.Has(hwnd) && A_TickCount - this.Failed[hwnd] < 4000
                    continue
                if this.Register(hwnd)
                    changed := true
            }
            if this.Ids.Has(hwnd)
                this.Place(hwnd, p)
        }
        return changed
    }

    Register(src) {
        id := 0
        hr := DllCall("dwmapi\DwmRegisterThumbnail", "Ptr", this.Dest, "Ptr", src, "Ptr*", &id, "Int")
        if hr = 0 && id {
            this.Ids[src] := id
            if this.Failed.Has(src)
                this.Failed.Delete(src)
            return true
        }
        this.Failed[src] := A_TickCount
        return false
    }

    Place(src, p) {
        key := p.x "," p.y "," p.w "," p.h
        if this.Last.Get(src, "") = key
            return
        this.Last[src] := key
        props := this.Props
        NumPut("UInt", 0x1 | 0x4 | 0x8, props, 0)       ; Zielrechteck, Deckkraft, sichtbar
        NumPut("Int", p.x, props, 4)
        NumPut("Int", p.y, props, 8)
        NumPut("Int", p.x + p.w, props, 12)
        NumPut("Int", p.y + p.h, props, 16)
        NumPut("UChar", 255, props, 36)
        NumPut("Int", 1, props, 40)
        NumPut("Int", 0, props, 44)
        DllCall("dwmapi\DwmUpdateThumbnailProperties", "Ptr", this.Ids[src], "Ptr", props, "Int")
    }

    Drop(hwnd) {
        if this.Ids.Has(hwnd) {
            try DllCall("dwmapi\DwmUnregisterThumbnail", "Ptr", this.Ids[hwnd], "Int")
            this.Ids.Delete(hwnd)
        }
        if this.Last.Has(hwnd)
            this.Last.Delete(hwnd)
    }

    Clear() {
        for hwnd, _ in this.Ids.Clone()
            this.Drop(hwnd)
    }
}
