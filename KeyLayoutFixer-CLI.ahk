#Requires AutoHotkey v2.0
#SingleInstance Force

; ═══════════════════════════════════════════════════════════════
;  KeyLayout Fixer - CLI Edition v1.0
;  Background converter with minimal tray menu
; ═══════════════════════════════════════════════════════════════

; 👤 DEVELOPER INFO - Edit your information here
global DEV_INFO := Map(
    "name", "terminal88project",
    "email", "terminal88project@gmail.com",
    "github", "https://github.com/terminal88project"  
)

global APP_NAME := "KeyLayout Fixer"
global VERSION := "1.0"
global BUILD_DATE := "2025/11/12"
global CONFIG_FILE := A_ScriptDir . "\config.ini"
global HISTORY_FILE := A_ScriptDir . "\history.txt"
global LOG_FILE := A_ScriptDir . "\keylayout.log"

global CONFIG := Map(
    "convertKey", "^+k",
    "undoKey", "^+z",
    "sound", true,
    "maxHistory", 100
)

global HISTORY := []
global LAST_CONVERSION := Map("original", "", "converted", "")

; ═══════════════════════════════════════════════════════════════
; KEYBOARD MAPS
; ═══════════════════════════════════════════════════════════════

global EN_TO_FA := Map(
    "q", "ض", "w", "ص", "e", "ث", "r", "ق", "t", "ف", 
    "y", "غ", "u", "ع", "i", "ه", "o", "خ", "p", "ح",
    "a", "ش", "s", "س", "d", "ی", "f", "ب", "g", "ل", 
    "h", "ا", "j", "ت", "k", "ن", "l", "م",
    "z", "ظ", "x", "ط", "c", "ز", "v", "ر", "b", "ذ", 
    "n", "د", "m", "پ",
    "[", "ج", "]", "چ", ";", "ک", "'", "گ", ",", "و",
    "Q", "ْ", "W", "ٌ", "E", "ٍ", "R", "ً", "T", "ُ", 
    "Y", "ِ", "U", "َ", "A", "ژ",
    "1", "۱", "2", "۲", "3", "۳", "4", "۴", "5", "۵", 
    "6", "۶", "7", "۷", "8", "۸", "9", "۹", "0", "۰"
)

global FA_TO_EN := Map()
for key, value in EN_TO_FA
    FA_TO_EN[value] := key

; ═══════════════════════════════════════════════════════════════
; INITIALIZATION
; ═══════════════════════════════════════════════════════════════

LoadConfig()
LoadHistory()
SetupTrayIcon()
RegisterHotkeys()
LogMessage("Started")
ShowStartupNotif()

return

; ═══════════════════════════════════════════════════════════════
; TRAY MENU SETUP
; ═══════════════════════════════════════════════════════════════

SetupTrayIcon() {
    iconPath := A_ScriptDir . "\icon.ico"
    if FileExist(iconPath)
        TraySetIcon(iconPath)
    else
        TraySetIcon("shell32.dll", 70)
    
    A_IconTip := APP_NAME . " v" . VERSION . "`nPress " . PrettyKey(CONFIG["convertKey"]) . " to convert"
    
    A_TrayMenu.Delete()
    
    A_TrayMenu.Add("Convert (" . PrettyKey(CONFIG["convertKey"]) . ")", (*) => Convert())
    A_TrayMenu.Default := "Convert (" . PrettyKey(CONFIG["convertKey"]) . ")"
    A_TrayMenu.Add()
    
    A_TrayMenu.Add("📋 History", (*) => ShowHistory())
    A_TrayMenu.Add("📄 View Log", (*) => ViewLog())
    A_TrayMenu.Add()
    
    A_TrayMenu.Add("⚙ Settings", (*) => ShowSettings())
    A_TrayMenu.Add("❓ Help", (*) => ShowHelp())
    A_TrayMenu.Add("ℹ About", (*) => ShowAbout())
    A_TrayMenu.Add()
    
    soundText := CONFIG["sound"] ? "🔊 Sound: ON" : "🔇 Sound: OFF"
    A_TrayMenu.Add(soundText, (*) => ToggleSound())
    A_TrayMenu.Add()
    
    A_TrayMenu.Add("❌ Exit", (*) => ExitProgram())
}

UpdateTrayMenu() {
    SetupTrayIcon()
}

; ═══════════════════════════════════════════════════════════════
; CONVERSION FUNCTIONS
; ═══════════════════════════════════════════════════════════════

