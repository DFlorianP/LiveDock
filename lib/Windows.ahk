; Fensterliste. Findet die Fenster, die auch Alt+Tab zeigen würde, und sortiert sie nach Programm.
; Reihenfolge bleibt stabil: Neue Fenster und Programme kommen ans Ende.
; Die Oberfläche arbeitet nur mit Kopien der Daten, dieses Modul zeichnet nichts.

class WindowTracker {
    __New() {
        this.Items := Map()            ; hwnd -> Eintrag
        this.Order := []               ; hwnd in Reihenfolge des ersten Auftretens
        this.GroupOrder := []          ; Programmschlüssel in Reihenfolge des ersten Auftretens
        this.Session := Map()          ; hwnd -> true, nur bis das Fenster schließt ausgeblendet
        this.Rev := 0                  ; zählt hoch, wenn sich etwas Sichtbares geändert hat
        this.Raw := []
        this.OwnedSeen := Map()        ; zugehörige Fenster mit Titelleiste, die beim letzten Lauf da waren
        this.Seeded := false           ; erst ab dem zweiten Lauf melden, damit bestehende Fenster nicht auffallen
        this.OnAlert := 0              ; Rückruf (Besitzerfenster, Meldungsfenster), setzt die Oberfläche
        this.Own := DllCall("GetCurrentProcessId", "UInt")
        this.Names := Map()            ; Pfad -> Anzeigename
        this.Generic := DllCall("LoadIconW", "Ptr", 0, "Ptr", 32512, "Ptr")
        this.TitleBuf := Buffer(1044, 0)
        this.ClassBuf := Buffer(520, 0)
        this.SkipClass := Map("Shell_TrayWnd", 1, "Shell_SecondaryTrayWnd", 1, "Progman", 1, "WorkerW", 1
            , "tooltips_class32", 1, "Windows.UI.Core.CoreWindow", 1, "XamlExplorerHostIslandWindow", 1)
        this.Cb := CallbackCreate(ObjBindMethod(this, "OnEnum"), , 2)
    }

    Destroy() {
        if this.Cb {
            CallbackFree(this.Cb)
            this.Cb := 0
        }
    }

    OnEnum(hwnd, lParam) {
        if DllCall("IsWindowVisible", "Ptr", hwnd, "Int")
            this.Raw.Push(hwnd)
        return 1
    }

    ; Liest die Fensterliste neu ein. Erhöht Rev, wenn sich etwas geändert hat.
    Refresh() {
        this.Raw := []
        DllCall("EnumWindows", "Ptr", this.Cb, "Ptr", 0)
        seen := Map()
        ownedNow := Map()
        changed := false
        for hwnd in this.Raw {
            info := this.Inspect(hwnd)
            if !info {
                this.CheckOwned(hwnd, ownedNow)
                continue
            }
            seen[hwnd] := true
            it := this.Items.Get(hwnd, 0)
            if it && it.pid != info.pid {
                this.Items.Delete(hwnd)
                it := 0
                changed := true
                this.Prune(seen)
            }
            if !it {
                it := this.Create(hwnd, info)
                this.Items[hwnd] := it
                this.Order.Push(hwnd)
                if !this.HasKey(it.key)
                    this.InsertKey(it.key)
                changed := true
            } else if this.Update(it, info) {
                changed := true
            }
        }
        this.OwnedSeen := ownedNow
        this.Seeded := true
        gone := []
        for hwnd, _ in this.Items {
            if !seen.Has(hwnd)
                gone.Push(hwnd)
        }
        if gone.Length {
            for hwnd in gone {
                this.Items.Delete(hwnd)
                if this.Session.Has(hwnd)
                    this.Session.Delete(hwnd)
            }
            changed := true
        }
        if changed {
            this.Prune(seen)
            this.Rev += 1
        }
    }

