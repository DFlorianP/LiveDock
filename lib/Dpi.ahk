; Skalierung. AutoHotkey 2.0 startet nur mit System-DPI. Dieses Modul schaltet den Thread auf
; Per-Monitor-DPI um (Doku: DPI Scaling, SetThreadDpiAwarenessContext) und liefert den Skalierungsfaktor
; des Monitors, auf dem die Leiste sitzt. Alle Fenster des Programms werden mit -DPIScale erzeugt
; und rechnen in echten Pixeln.

class Dpi {
    static Mode := "System"

    ; Muss vor dem Erzeugen jedes Fensters aufgerufen werden.
    static Init() {
        for ctx in [-4, -3] {
            prev := 0
            try prev := DllCall("SetThreadDpiAwarenessContext", "Ptr", ctx, "Ptr")
            if prev {
                this.Mode := ctx = -4 ? "PerMonitorV2" : "PerMonitor"
                return
            }
        }
    }

    ; Skalierungsfaktor (1.0 = 100 %) des Monitors, in dem die Mitte des Rechtecks liegt.
    static ForRect(l, t, r, b) {
        x := l + (r - l) // 2
        y := t + (b - t) // 2
        pt := (y << 32) | (x & 0xFFFFFFFF)
        try {
            hMon := DllCall("MonitorFromPoint", "Int64", pt, "UInt", 2, "Ptr")
            if hMon {
                dx := 0
                dy := 0
                hr := DllCall("Shcore\GetDpiForMonitor", "Ptr", hMon, "Int", 0, "UInt*", &dx, "UInt*", &dy, "Int")
                if hr = 0 && dx >= 48
                    return dx / 96
            }
        }
        return A_ScreenDPI / 96
    }

    ; Monitor und Arbeitsbereich (ohne Taskleiste) an einem Punkt. Fällt auf den Hauptmonitor zurück.
    static Areas(x, y) {
        pt := (y << 32) | (x & 0xFFFFFFFF)
        mi := Buffer(40, 0)
        NumPut("UInt", 40, mi, 0)
        hMon := DllCall("MonitorFromPoint", "Int64", pt, "UInt", 1, "Ptr")
        if hMon && DllCall("GetMonitorInfoW", "Ptr", hMon, "Ptr", mi, "Int")
            return { ml: NumGet(mi, 4, "Int"), mt: NumGet(mi, 8, "Int"), mr: NumGet(mi, 12, "Int"), mb: NumGet(mi, 16, "Int")
                , wl: NumGet(mi, 20, "Int"), wt: NumGet(mi, 24, "Int"), wr: NumGet(mi, 28, "Int"), wb: NumGet(mi, 32, "Int")
                , mon: hMon }
        l := 0
        t := 0
        r := 0
        b := 0
        MonitorGetWorkArea(, &l, &t, &r, &b)
        return { ml: l, mt: t, mr: r, mb: b, wl: l, wt: t, wr: r, wb: b, mon: 0 }
    }
}
