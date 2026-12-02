global ResultSpeakButton := {Text: ""}
global ResultEdit := 0
global ResultPinButton := 0
global ResultCopyButton := 0
global ResultPinned := false
global TestDirectory := A_Args[1]
global CONFIG_DIRECTORY := TestDirectory
global CONFIG_PATH := TestDirectory . "\YiDu.ini"
global AUTOSTART_SHORTCUT := TestDirectory . "\test-autostart.lnk"
global TestPackagedAutostart := false
global TestRestartOffers := 0
global TestPrivacyCancellations := 0
global PrivacyGui := 0
global AboutGui := 0
global TestDuringAutostart := 0
global TestSaveCancelAttempts := 0
global TestSaveCancelledBeforeCommit := false
global IS_PACKAGED := false
global ShowResultAtMouse := true
global TestPlaybackMode := "stopped"
global TestPlaybackPosition := 0
global TestPlaybackCount := 0
global TestPlaybackError := false
global TestMciErrorCommand := ""
global TestNotifications := []
global TestWorkerStops := 0
global TestConsent := true
global TestFirstRunCount := 0
global ActiveInputDialog := 0
global InputDrafts := Map()
global TestInputClipboard := "Alpha"
global TestVoiceScenario := ""
global TestVoiceSession := 0
global TestSelectedText := ""
global TranslationBusy := false
global ActiveTranslationRequest := 0
global TestTranslationResults := []
global TestTranslationErrors := []
global TestTranslationTransport := 0
global ResultGui := 0
global ResultView := 0
global TestInputError := ""
global TestTranslateHotkeyCount := 0
global TestSpeakHotkeyCount := 0

if A_Args[1] = "--screen-text-target" {
    targetGui := Gui("+AlwaysOnTop", "YiDu screen text test")
    targetButton := targetGui.AddButton("w190", "取字测试 Alpha")
    OnMessage(0x8001, DelayScreenTextCaption.Bind(targetButton))
    targetGui.AddEdit("w190 r3", "First line`n编辑框内容 Beta`nLast line")
    targetGui.AddEdit("w190 Password", "protected")
    DllCall("LoadLibraryW", "Str", "Msftedit.dll", "Ptr")
    richTarget := targetGui.AddCustom("ClassRICHEDIT50W w190 h65 +0x1004")
    ControlSetText("Line one`r`nRich document`r`nLine three", richTarget.Hwnd)
    targetGui.Show("x30 y30")
    SetTimer(ExitApp, -30000)
    return
}

if A_Args.Length > 1 && A_Args[2] = "--test-exit" {
    ; An error during global teardown can still leave ExitApp with a zero exit code.
    OnError((err, *) => (FileAppend(err.Message " " err.Stack Chr(10), "*"), -1))
    MonitorApplicationWindows(true)
    OnExit(ShutdownApplication)
    CreateResultWindow()
    ResultGui.Show()
    ExitApp()
}

OnError((err, *) => (FileAppend("FAIL: " err.Message " " err.Stack Chr(10), "*"), ExitApp(1)))
DetectHiddenWindows(true)

if A_Args.Length > 1 && A_Args[2] = "--test-placement" {
    Critical
    TestResultWindowPlacement()
    ExitApp()
}

; Keep timer callbacks out of deterministic state-transition checks.
Critical
try
{
    TestTraySettings()
    FileAppend("PASS: saved settings and quiet startup`n", "*")
    if TestTranslationOnly
    {
        TestTranslationCancellation()
        TestTranslationLanguages()
        TestResultSpeechControls()
        FileAppend("PASS: translation submission, cancellation, editing and drafts`n", "*")
        FileAppend(BuildEdgeSpeechWorkerPowerShell("request", "ready", DllCall("GetCurrentProcessId", "UInt")),
            TestDirectory . "\worker.ps1", "UTF-8")
        ExitApp(0)
    }
    TestWindowPainting()
    TestSettingsPersistence()
    FileAppend("PASS: unified settings, drafts, persistence, rollback, consent and packaged window`n", "*")
    TestHotkeySettings()
    FileAppend("PASS: hotkey recording, live rebinding, swaps, persistence, cancellation and rollback`n", "*")
    TestVoiceInputPlayback()
    FileAppend("PASS: retained speech input, playback controls, background playback and reopening`n", "*")
    TestTranslationCancellation()
    FileAppend("PASS: translation cancellation, late callbacks and subsequent requests`n", "*")
    TestTranslationLanguages()
    FileAppend("PASS: explicit source and target languages for all translation services`n", "*")
    TestSplitting()
    FileAppend("PASS: splitting`n", "*")
    TestPlaybackQueue()
    FileAppend("PASS: playback queue`n", "*")
    TestSpeechPause()
    FileAppend("PASS: pause, resume, segment boundaries and paused cleanup`n", "*")
    TestSpeechNavigation()
    FileAppend("PASS: segment navigation, interrupted prefetch, replay and paused selection`n", "*")
    TestResultSpeechControls()
    FileAppend("PASS: translation editing, speech and draft recovery`n", "*")
    TestFailuresAndCancellation()
    TestEdgeScreenText()
    FileAppend(BuildEdgeSpeechWorkerPowerShell("request", "ready", DllCall("GetCurrentProcessId", "UInt")),
        TestDirectory . "\worker.ps1", "UTF-8")
    FileAppend("PASS: splitting, playback queue, failures and cancellation`n", "*")
    ExitApp(0)
}
catch Error as testError
{
    try StopSpeech()
    FileAppend("FAIL: " . testError.Message . " (line " . testError.Line . ")`n" testError.Stack "`n", "*")
    ExitApp(1)
}

Assert(condition, message)
{
    if !condition
        throw Error(message)
}

MenuItemPosition(menu, label)
{
    count := DllCall("GetMenuItemCount", "Ptr", menu.Handle, "Int")
    Loop count
    {
        menuTextBuffer := Buffer(512, 0)
        DllCall("GetMenuStringW", "Ptr", menu.Handle, "UInt", A_Index - 1,
            "Ptr", menuTextBuffer.Ptr, "Int", 256, "UInt", 0x400)
        if StrGet(menuTextBuffer, "UTF-16") = label
            return A_Index - 1
    }
    return -1
}

TestTraySettings()
{
    global CONFIG, CONFIG_PATH
    global TestFirstRunCount, TestNotifications
    Assert(CONFIG.SpeechVoice = "zh-CN-XiaoyiNeural", "Default voice preserved")
    Assert(CONFIG.SpeechSpeed = 1, "Default speech speed")
    LoadConfig()
    Assert(IniRead(CONFIG_PATH, "Settings", "SpeechSpeed") = "1", "Default speech speed persisted")
    IniDelete(CONFIG_PATH, "Settings", "SpeechSpeed")
    LoadConfig()
    Assert(CONFIG.SpeechSpeed = 1, "Older config without speed")
    for invalidSpeed in ["fast", "3", "", "0", "-1"]
    {
        IniWrite(invalidSpeed, CONFIG_PATH, "Settings", "SpeechSpeed")
        LoadConfig()
        Assert(CONFIG.SpeechSpeed = 1, "Invalid speed falls back to normal")
    }
    IniWrite("1.5", CONFIG_PATH, "Settings", "SpeechSpeed")
    IniWrite(1, CONFIG_PATH, "Settings", "WindowTransparency")
    IniWrite("zh-HK-HiuGaaiNeural", CONFIG_PATH, "Settings", "SpeechVoice")
    IniWrite("dark", CONFIG_PATH, "Settings", "ColorTheme")
    IniWrite(1, CONFIG_PATH, "Settings", "PrivacyChoiceMade")
    LoadConfig()
    Assert(CONFIG.WindowTransparency && CONFIG.ColorTheme = "dark", "Saved appearance preserved")
    Assert(CONFIG.SpeechVoice = "zh-HK-HiuGaaiNeural", "Saved voice preserved")
    Assert(CONFIG.SpeechSpeed = 1.5, "Saved speech speed preserved")
    TestStartup()
    Assert(TestNotifications.Length = 0 && TestFirstRunCount = 0, "Existing user quiet startup")
    for label in ["上一段", "下一段", "暂停朗读", "继续朗读", "停止朗读"]
        Assert(MenuItemPosition(A_TrayMenu, label) = -1, "Idle tray omits " label)
    Assert(MenuItemPosition(A_TrayMenu, "屏幕取字`t" FormatHotkey(CONFIG.ScreenTextHotkey)) = -1, "Screen capture has no tray command")
    SetSpeechVoice("en-US-GuyNeural")
    Assert(IniRead(CONFIG_PATH, "Settings", "SpeechVoice") = "en-US-GuyNeural", "Quick voice choice persisted")
}


TestSettingsPersistence()
{
    global CONFIG, CONFIG_PATH, IS_PACKAGED, SettingsDialog, ShowResultAtMouse
    global TestRestartOffers, TestPrivacyCancellations
    global PrivacyGui, TestDuringAutostart, TestSaveCancelAttempts, TestSaveCancelledBeforeCommit
    ShowSettings()
    dialog := SettingsDialog
    dialog.ThemeList.Choose(3)
    dialog.Autostart.Value := true
    Assert(CONFIG.ColorTheme = "dark" && !IsAutostartEnabled(), "Edits remain drafts")
    CloseSettings(dialog)
    Assert(CONFIG.ColorTheme = "dark" && !IsAutostartEnabled(), "Cancel discards all pages")
    ShowSettings()
    dialog := SettingsDialog
    dialog.ThemeList.Choose(3)
    dialog.Transparency.Value := false
    dialog.ResultPosition.Value := false
    dialog.Autostart.Value := true
    dialog.Admin.Value := true
    dialog.ServiceList.Choose(2)
    dialog.SpeedList.Choose(GetSpeechSpeedIndex(2))
    dialog.Consent.Value := true
    PrivacyGui := SciterWindow("privacy", "", "Test privacy")
    privacyHwnd := PrivacyGui.Hwnd
    TestDuringAutostart := TryCancelSettingsSave.Bind(dialog)
    DispatchInputButton(dialog.SaveButton)
    Assert(!IsObject(SettingsDialog), "Confirming commits settings and closes the draft")
    Assert(TestSaveCancelAttempts = 1 && !TestSaveCancelledBeforeCommit, "Window events cannot interrupt settings persistence")
    Assert(!IsObject(PrivacyGui) && !DllCall("IsWindow", "Ptr", privacyHwnd), "Saving consent closes stale first-run disclosure")
    Assert(CONFIG.ColorTheme = "light" && !CONFIG.WindowTransparency && !ShowResultAtMouse, "Appearance and position applied")
    Assert(CONFIG.TranslationService = "youdao" && CONFIG.SpeechSpeed = 2 && CONFIG.OnlineServicesConsent, "Speech and service applied")
    Assert(IsAutostartEnabled() && CONFIG.RunAsAdmin && TestRestartOffers = 1, "Autostart applied and restart offered after save")
    LoadConfig()
    Assert(CONFIG.TranslationService = "youdao" && CONFIG.ColorTheme = "light" && CONFIG.RunAsAdmin, "All pages persist")
    ShowSettings(2)
    dialog := SettingsDialog
    RestoreSettingsDefaults(dialog)
    Assert(!dialog.Consent.Value && CONFIG.OnlineServicesConsent, "Default consent remains draft")
    Assert(dialog.ThemeList.Value = 3 && dialog.Admin.Value, "Restore defaults affects current page only")
    CloseSettings(dialog)
    ShowSettings()
    dialog := SettingsDialog
    dialog.Autostart.Value := false
    dialog.ThemeList.Choose(2)
    beforeFailure := FileRead(CONFIG_PATH)
    FileSetAttrib("+R", CONFIG_PATH)
    try
    {
        Assert(!SaveSettings(dialog), "Settings write failure reported")
        Assert(IsAutostartEnabled() && CONFIG.ColorTheme = "light" && FileRead(CONFIG_PATH) == beforeFailure, "Failure rolls back OS state and preserves all preferences")
    }
    finally FileSetAttrib("-R", CONFIG_PATH)
    CloseSettings(dialog)
    ShowSettings(2)
    dialog := SettingsDialog
    dialog.Consent.Value := false
    Assert(SaveSettings(dialog) && !CONFIG.OnlineServicesConsent && TestPrivacyCancellations = 1, "Revocation stops online work only after save")
    ShowSettings(2)
    dialog := SettingsDialog
    PrivacyGui := SciterWindow("privacy", "", "Test privacy")
    SetOnlineServicesConsent(true, PrivacyGui)
    Assert(CONFIG.OnlineServicesConsent && dialog.Consent.Value, "First-run choice updates an open settings draft")
    CloseSettings(dialog)
    PrivacyGui := SciterWindow("privacy", "", "Test privacy")
    SetOnlineServicesConsent(false, PrivacyGui)
    IS_PACKAGED := true
    try
    {
        ShowSettings()
        dialog := SettingsDialog
        Assert(!IsObject(dialog.Admin), "Packaged settings omit administrator option")
        dialog.Autostart.Value := true
        Assert(SaveSettings(dialog) && IsAutostartEnabled(), "Packaged autostart saves")
        SetAutostartEnabled(false)
    }
    finally
    {
        if IsObject(SettingsDialog)
            CloseSettings(SettingsDialog)
        IS_PACKAGED := false
        SetAutostartEnabled(false)
        CONFIG.RunAsAdmin := false
        WriteConfigSetting("RunAsAdmin", 0)
        SetupTrayMenu()
    }
}