Convert() {
    clipBackup := ClipboardAll()
    A_Clipboard := ""
    Send("^c")
    
    if !ClipWait(1) {
        A_Clipboard := clipBackup
        ShowNotif("⚠ Nothing selected", "warning")
        return
    }
    
    text := A_Clipboard
    if StrLen(Trim(text)) = 0 {
        A_Clipboard := clipBackup
        return
    }
    
    result := ProcessConversion(text)
    
    A_Clipboard := result
    Send("^v")
    Sleep(200)
    
    A_Clipboard := clipBackup
    
    SaveToHistory(text, result)
    ShowNotif("✓ Converted", "success")
    LogMessage("Converted: " . StrLen(text) . " chars")
}

ProcessConversion(text) {
    persianCount := 0
    englishCount := 0
    
    Loop Parse text {
        code := Ord(A_LoopField)
        if (code >= 1536 && code <= 1791)
            persianCount++
        else if ((code >= 65 && code <= 90) || (code >= 97 && code <= 122))
            englishCount++
    }
    
    isPersian := persianCount > englishCount
    useMap := isPersian ? FA_TO_EN : EN_TO_FA
    
    result := ""
    Loop Parse text {
        ch := A_LoopField
        result .= useMap.Has(ch) ? useMap[ch] : ch
    }
    
    global LAST_CONVERSION
    LAST_CONVERSION["original"] := text
    LAST_CONVERSION["converted"] := result
    
    return result
}

UndoConversion() {
    global LAST_CONVERSION
    
    if LAST_CONVERSION["original"] = "" {
        ShowNotif("⚠ Nothing to undo", "warning")
        return
    }
    
    clipBackup := ClipboardAll()
    A_Clipboard := ""
    Send("^c")
    
    if !ClipWait(1) {
        A_Clipboard := clipBackup
        return
    }
    
    current := A_Clipboard
    
    if (current = LAST_CONVERSION["converted"]) {
        A_Clipboard := LAST_CONVERSION["original"]
        Send("^v")
        Sleep(200)
        ShowNotif("↶ Undone", "success")
        LogMessage("Undo performed")
    } else {
        ShowNotif("⚠ Selection mismatch", "warning")
    }
    
    A_Clipboard := clipBackup
}

; ═══════════════════════════════════════════════════════════════
; HISTORY
; ═══════════════════════════════════════════════════════════════

ShowHistory() {
    global HISTORY
    
    if HISTORY.Length = 0 {
        MsgBox("No history yet!`n`nConvert some text to build history.", "History", "Icon!")
        return
    }
    
    historyGui := Gui("+AlwaysOnTop +Resize", "History (" . HISTORY.Length . " items)")
    historyGui.SetFont("s9", "Segoe UI")
    historyGui.BackColor := "F5F5F5"
    
    historyGui.SetFont("s10 Bold", "Segoe UI")
    historyGui.Add("Text", "x15 y15 c333333", "🔍 Search:")
    historyGui.SetFont("s9", "Segoe UI")
    searchBox := historyGui.Add("Edit", "x80 y12 w300 h25")
    searchBox.OnEvent("Change", (*) => FilterHistoryList(historyGui, searchBox))
    
    historyGui.SetFont("s9", "Consolas")
    lv := historyGui.Add("ListView", "x15 y50 w670 h380 Grid vHistLv", 
        ["#", "Time", "Original", "Converted"])
    
    PopulateHistoryList(lv, HISTORY)
    
    historyGui.SetFont("s9", "Segoe UI")
    exportBtn := historyGui.Add("Button", "x15 y440 w120 h35", "📤 Export CSV")
    exportBtn.OnEvent("Click", (*) => ExportHistoryFromWindow())
    
    clearBtn := historyGui.Add("Button", "x145 y440 w120 h35", "🗑 Clear All")
    clearBtn.OnEvent("Click", (*) => ClearHistoryConfirm(historyGui))
    
    closeBtn := historyGui.Add("Button", "x565 y440 w120 h35", "✖ Close")
    closeBtn.OnEvent("Click", (*) => historyGui.Destroy())
    
    historyGui.OnEvent("Size", ResizeHistoryWindow)
    historyGui.Show("w700 h485")
}

