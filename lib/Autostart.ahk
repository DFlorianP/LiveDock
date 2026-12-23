; Autostart mit Windows. Legt eine Verknüpfung im Startordner des aktuellen Benutzers an oder entfernt sie
; (shell:startup, in AutoHotkey A_Startup). Braucht keine Administratorrechte.
; Das Skript startet über AutoHotkey, die kompilierte exe startet sich selbst.

class Autostart {
    static LinkPath() {
        return A_Startup "\" App.Name ".lnk"
    }

    static Enabled() {
        return FileExist(this.LinkPath()) != ""
    }

    static Enable() {
        icon := ""
        if A_IsCompiled {
            target := A_ScriptFullPath
            args := ""
            icon := A_ScriptFullPath
        } else {
            target := A_AhkPath
            args := '"' A_ScriptFullPath '"'
            if FileExist(A_ScriptDir "\lib\favicon.ico")
                icon := A_ScriptDir "\lib\favicon.ico"
        }
        FileCreateShortcut(target, this.LinkPath(), A_ScriptDir, args, App.Name " " App.Description, icon)
    }

    static Disable() {
        if FileExist(this.LinkPath())
            FileDelete(this.LinkPath())
    }

    ; Beim Start: Ist Autostart an, wird die Verknüpfung auf den aktuellen Ort gesetzt,
    ; damit sie auch nach einem Verschieben des Programmordners stimmt.
    static Refresh() {
        if this.Enabled()
            try this.Enable()
    }
}