TryCancelSettingsSave(dialog, *)
{
    global SettingsDialog, TestSaveCancelAttempts, TestSaveCancelledBeforeCommit
    TestSaveCancelAttempts += 1
    TestSaveCancelledBeforeCommit := IsObject(SettingsDialog)
    CloseSettings(dialog)
}


TestHotkeySettings()
{
    global CONFIG, CONFIG_PATH, SettingsDialog
    global TestTranslateHotkeyCount, TestSpeakHotkeyCount

    oldTranslation := CONFIG.Hotkey
    oldSpeech := CONFIG.SpeakHotkey
    oldScreenText := CONFIG.ScreenTextHotkey
    configBefore := FileRead(CONFIG_PATH)
    CONFIG.Hotkey := "^!F7"
    CONFIG.SpeakHotkey := "^!F8"
    WriteSettingsConfig(Map("Hotkey", CONFIG.Hotkey, "SpeakHotkey", CONFIG.SpeakHotkey))
    SetupTrayMenu()
    SetConfiguredHotkeysEnabled(true)
    try
    {
        IniWrite("preserved", CONFIG_PATH, "Other", "Example")
        ShowSettings(3)
        dialog := SettingsDialog

        StartHotkeyRecording(dialog, "Translation")
        SendRecordedHotkey("^!k")
        Assert(dialog.Recording = "" && CanonicalHotkey(dialog.TranslationHotkey) = CanonicalHotkey("^!k"), "InputHook captures full Ctrl Alt chord (recording=" . dialog.Recording . ", key=" . dialog.TranslationHotkey . ", candidate=" . dialog.Candidate . ")")
        StartHotkeyRecording(dialog, "Translation")
        SendRecordedHotkey("{Escape}")
        Assert(dialog.Recording = "" && SettingsDialog = dialog
            && CanonicalHotkey(dialog.TranslationHotkey) = CanonicalHotkey("^!k"), "Escape cancels capture without closing or changing binding")
        StartHotkeyRecording(dialog, "Speech")
        HandleSettingsActivation(0, 0, 0x0006, dialog.Gui.Hwnd)
        Assert(dialog.Recording = "" && !IsObject(dialog.Hook), "Deactivation releases keyboard capture")
        Assert(TestTranslateHotkeyCount = 0 && TestSpeakHotkeyCount = 0, "Recording does not run actions")

        StartHotkeyRecording(dialog, "Translation")
        SendRecordedHotkey("{Backspace}")
        Assert(dialog.TranslationHotkey = "" && !SaveSettings(dialog), "Empty binding rejected")
        dialog.TranslationHotkey := "^!F9"
        dialog.SpeechHotkey := "!^f9"
        Assert(!SaveSettings(dialog) && InStr(dialog.ErrorText.Text, "相同"), "Modifier order and case do not bypass duplicate validation")
        dialog.SpeechHotkey := "ordinary-key-does-not-exist"
        Assert(!SaveSettings(dialog), "Invalid key rejected")
        dialog.SpeechHotkey := "a"
        Assert(!SaveSettings(dialog), "Plain typing key rejected")
        Assert(CONFIG.Hotkey = "^!F7" && CONFIG.SpeakHotkey = "^!F8"
            && IniRead(CONFIG_PATH, "Settings", "Hotkey") = "^!F7", "Validation failures preserve runtime and disk settings")

        dialog.SpeechHotkey := "^!F10"
        dialog.ScreenTextHotkey := "!^F10"
        Assert(!SaveSettings(dialog) && InStr(dialog.ErrorText.Text, "屏幕取字"), "Screen text binding conflicts with speech")
        list := dialog.Gui.Element("mousePresets")
        list.Choose(7)
        dialog.Gui.Dispatch("mousePreset")
        Assert(dialog.ScreenTextHotkey = "!RButton", "Mouse preset selects Alt + right button without pressing it")
        for modifier in ["Alt", "Shift", "Ctrl"] {
            for button in ["LButton", "RButton", "MButton"] {
                DispatchInputButton(dialog.ScreenTextButton)
                vk := GetKeyVK(modifier)
                RecordHotkeyKeyDown(dialog, dialog.Hook, vk, 0)
                ; Deliver clicks to the settings view without invoking other desktop mouse shortcuts.
                down := Map("LButton", 0x201, "RButton", 0x204, "MButton", 0x207)[button]
                Critical "Off"
                PostMessage(down, 0, 0, dialog.Gui.View)
                PostMessage(down + 1, 0, 0, dialog.Gui.View)
                Sleep(-1)
                Critical
                RecordHotkeyKeyUp(dialog, dialog.Hook, vk, 0)
                Assert(dialog.Recording = "" && dialog.ScreenTextHotkey = HotkeyModifierForVK(vk) button,
                    "Settings records " modifier " + " button " (recorded " dialog.ScreenTextHotkey ")")
            }
        }
        Assert(SaveSettings(dialog) && !IsObject(SettingsDialog), "Save applies and closes window")
        Assert(CONFIG.Hotkey = "^!F9" && CONFIG.SpeakHotkey = "^!F10", "Saved shortcuts immediately active")
        Assert(IniRead(CONFIG_PATH, "Settings", "SpeakHotkey") = "^!F10"
            && IniRead(CONFIG_PATH, "Settings", "ScreenTextHotkey") = "^MButton"
            && IniRead(CONFIG_PATH, "Other", "Example") = "preserved", "Shortcuts persisted without losing other settings")
        TriggerTestHotkeys("^!{F9}^!{F10}")
        Assert(TestTranslateHotkeyCount = 1 && TestSpeakHotkeyCount = 1, "New shortcuts dispatch correct live actions (translate=" . TestTranslateHotkeyCount . ", speech=" . TestSpeakHotkeyCount . ")")
        TestScreenTextCapture()

        ApplyHotkeySettings(Map("Hotkey", "^!F11", "SpeakHotkey", "^!F12", "ScreenTextHotkey", "^!F15"))
        TriggerTestHotkeys("^!{F9}^!{F10}")
        Assert(TestTranslateHotkeyCount = 1 && TestSpeakHotkeyCount = 1, "Old bindings are disabled")
        ApplyHotkeySettings(Map("Hotkey", "^!F12", "SpeakHotkey", "^!F11", "ScreenTextHotkey", "^!F15"))
        TriggerTestHotkeys("^!{F12}")
        Assert(TestTranslateHotkeyCount = 2 && TestSpeakHotkeyCount = 1, "Swapping bindings preserves translation action")
        TriggerTestHotkeys("^!{F11}")
        Assert(TestSpeakHotkeyCount = 2, "Swapping bindings preserves speech action")

        ShowSettings(3)
        dialog := SettingsDialog
        RestoreHotkeyDefaults(dialog)
        Assert(dialog.TranslationHotkey = "^F1" && dialog.SpeechHotkey = "^F2"
            && dialog.ScreenTextHotkey = "^MButton" && CONFIG.Hotkey = "^!F12", "Restore defaults stays pending until save")
        CloseSettings(dialog)
        Assert(CONFIG.Hotkey = "^!F12" && IniRead(CONFIG_PATH, "Settings", "Hotkey") = "^!F12", "Cancel discards pending defaults")

        ShowSettings(3)
        dialog := SettingsDialog
        dialog.TranslationHotkey := "^!F13"
        dialog.SpeechHotkey := "^!F14"
        beforeFailure := FileRead(CONFIG_PATH)
        FileSetAttrib("+R", CONFIG_PATH)
        try
        {
            Assert(!SaveSettings(dialog) && SettingsDialog = dialog, "Write failure keeps settings window open")
            Assert(CONFIG.Hotkey = "^!F12" && CONFIG.SpeakHotkey = "^!F11"
                && FileRead(CONFIG_PATH) == beforeFailure, "Write failure rolls back runtime and file")
            temporaryPath := CONFIG_PATH . ".settings." . DllCall("GetCurrentProcessId", "UInt") . ".tmp"
            Assert(!FileExist(temporaryPath), "Failed save cleans temporary file")
        }
        finally FileSetAttrib("-R", CONFIG_PATH)
        CloseSettings(dialog)
        TriggerTestHotkeys("^!{F13}^!{F14}")
        Assert(TestTranslateHotkeyCount = 2 && TestSpeakHotkeyCount = 2, "Failed save leaves no new active bindings")
        TriggerTestHotkeys("^!{F12}^!{F11}")
        Assert(TestTranslateHotkeyCount = 3 && TestSpeakHotkeyCount = 3, "Rollback restores original callbacks after swap")
        LoadConfig()
        Assert(CONFIG.Hotkey = "^!F12" && CONFIG.SpeakHotkey = "^!F11", "Reload retains saved shortcuts")
    }
    finally
    {
        if IsObject(SettingsDialog)
            CloseSettings(SettingsDialog)
        SetConfiguredHotkeysEnabled(false)
        CONFIG.Hotkey := oldTranslation
        CONFIG.SpeakHotkey := oldSpeech
        CONFIG.ScreenTextHotkey := oldScreenText
        FileSetAttrib("-R", CONFIG_PATH)
        FileDelete(CONFIG_PATH)
        FileAppend(configBefore, CONFIG_PATH, "UTF-8")
        SetupTrayMenu()
    }
}

DelayScreenTextCaption(button, *) {
    button.Text := ""
    SetTimer(() => button.Text := "取字测试 Alpha", -100)
    return 1
}

SetTestCursorPosition(x, y) {
    previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try {
        if !DllCall("SetCursorPos", "Int", x, "Int", y)
            throw OSError()
    } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
}

TestResultWindowPlacement() {
    global ScreenTextGui, ResultGui, ShowResultAtMouse, TestSelectedText, TestTranslationTransport
    saved := GetPhysicalCursorPoint()
    TestSelectedText := "Monitor placement test"
    TestTranslationTransport := TestTranslationHttp()
    try {
        Loop MonitorGetCount() {
            previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
            try {
                MonitorGetWorkArea(A_Index, &left, &top, &right, &bottom)
                monitor := DllCall("MonitorFromPoint", "Int64", (top << 32) | (left & 0xffffffff), "UInt", 2, "Ptr")
                DllCall("Shcore\GetDpiForMonitor", "Ptr", monitor, "Int", 0, "UInt*", &dpi := 0, "UInt*", &dpiY := 0, "HRESULT")
            } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
            gap := Round(12 * dpi / 96)
            SetTestCursorPosition(left + 1, top + 1)
            point := GetPhysicalCursorPoint()
            Assert(point = (((top + 1) << 32) | ((left + 1) & 0xffffffff)), "Read physical pointer on each monitor")
            ShowScreenText({Text: "short", ReadFullText: 0}, point)
            TranslateText(true)
            for window in [ScreenTextGui, ResultGui] {
                GetPhysicalWindowRect(window.Hwnd, &x, &y)
                Assert(x = left + 1 + gap && y = top + 1 + gap, "Place " window.Title " beside the trigger on each monitor")
            }

            point := ((bottom - 1) << 32) | ((right - 1) & 0xffffffff)
            ShowScreenText({Text: RepeatText("long sample ", 400), ReadFullText: 0}, point)
            GetPhysicalWindowRect(ScreenTextGui.Hwnd, &x, &y, &width, &height)
            Assert(x >= left && y >= top && x + width = right - 1 - gap && y + height = bottom - 1 - gap,
                "Fit long capture above and left of the pointer on each monitor")
            OpenTranslationWindow(TestSelectedText, point)
            RenderTranslationResult(RepeatText("translated text ", 400))
            GetPhysicalWindowRect(ResultGui.Hwnd, &x, &y, &width, &height)
            Assert(x >= left && y >= top && x + width <= right && y + height <= bottom,
                "Growing translation stays in the work area of the original selection")
            OpenTranslationWindow("", point)
            GetPhysicalWindowRect(ResultGui.Hwnd, &x, &y, &width, &height)
            Assert(Abs(2 * x + width - left - right) <= 1 && Abs(2 * y + height - top - bottom) <= 1,
                "Center the translation draft on the trigger monitor")
            CloseScreenText(ScreenTextGui)
            ShowResultAtMouse := false
            ShowScreenText({Text: "short", ReadFullText: 0}, point)
            GetPhysicalWindowRect(ScreenTextGui.Hwnd, &x, &y, &width, &height)
            Assert(Abs(2 * x + width - left - right) <= 1 && Abs(2 * y + height - top - bottom) <= 1,
                "Center a new capture on its monitor when mouse placement is off")
            ShowResultAtMouse := true
        }
        FileAppend("PASS: result window placement on " MonitorGetCount() " monitor(s)`n", "*")
    } finally {
        SetTestCursorPosition((saved << 32) >> 32, saved >> 32)
        if IsObject(ScreenTextGui)
            CloseScreenText(ScreenTextGui)
        if IsObject(ResultGui)
            HideResultWindow()
    }
}