PopulateHistoryList(lv, items) {
    loop lv.GetCount()
        lv.Delete(1)
    
    idx := 1
    for item in items {
        origPreview := StrLen(item["orig"]) > 30 ? SubStr(item["orig"], 1, 30) . "..." : item["orig"]
        convPreview := StrLen(item["conv"]) > 30 ? SubStr(item["conv"], 1, 30) . "..." : item["conv"]
        
        lv.Add("", idx, item["time"], origPreview, convPreview)
        idx++
    }
    
    lv.ModifyCol(1, 40)
    lv.ModifyCol(2, 80)
    lv.ModifyCol(3, 270)
    lv.ModifyCol(4, 270)
}

FilterHistoryList(gui, searchBox) {
    global HISTORY
    
    searchText := StrLower(Trim(searchBox.Value))
    lv := gui["HistLv"]
    
    if searchText = "" {
        PopulateHistoryList(lv, HISTORY)
        return
    }
    
    filtered := []
    for item in HISTORY {
        if (InStr(StrLower(item["orig"]), searchText) || InStr(StrLower(item["conv"]), searchText))
            filtered.Push(item)
    }
    
    PopulateHistoryList(lv, filtered)
}

ResizeHistoryWindow(gui, minMax, width, height) {
    if minMax = -1
        return
    
    try {
        gui["HistLv"].Move(15, 50, width - 30, height - 105)
        btnY := height - 45
        gui["Button1"].Move(15, btnY)
        gui["Button2"].Move(145, btnY)
        gui["Button3"].Move(width - 135, btnY)
    }
}

SaveToHistory(orig, conv) {
    global HISTORY, CONFIG
    
    item := Map(
        "time", FormatTime(, "HH:mm:ss"),
        "orig", orig,
        "conv", conv
    )
    
    HISTORY.Push(item)
    
    if HISTORY.Length > CONFIG["maxHistory"]
        HISTORY.RemoveAt(1)
    
    SaveHistory()
}

SaveHistory() {
    global HISTORY, HISTORY_FILE
    
    try {
        content := ""
        for item in HISTORY {
            content .= item["time"] . "|" . EscapeField(item["orig"]) . "|" . EscapeField(item["conv"]) . "`n"
        }
        
        if FileExist(HISTORY_FILE)
            FileDelete(HISTORY_FILE)
        FileAppend(content, HISTORY_FILE, "UTF-8")
    }
}

LoadHistory() {
    global HISTORY, HISTORY_FILE
    
    if !FileExist(HISTORY_FILE)
        return
    
    try {
        content := FileRead(HISTORY_FILE, "UTF-8")
        lines := StrSplit(content, "`n", "`r")
        
        for line in lines {
            if Trim(line) = ""
                continue
                
            parts := StrSplit(line, "|")
            if parts.Length >= 3 {
                item := Map(
                    "time", parts[1],
                    "orig", UnescapeField(parts[2]),
                    "conv", UnescapeField(parts[3])
                )
                HISTORY.Push(item)
            }
        }
    }
}

ClearHistoryConfirm(gui) {
    global HISTORY
    
    result := MsgBox("Clear all history?`n`nThis cannot be undone.", "Confirm", "YesNo Icon?")
    
    if result = "Yes" {
        HISTORY := []
        SaveHistory()
        gui.Destroy()
        ShowNotif("✓ History cleared", "success")
        LogMessage("History cleared")
    }
}

ExportHistoryFromWindow() {
    global HISTORY
    
    if HISTORY.Length = 0 {
        MsgBox("No history to export!", "Export", "Icon!")
        return
    }
    
    csv := Chr(0xFEFF) . "Time,Original,Converted`n"
    
    for item in HISTORY {
        orig := EscapeCSV(item["orig"])
        conv := EscapeCSV(item["conv"])
        csv .= item["time"] . "," . orig . "," . conv . "`n"
    }
    
    fileName := A_ScriptDir . "\history_" . FormatTime(, "yyyyMMdd_HHmmss") . ".csv"
    
    try {
        FileAppend(csv, fileName, "UTF-8")
        Run(fileName)
        ShowNotif("✓ Exported to CSV", "success")
        LogMessage("History exported: " . fileName)
    }
}

