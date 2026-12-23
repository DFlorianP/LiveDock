; Anordnung der Kacheln. Reine Rechnung, kein Zeichnen, keine Fensterzugriffe (gut testbar).
; Alle Werte sind echte Pixel. Maße in DIP werden mit dem Skalierungsfaktor s multipliziert.
; Die Koordinaten gelten im Inhalt (ohne Scroll-Versatz). Scroll wird erst beim Zeichnen
; und bei der Trefferprüfung abgezogen.

class Layout {
    static Metrics(s) {
        return { pad: Round(10 * s), gap: Round(6 * s), hdrH: Round(30 * s), titleH: Round(22 * s)
            , cp: Round(6 * s), grp: Round(8 * s), minTH: Round(44 * s), maxTH: Round(140 * s)
            , minTW: Round(70 * s), maxTW: Round(320 * s), hdrW: Round(96 * s), rad: Round(8 * s)
            , icon: Round(18 * s), bigIcon: Round(32 * s), step: Round(60 * s), bar: Round(6 * s) }
    }

    static Clamp(v, lo, hi) {
        return v < lo ? lo : (v > hi ? hi : v)
    }

    ; o: { s, w, h, horizontal, grouped, large }, w und h sind die Größe des Zeichenbereichs in Pixeln.
    ; Rückgabe: { items, total } mit total = Ausdehnung des Inhalts entlang der Scrollrichtung.
    static Build(groups, o) {
        m := Layout.Metrics(o.s)
        items := []
        factor := o.large ? 1.35 : 1.0
        m.top := o.HasProp("top") ? o.top : 0
        compact := o.HasProp("compact") && o.compact
        if compact
            total := Layout.Compact(groups, o, m, items)
        else if o.horizontal
            total := Layout.Horizontal(groups, o, m, items)
        else
            total := Layout.Vertical(groups, o, m, items, factor)
        return { items: items, total: total, m: m }
    }

