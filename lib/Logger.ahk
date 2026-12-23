; Protokolldatei und globale Fehlerbehandlung.
; Nur Funktionen. Die Datei liegt in %AppData%\LiveDock\LiveDock.log.

class Logger {
    static Path := ""
    static Count := 0

    static Init(dir) {
        this.Path := dir "\LiveDock.log"
        try {
            if FileExist(this.Path) && FileGetSize(this.Path) > 262144
                FileMove(this.Path, dir "\LiveDock.old.log", true)
        }
    }

    static Write(text) {
        if this.Path = ""
            return
        try FileAppend(FormatTime(, "yyyy-MM-dd HH:mm:ss") "  " text "`n", this.Path, "UTF-8")
    }

    ; Wird von OnError aufgerufen. Gibt -1 zurück, damit kein nacktes Fehlerfenster erscheint
    ; und der Aufruf, wenn möglich, weiterläuft.
    static Handle(err, mode) {
        this.Count += 1
        what := ""
        where := ""
        try what := err.Message
        try where := " (Datei " err.File ", Zeile " err.Line ", in " err.What ")"
        this.Write("FEHLER [" mode "] " what where)
        if this.Count = 1
            try TrayTip("Ein Fehler wurde in die Protokolldatei geschrieben. Das Programm läuft weiter.", App.Name, 3)
        return -1
    }
}