TestScreenTextCapture()
{
    global ScreenTextGui, CONFIG
    global TestConsent, TestTranslationTransport, ActiveTranslationRequest, ResultView, SpeechSession, SpeechBusy
    saved := ClipboardAll()
    cursor := GetPhysicalCursorPoint()
    Run(QuoteCommandArgument(A_AhkPath) " " QuoteCommandArgument(A_ScriptFullPath) " --screen-text-target", , , &pid)
    try {
        hwnd := WinWait("YiDu screen text test ahk_pid " pid, , 4)
        Assert(hwnd, "Screen text fixture is ready")
        target := "ahk_id " hwnd
        if MonitorGetCount() > 1 {
            previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
            try MonitorGetWorkArea(MonitorGetPrimary() = 1 ? 2 : 1, &left, &top)
            finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
            MoveWindowPhysical(hwnd, left + 32, top + 32)
        }
        Assert(WinWaitActive(target, , 4), "Screen text fixture is visible before pointing")
        A_Clipboard := "original"
        SendMessage(0x8001, 0, 0, , hwnd)
        ClickTestControlWithCtrlMiddle("Button1", target)
        WaitForScreenTextCapture()
        Assert(IsObject(ScreenTextGui) && ScreenTextGui.Element("text").Value == "取字测试 Alpha",
            "Hotkey reads the external button")
        Assert(A_Clipboard = "original" && ScreenTextGui.Element("copy").Enabled, "Capture preserves clipboard")
        firstWindow := ScreenTextGui
        ScreenTextGui.Dispatch("copy")
        Assert(A_Clipboard == "取字测试 Alpha", "Copy uses captured text")

        output := ScreenTextGui.Element("text")
        previousCapture := ScreenTextGui.Capture
        ClickTestControlWithCtrlMiddle("Edit1", target)
        WaitForScreenTextCapture(previousCapture)
        Assert(ScreenTextGui = firstWindow && output.Value == "编辑框内容 Beta", "Mouse shortcut reads the pointed line: " output.Value)
        Assert(ScreenTextGui.Element("scope").Visible && !ScreenTextGui.Capture.HasOwnProp("FullText"), "Full text is loaded on demand")
        ScreenTextGui.GetClientPos(, , , &lineHeight)
        DispatchInputButton(ScreenTextGui.Element("scope"))
        Assert(output.Value == "First line`n编辑框内容 Beta`nLast line", "Expand reads the complete document: " output.Value)
        ScreenTextGui.GetClientPos(, , , &expandedHeight)
        Assert(expandedHeight > lineHeight, "Expand fits the additional lines")
        output.Select(17, 21)
        selected := SubStr(output.Value, 18, 4)
        TestConsent := false
        ScreenTextGui.Dispatch("translate")
        ScreenTextGui.Dispatch("speak")
        Assert(!IsObject(ActiveTranslationRequest) && !SpeechBusy, "Result actions respect offline consent")
        TestConsent := true
        TestTranslationTransport := TestTranslationHttp()
        DispatchInputButton(ScreenTextGui.Element("translate"))
        Assert(ResultView.SourceEdit.Value == selected && IsObject(ActiveTranslationRequest), "Translate uses selected result text")
        HideResultWindow()
        ScreenTextGui.Show()
        output.Focus()
        output.Select(17, 21)
        DispatchInputButton(ScreenTextGui.Element("speak"))
        Assert(SpeechSession.Chunks[1] == selected, "Speech uses selected text")
        StopSpeech()
        DispatchInputButton(ScreenTextGui.Element("scope"))
        Assert(output.Value == "编辑框内容 Beta", "Collapse restores the original pointed line")
        DispatchInputButton(ScreenTextGui.Element("speak"))
        Assert(SpeechSession.Chunks[1] == output.Value, "Speech without a selection reads the displayed line")
        StopSpeech()
        Assert(A_Clipboard == "取字测试 Alpha", "Direct actions preserve clipboard")
        ScreenTextGui.GetClientPos(, , , &normalHeight)
        Assert(normalHeight = lineHeight, "Collapse restores the single-line height")
        normalTextHeight := RenderedPaneHeight(output)
        WinMaximize(ScreenTextGui)
        ScreenTextGui.GetClientPos(, , , &maxHeight)
        maxTextHeight := RenderedPaneHeight(output)
        Assert(maxHeight > normalHeight && Abs((maxTextHeight - normalTextHeight) - (maxHeight - normalHeight)) <= 2,
            "Screen text fills the maximized window even with a single line")
        WinRestore(ScreenTextGui)
        Assert(Abs(RenderedPaneHeight(output) - normalTextHeight) <= 1, "Screen text fits the restored window")
        PointAtTestControl("RICHEDIT50W1", target)
        richPoint := GetPhysicalCursorPoint()
        richCapture := ReadScreenTextAtPoint(richPoint)
        Assert(richCapture.ReadFullText && richCapture.Text != "" && !InStr(richCapture.Text, "`n"),
            "UIA TextPattern reads one visual line: " richCapture.Text)
        Assert(InStr(richCapture.ReadFullText.Call(), "Rich document"), "UIA document range remains usable after capture")
        previousCapture := ScreenTextGui.Capture
        ClickTestControlWithCtrlMiddle("Edit2", target)
        WaitForScreenTextCapture(previousCapture)
        Assert(ScreenTextGui.Element("text").Value = "" && !ScreenTextGui.Element("copy").Enabled
            && !ScreenTextGui.Element("speak").Enabled && !ScreenTextGui.Element("translate").Enabled && !ScreenTextGui.Element("scope").Visible,
            "Protected field clears previous content and disables copying")
        ScreenTextGui.Dispatch("close")
        Assert(!IsObject(ScreenTextGui), "Close releases the screen text window")
        TestScreenTextWindowLayout()
        FileAppend("PASS: mouse shortcut, screen text line and full document, selection actions, consent and maximize/restore`n", "*")
    } finally {
        if IsObject(ScreenTextGui)
            CloseScreenText(ScreenTextGui)
        if ProcessExist(pid)
            ProcessClose(pid)
        SetTestCursorPosition((cursor << 32) >> 32, cursor >> 32)
        A_Clipboard := saved
    }
}

