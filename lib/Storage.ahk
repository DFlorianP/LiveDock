; Speicherort für Einstellungen (LiveDock.ini) und Protokoll (LiveDock.log). Braucht nie Administratorrechte.
;
; Zwei Arten:
;   user      %AppData%\LiveDock, gilt für das Windows-Konto, folgt ihm nicht auf andere Rechner.
;   portable  <Programmordner>\lib\Daten\<Kennung>, ein Profil je Rechner und Benutzer.
;            (bis V2.05 lag es in <Programmordner>\Daten\<Kennung>, es wird beim Start kopiert, das alte bleibt stehen)
;
; Die Kennung ist ein SHA-256 aus MachineGuid und Benutzername (nur der Hashwert wird gespeichert).
; MachineGuid kann jeder normale Benutzer lesen. Fehlt sie, dient der Computername.
; Findet das Programm im Programmordner kein Profil für diese Kennung, gilt es als neuer Nutzer:
; Es gilt als erster Start (Standardprofil, Einstellungsfenster öffnet sich). Fremde Profile werden
; nie gelöscht, damit ein Wechsel des Kontos oder Rechners keine Einstellungen zerstört.
;
; Reihenfolge beim Start: 1. Profil im Programmordner, 2. Benutzerordner, 3. erster Start (Standardprofil im Programmordner).

class Storage {
    static Mode := ""            ; "user" | "portable" | "" (Testordner per Startparameter)
    static Dir := ""
    static Note := ""            ; Hinweis fürs Protokoll, Logger ist beim Auswählen noch nicht bereit
    static FirstStart := false   ; true, wenn dieser Start ein neues Profil angelegt hat

    ; Überschreibbar für Tests
    static RootApp := ""
    static RootScript := ""
    static Machine := ""
    static User := ""

    static AppDir() {
        return this.RootApp != "" ? this.RootApp : A_AppData
    }

    static ScriptDir() {
        return this.RootScript != "" ? this.RootScript : A_ScriptDir
    }

    static UserDir() {
        return this.AppDir() "\LiveDock"
    }

    static DataRoot() {
        return this.ScriptDir() "\lib\Daten"
    }

    ; Ort der Profile bis V2.05, nur zum Übernehmen.
    static OldDataRoot() {
        return this.ScriptDir() "\Daten"
    }

    static MachineKey() {
        if this.Machine != ""
            return this.Machine
        guid := ""
        try guid := RegRead("HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Cryptography", "MachineGuid")
        return guid != "" ? guid : "name:" A_ComputerName
    }

    static Id() {
        user := this.User != "" ? this.User : A_UserName
        return SubStr(this.Sha256(StrLower(this.MachineKey() "|" user)), 1, 16)
    }

    ; SHA-256 über die Windows-Krypto-Schnittstelle. Schlägt sie fehl, rechnet ein einfacher FNV-Hash.
    static Sha256(text) {
        prov := 0
        hash := 0
        try {
            if DllCall("advapi32\CryptAcquireContextW", "Ptr*", &prov, "Ptr", 0, "Ptr", 0, "UInt", 24, "UInt", 0xF0000000, "Int") {
                try {
                    if DllCall("advapi32\CryptCreateHash", "Ptr", prov, "UInt", 0x800C, "Ptr", 0, "UInt", 0, "Ptr*", &hash, "Int") {
                        n := StrPut(text, "UTF-8") - 1
                        buf := Buffer(n + 1, 0)
                        StrPut(text, buf, "UTF-8")
                        out := Buffer(32, 0)
                        len := 32
                        ok := DllCall("advapi32\CryptHashData", "Ptr", hash, "Ptr", buf, "UInt", n, "UInt", 0, "Int")
                            && DllCall("advapi32\CryptGetHashParam", "Ptr", hash, "UInt", 2, "Ptr", out, "UInt*", &len, "UInt", 0, "Int")
                        DllCall("advapi32\CryptDestroyHash", "Ptr", hash)
                        hash := 0
                        if ok {
                            hex := ""
                            loop 32
                                hex .= Format("{:02x}", NumGet(out, A_Index - 1, "UChar"))
                            return hex
                        }
                    }
                } finally {
                    DllCall("advapi32\CryptReleaseContext", "Ptr", prov, "UInt", 0)
                }
            }
        }
        return Format("{:016x}", this.Fnv(text)) Format("{:016x}", this.Fnv(text "#"))
    }

    static Fnv(text) {
        h := -3750763034362895579
        loop parse text
            h := (h ^ Ord(A_LoopField)) * 1099511628211
        return h
    }

    ; Darf in diesem Ordner ohne erhöhte Rechte geschrieben werden? Probe mit einer kleinen Datei.
    static CanWrite(dir) {
        f := dir "\.schreibtest_" A_TickCount
        try {
            FileAppend("x", f)
            FileDelete(f)
            return true
        }
        return false
    }