EscapeField(str) {
    str := StrReplace(str, "\", "\\")
    str := StrReplace(str, "|", "\p")
    str := StrReplace(str, "`n", "\n")
    return str
}

UnescapeField(str) {
    str := StrReplace(str, "\n", "`n")
    str := StrReplace(str, "\p", "|")
    str := StrReplace(str, "\\", "\")
    return str
}

EscapeCSV(str) {
    str := StrReplace(str, "`n", " ")
    str := StrReplace(str, "`r", " ")
    str := StrReplace(str, "`t", " ")
    
    if (InStr(str, ",") || InStr(str, '"')) {
        str := StrReplace(str, '"', '""')
        str := '"' . str . '"'
    }
    
    return str
}

; ═══════════════════════════════════════════════════════════════
; LOG
; ═══════════════════════════════════════════════════════════════

ViewLog() {
    global LOG_FILE
    
    if !FileExist(LOG_FILE) {
        MsgBox("No log file found!", "Log", "Icon!")
        return
    }
    
    Run("notepad.exe " . LOG_FILE)
}

LogMessage(msg) {
    global LOG_FILE
    
    try {
        timestamp := FormatTime(, "yyyy-MM-dd HH:mm:ss")
        FileAppend("[" . timestamp . "] " . msg . "`n", LOG_FILE, "UTF-8")
    }
}

; ═══════════════════════════════════════════════════════════════
; SETTINGS
; ═══════════════════════════════════════════════════════════════

ShowSettings() {
    settingsGui := Gui("+AlwaysOnTop", "Settings")
    settingsGui.SetFont("s10", "Segoe UI")
    settingsGui.BackColor := "F5F5F5"
    
    settingsGui.SetFont("s11 Bold", "Segoe UI")
    settingsGui.Add("Text", "x15 y15 c333333", "⚙ Settings")
    
    settingsGui.SetFont("s10", "Segoe UI")
    settingsGui.Add("GroupBox", "x10 y45 w360 h140", "Hotkeys")
    
    settingsGui.Add("Text", "x25 y70", "Convert:")
    convertKey := settingsGui.Add("Hotkey", "x100 y67 w250")
    convertKey.Value := CONFIG["convertKey"]
    
    settingsGui.Add("Text", "x25 y105", "Undo:")
    undoKey := settingsGui.Add("Hotkey", "x100 y102 w250")
    undoKey.Value := CONFIG["undoKey"]
    
    settingsGui.SetFont("s8", "Segoe UI")
    settingsGui.Add("Text", "x25 y140 c666666", "⚠ Note: Restart required for hotkey changes")
    
    settingsGui.SetFont("s10", "Segoe UI")
    settingsGui.Add("GroupBox", "x10 y195 w360 h80", "Options")
    
    soundChk := settingsGui.Add("Checkbox", "x25 y220 Checked" . CONFIG["sound"], "🔊 Sound feedback")
    
    settingsGui.Add("Text", "x25 y245", "Max history:")
    maxHist := settingsGui.Add("Edit", "x120 y242 w100")
    maxHist.Value := CONFIG["maxHistory"]
    
    saveBtn := settingsGui.Add("Button", "x10 y290 w175 h40", "💾 Save")
    saveBtn.OnEvent("Click", (*) => SaveSettingsAndClose())
    
    cancelBtn := settingsGui.Add("Button", "x195 y290 w175 h40", "✖ Cancel")
    cancelBtn.OnEvent("Click", (*) => settingsGui.Destroy())
    
    SaveSettingsAndClose() {
        CONFIG["convertKey"] := convertKey.Value
        CONFIG["undoKey"] := undoKey.Value
        CONFIG["sound"] := soundChk.Value
        CONFIG["maxHistory"] := Integer(maxHist.Value)
        
        SaveConfig()
        settingsGui.Destroy()
        
        MsgBox("✓ Settings saved!`n`nRestart the app to apply hotkey changes.", "Success", "Icon!")
    }
    
    settingsGui.Show("w380 h340")
}

LoadConfig() {
    global CONFIG, CONFIG_FILE
    
    if !FileExist(CONFIG_FILE)
        return
    
    CONFIG["convertKey"] := IniRead(CONFIG_FILE, "Hotkeys", "Convert", "^+k")
    CONFIG["undoKey"] := IniRead(CONFIG_FILE, "Hotkeys", "Undo", "^+z")
    CONFIG["sound"] := Integer(IniRead(CONFIG_FILE, "Options", "Sound", "1"))
    CONFIG["maxHistory"] := Integer(IniRead(CONFIG_FILE, "Options", "MaxHistory", "100"))
}

SaveConfig() {
    global CONFIG, CONFIG_FILE
    
    IniWrite(CONFIG["convertKey"], CONFIG_FILE, "Hotkeys", "Convert")
    IniWrite(CONFIG["undoKey"], CONFIG_FILE, "Hotkeys", "Undo")
    IniWrite(CONFIG["sound"], CONFIG_FILE, "Options", "Sound")
    IniWrite(CONFIG["maxHistory"], CONFIG_FILE, "Options", "MaxHistory")
}

ToggleSound() {
    global CONFIG
    CONFIG["sound"] := !CONFIG["sound"]
    SaveConfig()
    UpdateTrayMenu()
    
    msg := CONFIG["sound"] ? "🔊 Sound ON" : "🔇 Sound OFF"
    ShowNotif(msg, "info")
}

; ═══════════════════════════════════════════════════════════════
; HELP & ABOUT
; ═══════════════════════════════════════════════════════════════

ShowHelp() {
    helpGui := Gui("+AlwaysOnTop", "Help")
    helpGui.SetFont("s10", "Segoe UI")
    helpGui.BackColor := "FFFFFF"
    
    helpGui.SetFont("s13 Bold cBlue", "Segoe UI")
    helpGui.Add("Text", "x20 y20 w460 Center", "❓ KeyLayout Fixer - Quick Guide")
    
    helpGui.SetFont("s10 Bold c333333", "Segoe UI")
    helpGui.Add("Text", "x20 y60", "HOW TO USE:")
    helpGui.SetFont("s9 c666666", "Segoe UI")
    helpGui.Add("Text", "x20 y85", 
        "1. Select any text`n" .
        "2. Press the convert hotkey`n" .
        "3. Text converts automatically!")
    
    helpGui.Add("Text", "x20 y145 w460 h1 0x10")
    
    helpGui.SetFont("s10 Bold c333333", "Segoe UI")
    helpGui.Add("Text", "x20 y155", "DEFAULT HOTKEYS:")
    helpGui.SetFont("s9 c666666", "Segoe UI")
    helpGui.Add("Text", "x20 y180", 
        "• " . PrettyKey(CONFIG["convertKey"]) . " → Convert`n" .
        "• " . PrettyKey(CONFIG["undoKey"]) . " → Undo")
    
    helpGui.Add("Text", "x20 y230 w460 h1 0x10")
    
    helpGui.SetFont("s10 Bold c333333", "Segoe UI")
    helpGui.Add("Text", "x20 y240", "EXAMPLES:")
    helpGui.SetFont("s9 c666666", "Segoe UI")
    helpGui.Add("Text", "x20 y265", 
        "• sghl  →  سلام`n" .
        "• سلام  →  salam")
    
    helpGui.Add("Text", "x20 y315 w460 h1 0x10")
    
    helpGui.SetFont("s10 Bold c333333", "Segoe UI")
    helpGui.Add("Text", "x20 y325", "TRAY MENU:")
    helpGui.SetFont("s9 c666666", "Segoe UI")
    helpGui.Add("Text", "x20 y350", 
        "Right-click the tray icon for:`n" .
        "• View history with search`n" .
        "• Export to CSV`n" .
        "• Change settings`n" .
        "• View logs")
    
    closeBtn := helpGui.Add("Button", "x20 y425 w460 h40", "✖ Close")
    closeBtn.OnEvent("Click", (*) => helpGui.Destroy())
    
    helpGui.Show("w500 h480")
}

ShowAbout() {
    global DEV_INFO
    
    aboutGui := Gui("+AlwaysOnTop", "About")
    aboutGui.SetFont("s10", "Segoe UI")
    aboutGui.BackColor := "F5F5F5"
    
    aboutGui.SetFont("s14 Bold cBlue", "Segoe UI")
    aboutGui.Add("Text", "x20 y20 w360 Center", "ℹ " . APP_NAME)
    
    aboutGui.SetFont("s10 c666666", "Segoe UI")
    aboutGui.Add("Text", "x20 y55 w360 Center", "CLI Edition")
    
    aboutGui.Add("Text", "x20 y80 w360 h1 0x10")
    
    aboutGui.SetFont("s9 Bold c333333", "Segoe UI")
    aboutGui.Add("Text", "x20 y95", "Version:")
    aboutGui.SetFont("s9 c666666", "Segoe UI")
    aboutGui.Add("Text", "x90 y95", VERSION)
    
    aboutGui.SetFont("s9 Bold c333333", "Segoe UI")
    aboutGui.Add("Text", "x20 y120", "Build Date:")
    aboutGui.SetFont("s9 c666666", "Segoe UI")
    aboutGui.Add("Text", "x90 y120", BUILD_DATE)
    
    aboutGui.Add("Text", "x20 y150 w360 h1 0x10")
    
    aboutGui.SetFont("s10 Bold c333333", "Segoe UI")
    aboutGui.Add("Text", "x20 y165", "👤 Developer:")
    
    aboutGui.SetFont("s9 c666666", "Segoe UI")
    aboutGui.Add("Text", "x20 y190", "Name:")
    aboutGui.Add("Text", "x90 y190", DEV_INFO["name"])
    
    yPos := 190
    
    if DEV_INFO["email"] != "" {
        yPos += 25
        aboutGui.Add("Text", "x20 y" . yPos, "Email:")
        aboutGui.Add("Link", "x90 y" . yPos, '<a href="mailto:' . DEV_INFO["email"] . '">' . DEV_INFO["email"] . '</a>')
    }
    
    if DEV_INFO["github"] != "" {
        yPos += 25
        aboutGui.Add("Text", "x20 y" . yPos, "GitHub:")
        aboutGui.Add("Link", "x90 y" . yPos, '<a href="https://' . DEV_INFO["github"] . '">' . DEV_INFO["github"] . '</a>')
    }
    
    if DEV_INFO["website"] != "" {
        yPos += 25
        aboutGui.Add("Text", "x20 y" . yPos, "Website:")
        aboutGui.Add("Link", "x90 y" . yPos, '<a href="' . DEV_INFO["website"] . '">' . DEV_INFO["website"] . '</a>')
    }
    
    yPos += 30
    aboutGui.Add("Text", "x20 y" . yPos . " w360 h1 0x10")
    
    yPos += 15
    aboutGui.SetFont("s9 c666666", "Segoe UI")
    aboutGui.Add("Text", "x20 y" . yPos . " w360", 
        "Fast Persian ↔ English keyboard layout`n" .
        "converter with hotkey support.`n`n" .
        "Runs silently in background and uses`n" .
        "minimal system resources.")
    
    yPos += 110
    aboutGui.Add("Text", "x20 y" . yPos . " w360 h1 0x10")
    
    yPos += 15
    aboutGui.SetFont("s9 Bold c333333", "Segoe UI")
    aboutGui.Add("Text", "x20 y" . yPos, "License:")
    aboutGui.SetFont("s9 c666666", "Segoe UI")
    aboutGui.Add("Text", "x90 y" . yPos, "MIT License - Free and Open Source")
    
    yPos += 40
    closeBtn := aboutGui.Add("Button", "x20 y" . yPos . " w360 h40", "✖ Close")
    closeBtn.OnEvent("Click", (*) => aboutGui.Destroy())
    
    aboutGui.Show("w400 h" . (yPos + 60))
}

; ═══════════════════════════════════════════════════════════════
; UI FEEDBACK
; ═══════════════════════════════════════════════════════════════

ShowStartupNotif() {
    msg := "✓ " . APP_NAME . " is running"
    
    ToolTip(msg)
    SetTimer(() => ToolTip(), -2000)
    
    if CONFIG["sound"]
        SoundBeep(600, 100)
}

ShowNotif(msg, type := "info") {
    if CONFIG["sound"] {
        switch type {
            case "success":
                SoundBeep(800, 80)
            case "warning":
                SoundBeep(400, 100)
            case "error":
                SoundBeep(300, 150)
        }
    }
    
    ToolTip(msg)
    SetTimer(() => ToolTip(), -1500)
}

PrettyKey(hk) {
    hk := StrReplace(hk, "^", "Ctrl+")
    hk := StrReplace(hk, "+", "Shift+")
    hk := StrReplace(hk, "!", "Alt+")
    hk := StrReplace(hk, "#", "Win+")
    return hk
}

; ═══════════════════════════════════════════════════════════════
; HOTKEYS
; ═══════════════════════════════════════════════════════════════

RegisterHotkeys() {
    Hotkey(CONFIG["convertKey"], (*) => Convert())
    Hotkey(CONFIG["undoKey"], (*) => UndoConversion())
}

; ═══════════════════════════════════════════════════════════════
; EXIT
; ═══════════════════════════════════════════════════════════════

ExitProgram() {
    LogMessage("Exiting...")
    ShowNotif("Goodbye!", "info")
    Sleep(500)
    ExitApp
}