TestEdgeScreenText()
{
    edge := EnvGet("ProgramFiles(x86)") "\Microsoft\Edge\Application\msedge.exe"
    if !FileExist(edge) {
        FileAppend("SKIP: Edge screen text fixture (browser unavailable)`n", "*")
        return
    }
    page := TestDirectory "\overlay.html"
    FileAppend('
    (
    <!doctype html><meta charset="utf-8"><title>YiDu Edge screen text test</title>
    <style>
      body { margin: 0; font: 20px/40px sans-serif }
      section, button { position: relative }
      span { position: absolute; inset: 0 }
    </style>
    <section>覆盖层下的正文<span role="group"></span></section>
    <button style="font: inherit">组合按钮<span role="img"></span></button>
    )', page, "UTF-8")
    Run(QuoteCommandArgument(edge) " --no-first-run --no-default-browser-check --disable-background-mode"
        " --disable-features=msEdgeFirstRunExperience --window-size=640,400"
        " --user-data-dir=" QuoteCommandArgument(TestDirectory "\edge-profile")
        " --app=" QuoteCommandArgument("file:///" StrReplace(page, "\", "/")), , , &pid)
    window := 0
    previousDpi := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try {
        window := WinWait("YiDu Edge screen text test ahk_pid " pid, , 10)
        Assert(window, "Edge test page opened")
        WinSetAlwaysOnTop(true, window)
        WinActivate(window)
        view := ControlGetHwnd("Chrome_RenderWidgetHostHWND1", window)
        GetPhysicalWindowRect(view, &left, &top)
        scale := DllCall("GetDpiForWindow", "Ptr", window) / 96
        for sample in [[15, 20, "覆盖层下的正文"], [15, 60, "组合按钮"], [240, 20, ""]] {
            x := left + Round(sample[1] * scale), y := top + Round(sample[2] * scale)
            point := (y << 32) | (x & 0xffffffff)
            Assert(ScreenTextWindowAt(point) = window, "Edge test page is visible at the test point")
            capture := ReadScreenTextAtPoint(point)
            Assert(capture.Text == sample[3], "Edge overlay at " sample[1] "," sample[2] " returned [" capture.Text "]")
        }
        FileAppend("PASS: Edge text under overlays, button icons and adjacent whitespace`n", "*")
    } finally {
        DllCall("SetThreadDpiAwarenessContext", "Ptr", previousDpi)
        if window
            WinClose(window)
        if ProcessWaitClose(pid, 5)
            ProcessClose(pid)
    }
}

TestScreenTextWindowLayout()
{
    global ShowResultAtMouse, ScreenTextGui
    previous := ShowResultAtMouse
    try {
        ShowResultAtMouse := true
        MonitorGetWorkArea(MonitorGetPrimary(), &left, &top, &right, &bottom)
        topLeft := (top << 32) | (left & 0xffffffff)
        bottomRight := ((bottom - 1) << 32) | ((right - 1) & 0xffffffff)
        short := {Text: "短句", ReadFullText: 0}
        ShowScreenText(short, topLeft)
        ObserveFooterPaint(ScreenTextGui)
        GetPhysicalWindowRect(ScreenTextGui.Hwnd, &x, &y, &shortWidth, &shortHeight)
        gap := Round(12 * A_ScreenDPI / 96)
        Assert(x = left + gap && y = top + gap, "New capture opens beside the capture point")

        sentence := "Some real life applications that use Sciter core engine for their UI – HTML/CSS under the hood."
        for sample in [sentence, sentence " " sentence, sentence "`n"] {
            ShowScreenText({Text: sample, ReadFullText: 0}, topLeft)
            AssertFooterPainted(ScreenTextGui, "Capture paints the fitted window immediately")
            expr := "String((el => el.clientHeight - el.scrollHeight)(document.$('#text')))"
            result := Buffer(16, 0)
            try {
                Assert(DllCall(Sciter.Fn(18), "Ptr", ScreenTextGui.View, "Str", expr, "UInt", StrLen(expr),
                    "Ptr", result), "Measure the rendered text area")
                spare := Number(Sciter.ReadString(result))
                Assert(spare >= 0 && spare < 8, "Text fits without clipping or a spare line")
            } finally DllCall(Sciter.Fn(130), "Ptr", result)
            if sample = sentence && right - left >= 740 * A_ScreenDPI / 96 {
                GetPhysicalWindowRect(ScreenTextGui.Hwnd, , , , &height)
                Assert(height = shortHeight, "The final word fits on the first line")
            }
        }

        longText := RepeatText("abcdefgh", 1200)
        ShowScreenText({Text: longText, ReadFullText: 0}, bottomRight)
        AssertFooterPainted(ScreenTextGui, "Long capture paints the enlarged window immediately")
        GetPhysicalWindowRect(ScreenTextGui.Hwnd, &x, &y, &width, &height)
        Assert(x >= left && y >= top && x + width = right - 1 - gap && y + height = bottom - 1 - gap,
            "Repeat capture near the bottom right flips both axes inside the work area")
        Assert(width > shortWidth && height > 2 * shortHeight && ScreenTextGui.Element("text").Value == longText,
            "An unbroken line wraps and grows the window while retaining the full text")

        ShowResultAtMouse := false
        ShowScreenText(short, topLeft)
        AssertFooterPainted(ScreenTextGui, "Short capture paints the smaller window immediately")
        GetPhysicalWindowRect(ScreenTextGui.Hwnd, &newX, &newY, &width, &height)
        Assert(newX = x && newY = y && width = shortWidth && height = shortHeight,
            "With mouse placement off, a shorter capture shrinks in place")
    } finally {
        ShowResultAtMouse := previous
        if IsObject(ScreenTextGui)
            CloseScreenText(ScreenTextGui)
    }
}

WaitForScreenTextCapture(previous := 0)
{
    Critical "Off"
    try {
        deadline := A_TickCount + 3000
        while A_TickCount < deadline {
            if IsObject(ScreenTextGui) && ScreenTextGui.HasOwnProp("Capture") && ScreenTextGui.Capture != previous
                return
            Sleep(10)
        }
        throw Error("Timed out waiting for the screen text capture")
    } finally Critical
}

PointAtTestControl(control, target)
{
    GetPhysicalWindowRect(ControlGetHwnd(control, target), &x, &y, &width, &height)
    SetTestCursorPosition(x + width // 2, y + height // 2)
}

ClickTestControlWithCtrlMiddle(control, target)
{
    PointAtTestControl(control, target)
    SendRecordedHotkey("^{Click Middle}")
}

SendRecordedHotkey(keys)
{
    SendLevel(1)
    Critical "Off"
    try
    {
        SendEvent(keys)
        ; InputHook suppresses modifier downs, so explicitly emit their matching ups.
        SendEvent("{LCtrl up}{RCtrl up}{LAlt up}{RAlt up}{LShift up}{RShift up}{LWin up}{RWin up}")
        Sleep(80)
    }
    finally
    {
        SendLevel(0)
        Critical
    }
}

TriggerTestHotkeys(keys)
{
    SendRecordedHotkey(keys)
}

TranslateFromHotkey(*)
{
    global TestTranslateHotkeyCount
    TestTranslateHotkeyCount += 1
}

SpeakFromHotkey(*)
{
    global TestSpeakHotkeyCount
    TestSpeakHotkeyCount += 1
}

InspectTestInput()
{
    global ActiveInputDialog, TestVoiceScenario
    Critical
    if !IsObject(ActiveInputDialog)
        return
    if TestVoiceScenario = "translation"
        InspectTranslationAlongsideSpeech()
    else
        InspectVoicePlaybackInput()
}

TestVoiceInputPlayback()
{
    global CONFIG, InputDrafts, TestVoiceSession, SpeechSession, SpeechBusy, ActiveInputDialog
    global TestSelectedText, TestVoiceScenario, TestInputError
    global TestPlaybackPosition
    savedVoice := CONFIG.SpeechVoice
    savedSpeed := CONFIG.SpeechSpeed
    InputDrafts.Clear()
    try
    {
        for scenario in ["start", "reopen-playing", "reopen-paused"]
        {
            if scenario = "reopen-paused"
                ToggleSpeechPause()
            TestVoiceScenario := scenario
            TestInputError := ""
            Critical "Off"
            SpeakText(false)
            InspectTestInput()
            Critical
            TestVoiceScenario := ""
            Assert(TestInputError = "", TestInputError)
            Assert(!IsObject(ActiveInputDialog), "Speech input can be dismissed")
            Assert(InputDrafts["voice"].Text == "  next text  ", "Dismissal retains exact editable text")
            if scenario != "reopen-paused"
                Assert(SpeechBusy && SpeechSession = TestVoiceSession, "Closing input does not stop or restart background speech")
        }
        Assert(!SpeechBusy, "Stopped or completed speech stays stopped after input closes")
        TestSelectedText := "selected text"
        SpeakText(true)
        Assert(IsObject(ActiveInputDialog) && ActiveInputDialog.Reading.Visible && !ActiveInputDialog.Edit.Visible
            && ActiveInputDialog.Reading.Value == TestSelectedText && IsReadOnly(ActiveInputDialog.Reading),
            "The hotkey opens the speech window and starts a read-only selection")
        CompleteTestChunk("audio", "", "0 0 8`n250 9 4")
        Assert(ActiveInputDialog.Reading.Op("selection", "selectionText") == "selected", "First spoken word is highlighted")
        TestPlaybackPosition := 260
        CheckSpeechPlayback()
        Assert(ActiveInputDialog.Reading.Op("selection", "selectionText") == "text", "Highlight follows the device clock")
        ToggleSpeechPause()
        TestPlaybackPosition := 0
        CheckSpeechPlayback()
        Assert(ActiveInputDialog.Reading.Op("selection", "selectionText") == "text", "Paused highlight stays on its word")
        StopSpeech()
        Assert(ActiveInputDialog.Edit.Visible && ActiveInputDialog.Edit.Value == TestSelectedText, "Stop restores the selected text for editing")
        dialog := ActiveInputDialog
        TestSelectedText := RepeatText("甲", 200) "`r`n" Chr(0x1F642) " 下一段"
        SpeakText(true)
        Assert(ActiveInputDialog = dialog && dialog.Gui.Element("nextChunk").Enabled,
            "The next hotkey selection reuses the same window and enables navigation")
        DispatchInputButton(dialog.Gui.Element("nextChunk"))
        CompleteTestChunk("audio", "", "0 4 3")
        Assert(dialog.Reading.Op("selection", "selectionText") == "下一段",
            "The next chunk highlights the correct UTF-16 range after a newline and emoji")
        DispatchInputButton(dialog.Gui.Element("previousChunk"))
        CompleteTestChunk("audio", "", "0 0 1")
        Assert(dialog.Reading.Op("selection", "selectionStart") = 0
            && dialog.Reading.Op("selection", "selectionText") == "甲", "Previous starts highlighting at the beginning")
    }
    finally
    {
        TestVoiceScenario := ""
        TestSelectedText := ""
        StopSpeech()
        if IsObject(ActiveInputDialog)
            CancelTranslationInput(ActiveInputDialog.Gui)
        InputDrafts.Clear()
        SetSpeechVoice(savedVoice)
        SetSpeechSpeed(savedSpeed)
    }
}

; Exercise Sciter's button behavior and the real native Sciter behavior callback.
DispatchInputButton(button)
{
    window := button.Window
    element := "document.getElementById('" button.Id "')"
    expr := element ".getAttribute('data-action')"
    result := Buffer(16, 0)
    try {
        Assert(DllCall(Sciter.Fn(18), "Ptr", window.View, "Str", expr, "UInt", StrLen(expr), "Ptr", result), "Read button action")
        action := Sciter.ReadString(result)
    } finally DllCall(Sciter.Fn(130), "Ptr", result)
    original := window.Actions[action]
    handled := false
    window.Actions[action] := (*) => (original.Call(), handled := true)
    try {
        expr := element ".click()"
        Assert(DllCall(Sciter.Fn(18), "Ptr", window.View, "Str", expr, "UInt", StrLen(expr), "Ptr", result), "Sciter button click")
        Critical "Off"
        deadline := A_TickCount + 2000
        while !handled && A_TickCount < deadline
            Sleep(10)
        Assert(handled, "Timed out waiting for button action " action)
    } finally {
        Critical
        if window.Actions.Has(action)
            window.Actions[action] := original
        DllCall(Sciter.Fn(130), "Ptr", result)
    }
}

InspectVoicePlaybackInput()
{
    global ActiveInputDialog, TestVoiceScenario, TestVoiceSession, TestInputError
    global SpeechSession, TestPlaybackCount, TestNotifications, CONFIG
    try
    {
        dialog := ActiveInputDialog
        if TestVoiceScenario = "start"
        {
            dialog.Edit.Value := " "
            DispatchInputButton(dialog.SubmitButton)
            Assert(!SpeechBusy, "Blank input does not start speech")
            dialog.Edit.Value := RepeatText("字", 900)
            DispatchInputButton(dialog.SubmitButton)
            Assert(dialog.Gui.Element("chunkNavigation").Visible
                && !dialog.Gui.Element("previousChunk").Enabled, "Speech navigation starts at the first segment")
            DispatchInputButton(dialog.Gui.Element("nextChunk"))
            Assert(dialog.Gui.Element("chunkPosition").Text = "2 / 3", "Speech window selects the next segment")
            Assert(MenuItemPosition(A_TrayMenu, "上一段") = -1 && MenuItemPosition(A_TrayMenu, "下一段") = -1,
                "Segment navigation stays in the window during playback")
            DispatchInputButton(dialog.Gui.Element("previousChunk"))
            Assert(dialog.Gui.Element("chunkPosition").Text = "1 / 3", "Speech window selects the previous segment")
            DispatchInputButton(dialog.CancelButton)
            Assert(!dialog.Gui.Element("chunkNavigation").Visible, "Stopping hides speech navigation")
            dialog.Edit.Value := "first text"
            DispatchInputButton(dialog.SubmitButton)
            Assert(dialog.Edit.Value == "first text" && !dialog.State.Confirmed, "Starting speech keeps input without submitting on later close")
            voice := SpeechSession.Voice
            rate := SpeechSession.Rate
            CompleteTestChunk()
            count := TestPlaybackCount
            DispatchInputButton(dialog.SubmitButton)
            Assert(SpeechSession.Paused, "Speech input pauses the current session")
            Assert(dialog.Reading.Visible && IsReadOnly(dialog.Reading) && !dialog.Edit.Visible,
                "Paused speech keeps a read-only view")
            SetSpeechVoice("en-US-JennyNeural")
            SetSpeechSpeed(1.25)
            Assert(SpeechSession.Chunks[1] = "first text" && SpeechSession.Voice = voice && SpeechSession.Rate = rate,
                "Voice and rate changes do not alter running speech")
            DispatchInputButton(dialog.SubmitButton)
            Assert(TestPlaybackCount = count, "Input resume does not restart playback")
            DispatchSpeechMenu("暂停朗读")
            SetupTrayMenu()
            Assert(MenuItemPosition(A_TrayMenu, "继续朗读") = 2 && MenuItemPosition(A_TrayMenu, "停止朗读") = 3,
                "Rebuilding the tray while paused restores the playback controls")
            DispatchSpeechMenu("继续朗读")
            Assert(!SpeechSession.Paused && MenuItemPosition(A_TrayMenu, "暂停朗读") = 2, "Tray resumes the session")
            DispatchSpeechMenu("停止朗读")
            Assert(MenuItemPosition(A_TrayMenu, "暂停朗读") = -1 && MenuItemPosition(A_TrayMenu, "停止朗读") = -1,
                "Stopping removes tray playback controls")
            Assert(dialog.Edit.Visible && dialog.Edit.Value == "first text", "Tray stop restores editable text")
            dialog.Edit.Value := "  next text  "
            DispatchInputButton(dialog.SubmitButton)
            Assert(SpeechSession.Chunks[1] == "  next text  " && SpeechSession.Voice = CONFIG.SpeechVoice
                && SpeechSession.Rate = "+25%", "Next reading uses edited text, voice and speed")
            CompleteTestChunk()
            FinishTestPlayback()
            Assert(dialog.Edit.Value == "  next text  ", "Natural completion preserves text")

            DispatchInputButton(dialog.SubmitButton)
            TestNotifications := []
            CompleteTestChunk("", "synthetic failure")
            Assert(TestNotifications.Length = 1 && dialog.Edit.Value == "  next text  ", "Synthesis failure permits retry without losing text")
            DispatchInputButton(dialog.SubmitButton)
            CompleteTestChunk()
            TestVoiceSession := SpeechSession
            dialog.Edit.Select(3, 7)
            PostMessage(0x0010, , , , "ahk_id " . dialog.Gui.Hwnd)
            Critical "Off"
            Sleep(30)
            Critical
        }
        else
        {
            paused := TestVoiceScenario = "reopen-paused"
            Assert(dialog.Edit.Value == "  next text  " && SpeechSession = TestVoiceSession,
                "Reopening restores text and controls existing session")
            Assert(dialog.Edit.Op("selection", "selectionStart") = 3 && dialog.Edit.Op("selection", "selectionEnd") = 7, "Reopening restores selection")
            if paused
            {
                DispatchInputButton(dialog.SubmitButton)
                DispatchInputButton(dialog.CancelButton)
                Assert(!SpeechBusy, "Stop ends the reopened speech session")
                DispatchInputButton(dialog.CancelButton)
            }
            else
                BlurTestInput(dialog)
        }
        Assert(!IsObject(ActiveInputDialog), "Dismissal closes speech input only")
    }
    catch Error as inputError
        TestInputError := inputError.Message " " inputError.Stack
    finally
    {
        if IsObject(ActiveInputDialog)
            CancelTranslationInput(ActiveInputDialog.Gui)
    }
}

GetSelectedText()
{
    global TestSelectedText
    return TestSelectedText
}

BlurTestInput(dialog)
{
    other := Gui(, "Focus loss test")
    try {
        other.Show("w120 h40")
        WinActivate(other)
        WinWaitActive(other, , 2)
        CloseInactiveInputWindow(dialog.Gui.Hwnd)
    } finally other.Destroy()
}

TestTranslationCancellation()
{
    global CONFIG, ActiveTranslationRequest, TranslationBusy, ResultGui, ResultView, ResultEdit
    global TestTranslationTransport, TestTranslationResults, TestTranslationErrors
    global SpeechBusy, SpeechSession
    savedService := CONFIG.TranslationService
    savedInterval := CONFIG.RequestPollIntervalMs
    CONFIG.RequestPollIntervalMs := 10
    ResultView := 0, ResultEdit := 0
    ResultGui := TestResultWindow()
    try
    {
        for service in ["google", "youdao"]
        {
            CONFIG.TranslationService := service
            for abortThrows in [false, true]
            {
                TestTranslationTransport := TestTranslationHttp(abortThrows)
                TranslationBusy := true
                StartTranslationRequest("pending", "en")
                Assert(IsObject(ActiveTranslationRequest) && !ResultGui.Hidden, "Pending translation shown")
                TestTranslationTransport.Completed := true
                resultCount := TestTranslationResults.Length
                HideResultWindow()
                Assert(!TranslationBusy && !IsObject(ActiveTranslationRequest), "Cancellation clears request and busy state")
                Assert(TestTranslationTransport.Aborts = 1 && ResultGui.Hidden, "Close aborts transport and hides result")
                Assert(TestTranslationTransport.DetachedOnAbort, "State detached before transport abort")
                CheckTranslationRequest()
                Critical "Off"
                Sleep(40)
                Critical
                Assert(TestTranslationTransport.Reads = 0, "Cancelled transport no longer polled")
                Assert(TestTranslationResults.Length = resultCount && TestTranslationErrors.Length = 0
                    && ResultGui.Hidden, "Late completion cannot reopen result or error")
            }
        }

        TestTranslationTransport := TestTranslationHttp()
        TranslationBusy := true
        StartTranslationRequest("new request", "en")
        Assert(IsObject(ActiveTranslationRequest), "New request starts after cancellation")
        TestTranslationTransport.Completed := true
        CheckTranslationRequest()
        Assert(!TranslationBusy && !IsObject(ActiveTranslationRequest), "New request finishes normally")
        Assert(TestTranslationResults[-1] = "translated", "New result delivered")
        StartTestSpeech()
        session := SpeechSession
        HideResultWindow()
        Assert(ResultGui.Hidden && TestTranslationTransport.Aborts = 0, "Closing completed result only hides it")
        Assert(SpeechBusy && SpeechSession = session, "Closing result preserves speech session")
        StopSpeech()
    }
    finally
    {
        CancelTranslationRequest()
        CONFIG.TranslationService := savedService
        CONFIG.RequestPollIntervalMs := savedInterval
        ResultGui := 0
    }
}

class TestTranslationHttp
{
    Aborts := 0
    Reads := 0
    Completed := false
    DetachedOnAbort := false
    __New(abortThrows := false)
    {
        this.AbortThrows := abortThrows
    }
    readyState
    {
        get
        {
            this.Reads++
            return this.Completed ? 4 : 1
        }
    }
    WaitForResponse(*)
    {
        this.Reads++
        return this.Completed
    }
    Abort()
    {
        global ActiveTranslationRequest, TranslationBusy
        this.Aborts++
        this.DetachedOnAbort := !IsObject(ActiveTranslationRequest) && !TranslationBusy
        if this.AbortThrows
            throw Error("Synthetic abort failure")
    }
}

class TestResultWindow
{
    Hidden := true
    Hide()
    {
        this.Hidden := true
    }
}

StartNextTranslationChunk(retryCurrent := false)
{
    global ActiveTranslationRequest, TestTranslationTransport, CONFIG
    ActiveTranslationRequest.ChunkIndex++
    ActiveTranslationRequest.Http := TestTranslationTransport
    ActiveTranslationRequest.StartedAt := A_TickCount
    SetTimer(CheckTranslationRequest, CONFIG.RequestPollIntervalMs)
}

ParseTestTranslationResponse(*)
{
    return "translated"
}

ShowTranslationResult(text, pending := false, editable := true)
{
    global TestTranslationResults, ResultGui, ResultEdit, ResultSpeakButton, ResultCopyButton
    TestTranslationResults.Push(text)
    if ResultGui is Gui
        RenderTranslationResult(text, pending, editable)
    else
        ResultGui.Hidden := false
}


TestTranslationLanguages()
{
    for service in ["tencent", "google", "youdao"]
    {
        request := BuildTranslationRequest(service, "hello & 世界", "zh", 1, 1, "ja")
        if service = "youdao"
            Assert(InStr(request.Body, "&from=ja&to=zh-CHS"), "Youdao uses explicit language pair")
        else if service = "google"
            Assert(InStr(request.Url, "&sl=ja&tl=zh-CN"), "Google uses explicit language pair")
        else
            Assert(InStr(request.Url, "source=ja&target=zh"), "Tencent uses explicit language pair")
        Assert(InStr(request.Body . request.Url, "hello%20%26%20"), "Source text encoded safely")
        request := BuildTranslationRequest(service, "hello", "en", 1, 1)
        Assert(InStr(request.Body . request.Url, service = "youdao" ? "from=Auto&to=en"
            : (service = "google" ? "sl=auto&tl=en" : "source=auto&target=en")), "Automatic source retains explicit target")
    }
    Assert(GetTranslationTargetLanguage("hello world") = "zh", "English defaults to Chinese")
    Assert(GetTranslationTargetLanguage("你好世界") = "en", "Chinese defaults to English")
    TestNewTranslationServices()
}


TestNewTranslationServices()
{
    for service in ["bing", "mymemory", "uapipro"]
        Assert(GetTranslationServiceIndex(service) > 0, service " can be selected and restored from settings")
    sample := '引号"、斜杠\和表情' . Chr(0x1F600) . "`r`n`t" . Chr(7)
    bing := BuildTranslationRequest("bing", sample, "zh", 1, 1)
    Assert(JsonParser.Parse(bing.Body)[1] == sample, "Bing preserves text through JSON encoding")
    Assert(InStr(bing.Url, "?to=zh-Hans") && !InStr(bing.Url, "from="), "Bing automatic source")
    Assert(InStr(BuildTranslationRequest("bing", "早安", "en", 1, 1, "zh").Url, "&from=zh-Hans"), "Bing explicit Chinese source")

    memory := BuildTranslationRequest("mymemory", "a+b & c", "zh", 1, 1)
    Assert(InStr(memory.Url, "Autodetect%7Czh-CN&q=a%2Bb%20%26%20c"), "MyMemory language pair and encoded text")
    longText := RepeatText("a", 498) . Chr(0x1F600) . RepeatText("中", 180)
    chunks := SplitTranslationText(longText, "mymemory")
    joined := ""
    for chunk in chunks
    {
        Assert(StrPut(chunk, "UTF-8") - 1 <= 500, "MyMemory chunk exceeds 500 UTF-8 bytes")
        firstUnit := Ord(SubStr(chunk, 1, 1)), lastUnit := Ord(SubStr(chunk, -1))
        Assert(!(firstUnit >= 0xDC00 && firstUnit <= 0xDFFF) && !(lastUnit >= 0xD800 && lastUnit <= 0xDBFF),
            "MyMemory split surrogate pair")
        joined .= chunk
    }
    Assert(chunks.Length > 1 && joined == longText, "MyMemory chunks preserve the original text")

    uapi := BuildTranslationRequest("uapipro", sample, "zh", 1, 1)
    body := JsonParser.Parse(uapi.Body)
    Assert(uapi.Url == "https://uapis.cn/api/v1/ai/translate?target_lang=zh" && uapi.Method = "POST"
        && body["text"] == sample && !body.Has("source_lang"), "UApiPro preserves text and requests automatic detection")
    uapi := BuildTranslationRequest("uapipro", "你好", "en", 1, 1, "zh")
    Assert(InStr(uapi.Url, "target_lang=en") && JsonParser.Parse(uapi.Body)["source_lang"] == "zh",
        "UApiPro sends the selected source and target languages")

    for service, json in Map("bing", '[{"translations":[{"text":"你好"}]}]',
        "mymemory", '{"responseStatus":200,"responseData":{"translatedText":"你好"}}',
        "uapipro", '{"data":{"translated_text":"你好"}}')
        Assert(ParseTranslationResponse(TestUtf8Response(json), service) == "你好", service " reads UTF-8 translation")

    for sampleError in [
        ["bing", 200, "[]", "未返回译文"], ["bing", 429, "", "限额"],
        ["mymemory", 200, '{"responseStatus":429,"responseData":{"translatedText":"LIMIT"}}', "额度"],
        ["uapipro", 200, '{"data":{}}', "未返回译文"], ["uapipro", 402, "", "积分"],
        ["uapipro", 429, "", "限额"]
    ] {
        message := ""
        try ParseTranslationResponse(TestUtf8Response(sampleError[3], sampleError[2]), sampleError[1])
        catch Error as err
            message := err.Message
        Assert(InStr(message, sampleError[4]), sampleError[1] " reports malformed responses or quota errors")
    }
}


TestUtf8Response(json, status := 200)
{
    stream := ComObject("ADODB.Stream")
    stream.Type := 2
    stream.Charset := "utf-8"
    stream.Open()
    try
    {
        stream.WriteText(json)
        stream.Position := 0
        stream.Type := 1
        return {Status: status, ResponseBody: stream.Read()}
    }
    finally stream.Close()
}

ShowTranslationError(message)
{
    global TestTranslationErrors, ResultGui
    TestTranslationErrors.Push(message)
    if ResultGui is Gui
        RenderTranslationResult("翻译失败：`r`n" . message, false, false)
    else
        ResultGui.Hidden := false
}



RepeatText(text, count)
{
    result := ""
    Loop count
        result .= text
    return result
}

TestSplitting()
{
    Assert(SplitSpeechText("").Length = 0, "Empty text")
    Assert(SplitSpeechText(" `r`n`t ").Length = 0, "Whitespace text")
    for text in ["Short text.", RepeatText("字", 3000),
        RepeatText("English words. ", 200), RepeatText("字", 199) . Chr(0x1F600) . RepeatText("字", 499) . Chr(0x1F600)]
    {
        chunks := SplitSpeechText(text)
        joined := ""
        for index, chunk in chunks
        {
            Assert(StrLen(chunk) <= (index = 1 ? 200 : 500), "Chunk size limit")
            codeUnit := Ord(SubStr(chunk, 1, 1))
            Assert(codeUnit < 0xDC00 || codeUnit > 0xDFFF, "Split surrogate pair")
            joined .= chunk
        }
        Assert(joined == text, "Text lost or duplicated")
    }

    sentence := RepeatText("字", 139) . "。”"
    paragraph := RepeatText("字", 349) . "`r`n"
    chunks := SplitSpeechText(sentence . paragraph . RepeatText("字", 700))
    Assert(chunks[1] == sentence, "First chunk sentence boundary")
    Assert(chunks[2] == paragraph, "Following chunk paragraph boundary")
    chunks := SplitSpeechText(RepeatText("word ", 200))
    Assert(SubStr(chunks[1], -1) = " ", "English word boundary")
}

StartTestSpeech(length := 1000)
{
    global TestNotifications, TestPlaybackError
    StopSpeech()
    TestPlaybackError := false
    TestNotifications := []
    StartEdgeSpeech(RepeatText("字", length), "zh-CN-XiaoyiNeural")
}

CompleteTestChunk(audio := "audio", errorMessage := "", timings := "1")
{
    global SpeechAudioPath, SpeechErrorPath, SpeechDonePath, SpeechWorkerRequestPath
    if FileExist(SpeechWorkerRequestPath)
        FileDelete(SpeechWorkerRequestPath)
    if audio != ""
        FileAppend(audio, SpeechAudioPath)
    if errorMessage != ""
        FileAppend(errorMessage, SpeechErrorPath, "UTF-8")
    FileAppend(timings, SpeechDonePath)
    CheckSpeechSynthesis()
}

FinishTestPlayback()
{
    global TestPlaybackMode
    TestPlaybackMode := "stopped"
    CheckSpeechPlayback()
}

TestPlaybackQueue()
{
    global SpeechSession, SpeechBusy, SpeechPendingIndex, SpeechStartedAt
    global SpeechWorkerRequestPath, SpeechMciAlias, TestPlaybackCount
    TestPlaybackCount := 0
    SetSpeechSpeed(1.5)
    StartTestSpeech()
    request := StrSplit(Trim(FileRead(SpeechWorkerRequestPath, "UTF-8")), "`n", "`r")
    Assert(request.Length = 6, "Worker request protocol")
    Assert(request[1] = Base64EncodeUtf8(SpeechSession.Chunks[1]), "First chunk payload")
    Assert(request[6] = Base64EncodeUtf8("+50%"), "First chunk uses selected speed")
    SetSpeechSpeed(2)
    Assert(SpeechSession.Rate = "+50%", "Active session keeps its starting speed")
    Assert(TestPlaybackCount = 0, "Playback before synthesis")
    CompleteTestChunk()
    firstPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    Assert(TestPlaybackCount = 1 && SpeechPendingIndex, "First playback and prefetch")
    request := StrSplit(Trim(FileRead(SpeechWorkerRequestPath, "UTF-8")), "`n", "`r")
    Assert(request[6] = Base64EncodeUtf8("+50%"), "Prefetched chunk keeps session speed")
    Assert(SpeechPendingIndex = 2, "Exactly one prefetched chunk")
    Assert(A_TickCount - SpeechStartedAt < 1000, "Per-chunk timeout reset")
    CompleteTestChunk()
    Assert(TestPlaybackCount = 1 && SpeechSession.AudioPaths.Has(2), "Prefetch waits for playback")
    Assert(!SpeechPendingIndex && SpeechSession.AudioPaths.Count = 2, "Bounded prefetch")
    FinishTestPlayback()
    Assert(FileExist(firstPath), "Played audio available for replay")
    Assert(TestPlaybackCount = 2 && SpeechPendingIndex, "Second playback and third synthesis")
    FinishTestPlayback()
    Assert(SpeechBusy && SpeechMciAlias = "", "Wait for slow synthesis")
    CompleteTestChunk()
    Assert(TestPlaybackCount = 3 && !SpeechPendingIndex, "Resume after slow synthesis")
    FinishTestPlayback()
    Assert(!SpeechBusy && !IsObject(SpeechSession) && !FileExist(firstPath), "Final playback cleans cached audio")
    StartTestSpeech(20)
    Assert(SpeechSession.Rate = "+100%", "Next session uses changed speed")
    StopSpeech()
}

AssertSpeechState(paused := false, busy := true)
{
    Assert(SpeechBusy = busy, "Speech busy state")
    if busy
        Assert(SpeechSession.Paused = paused, "Session pause state")
}

TestSpeechPause()
{
    global SpeechSession, SpeechMciAlias, SpeechPendingIndex, TestPlaybackCount
    global TestPlaybackMode, TestMciErrorCommand, TestNotifications

    StopSpeech()
    ToggleSpeechPause()
    AssertSpeechState(false, false)
    StartTestSpeech()
    ToggleSpeechPause()
    AssertSpeechState(true)
    count := TestPlaybackCount
    CompleteTestChunk()
    readyPath := SpeechSession.AudioPaths[1]
    CheckSpeechPlayback()
    UpdateSpeechQueue()
    Assert(TestPlaybackCount = count && SpeechMciAlias = "" && FileExist(readyPath), "Pause before first audio prevents playback")
    Assert(!SpeechPendingIndex && SpeechSession.AudioPaths.Count = 1, "Paused synthesis keeps one ready segment")
    ToggleSpeechPause()
    AssertSpeechState()
    Assert(TestPlaybackCount = count + 1 && SpeechPendingIndex, "Resume starts ready segment and prefetch")
    playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    alias := SpeechMciAlias
    rate := SpeechSession.Rate
    ToggleSpeechPause()
    AssertSpeechState(true)
    Assert(TestPlaybackMode = "paused", "MCI pause sent")
    CompleteTestChunk()
    readyPath := SpeechSession.AudioPaths[2]
    CheckSpeechPlayback()
    UpdateSpeechQueue()
    Assert(FileExist(playingPath) && FileExist(readyPath) && SpeechMciAlias = alias, "Paused playback retains audio and device")
    Assert(TestPlaybackCount = count + 1 && SpeechSession.AudioPaths.Count = 2, "Prefetch cannot advance during pause")
    SetSpeechSpeed(0.75)
    for attempt in [1, 2, 3]
    {
        ToggleSpeechPause()
        AssertSpeechState()
        Assert(TestPlaybackMode = "playing" && SpeechMciAlias = alias
            && SpeechSession.AudioPaths[SpeechSession.CurrentIndex] = playingPath, "Resume keeps current segment and device")
        Assert(TestPlaybackCount = count + 1 && SpeechSession.Rate = rate, "Resume does not restart or change session rate")
        ToggleSpeechPause()
    }
    StopSpeech()
    AssertSpeechState(false, false)
    Assert(!FileExist(playingPath) && !FileExist(readyPath), "Stop while paused cleans current and prefetched audio")

    StartTestSpeech()
    CompleteTestChunk()
    FinishTestPlayback()
    Assert(SpeechMciAlias = "" && SpeechPendingIndex, "Waiting at segment boundary")
    ToggleSpeechPause()
    count := TestPlaybackCount
    CompleteTestChunk()
    AssertSpeechState(true)
    Assert(TestPlaybackCount = count, "Boundary pause holds next segment")
    ToggleSpeechPause()
    Assert(TestPlaybackCount = count + 1 && SpeechPendingIndex, "Boundary resume starts next segment")
    StopSpeech()

    StartTestSpeech()
    CompleteTestChunk()
    CompleteTestChunk()
    playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    TestPlaybackMode := "stopped"
    count := TestPlaybackCount
    ToggleSpeechPause()
    CheckSpeechPlayback()
    AssertSpeechState(true)
    Assert(FileExist(playingPath), "Pause at completed segment retains queue until resumed")
    ToggleSpeechPause()
    Assert(SpeechSession.CurrentIndex = 2 && TestPlaybackCount = count + 1, "Resume advances completed segment exactly once")
    StopSpeech()

    StartTestSpeech(20)
    ToggleSpeechPause()
    ToggleSpeechPause()
    CompleteTestChunk()
    ToggleSpeechPause()
    ToggleSpeechPause()
    FinishTestPlayback()
    AssertSpeechState(false, false)

    StartTestSpeech(20)
    ToggleSpeechPause()
    CompleteTestChunk()
    readyPath := SpeechSession.AudioPaths[1]
    StartEdgeSpeech("replacement", "en-US-JennyNeural")
    AssertSpeechState()
    Assert(!FileExist(readyPath), "Replacement clears paused audio")
    StopSpeech()

    for failedCommand in ["pause ", "resume "]
    {
        StartTestSpeech()
        CompleteTestChunk()
        playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
        if failedCommand = "resume "
            ToggleSpeechPause()
        TestMciErrorCommand := failedCommand
        ToggleSpeechPause()
        TestMciErrorCommand := ""
        AssertSpeechState(false, false)
        Assert(TestNotifications.Length = 1 && !FileExist(playingPath), "Pause or resume failure reports error and cleans audio")
    }
}

TestSpeechNavigation()
{
    global SpeechSession, SpeechPendingIndex, SpeechAudioPath, SpeechWorkerRequestPath
    global SpeechMciAlias, TestWorkerStops, TestPlaybackCount
    StartTestSpeech()
    pendingPath := SpeechAudioPath
    FileAppend("partial", pendingPath)
    ChangeSpeechChunk(-1)
    Assert(SpeechPendingIndex = 1, "Previous at the beginning keeps the request")
    ChangeSpeechChunk(1)
    Assert(!FileExist(pendingPath) && SpeechPendingIndex = 2, "Skipping cancels unfinished audio")
    ChangeSpeechChunk(1)
    ChangeSpeechChunk(1)
    request := StrSplit(FileRead(SpeechWorkerRequestPath, "UTF-8"), "`n")
    Assert(SpeechSession.CurrentIndex = 3 && SpeechPendingIndex = 3
        && request[1] = Base64EncodeUtf8(SpeechSession.Chunks[3]), "Rapid skips request only the selected segment")
    ToggleSpeechPause()
    count := TestPlaybackCount
    CompleteTestChunk()
    lastPath := SpeechSession.AudioPaths[3]
    ChangeSpeechChunk(-1)
    Assert(SpeechSession.Paused && SpeechSession.CurrentIndex = 2 && SpeechMciAlias = ""
        && TestPlaybackCount = count, "Selecting a segment while paused stays silent")
    ToggleSpeechPause()
    CompleteTestChunk()
    secondPath := SpeechSession.AudioPaths[2]
    Assert(!SpeechPendingIndex && TestPlaybackCount = count + 1, "Resume plays the selection and reuses cached lookahead")
    ChangeSpeechChunk(1)
    ChangeSpeechChunk(-1)
    Assert(SpeechSession.CurrentIndex = 2 && TestPlaybackCount = count + 3 && !SpeechPendingIndex,
        "Both directions replay cached audio immediately")
    FinishTestPlayback()
    Assert(SpeechSession.CurrentIndex = 3 && TestPlaybackCount = count + 4, "Automatic playback follows the new selection")
    FinishTestPlayback()
    Assert(!SpeechBusy && !FileExist(lastPath) && !FileExist(secondPath), "Navigation cache cleared after completion")

    StartTestSpeech()
    CompleteTestChunk()
    stops := TestWorkerStops
    ChangeSpeechChunk(1)
    Assert(SpeechPendingIndex = 2 && TestWorkerStops = stops && SpeechMciAlias = "",
        "Skipping to an in-flight prefetch keeps that request")
    CompleteTestChunk()
    Assert(SpeechSession.CurrentIndex = 2 && SpeechMciAlias != "", "Prefetched target starts when ready")
    ChangeSpeechChunk(-1)
    Assert(SpeechSession.CurrentIndex = 1 && SpeechMciAlias != "" && !SpeechPendingIndex,
        "Returning to the first segment cancels obsolete prefetch")
    StopSpeech()
    ChangeSpeechChunk(1)
    Assert(!SpeechBusy, "An idle skip cannot start playback")
}

DispatchSpeechMenu(label)
{
    commandId := DllCall("GetMenuItemID", "Ptr", A_TrayMenu.Handle,
        "Int", MenuItemPosition(A_TrayMenu, label), "UInt")
    PostMessage(0x0111, commandId, 0, , "ahk_id " . A_ScriptHwnd)
    Critical "Off"
    Sleep(30)
    Critical
}

TestResultSpeechControls()
{
    global ResultGui, ResultView, ResultEdit, ResultSpeakButton, ResultCopyButton, TestTranslationTransport
    saved := ClipboardAll()
    try {
        A_Clipboard := "initial original"
        TranslateFromTray()
        Assert(ResultView.SourceEdit.Value = A_Clipboard && !ResultEdit.Visible, "Open source draft")
        TestFirstTranslationMaximize(ResultGui)
        DispatchInputButton(ResultView.ToggleButton)
        Assert(!ResultView.Expanded && !ResultView.SourceEdit.Visible, "Collapse via DOM click")
        PasteTranslationSource()
        Assert(ResultView.Expanded && ResultView.SourceEdit.Value == A_Clipboard, "Paste expands source")
        RenderTranslationResult("Unicode <b>原文</b> & " Chr(0x1F642))
        Assert(ResultEdit.Value == "Unicode <b>原文</b> & " Chr(0x1F642), "Unicode text stays literal")
        TestTranslationSpeechNavigation()
        TestTranslationWindowActivation()
        TestTranslationInputKeys()
        TestTranslationActionAndSwap()
        TestTranslationAlongsideSpeech()
    } finally {
        A_Clipboard := saved
        SetTimer(FitTranslationWindow, 0)
        SetTimer(RestoreCopyButtonFeedback, 0)
        CancelTranslationRequest()
        StopSpeech()
        if IsObject(ResultGui)
            ResultGui.Destroy()
        ResultGui := 0, ResultView := 0, ResultEdit := 0, ResultCopyButton := 0
        ResultSpeakButton := {Text: "朗读译文"}
    }
}

TestTranslationSpeechNavigation()
{
    global ResultGui, ResultView, ResultEdit, SpeechSession
    for pane in [[ResultView.SourceEdit, "saySource"], [ResultEdit, "sayResult"]] {
        original := pane[1].Value
        try {
            pane[1].Value := RepeatText("字", 900)
            HandleTranslationTextChange(pane[1])
            DispatchInputButton(ResultGui.Element(pane[2]))
            Assert(ResultGui.Element("chunkNavigation").Visible, "Show navigation for the active translation pane")
            DispatchInputButton(ResultGui.Element("nextChunk"))
            DispatchInputButton(ResultGui.Element("nextChunk"))
            Assert(ResultGui.Element("chunkPosition").Text = "3 / 3" && !ResultGui.Element("nextChunk").Enabled,
                "Translation window navigation stops at the last segment")
            DispatchInputButton(ResultGui.Element("previousChunk"))
            Assert(SpeechSession.CurrentIndex = 2, "Translation window can go back")
        } finally {
            StopSpeech()
            pane[1].Value := original
            HandleTranslationTextChange(pane[1])
        }
    }
}

TestWindowPainting()
{
    for page in ["screen-text", "translation", "speech", "settings", "privacy", "about"] {
        resizable := page = "screen-text" || page = "translation" || page = "speech"
        window := SciterWindow(page, resizable ? "+Resize" : "-MaximizeBox -MinimizeBox", "YiDu paint test")
        try {
            ObserveFooterPaint(window)
            window.Show("Hide w480 h260")
            ; Reproduce the reported state: the frame grew while the embedded view kept its old size.
            DllCall("MoveWindow", "Ptr", window.View, "Int", 0, "Int", 0, "Int", 320, "Int", 120, "Int", false)
            window.Show()
            AssertFooterPainted(window, page " first show")
            if resizable {
                ; Check before the next message-loop paint or any AutoHotkey window delay.
                for size in [[680, 460], [540, 310]] {
                    DllCall("SetWindowPos", "Ptr", window.Hwnd, "Ptr", 0, "Int", 0, "Int", 0,
                        "Int", size[1] * A_ScreenDPI // 96, "Int", size[2] * A_ScreenDPI // 96, "UInt", 0x16)
                    AssertFooterPainted(window, page " resize")
                }
                DllCall("ShowWindow", "Ptr", window.Hwnd, "Int", 3) ; SW_MAXIMIZE
                AssertFooterPainted(window, page " maximize")
                DllCall("ShowWindow", "Ptr", window.Hwnd, "Int", 9) ; SW_RESTORE
                AssertFooterPainted(window, page " restore")
            }
        } finally window.Destroy()
    }
    FileAppend("PASS: all six windows paint at their current client size`n", "*")
}

ObserveFooterPaint(window)
{
    ; Read the last painted footer bounds without forcing Sciter to lay out or repaint.
    script := "
    (
        const footer = document.$('footer');
        let bounds = '';
        footer.paintForeground = () => {
            bounds = footer.state.box('rect', 'border', 'window', true).slice(2).join(',');
        };
        globalThis.paintedFooterBounds = () => bounds;
    )"
    result := Buffer(16, 0)
    try Assert(DllCall(Sciter.Fn(18), "Ptr", window.View, "Str", script, "UInt", StrLen(script), "Ptr", result),
        "Observe footer paint")
    finally DllCall(Sciter.Fn(130), "Ptr", result)
}

AssertFooterPainted(window, scenario)
{
    rect := Buffer(16)
    DllCall("GetClientRect", "Ptr", window.Hwnd, "Ptr", rect)
    expected := NumGet(rect, 8, "Int") "," NumGet(rect, 12, "Int")
    painted := window.Call("paintedFooterBounds")
    Assert(painted = expected, scenario " (painted [" painted "], expected [" expected "])")
}

TestFirstTranslationMaximize(window)
{
    ObserveFooterPaint(window)
    GetPhysicalWindowRect(window.Hwnd, &startX, &startY)
    other := Gui(, "Translation focus test")
    try {
        if MonitorGetCount() > 1 {
            MonitorGetWorkArea(MonitorGetPrimary() = 1 ? 2 : 1, &left, &top)
            WinMove(left + 32, top + 32, , , window)
        }
        GetPhysicalWindowRect(window.Hwnd, &normalX, &normalY, &normalWidth, &normalHeight)
        monitor := DllCall("MonitorFromWindow", "Ptr", window.Hwnd, "UInt", 2, "Ptr")
        ; The system command returns synchronously, without WinMaximize's post-command delay.
        DllCall("SendMessageW", "Ptr", window.Hwnd, "UInt", 0x0112, "UPtr", 0xF030, "Ptr", 0, "Ptr")
        Assert(DllCall("IsZoomed", "Ptr", window.Hwnd), "Translation window maximizes")
        AssertFooterPainted(window, "First maximize paints the footer at the new bottom-right corner")
        other.Show("w160 h80")
        Assert(WinWaitActive(other, , 2), "Another window takes focus")
        CloseInactiveResultWindow(window.Hwnd)
        Assert(DllCall("IsWindowVisible", "Ptr", window.Hwnd), "Maximized translation stays visible on focus loss")
        window.Dispatch("close")
        Assert(!DllCall("IsWindowVisible", "Ptr", window.Hwnd), "Explicit close hides the maximized translation")
        TranslateFromTray()
        Assert(DllCall("IsWindowVisible", "Ptr", window.Hwnd) && DllCall("IsZoomed", "Ptr", window.Hwnd)
            && DllCall("MonitorFromWindow", "Ptr", window.Hwnd, "UInt", 2, "Ptr") = monitor,
            "Tray reopens the maximized translation on its original monitor")
        WinRestore(window)
        GetPhysicalWindowRect(window.Hwnd, &x, &y, &width, &height)
        Assert(x = normalX && y = normalY && width = normalWidth && height = normalHeight,
            "Restore retains the original translation window position and size")
        other.Show()
        Assert(WinWaitActive(other, , 2), "Another window takes focus after restore")
        CloseInactiveResultWindow(window.Hwnd)
        Assert(!DllCall("IsWindowVisible", "Ptr", window.Hwnd), "Restored unpinned translation hides on focus loss")
    } finally {
        other.Destroy()
        if DllCall("IsZoomed", "Ptr", window.Hwnd)
            WinRestore(window)
        MoveWindowPhysical(window.Hwnd, startX, startY)
        window.Show()
    }
}

RenderedPaneHeight(edit)
{
    ; Flush pending Sciter layout before reading the on-screen box.
    DllCall(Sciter.Fn(19), "Ptr", edit.Window.View) ; SciterUpdateWindow
    return edit.Op("height")
}

IsReadOnly(edit)
{
    result := Buffer(16, 0)
    expr := "document.getElementById('" edit.Id "').hasAttribute('readonly')"
    try {
        Assert(DllCall(Sciter.Fn(18), "Ptr", edit.Window.View, "Str", expr, "UInt", StrLen(expr), "Ptr", result), "Read edit state")
        return NumGet(result, 8, "Int") != 0
    } finally DllCall(Sciter.Fn(130), "Ptr", result)
}

TestTranslationAlongsideSpeech()
{
    global ActiveInputDialog, InputDrafts, TestVoiceScenario, TestInputError
    global TestSelectedText, TestTranslationTransport
    savedDraft := InputDrafts.Has("voice") ? InputDrafts["voice"] : 0
    savedSelection := TestSelectedText
    savedTransport := TestTranslationTransport
    try
    {
        HideResultWindow()
        TestVoiceScenario := "translation"
        TestInputError := ""
        Critical "Off"
        SpeakText(false)
        InspectTestInput()
        Critical
        Assert(TestInputError = "", TestInputError)
        Assert(!IsObject(ActiveInputDialog), "Coexistence test closes speech input")
    }
    finally
    {
        Critical
        TestVoiceScenario := ""
        if IsObject(ActiveInputDialog)
            CancelTranslationInput(ActiveInputDialog.Gui)
        HideResultWindow()
        TestSelectedText := savedSelection
        TestTranslationTransport := savedTransport
        if IsObject(savedDraft)
            InputDrafts["voice"] := savedDraft
        else if InputDrafts.Has("voice")
            InputDrafts.Delete("voice")
    }
}

InspectTranslationAlongsideSpeech()
{
    global ActiveInputDialog, ResultGui, ResultView, ActiveTranslationRequest
    global TestInputError, TestSelectedText, TestTranslationTransport
    try
    {
        dialog := ActiveInputDialog
        dialog.Edit.Value := "  pinned speech draft  "
        ToggleInputPinned(dialog.State, dialog.Gui, dialog.PinButton)
        dialog.Gui.Show()
        WinActivate("ahk_id " . dialog.Gui.Hwnd)
        TranslateFromTray()
        Assert(DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
            && WinActive("ahk_id " . ResultGui.Hwnd),
            "Tray translation opens and activates translation instead of pinned speech input")
        CloseInactiveInputWindow(dialog.Gui.Hwnd)
        Assert(ActiveInputDialog = dialog && DllCall("IsWindowVisible", "Ptr", dialog.Gui.Hwnd)
            && dialog.State.Pinned && (WinGetExStyle("ahk_id " . dialog.Gui.Hwnd) & 8)
            && dialog.Edit.Value == "  pinned speech draft  ",
            "Opening translation preserves pinned speech input and its exact text")

        HideResultWindow()
        TestSelectedText := "selection alongside pinned speech"
        TestTranslationTransport := TestTranslationHttp()
        TranslateText(true)
        Assert(DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
            && WinActive("ahk_id " . ResultGui.Hwnd)
            && ResultView.SourceEdit.Value = TestSelectedText
            && IsObject(ActiveTranslationRequest)
            && ActiveTranslationRequest.Chunks[1] = TestSelectedText,
            "Selected-text translation opens its window and submits while speech input is pinned")
        Assert(ActiveInputDialog = dialog && dialog.State.Pinned
            && dialog.Edit.Value == "  pinned speech draft  ",
            "Selected-text translation preserves speech input and pin state")
        HideResultWindow()
        SpeakText(false)
        Assert(ActiveInputDialog = dialog && WinActive("ahk_id " . dialog.Gui.Hwnd),
            "Reopening speech reuses and activates its existing window")
    }
    catch Error as inputError
        TestInputError := inputError.Message " " inputError.Stack
    finally
    {
        if IsObject(ActiveInputDialog)
            CancelTranslationInput(ActiveInputDialog.Gui)
    }
}



TestTranslationWindowActivation()
{
    global ResultGui, ResultView, ResultEdit, ResultPinned, TranslationBusy, TestTranslationTransport
    other := Gui(, "Translation focus test")
    popup := Gui("+Owner" . ResultGui.Hwnd, "Translation owned popup test")
    OnMessage(0x0006, HandleWindowActivation)
    try
    {
        ResultView.SourceEdit.Value := "retained source draft"
        ResultEdit.Value := "retained translation"
        OpenTranslationWindow()
        WinWaitActive("ahk_id " . ResultGui.Hwnd, , 2)
        CloseInactiveResultWindow(ResultGui.Hwnd)
        Assert(DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd), "Active translation remains visible")

        ToggleResultPinned()
        other.Show("w200 h80")
        WinWaitActive("ahk_id " . other.Hwnd, , 2)
        Critical "Off"
        Sleep(40)
        Critical
        Assert(DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd), "Pinned translation survives real focus loss")
        ToggleResultPinned()
        CloseInactiveResultWindow(ResultGui.Hwnd + 1)
        Assert(DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd), "Stale focus callbacks leave the window alone")

        OpenTranslationWindow()
        popup.Show("w200 h80")
        WinWaitActive("ahk_id " . popup.Hwnd, , 2)
        Critical "Off"
        Sleep(40)
        Critical
        Assert(DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd), "Owned popup does not dismiss translation")
        popup.Hide()

        OpenTranslationWindow()
        other.Show()
        WinWaitActive("ahk_id " . other.Hwnd, , 2)
        Critical "Off"
        Sleep(40)
        Critical
        Assert(!DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd), "Unpinned translation hides after real focus loss")
        Assert(ResultView.SourceEdit.Value = "retained source draft" && ResultEdit.Value = "retained translation",
            "After blur: " ResultView.SourceEdit.Value " / " ResultEdit.Value)
        OpenTranslationWindow()
        Assert(ResultView.SourceEdit.Value = "retained source draft" && ResultEdit.Value = "retained translation",
            "Reopening restores both text panes")

        TestTranslationTransport := TestTranslationHttp()
        RetranslateFromWindow()
        other.Show()
        WinWaitActive("ahk_id " . other.Hwnd, , 2)
        Critical "Off"
        Sleep(40)
        Critical
        Assert(!TranslationBusy && TestTranslationTransport.Aborts = 1
            && !DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd),
            "Focus loss cancels pending translation so callbacks cannot reopen it")
    }
    finally
    {
        OnMessage(0x0006, HandleWindowActivation, 0)
        SetTimer(FitTranslationWindow, 0)
        CancelTranslationRequest()
        if ResultPinned
            ToggleResultPinned()
        popup.Destroy()
        other.Destroy()
        ResultView.SourceEdit.Value := "initial original"
        ResultEdit.Value := ""
    }
}