    ; Ein sichtbares, zugehöriges Fenster mit Titelleiste (Meldung, Rückfrage, Fehlerdialog) gehört nicht
    ; in die Liste. Taucht es neu auf und der Fokus liegt woanders, ruft die Oberfläche OnAlert auf,
    ; damit die Kachel des Programms Aufmerksamkeit zeigt. Menüs und Tooltips haben keine Titelleiste.
    CheckOwned(hwnd, ownedNow) {
        if !DllCall("GetWindow", "Ptr", hwnd, "UInt", 4, "Ptr")
            return
        style := DllCall("GetWindowLongPtrW", "Ptr", hwnd, "Int", -16, "Ptr")
        if (style & 0xC00000) != 0xC00000
            return
        pid := 0
        DllCall("GetWindowThreadProcessId", "Ptr", hwnd, "UInt*", &pid, "UInt")
        if pid = this.Own
            return
        ownedNow[hwnd] := true
        if !this.Seeded || !this.OnAlert || this.OwnedSeen.Has(hwnd)
            return
        if this.TitleOf(hwnd) = ""
            return
        root := DllCall("GetAncestor", "Ptr", hwnd, "UInt", 3, "Ptr")
        fg := DllCall("GetForegroundWindow", "Ptr")
        if fg = hwnd || (fg && DllCall("GetAncestor", "Ptr", fg, "UInt", 3, "Ptr") = root)
            return
        this.OnAlert.Call(root, hwnd)
    }

    ; Entfernt verschwundene Fenster und leere Programmgruppen aus den Reihenfolgelisten.
    Prune(seen) {
        keep := []
        for hwnd in this.Order {
            if this.Items.Has(hwnd)
                keep.Push(hwnd)
        }
        this.Order := keep
        used := Map()
        for _, it in this.Items
            used[it.key] := true
        gkeep := []
        for key in this.GroupOrder {
            if used.Has(key)
                gkeep.Push(key)
        }
        this.GroupOrder := gkeep
    }

    HasKey(key) {
        for k in this.GroupOrder {
            if k = key
                return true
        }
        return false
    }

    ; Neues Programm in die Gruppenliste einsortieren: Hat es einen gespeicherten Platz, kommt es vor das erste
    ; offene Programm mit größerem gespeicherten Platz, sonst ans Ende.
    InsertKey(key) {
        rank := Config.RankOf(key)
        if rank {
            for i, k in this.GroupOrder {
                r := Config.RankOf(k)
                if r && r > rank {
                    this.GroupOrder.InsertAt(i, key)
                    return
                }
            }
        }
        this.GroupOrder.Push(key)
    }

    SameList(a, b) {
        if a.Length != b.Length
            return false
        for i, v in a {
            if v != b[i]
                return false
        }
        return true
    }

    ; Verschiebt ein Fenster vor oder hinter ein anderes (gilt nur für diese Sitzung).
    MoveWindow(src, dst, after) {
        if src = dst || !this.Items.Has(src) || !this.Items.Has(dst)
            return false
        keep := []
        for h in this.Order {
            if h != src
                keep.Push(h)
        }
        pos := 0
        for i, h in keep {
            if h = dst {
                pos := i
                break
            }
        }
        if !pos
            return false
        keep.InsertAt(after ? pos + 1 : pos, src)
        if this.SameList(keep, this.Order)
            return false
        this.Order := keep
        this.Rev += 1
        return true
    }

    ; Verschiebt ein Programm vor oder hinter ein anderes und gibt die neue Reihenfolge zum Speichern zurück.
    MoveGroup(src, dst, after) {
        if src = dst || !this.HasKey(src) || !this.HasKey(dst)
            return false
        keep := []
        for k in this.GroupOrder {
            if k != src
                keep.Push(k)
        }
        pos := 0
        for i, k in keep {
            if k = dst {
                pos := i
                break
            }
        }
        if !pos
            return false
        keep.InsertAt(after ? pos + 1 : pos, src)
        if this.SameList(keep, this.GroupOrder)
            return false
        this.GroupOrder := keep
        this.Rev += 1
        return true
    }