    static Fit(aw, ah, aspect) {
        if aw < 1 || ah < 1
            return { x: 0, y: 0, w: Max(aw, 0), h: Max(ah, 0) }
        if aw / ah > aspect {
            fh := ah
            fw := Max(1, Round(ah * aspect))
        } else {
            fw := aw
            fh := Max(1, Round(aw / aspect))
        }
        return { x: (aw - fw) // 2, y: (ah - fh) // 2, w: fw, h: fh }
    }

    static Vertical(groups, o, m, items, factor) {
        inner := Max(40, o.w - 2 * m.pad)
        y := m.pad + m.top
        for g in groups {
            if o.grouped && g.name != "" {
                items.Push({ kind: "header", key: "h" g.key, gkey: g.key, x: m.pad, y: y, w: inner, h: m.hdrH
                    , src: g, horizontal: false })
                y += m.hdrH + m.gap
            }
            for it in g.items {
                aw := Max(20, inner - 2 * m.cp)
                ah := Layout.Clamp(Round(aw / it.aspect), m.minTH, Round(m.maxTH * factor))
                th := m.cp + m.titleH + m.cp + ah + m.cp
                items.Push(Layout.Tile(it, g.key, m.pad, y, inner, th, aw, ah, m))
                y += th + m.gap
            }
            y += m.grp - m.gap
        }
        return y - (m.grp - m.gap) + m.pad - m.gap
    }

    static Horizontal(groups, o, m, items) {
        tileH := Max(m.minTH + m.titleH + 4 * m.cp, o.h - 2 * m.pad)
        ah := tileH - 3 * m.cp - m.titleH
        x := m.pad + m.top
        y := m.pad
        for g in groups {
            if o.grouped && g.name != "" {
                items.Push({ kind: "header", key: "h" g.key, gkey: g.key, x: x, y: y, w: m.hdrW, h: tileH
                    , src: g, horizontal: true })
                x += m.hdrW + m.gap
            }
            for it in g.items {
                aw := Layout.Clamp(Round(ah * it.aspect), m.minTW, m.maxTW)
                tw := aw + 2 * m.cp
                items.Push(Layout.Tile(it, g.key, x, y, tw, tileH, aw, ah, m))
                x += tw + m.gap
            }
            x += m.grp - m.gap
        }
        return x - (m.grp - m.gap) + m.pad - m.gap
    }

    ; Kompaktmodus: quadratische Kacheln nur mit Symbol, keine Gruppenköpfe (zwischen den Gruppen bleibt etwas mehr Platz).
    ; Die Kachelseite ergibt sich aus der Dicke der Leiste. Titel und Vorschau zeigt die Hover-Vorschau.
    static Compact(groups, o, m, items) {
        side := Max(20, (o.horizontal ? o.h : o.w) - 2 * m.pad)
        p := m.pad + m.top
        for g in groups {
            for it in g.items {
                if o.horizontal
                    items.Push(Layout.CTile(it, g.key, p, m.pad, side, m))
                else
                    items.Push(Layout.CTile(it, g.key, m.pad, p, side, m))
                p += side + m.gap
            }
            p += m.grp - m.gap
        }
        return p - (m.grp - m.gap) + m.pad - m.gap
    }

    static CTile(it, gkey, x, y, side, m) {
        sz := Min(m.bigIcon, side)
        return { kind: "tile", key: "t" it.hwnd, gkey: gkey, x: x, y: y, w: side, h: side, src: it, compact: true
            , ix: x + (side - sz) // 2, iy: y + (side - sz) // 2
            , tx: x, ty: y, tw: 0, th: 0
            , bx: x, by: y, bw: 0, bh: 0
            , ax: x, ay: y, aw: side, ah: side
            , fx: x, fy: y, fw: 0, fh: 0 }
    }

    ; Eine Kachel: Titelzeile (Symbol, Titel, Schließen) oben, Vorschaufläche darunter.
    static Tile(it, gkey, x, y, w, h, aw, ah, m) {
        tx := x + m.cp
        ty := y + m.cp
        bx := x + w - m.cp - m.titleH
        ax := x + (w - aw) // 2
        ay := ty + m.titleH + m.cp
        f := Layout.Fit(aw, ah, it.aspect)
        return { kind: "tile", key: "t" it.hwnd, gkey: gkey, x: x, y: y, w: w, h: h, src: it, compact: false
            , ix: tx, iy: ty + (m.titleH - m.icon) // 2
            , tx: tx + m.icon + m.gap, ty: ty, tw: Max(0, bx - (tx + m.icon + m.gap) - 2), th: m.titleH
            , bx: bx, by: ty, bw: m.titleH, bh: m.titleH
            , ax: ax, ay: ay, aw: aw, ah: ah
            , fx: ax + f.x, fy: ay + f.y, fw: f.w, fh: f.h }
    }

    ; Wohin würde eine gezogene Kachel oder Gruppe fallen? drag = { kind: "tile" oder "header", id, gkey }.
    ; (cx, cy) in Client-Pixeln. Gibt false zurück (kein gültiges Ziel) oder
    ; { kind, dst, after, x, y, w, h } mit dem Ziel (Fenster oder Programmschlüssel), der Seite und der
    ; Einfügelinie im Inhalt (ohne Scroll-Versatz). Kacheln lassen sich nur innerhalb ihrer Gruppe verschieben.
    static DropTarget(lay, drag, cx, cy, scroll, horizontal) {
        m := lay.m
        p := horizontal ? cx + scroll : cy + scroll
        spans := []
        if drag.kind = "tile" {
            for it in lay.items {
                if it.kind = "tile" && it.gkey = drag.gkey && it.src.hwnd != drag.id
                    spans.Push({ id: it.src.hwnd, a: horizontal ? it.x : it.y, len: horizontal ? it.w : it.h
                        , x: it.x, y: it.y, w: it.w, h: it.h })
            }
        } else {
            byKey := Map()
            for it in lay.items {
                if it.gkey = drag.id
                    continue
                a := horizontal ? it.x : it.y
                len := horizontal ? it.w : it.h
                if !byKey.Has(it.gkey) {
                    sp := { id: it.gkey, a: a, len: len, x: it.x, y: it.y, w: it.w, h: it.h }
                    byKey[it.gkey] := sp
                    spans.Push(sp)
                } else {
                    sp := byKey[it.gkey]
                    e := Max(sp.a + sp.len, a + len)
                    sp.a := Min(sp.a, a)
                    sp.len := e - sp.a
                }
            }
        }
        if !spans.Length
            return false
        th := Max(2, m.gap // 2)
        for sp in spans {
            if p < sp.a + sp.len // 2
                return Layout.DropLine(drag.kind, sp, false, horizontal, m, th)
        }
        return Layout.DropLine(drag.kind, spans[spans.Length], true, horizontal, m, th)
    }

    static DropLine(kind, sp, after, horizontal, m, th) {
        pos := after ? sp.a + sp.len + m.gap // 2 - th // 2 : sp.a - m.gap // 2 - th // 2
        if horizontal
            return { kind: kind, dst: sp.id, after: after, x: pos, y: sp.y, w: th, h: sp.h }
        return { kind: kind, dst: sp.id, after: after, x: sp.x, y: pos, w: sp.w, h: th }
    }

    ; Trefferprüfung. (cx, cy) in Client-Pixeln. Gibt { it, zone, key } oder false zurück.
    static Hit(items, cx, cy, scroll, horizontal) {
        px := horizontal ? cx + scroll : cx
        py := horizontal ? cy : cy + scroll
        for it in items {
            if px < it.x || px >= it.x + it.w || py < it.y || py >= it.y + it.h
                continue
            zone := "body"
            if it.kind = "tile" && px >= it.bx && px < it.bx + it.bw && py >= it.by && py < it.by + it.bh
                zone := "close"
            return { it: it, zone: zone, key: it.key }
        }
        return false
    }
}