TestTranslationInputKeys()
{
    global ResultGui, ResultView, TranslationBusy, ActiveTranslationRequest, TestTranslationTransport
    OnMessage(0x0100, HandleInputKeyDown)
    try
    {
        ClearTranslationSource()
        ResultGui.Show()
        WinActivate("ahk_id " . ResultGui.Hwnd)
        WinWaitActive("ahk_id " . ResultGui.Hwnd, , 2)
        ResultView.SourceEdit.Value := "first line`r`nsecond line"
        original := ResultView.SourceEdit.Value
        TestTranslationTransport := TestTranslationHttp()
        SendTranslationInputKeys("^{Enter}")
        Assert(TranslationBusy && StrReplace(ActiveTranslationRequest.Chunks[1], "`r") = StrReplace(original, "`r")
            && ResultView.SourceEdit.Value = original, "Ctrl Enter submits multiline source without adding a newline")
        request := ActiveTranslationRequest
        transport := TestTranslationTransport
        TestTranslationTransport := TestTranslationHttp()
        SendTranslationInputKeys("^{Enter}")
        Assert(transport.Aborts = 1 && ActiveTranslationRequest != request,
            "Ctrl Enter replaces a pending request instead of cancelling the action")
    }
    finally
    {
        OnMessage(0x0100, HandleInputKeyDown, 0)
        ClearTranslationSource()
    }
}