    ; Liefert den Datenordner. Legt beim ersten Start (oder neuem Nutzer) ein Standardprofil an.
    static Resolve() {
        id := this.Id()
        pdir := this.DataRoot() "\" id
        if FileExist(pdir "\profile.ini") {
            this.Mode := "portable"
            this.Dir := pdir
            return pdir
        }
        old := this.OldDataRoot() "\" id
        if FileExist(old "\profile.ini") {
            ; Profil aus dem früheren Ordner Daten übernehmen. Der alte Ordner wird nie verändert oder gelöscht.
            this.Mode := "portable"
            try {
                DirCopy(old, pdir, 1)
                this.Dir := pdir
                this.Note := "Profil aus dem alten Ordner Daten nach lib\Daten kopiert. Der alte Ordner bleibt stehen und kann gelöscht werden."
            } catch as e {
                this.Dir := old
                this.Note := "Kopieren nach lib\Daten gescheitert (" e.Message "), das Profil im alten Ordner Daten wird weiter benutzt."
            }
            return this.Dir
        }
        udir := this.UserDir()
        if FileExist(udir "\storage.ini") || FileExist(udir "\LiveDock.ini") {
            this.Mode := "user"
            this.Dir := udir
            return udir
        }
        ; Erster Start oder neuer Nutzer: Standardprofil im Programmordner anlegen (Benutzerordner, wenn dort nicht
        ; geschrieben werden darf). Das Einstellungsfenster öffnet sich dann von selbst und lässt den Ort ändern.
        this.FirstStart := true
        return this.Apply("portable")
    }

    static Apply(pick) {
        if pick = "portable" && !this.CanWrite(this.ScriptDir()) {
            this.Note := "Programmordner nicht beschreibbar (ohne Administratorrechte), Benutzerordner gewählt."
            pick := "user"
        }
        if pick = "portable" {
            dir := this.DataRoot() "\" this.Id()
            try {
                DirCreate(dir)
                this.WriteMarker("portable", dir)
                this.Mode := "portable"
                this.Dir := dir
                return dir
            } catch as e {
                this.Note := "Programmordner nicht beschreibbar (" e.Message "), Benutzerordner gewählt."
            }
        }
        dir := this.UserDir()
        try {
            DirCreate(dir)
            this.WriteMarker("user", dir)
        } catch as e {
            this.Note := "Benutzerordner konnte nicht angelegt werden: " e.Message
        }
        this.Mode := "user"
        this.Dir := dir
        return dir
    }

    static WriteMarker(mode, dir) {
        if mode = "portable" {
            IniWrite(FormatTime(, "yyyy-MM-dd HH:mm"), dir "\profile.ini", "profile", "created")
            IniWrite(App.Version, dir "\profile.ini", "profile", "version")
        } else {
            IniWrite("user", dir "\storage.ini", "storage", "mode")
        }
    }

    ; Verschiebt Einstellungen und Protokoll an den anderen Ort ("user" oder "portable"). Gibt true zurück, wenn verschoben wurde.
    ; Alt wird erst gelöscht, wenn die Kopie nachweislich da ist.
    static MoveTo(pick) {
        cur := this.Mode
        if cur = "" || pick = "" || pick = cur
            return false
        old := this.Dir
        newDir := pick = "portable" ? this.DataRoot() "\" this.Id() : this.UserDir()
        try {
            Config.Save()
            DirCreate(newDir)
            for f in ["LiveDock.ini", "LiveDock.log"] {
                if FileExist(old "\" f)
                    FileCopy(old "\" f, newDir "\" f, 1)
            }
            if FileExist(old "\LiveDock.ini") && !FileExist(newDir "\LiveDock.ini")
                throw Error("Die Einstellungsdatei konnte nicht kopiert werden.")
            this.WriteMarker(pick, newDir)
        } catch as e {
            Logger.Write("Speicherort ändern fehlgeschlagen: " e.Message)
            MsgBox("Verschieben fehlgeschlagen: " e.Message "`n`nEs bleibt beim bisherigen Speicherort.", App.Name, "Iconx")
            return false
        }
        try this.RemoveOld(old, cur)
        catch as e
            Logger.Write("Alter Speicherort konnte nicht aufgeräumt werden: " e.Message)
        return true
    }

    static RemoveOld(old, mode) {
        if mode = "portable" {
            DirDelete(old, true)
            return
        }
        for f in ["LiveDock.ini", "LiveDock.log", "LiveDock.old.log", "storage.ini"] {
            if FileExist(old "\" f)
                FileDelete(old "\" f)
        }
        try DirDelete(old)
    }
}