    ; Prüft ein sichtbares Top-Level-Fenster. Gibt false zurück, wenn es nicht in die Leiste gehört.
    Inspect(hwnd) {
        ex := DllCall("GetWindowLongPtrW", "Ptr", hwnd, "Int", -20, "Ptr")
        appWin := ex & 0x40000
        if (ex & 0x80) && !appWin
            return false
        if !appWin && DllCall("GetWindow", "Ptr", hwnd, "UInt", 4, "Ptr")
            return false
        cloaked := 0
        try DllCall("dwmapi\DwmGetWindowAttribute", "Ptr", hwnd, "UInt", 14, "UInt*", &cloaked, "UInt", 4)
        if cloaked
            return false
        pid := 0
        DllCall("GetWindowThreadProcessId", "Ptr", hwnd, "UInt*", &pid, "UInt")
        if pid = this.Own
            return false
        n := DllCall("GetClassNameW", "Ptr", hwnd, "Ptr", this.ClassBuf, "Int", 256, "Int")
        cls := StrGet(this.ClassBuf, n, "UTF-16")
        if this.SkipClass.Has(cls)
            return false
        title := this.TitleOf(hwnd)
        if title = ""
            return false
        iconic := DllCall("IsIconic", "Ptr", hwnd, "Int") != 0
        w := 0
        h := 0
        if !iconic {
            rc := Buffer(16, 0)
            if !DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rc)
                return false
            w := NumGet(rc, 8, "Int") - NumGet(rc, 0, "Int")
            h := NumGet(rc, 12, "Int") - NumGet(rc, 4, "Int")
            if w < 8 || h < 8
                return false
        }
        return { title: title, pid: pid, iconic: iconic, w: w, h: h }
    }

    TitleOf(hwnd) {
        len := DllCall("GetWindowTextLengthW", "Ptr", hwnd, "Int")
        if len <= 0
            return ""
        if len > 500
            len := 500
        got := DllCall("GetWindowTextW", "Ptr", hwnd, "Ptr", this.TitleBuf, "Int", len + 1, "Int")
        if got <= 0
            return ""
        return Trim(RegExReplace(StrGet(this.TitleBuf, got, "UTF-16"), "[\r\n\t]+", " "))
    }

    AspectOf(info, previous := 1.6) {
        if info.iconic || info.h < 1
            return previous
        return Max(0.4, Min(3.2, info.w / info.h))
    }

    Create(hwnd, info) {
        path := ""
        exe := ""
        this.ProcOf(info.pid, hwnd, &path, &exe)
        key := StrLower(exe)
        name := this.NameOf(path, exe)
        if key = "applicationframehost.exe" {
            key := StrLower("uwp|" info.title)
            name := info.title
        }
        it := { hwnd: hwnd, pid: info.pid, title: info.title, exe: exe, path: path, key: key, name: name
            , min: info.iconic, aspect: this.AspectOf(info), icon: 0, iconTick: 0 }
        this.LoadIcon(it)
        return it
    }

    ; Übernimmt neue Werte. Gibt true zurück, wenn sich etwas Sichtbares geändert hat.
    Update(it, info) {
        changed := false
        if it.title != info.title {
            it.title := info.title
            changed := true
            if SubStr(it.key, 1, 4) = "uwp|" {
                it.key := StrLower("uwp|" info.title)
                it.name := info.title
                if !this.HasKey(it.key)
                    this.InsertKey(it.key)
            }
        }
        if it.min != info.iconic {
            it.min := info.iconic
            changed := true
        }
        a := this.AspectOf(info, it.aspect)
        if Abs(a - it.aspect) > 0.02 {
            it.aspect := a
            changed := true
        }
        if A_TickCount - it.iconTick > (it.icon ? 30000 : 4000) {
            old := it.icon
            this.LoadIcon(it)
            if it.icon != old
                changed := true
        }
        return changed
    }

    LoadIcon(it) {
        it.iconTick := A_TickCount
        h := 0
        for kind in [1, 2, 0] {
            r := 0
            ok := DllCall("SendMessageTimeoutW", "Ptr", it.hwnd, "UInt", 0x7F, "UPtr", kind, "Ptr", 0
                , "UInt", 0x2, "UInt", 80, "UPtr*", &r, "Ptr")
            if ok && r {
                h := r
                break
            }
        }
        if !h
            h := DllCall("GetClassLongPtrW", "Ptr", it.hwnd, "Int", -14, "Ptr")
        if !h
            h := DllCall("GetClassLongPtrW", "Ptr", it.hwnd, "Int", -34, "Ptr")
        it.icon := h ? h : this.Generic
    }

    ProcOf(pid, hwnd, &path, &exe) {
        path := ""
        exe := ""
        h := DllCall("OpenProcess", "UInt", 0x1000, "Int", 0, "UInt", pid, "Ptr")
        if h {
            size := 1040
            buf := Buffer(size * 2, 0)
            if DllCall("QueryFullProcessImageNameW", "Ptr", h, "UInt", 0, "Ptr", buf, "UInt*", &size, "Int")
                path := StrGet(buf, size, "UTF-16")
            DllCall("CloseHandle", "Ptr", h)
        }
        if path != "" {
            SplitPath(path, &exe)
        } else {
            try exe := WinGetProcessName("ahk_id " hwnd)
            if exe = ""
                exe := "unbekannt"
        }
    }

    ; Anzeigename aus der Dateibeschreibung der exe, sonst der Dateiname.
    NameOf(path, exe) {
        if this.Names.Has(path)
            return this.Names[path]
        name := ""
        if path != "" {
            try name := this.FileDescription(path)
        }
        if name = "" {
            base := ""
            SplitPath(exe, , , , &base)
            name := base = "" ? exe : StrUpper(SubStr(base, 1, 1)) SubStr(base, 2)
        }
        this.Names[path] := name
        return name
    }

    FileDescription(path) {
        size := DllCall("version\GetFileVersionInfoSizeW", "Str", path, "UInt*", 0, "UInt")
        if !size
            return ""
        buf := Buffer(size, 0)
        if !DllCall("version\GetFileVersionInfoW", "Str", path, "UInt", 0, "UInt", size, "Ptr", buf, "Int")
            return ""
        p := 0
        len := 0
        if !DllCall("version\VerQueryValueW", "Ptr", buf, "Str", "\VarFileInfo\Translation"
            , "Ptr*", &p, "UInt*", &len, "Int") || len < 4
            return ""
        lang := NumGet(p, 0, "UShort")
        cp := NumGet(p, 2, "UShort")
        sub := Format("\StringFileInfo\{1:04X}{2:04X}\FileDescription", lang, cp)
        q := 0
        qlen := 0
        if DllCall("version\VerQueryValueW", "Ptr", buf, "Str", sub, "Ptr*", &q, "UInt*", &qlen, "Int") && qlen
            return Trim(StrGet(q, "UTF-16"))
        return ""
    }

    IsHidden(it) {
        if Config.Hidden.Has(it.key) || this.Session.Has(it.hwnd)
            return true
        return Config.HiddenWins.Count && Config.HiddenWins.Has(Config.WinRule(it.key, it.title))
    }

    ; Blendet dieses Fenster dauerhaft aus (Programm und Titel müssen übereinstimmen), nicht das ganze Programm.
    HideWindowAlways(hwnd) {
        if !this.Items.Has(hwnd)
            return false
        it := this.Items[hwnd]
        if !Config.HideWin(Config.WinRule(it.key, it.title))
            return false
        this.Rev += 1
        return true
    }

    HideWindow(hwnd) {
        this.Session[hwnd] := true
        this.Rev += 1
    }

    HideProgram(key) {
        Config.Hide(key)
        this.Rev += 1
    }

    VisibleCount() {
        n := 0
        for hwnd in this.Order {
            if !this.IsHidden(this.Items[hwnd])
                n += 1
        }
        return n
    }

    ; Liefert die sichtbaren Fenster als Gruppen. Ohne Gruppierung gibt es eine einzige Gruppe.
    Groups(group := true) {
        out := []
        if !group {
            g := { key: "*", name: "", icon: 0, items: [] }
            for hwnd in this.Order {
                it := this.Items[hwnd]
                if !this.IsHidden(it)
                    g.items.Push(it)
            }
            if g.items.Length
                out.Push(g)
            return out
        }
        byKey := Map()
        for key in this.GroupOrder
            byKey[key] := { key: key, name: "", icon: 0, items: [] }
        for hwnd in this.Order {
            it := this.Items[hwnd]
            if this.IsHidden(it) || !byKey.Has(it.key)
                continue
            g := byKey[it.key]
            if g.name = "" {
                g.name := it.name
                g.icon := it.icon
            }
            g.items.Push(it)
        }
        for key in this.GroupOrder {
            if byKey[key].items.Length
                out.Push(byKey[key])
        }
        return out
    }
}