SendTranslationInputKeys(keys)
{
    global ResultGui
    Critical "Off"
    try {
        WinActivate(ResultGui)
        WinWaitActive(ResultGui, , 2)
        SetKeyDelay(20, 30)
        SendEvent(keys)
        Sleep(90)
    } finally Critical
}


TestTranslationActionAndSwap()
{
    global ResultGui, ResultView, ResultEdit, TranslationBusy
    global ActiveTranslationRequest, TestTranslationTransport, TestTranslationErrors
    ResultView.SourceList.Choose(4) ; Japanese
    ResultView.TargetList.Choose(3) ; English
    TestTranslationTransport := TestTranslationHttp()
    try
    {
        ClearTranslationSource()
        ResultView.SourceEdit.Value := "hello world"
        Assert(!ResultEdit.Visible, "Original input alone keeps result hidden before submission")
        Assert(IsReadOnly(ResultEdit), "Translation is read-only before submitting")
        Assert(!(IsReadOnly(ResultView.SourceEdit)), "Original remains editable")
        SwapTranslationLanguages()
        Assert(ResultView.SourceList.Value = 3 && ResultView.TargetList.Value = 4,
            "Swap exchanges explicit languages")
        Assert(ActiveTranslationRequest.SourceLanguage = "en" && ActiveTranslationRequest.TargetLanguage = "ja",
            "Swap submits reversed language pair")
        Assert(IsReadOnly(ResultEdit), "Pending translation stays read-only")
        TestTranslationTransport.Completed := true
        CheckTranslationRequest()
        Assert(!TranslationBusy, "Translation completes")
        Assert(!(IsReadOnly(ResultEdit)), "Completed translation allows editing")
        TestTranslationEditingAndSpeech()

        ResultView.SourceList.Choose(1)
        ResultView.TargetList.Choose(2)
        TestTranslationTransport := TestTranslationHttp()
        SwapTranslationLanguages()
        Assert(ResultView.SourceList.Value = 2 && ResultView.TargetList.Value = 3,
            "Swap resolves automatic English source to Chinese-English pair")
        oldTransport := TestTranslationTransport
        TestTranslationTransport := TestTranslationHttp()
        SwapTranslationLanguages()
        Assert(oldTransport.Aborts = 1 && TranslationBusy, "Swap replaces a pending request")
        cancelledTransport := TestTranslationTransport
        DispatchInputButton(ResultView.TranslateButton)
        Assert(cancelledTransport.Aborts = 1 && !TranslationBusy && !IsObject(ActiveTranslationRequest),
            "Clicking cancel aborts active translation")
        cancelledTransport.Completed := true
        CheckTranslationRequest()
        Assert(InStr(ResultEdit.Value, "翻译已取消"), "Cancelled result cannot overwrite cancellation status")
        TestTranslationTransport := TestTranslationHttp()
        DispatchInputButton(ResultView.TranslateButton)
        Assert(TranslationBusy, "Same button starts a fresh translation after cancellation")
        ClearTranslationSource()
        Assert(!TranslationBusy, "Clearing the source cancels translation")
        Assert(IsReadOnly(ResultEdit), "Clear retains read-only result")

        ResultView.SourceEdit.Value := "你好世界"
        ResultView.SourceList.Choose(1)
        ResultView.TargetList.Choose(1)
        TestTranslationTransport := TestTranslationHttp()
        SwapTranslationLanguages()
        Assert(ResultView.SourceList.Value = 3 && ResultView.TargetList.Value = 2,
            "Swap resolves automatic Chinese-English direction")
        HideResultWindow()
        Assert(!TranslationBusy, "Closing cancels translation")
        Assert(IsReadOnly(ResultEdit), "Cancelled translation stays read-only")

        TestTranslationTransport := TestTranslationHttp()
        RetranslateFromWindow()
        ActiveTranslationRequest.MaximumAttempts := 1
        ActiveTranslationRequest.Attempt := 1
        ActiveTranslationRequest.StartedAt := 0
        CheckTranslationRequest()
        Assert(!TranslationBusy && InStr(ResultEdit.Value, "翻译失败"), "Timeout reports translation failure")
        Assert(IsReadOnly(ResultEdit), "Failed translation stays read-only")
        TestTranslationErrors.Pop()
    }
    finally
    {
        CancelTranslationRequest()
        ResultView.SourceList.Choose(1)
        ResultView.TargetList.Choose(1)
        ResultGui.Hide()
    }
}


TestTranslationEditingAndSpeech()
{
    global ResultView, ResultEdit, ResultSpeakButton, ResultCopyButton, ResultGui
    global SpeechSession
    edited := "Edited translation for reading and copying."
    ResultEdit.Value := edited
    HandleTranslationTextChange(ResultEdit)
    CopyCurrentTranslation()
    Assert(A_Clipboard = edited, "Copy uses the edited translation")
    SpeakCurrentTranslation()
    Assert(SpeechSession.Origin = "translation" && SpeechSession.Chunks[1] = edited,
        "Speech uses the edited translation")
    previousSession := SpeechSession
    SpeakCurrentSource()
    Assert(SpeechSession != previousSession && SpeechSession.Origin = "source"
        && SpeechSession.Chunks[1] = ResultView.SourceEdit.Value,
        "Source playback origin=" SpeechSession.Origin ", chunk=" SpeechSession.Chunks[1] ", source=" ResultView.SourceEdit.Value)
    ToggleSpeechPause()
    SpeakCurrentTranslation()
    Assert(SpeechSession.Origin = "translation" && !SpeechSession.Paused
        && SpeechSession.Chunks[1] = edited, "Switching panes replaces paused speech and starts the new text")
    ResultEdit.Value := "Changed while speaking."
    HandleTranslationTextChange(ResultEdit)
    Assert(SpeechSession.Chunks[1] = edited, "Editing leaves current playback intact")
    previousSession := SpeechSession
    SpeakCurrentTranslation()
    AssertSpeechState(true)
    SpeakCurrentTranslation()
    AssertSpeechState()
    Assert(SpeechSession = previousSession && SpeechSession.Chunks[1] = edited,
        "Pause and resume keep the existing session and original spoken text")
    DispatchInputButton(ResultGui.Element("stopResult"))
    AssertSpeechState(false, false)
    SpeakCurrentTranslation()
    Assert(SpeechSession.Chunks[1] = ResultEdit.Value, "Next playback reads the latest edit")
    CompleteTestChunk()
    FinishTestPlayback()
    AssertSpeechState(false, false)
    ResultEdit.Value := ""
    HandleTranslationTextChange(ResultEdit)
    Assert(ResultEdit.Visible && !(IsReadOnly(ResultEdit))
        && !ResultSpeakButton.Enabled && !ResultCopyButton.Enabled,
        "Deleting all translation text keeps the editor open and disables empty actions")
    ResultEdit.Value := edited
    HandleTranslationTextChange(ResultEdit)
    HideResultWindow()
    OpenTranslationWindow()
    Assert(ResultEdit.Value = edited && !(IsReadOnly(ResultEdit))
        && ResultSpeakButton.Enabled && ResultCopyButton.Enabled, "Reopening retains an editable translation draft")
}




TestFailuresAndCancellation()
{
    global SpeechSession, SpeechBusy, SpeechPendingIndex, SpeechStartedAt
    global SpeechWorkerProcessId, SpeechWorkerRequestPath, SpeechAudioPath
    global TestWorkerStops, TestPlaybackError, TestNotifications, TestConsent
    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    pendingPath := SpeechAudioPath
    FileAppend("partial", pendingPath)
    stopsBefore := TestWorkerStops
    StartEdgeSpeech("Replacement.", "en-US-JennyNeural")
    Assert(TestWorkerStops = stopsBefore + 1, "Replacement cancels pending worker")
    Assert(!FileExist(playingPath) && !FileExist(pendingPath), "Replacement cleanup")
    CompleteTestChunk()
    Assert(SpeechSession.Chunks.Length = 1, "Single short utterance")
    FinishTestPlayback()

    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    CompleteTestChunk()
    readyPath := SpeechSession.AudioPaths[2]
    StopSpeech()
    Assert(!FileExist(playingPath) && !FileExist(readyPath), "Stop clears ready and playing audio")

    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    CompleteTestChunk("partial", "Synthetic failure")
    Assert(!SpeechBusy && !FileExist(playingPath), "Prefetch failure stops playback")
    Assert(TestNotifications.Length = 1, "Synthesis failure notification")

    StartTestSpeech()
    SpeechStartedAt := A_TickCount - 60001
    CheckSpeechSynthesis()
    Assert(!SpeechBusy && TestNotifications.Length = 1, "Timeout cleanup")

    StartTestSpeech()
    SpeechWorkerProcessId := 0
    CheckSpeechSynthesis()
    Assert(!SpeechBusy && TestNotifications.Length = 1, "Worker exit cleanup")

    StartTestSpeech()
    CompleteTestChunk("")
    Assert(!SpeechBusy && TestNotifications.Length = 1, "Missing audio cleanup")

    StartTestSpeech()
    TestPlaybackError := true
    CompleteTestChunk()
    Assert(!SpeechBusy && TestNotifications.Length = 1, "MCI failure cleanup")

    StartTestSpeech()
    CompleteTestChunk()
    CompleteTestChunk()
    TestPlaybackError := true
    FinishTestPlayback()
    Assert(!SpeechBusy && TestNotifications.Length = 1, "Later MCI failure cleanup")

    StartTestSpeech()
    CompleteTestChunk()
    CompleteTestChunk()
    savedRequestPath := SpeechWorkerRequestPath
    try {
        SpeechWorkerRequestPath := TestDirectory . "\missing\request"
        FinishTestPlayback()
    } finally SpeechWorkerRequestPath := savedRequestPath
    Assert(!SpeechBusy && TestNotifications.Length = 1, "Request submission failure cleanup")

    TestConsent := false
    StartEdgeSpeech("No consent.", "en-US-JennyNeural")
    Assert(!SpeechBusy && !SpeechPendingIndex, "Consent respected")
    TestConsent := true

    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.AudioPaths[SpeechSession.CurrentIndex]
    commandId := DllCall("GetMenuItemID", "Ptr", A_TrayMenu.Handle,
        "Int", MenuItemPosition(A_TrayMenu, "停止朗读"), "UInt")
    Assert(DllCall("PostMessageW", "Ptr", A_ScriptHwnd, "UInt", 0x111,
        "UPtr", commandId, "Ptr", 0), "Dispatch tray stop command")
    Critical "Off"
    Sleep(50)
    Critical
    Assert(!SpeechBusy && !FileExist(playingPath), "Tray stop callback cancels playback and prefetch")
}

QuoteCommandArgument(value)
{
    return Chr(34) . value . Chr(34)
}

SpeakFromTray(*)
{
}

IsAutostartEnabled()
{
    global AUTOSTART_SHORTCUT, IS_PACKAGED, TestPackagedAutostart
    global TestDuringAutostart
    if IsObject(TestDuringAutostart)
    {
        callback := TestDuringAutostart
        TestDuringAutostart := 0
        SetTimer(callback, -1)
        Sleep(50)
    }
    return IS_PACKAGED ? TestPackagedAutostart : FileExist(AUTOSTART_SHORTCUT) != ""
}

CreateAutostartShortcut()
{
    global AUTOSTART_SHORTCUT
    FileAppend("test", AUTOSTART_SHORTCUT)
}

SetPackagedAutostart(enabled)
{
    global TestPackagedAutostart
    TestPackagedAutostart := enabled
}

OfferSettingsRestart(runAsAdmin)
{
    global TestRestartOffers
    TestRestartOffers += 1
}

CancelActiveOnlineOperations()
{
    global TestPrivacyCancellations
    TestPrivacyCancellations += 1
}



ShowAboutDialog(*)
{
}

OpenOnlineServicesPrivacyDialog(firstRun)
{
    global TestFirstRunCount
    Assert(firstRun, "First-run dialog argument")
    TestFirstRunCount += 1
}

EnsureOnlineServicesConsent()
{
    global TestConsent
    return TestConsent
}

EnsureSpeechWorker(*)
{
    global SpeechWorkerProcessId, SpeechWorkerRequestPath, TestDirectory
    if SpeechWorkerProcessId
        return true
    SpeechWorkerProcessId := DllCall("GetCurrentProcessId", "UInt")
    SpeechWorkerRequestPath := TestDirectory . "\request"
    return true
}

StopSpeechWorker(*)
{
    global SpeechWorkerProcessId, SpeechWorkerRequestPath, TestWorkerStops
    TestWorkerStops += 1
    SpeechWorkerProcessId := 0
    for path in [SpeechWorkerRequestPath, SpeechWorkerRequestPath . ".tmp"]
    {
        if FileExist(path)
            FileDelete(path)
    }
}

MciSend(command)
{
    global TestPlaybackMode, TestPlaybackCount, TestPlaybackError
    global TestMciErrorCommand
    if TestMciErrorCommand != "" && SubStr(command, 1, StrLen(TestMciErrorCommand)) = TestMciErrorCommand
        return 1
    if SubStr(command, 1, 5) = "open " && TestPlaybackError
        return 1
    if SubStr(command, 1, 5) = "play "
    {
        TestPlaybackMode := "playing"
        TestPlaybackCount += 1
    }
    if SubStr(command, 1, 6) = "pause "
        TestPlaybackMode := "paused"
    if SubStr(command, 1, 7) = "resume "
        TestPlaybackMode := "playing"
    if SubStr(command, 1, 6) = "close " || SubStr(command, 1, 5) = "stop "
        TestPlaybackMode := "stopped"
    return 0
}

MciGetStatus(alias, item)
{
    global TestPlaybackMode, TestPlaybackPosition
    return item = "position" ? TestPlaybackPosition : TestPlaybackMode
}

GetMciErrorMessage(code)
{
    return "Synthetic MCI failure"
}

TestTrayTip(message, *)
{
    global TestNotifications
    TestNotifications.Push(message)
}

OpenPrivacyPolicy(*) {
}
