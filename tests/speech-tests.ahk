global ResultSpeakButton := {Text: ""}
global ResultStopButton := {Text: "停止", Enabled: false}
global ResultEdit := 0
global ResultPinButton := 0
global ResultCopyButton := 0
global ResultCloseButton := 0
global ResultIconButtons := Map()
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
global TestIsAdmin := true
global TestSettingsErrors := []
global TestHelpCalls := []
global IS_PACKAGED := false
global ShowResultAtMouse := true
global TestPlaybackMode := "stopped"
global TestPlaybackCount := 0
global TestPlaybackError := false
global TestMciErrorCommand := ""
global TestNotifications := []
global TestWorkerStops := 0
global TestConsent := true
global TestFirstRunCount := 0
global TestAppearanceUpdates := 0
global TestSettingsShows := []
global TestResultPositionCalls := 0
global ActiveInputDialog := 0
global InputDrafts := Map()
global TestInputClipboard := "Alpha"
global TestDraftScenario := 0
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
global TestTooltipHwnd := 0
global TestTranslateHotkeyCount := 0
global TestSpeakHotkeyCount := 0

if A_Args[1] = "--screen-text-target" {
    targetGui := Gui("+AlwaysOnTop", "YiDu screen text test")
    targetGui.AddButton("w190", "取字测试 Alpha")
    targetGui.AddEdit("w190 r3", "First line`n编辑框内容 Beta`nLast line")
    targetGui.AddEdit("w190 Password", "protected")
    DllCall("LoadLibraryW", "Str", "Msftedit.dll", "Ptr")
    richTarget := targetGui.AddCustom("ClassRICHEDIT50W w190 h65 +0x1004")
    ControlSetText("Line one`r`nRich document`r`nLine three", richTarget.Hwnd)
    targetGui.Show("x30 y30")
    SetTimer(ExitApp, -30000)
    return
}

OnError((err, *) => (FileAppend("FAIL: " err.Message " " err.Stack Chr(10), "*"), ExitApp(1)))
DetectHiddenWindows(true)


; Keep timer callbacks out of deterministic state-transition checks.
Critical
try
{
    TestTraySettings()
    FileAppend("PASS: tray menus, saved settings and quiet startup`n", "*")
    if TestTranslationOnly
    {
        TestTranslationCancellation()
        TestTranslationLanguages()
        TestResultSpeechControls()
        FileAppend("PASS: unified translation window, icons, adaptive pane heights, height limits, paste, clear, drafts and request replacement`n", "*")
        FileAppend(BuildEdgeSpeechWorkerPowerShell("request", "ready", DllCall("GetCurrentProcessId", "UInt")),
            TestDirectory . "\worker.ps1", "UTF-8")
        ExitApp(0)
    }
    TestTrayOrganization()
    FileAppend("PASS: unified settings, drafts, persistence, rollback, consent and packaged window`n", "*")
    TestHotkeySettings()
    FileAppend("PASS: hotkey recording, live rebinding, swaps, persistence, cancellation and rollback`n", "*")
    TestInputWindows()
    FileAppend("PASS: flat voice selector, saved selection and input layout`n", "*")
    TestInputDrafts()
    FileAppend("PASS: input drafts, selection restoration and explicit dismissal`n", "*")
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
    TestResultSpeechControls()
    FileAppend("PASS: result speech controls, tray synchronization and result layout`n", "*")
    TestFailuresAndCancellation()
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

MenuItemState(menu, label)
{
    position := MenuItemPosition(menu, label)
    Assert(position >= 0, "Missing menu item: " . label)
    return DllCall("GetMenuState", "Ptr", menu.Handle, "UInt", position, "UInt", 0x400, "UInt")
}

TestTraySettings()
{
    global CONFIG, CONFIG_PATH, SPEECH_VOICES
    global TestAppearanceUpdates
    global TestFirstRunCount, TestNotifications
    global SPEECH_SPEEDS
    Assert(!CONFIG.WindowTransparency, "New default transparency")
    Assert(CONFIG.SpeechVoice = "zh-CN-XiaoyiNeural", "Default voice preserved")
    Assert(CONFIG.SpeechSpeed = 1, "Default speech speed")
    LoadConfig()
    Assert(IniRead(CONFIG_PATH, "Settings", "WindowTransparency") = "0", "New config defaults")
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
    Assert(MenuItemState(A_TrayMenu, "停止朗读") & 3, "Idle stop item disabled")
    Assert(MenuItemState(A_TrayMenu, "暂停朗读") & 3, "Idle pause item disabled")
    Assert(MenuItemPosition(A_TrayMenu, "语音角色") = -1, "Old voice menu removed")
    Assert(MenuItemPosition(A_TrayMenu, "窗口半透明") = -1, "Transparency belongs to settings")
    SetSpeechVoice("en-US-GuyNeural")
    Assert(IniRead(CONFIG_PATH, "Settings", "SpeechVoice") = "en-US-GuyNeural", "Quick voice choice persisted")
}


AssertTrayOrganization()
{
    global CONFIG
    labels := ["翻译`t" . FormatHotkey(CONFIG.Hotkey), "朗读`t" . FormatHotkey(CONFIG.SpeakHotkey),
        "暂停朗读", "停止朗读", "", "设置", "打开数据目录", "关于译读", "", "退出"]
    Assert(DllCall("GetMenuItemCount", "Ptr", A_TrayMenu.Handle, "Int") = labels.Length, "Compact root menu")
    for index, label in labels
    {
        if label != ""
            Assert(MenuItemPosition(A_TrayMenu, label) = index - 1, "Root item order: " . label)
    }
    Assert(!DllCall("GetSubMenu", "Ptr", A_TrayMenu.Handle, "Int", MenuItemPosition(A_TrayMenu, "设置"), "Ptr"), "Settings is a direct command")
    Assert(A_TrayMenu.Default = labels[1] && A_TrayMenu.ClickCount = 1, "Default tray action remains translate")
}


DispatchSettingsCommand(menu, label)
{
    commandId := DllCall("GetMenuItemID", "Ptr", menu.Handle, "Int", MenuItemPosition(menu, label), "UInt")
    PostMessage(0x0111, commandId, 0, , "ahk_id " . A_ScriptHwnd)
    Critical "Off"
    Sleep(30)
    Critical
}

TestTrayOrganization()
{
    global CONFIG, CONFIG_PATH, IS_PACKAGED, SettingsDialog, ShowResultAtMouse
    global TestRestartOffers, TestPrivacyCancellations, TestAppearanceUpdates
    global PrivacyGui, TestDuringAutostart, TestSaveCancelAttempts, TestSaveCancelledBeforeCommit
    AssertTrayOrganization()
    DispatchSettingsCommand(A_TrayMenu, "设置")
    dialog := SettingsDialog
    Assert(IsObject(dialog) && dialog.Page = 1, "Tray opens general settings")
    SelectSettingsPage(dialog, 2)
    Assert(dialog.Consent.Visible && !dialog.Transparency.Visible && !dialog.TranslationButton.Visible, "Only selected page controls are visible")
    SelectSettingsPage(dialog, 3)
    Assert(dialog.TranslationButton.Visible && !dialog.Consent.Visible, "Keyboard page replaces service controls")
    WinActivate(dialog.Gui)
    WinWaitActive(dialog.Gui, , 2)
    dialog.Gui.Element("tab3").Focus()
    Critical "Off"
    Sleep(80)
    Critical
    HandleSettingsPageKeyDown(0x25, 0, 0x0100, dialog.Gui.View)
    Assert(dialog.Page = 2, "Arrow keys navigate page headers")
    SelectSettingsPage(dialog, 1)
    transparencyProbe := Gui()
    transparencyProbe.Show("Hide w100 h100")
    ApplyWindowTransparency(transparencyProbe)
    Assert(WinGetTransparent("ahk_id " . transparencyProbe.Hwnd) = 235, "Saved transparency applied to windows")
    dialog.Transparency.Value := false
    beforePreview := TestAppearanceUpdates
    dialog.ThemeList.Focus()
    Critical "Off"
    ControlSend("{Down}", , "ahk_id " dialog.Gui.View)
    Loop 50 {
        if TestAppearanceUpdates > beforePreview
            break
        Sleep(10)
    }
    Critical
    Assert(dialog.ThemeList.Value = 3 && TestAppearanceUpdates > beforePreview,
        "Selecting the light theme dispatches a live preview before confirming")
    ApplyWindowTransparency(transparencyProbe)
    Assert(WinGetTransparent("ahk_id " . transparencyProbe.Hwnd) = ""
        && CONFIG.WindowTransparency && IniRead(CONFIG_PATH, "Settings", "WindowTransparency") = "1",
        "Transparency preview updates windows without saving preference")
    Assert(GetEffectiveColorTheme() = "light" && CONFIG.ColorTheme = "dark"
        && IniRead(CONFIG_PATH, "Settings", "ColorTheme") = "dark"
        && TestAppearanceUpdates > beforePreview, "Theme preview updates windows without changing runtime preference or disk")
    dialog.ResultPosition.Value := false
    dialog.Autostart.Value := true
    dialog.Admin.Value := true
    dialog.ServiceList.Choose(2)
    dialog.SpeedList.Choose(GetSpeechSpeedIndex(2))
    dialog.Consent.Value := true
    Assert(CONFIG.ColorTheme = "dark" && !IsAutostartEnabled(), "Edits remain drafts")
    CloseSettings(dialog)
    Assert(CONFIG.ColorTheme = "dark" && !IsAutostartEnabled(), "Cancel discards all pages")
    Assert(GetEffectiveColorTheme() = "dark" && TestAppearanceUpdates > beforePreview + 1, "Cancel restores original theme on open windows")
    ApplyWindowTransparency(transparencyProbe)
    Assert(WinGetTransparent("ahk_id " . transparencyProbe.Hwnd) = 235, "Cancel restores saved transparency")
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
    Assert(dialog.SaveButton.Text = "确定", "Confirmation action label")
    DispatchInputButton(dialog.SaveButton)
    Assert(!IsObject(SettingsDialog), "Confirming commits settings and closes the draft")
    Assert(TestSaveCancelAttempts = 1 && !TestSaveCancelledBeforeCommit, "Window events cannot interrupt settings persistence")
    Assert(!IsObject(PrivacyGui) && !DllCall("IsWindow", "Ptr", privacyHwnd), "Saving consent closes stale first-run disclosure")
    Assert(CONFIG.ColorTheme = "light" && !CONFIG.WindowTransparency && !ShowResultAtMouse, "Appearance and position applied")
    Assert(GetEffectiveColorTheme() = "light" && !IsObject(SettingsDialog), "Saved theme remains after preview closes")
    ApplyWindowTransparency(transparencyProbe)
    Assert(WinGetTransparent("ahk_id " . transparencyProbe.Hwnd) = ""
        && IniRead(CONFIG_PATH, "Settings", "WindowTransparency") = "0", "Saved transparency remains after preview closes")
    transparencyProbe.Destroy()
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
        SetupTrayMenu()
        AssertTrayOrganization()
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
        Assert(IsObject(dialog), "Settings menu opens hotkey dialog")
        ShowSettings(3)
        Assert(SettingsDialog = dialog, "Repeated open reuses hotkey dialog")
        Assert(dialog.TranslationButton.Text = FormatHotkey(CONFIG.Hotkey)
            && dialog.SpeechButton.Text = FormatHotkey(CONFIG.SpeakHotkey), "Current bindings displayed")

        StartHotkeyRecording(dialog, "Translation")
        SendRecordedHotkey("^!k")
        Assert(dialog.Recording = "" && CanonicalHotkey(dialog.TranslationHotkey) = CanonicalHotkey("^!k"), "InputHook captures full Ctrl Alt chord (recording=" . dialog.Recording . ", key=" . dialog.TranslationHotkey . ", candidate=" . dialog.Candidate . ")")
        StartHotkeyRecording(dialog, "Speech")
        SendRecordedHotkey("#!{F9}")
        Assert(dialog.Recording = "" && CanonicalHotkey(dialog.SpeechHotkey) = CanonicalHotkey("#!F9"), "InputHook captures Win chord")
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
        Assert(dialog.ScreenTextHotkey = "!RButton" && dialog.ScreenTextButton.Text = "Alt + 鼠标右键"
            && list.Value = 1, "Mouse preset selects Alt + right button without pressing it")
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
        Assert(MenuItemPosition(A_TrayMenu, "翻译`t" . FormatHotkey(CONFIG.Hotkey)) = 0
            && InStr(A_IconTip, FormatHotkey(CONFIG.SpeakHotkey)), "Tray labels and tooltip updated")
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

TestScreenTextCapture()
{
    global ScreenTextGui, CONFIG
    global TestConsent, TestTranslationTransport, ActiveTranslationRequest, ResultView, SpeechSession, SpeechBusy
    saved := ClipboardAll()
    cursor := Buffer(8)
    DllCall("GetPhysicalCursorPos", "Ptr", cursor)
    Run(QuoteCommandArgument(A_AhkPath) " " QuoteCommandArgument(A_ScriptFullPath) " --screen-text-target", , , &pid)
    try {
        hwnd := WinWait("YiDu screen text test ahk_pid " pid, , 4)
        Assert(hwnd, "Screen text fixture is ready")
        target := "ahk_id " hwnd
        Assert(WinWaitActive(target, , 4), "Screen text fixture is visible before pointing")
        A_Clipboard := "original"
        PointAtTestControl("Button1", target)
        ; The UIA proxy can become available shortly after the native window is visible.
        deadline := A_TickCount + 2000
        while A_TickCount < deadline {
            try {
                if ReadScreenTextAtPoint(ScreenTextCursorPoint()).Text == "取字测试 Alpha"
                    break
            }
            Sleep(20)
        }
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
        DispatchInputButton(ScreenTextGui.Element("scope"))
        Assert(output.Value == "First line`n编辑框内容 Beta`nLast line", "Expand reads the complete document: " output.Value)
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
        normalTextHeight := RenderedPaneHeight(output)
        WinMaximize(ScreenTextGui)
        ScreenTextGui.GetClientPos(, , , &maxHeight)
        maxTextHeight := RenderedPaneHeight(output)
        Assert(maxHeight > normalHeight && Abs((maxTextHeight - normalTextHeight) - (maxHeight - normalHeight)) <= 2,
            "Screen text fills the maximized window even with a single line")
        WinRestore(ScreenTextGui)
        Assert(Abs(RenderedPaneHeight(output) - normalTextHeight) <= 1, "Screen text fits the restored window")
        PointAtTestControl("RICHEDIT50W1", target)
        richPoint := ScreenTextCursorPoint()
        richCapture := ReadScreenTextDocument(ScreenTextElementAt(richPoint), richPoint)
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
        FileAppend("PASS: mouse shortcut, screen text line and full document, selection actions, consent and maximize/restore`n", "*")
    } finally {
        if IsObject(ScreenTextGui)
            CloseScreenText(ScreenTextGui)
        if ProcessExist(pid)
            ProcessClose(pid)
        DllCall("SetPhysicalCursorPos", "Int", NumGet(cursor, "Int"), "Int", NumGet(cursor, 4, "Int"))
        A_Clipboard := saved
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
    DllCall("SetPhysicalCursorPos", "Int", x + width // 2, "Int", y + height // 2)
}

ClickTestControlWithCtrlMiddle(control, target)
{
    GetPhysicalWindowRect(ControlGetHwnd(control, target), &x, &y, &width, &height)
    previousMode := CoordMode("Mouse", "Screen")
    try SendRecordedHotkey("^{Click " (x + width // 2) " " (y + height // 2) " Middle}")
    finally CoordMode("Mouse", previousMode)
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

TestInputWindows()
{
    global CONFIG, TestInputError, TestTooltipHwnd
    for mode in ["voice", "voice", "translation", ""]
    {
        TestInputError := ""
        TestTooltipHwnd := 0
        Critical "Off"
        result := PromptForText("Input test", "朗读", mode)
        Critical
        Assert(TestInputError = "", TestInputError)
        Assert(result = "", "Input cancellation")
        Assert(!TestTooltipHwnd || !DllCall("IsWindow", "Ptr", TestTooltipHwnd), "Tooltip cleaned up with input window")
    }
}

InspectTestInput(mode)
{
    global ActiveInputDialog, CONFIG, CONFIG_PATH, SPEECH_VOICES, SettingsDialog
    global TestInputError, TestTooltipHwnd, SPEECH_SPEEDS
    global TestDraftScenario, TestVoiceScenario
    Critical
    if !IsObject(ActiveInputDialog)
        return
    if TestVoiceScenario = "translation"
    {
        InspectTranslationAlongsideSpeech()
        return
    }
    if TestVoiceScenario != ""
    {
        InspectVoicePlaybackInput()
        return
    }
    if IsObject(TestDraftScenario)
    {
        InspectDraftInput(mode)
        return
    }
    dialog := ActiveInputDialog
    try {
        Assert(WinGetClass(dialog.Gui.View) = Sciter.ClassName, "Input uses the official renderer")
        Assert(mode = "" || dialog.SelectorList.Value = (mode = "voice" ? GetSpeechVoiceIndex(CONFIG.SpeechVoice)
            : mode = "translation" ? GetTranslationServiceIndex(CONFIG.TranslationService) : ""), "Saved selection")
        if mode = "voice" {
            SetSpeechSpeed(1.25)
            Assert(dialog.SpeedList.Value = GetSpeechSpeedIndex(1.25), "Speed selector follows saved speed")
        }
    } catch Error as err {
        TestInputError := err.Message
    } finally CancelTranslationInput(dialog.Gui)
}


TestInputDrafts()
{
    global InputDrafts, TestInputClipboard
    InputDrafts.Clear()
    TestInputClipboard := "Alpha"
    RunDraftInput("translation", {Expected: "Alpha", Action: "blur"})
    Assert(!InputDrafts.Has("translation"), "Unedited translation clipboard does not become a draft")

    RunDraftInput("voice", {Expected: "Alpha", Action: "blur"})
    Assert(InputDrafts["voice"].Text == "Alpha", "Speech input retains unedited clipboard text")

    RunDraftInput("voice", {Expected: "Alpha", Text: "alpha", Selection: 2, Action: "blur"})
    Assert(InputDrafts["voice"].Text == "alpha", "Case-only edits preserved")
    SetSpeechSpeed(1.25)
    RunDraftInput("voice", {Expected: "alpha", ExpectedSelection: 2, Action: "blur"})
    Assert(InputDrafts.Has("voice"), "Restored draft remains after another blur")

    RunDraftInput("translation", {Expected: "Alpha", Text: "  draft`r`n text  ", Selection: 4, SelectionEnd: 10, Action: "blur"})
    translationText := InputDrafts["translation"].Text
    Assert(InStr(translationText, "`n") && SubStr(translationText, 1, 2) = "  ", "Whitespace preserved")
    Assert(InputDrafts["voice"].Text == "alpha", "Mode drafts are independent")
    RunDraftInput("voice", {Expected: "alpha", Text: "", Selection: 0, Action: "blur"})
    Assert(InputDrafts.Has("voice") && InputDrafts["voice"].Text = "", "Empty edited draft retained")
    RunDraftInput("voice", {Expected: "", ExpectedSelection: 0, Action: "cancel"})
    Assert(InputDrafts.Has("voice") && InputDrafts["voice"].Text = ""
        && InputDrafts.Has("translation"), "Closing voice input retains empty text and independent translation draft")

    result := RunDraftInput("translation", {Expected: translationText, ExpectedSelection: 4, ExpectedSelectionEnd: 10, Action: "submit"})
    Assert(result == Trim(translationText) && !InputDrafts.Has("translation"), "Submission clears restored draft")

    for action in ["cancel", "close", "escape"]
    {
        RunDraftInput("translation", {Expected: "Alpha", Text: "saved text", Selection: 3, Action: "blur"})
        RunDraftInput("translation", {Expected: "saved text", ExpectedSelection: 3, Action: action})
        Assert(!InputDrafts.Has("translation"), "Explicit translation dismissal clears draft: " . action)
    }
    RunDraftInput("voice", {Expected: "", Text: "pinned draft", Selection: 5, Action: "pinned"})
    Assert(InputDrafts["voice"].Text == "pinned draft", "Pinned draft retained after unpinning and blur")
    InputDrafts.Clear()
}

TestVoiceInputPlayback()
{
    global CONFIG, InputDrafts, TestVoiceSession, SpeechSession, SpeechBusy, ActiveInputDialog
    global TestSelectedText, TestVoiceScenario, TestInputError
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
        Assert(!IsObject(ActiveInputDialog) && SpeechSession.Chunks[1] = TestSelectedText, "Selected text starts speech without input window")
        StopSpeech()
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

AssertVoiceInputControls(dialog, paused := false, busy := true)
{
    Assert(IsObject(dialog) && DllCall("IsWindow", "Ptr", dialog.Gui.Hwnd), "Speech input remains alive")
    Assert(dialog.SubmitButton.Text = (busy ? (paused ? "继续" : "暂停") : "朗读"), "Speech input primary label: " dialog.SubmitButton.Text " expected " (busy ? (paused ? "继续" : "暂停") : "朗读"))
    Assert(dialog.CancelButton.Text = (busy ? "停止" : "关闭"), "Speech input secondary label")
    AssertSpeechControls(paused, busy)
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
            AssertVoiceInputControls(dialog, false, false)
            dialog.Edit.Value := " "
            DispatchInputButton(dialog.SubmitButton)
            AssertVoiceInputControls(dialog, false, false)
            dialog.Edit.Value := "first text"
            DispatchInputButton(dialog.SubmitButton)
            AssertVoiceInputControls(dialog)
            Assert(dialog.Edit.Value == "first text" && !dialog.State.Confirmed, "Starting speech keeps input without submitting on later close")
            voice := SpeechSession.Voice
            rate := SpeechSession.Rate
            CompleteTestChunk()
            count := TestPlaybackCount
            dialog.Edit.Value := ""
            WinActivate(dialog.Gui)
            WinWaitActive(dialog.Gui, , 2)
            dialog.Edit.Focus()
            loop 30 {
                if dialog.Gui.Call("focused") = "input"
                    break
                Sleep(10)
            }
            Assert(dialog.Gui.Call("focused") = "input", "Speech editor has focus: " dialog.Gui.Call("focused"))
            Assert(!IsInputComposing(dialog.Gui.View), "Speech input test has no active IME composition")
            HandleInputKeyDown(0x0D, 0, 0x0100, dialog.Gui.View)
            AssertVoiceInputControls(dialog, true)
            dialog.Edit.Value := "  next text  "
            SetSpeechVoice("en-US-JennyNeural")
            SetSpeechSpeed(1.25)
            Assert(SpeechSession.Chunks[1] = "first text" && SpeechSession.Voice = voice && SpeechSession.Rate = rate,
                "Edits, voice and rate changes do not alter running speech")
            DispatchInputButton(dialog.SubmitButton)
            AssertVoiceInputControls(dialog)
            Assert(TestPlaybackCount = count, "Input resume does not restart playback")
            DispatchSpeechMenu("暂停朗读")
            AssertVoiceInputControls(dialog, true)
            DispatchSpeechMenu("停止朗读")
            AssertVoiceInputControls(dialog, false, false)
            Assert(dialog.Edit.Value == "  next text  ", "Tray stop preserves editable text")
            DispatchInputButton(dialog.SubmitButton)
            Assert(SpeechSession.Chunks[1] = "next text" && SpeechSession.Voice = CONFIG.SpeechVoice
                && SpeechSession.Rate = "+25%", "Next reading uses edited text, voice and speed")
            CompleteTestChunk()
            FinishTestPlayback()
            AssertVoiceInputControls(dialog, false, false)
            Assert(dialog.Edit.Value == "  next text  ", "Natural completion preserves text")

            DispatchInputButton(dialog.SubmitButton)
            TestNotifications := []
            CompleteTestChunk("", "synthetic failure")
            AssertVoiceInputControls(dialog, false, false)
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
            AssertVoiceInputControls(dialog, paused)
            Assert(dialog.Edit.Value == "  next text  " && SpeechSession = TestVoiceSession,
                "Reopening restores text and controls existing session")
            Assert(dialog.Edit.Op("selection", "selectionStart") = 3 && dialog.Edit.Op("selection", "selectionEnd") = 7, "Reopening restores selection")
            if paused
            {
                DispatchInputButton(dialog.SubmitButton)
                AssertVoiceInputControls(dialog)
                DispatchInputButton(dialog.CancelButton)
                AssertVoiceInputControls(dialog, false, false)
                DispatchInputButton(dialog.SubmitButton)
                CompleteTestChunk()
                FinishTestPlayback()
                AssertVoiceInputControls(dialog, false, false)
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

RunDraftInput(mode, scenario)
{
    global TestDraftScenario, TestInputError
    TestDraftScenario := scenario
    TestInputError := ""
    Critical "Off"
    result := PromptForText("Draft test", "提交", mode)
    Critical
    TestDraftScenario := 0
    Assert(TestInputError = "", TestInputError)
    return result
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

InspectDraftInput(mode)
{
    global ActiveInputDialog, TestDraftScenario, TestInputError
    try
    {
        dialog := ActiveInputDialog
        scenario := TestDraftScenario
        Assert(dialog.Edit.Value == scenario.Expected, "Draft text restored for " . mode)
        if scenario.HasOwnProp("ExpectedSelection")
        {
            expectedEnd := scenario.HasOwnProp("ExpectedSelectionEnd") ? scenario.ExpectedSelectionEnd : scenario.ExpectedSelection
            Assert(dialog.Edit.Op("selection", "selectionStart") = scenario.ExpectedSelection
                && dialog.Edit.Op("selection", "selectionEnd") = expectedEnd, "Caret and selection restored")
        }
        if scenario.HasOwnProp("Text")
        {
            dialog.Edit.Value := scenario.Text
            selectionEnd := scenario.HasOwnProp("SelectionEnd") ? scenario.SelectionEnd : scenario.Selection
            dialog.Edit.Select(scenario.Selection, selectionEnd)
        }
        if scenario.Action = "pinned"
        {
            ToggleInputPinned(dialog.State, dialog.Gui, dialog.PinButton)
            CloseInactiveInputWindow(dialog.Gui.Hwnd)
            Assert(IsObject(ActiveInputDialog), "Pinned input survives blur")
            ToggleInputPinned(dialog.State, dialog.Gui, dialog.PinButton)
            CloseInactiveInputWindow(dialog.Gui.Hwnd + 1)
            Assert(IsObject(ActiveInputDialog), "Stale blur callback does not close a different window")
            HandleWindowActivation(1, 0, 0x0006, dialog.Gui.Hwnd)
            Assert(IsObject(ActiveInputDialog), "Activation does not close input")
        }
        if scenario.Action = "blur" || scenario.Action = "pinned"
            BlurTestInput(dialog)
        else if scenario.Action = "submit"
            SubmitTextInput(dialog.State, dialog.Edit, dialog.Gui)
        else if scenario.Action = "cancel"
        {
            DispatchInputButton(dialog.CancelButton)
        }
        else if scenario.Action = "close"
            PostMessage(0x0010, , , , "ahk_id " . dialog.Gui.Hwnd)
        else if scenario.Action = "escape"
        {
            ControlSend("{Escape}", , "ahk_id " . dialog.Gui.View)
        }
        if IsObject(ActiveInputDialog)
        {
            Critical "Off"
            Sleep(40)
            Critical
        }
        Assert(!IsObject(ActiveInputDialog), "Input dismissed through " . scenario.Action)
    }
    catch Error as inputError
        TestInputError := inputError.Message " " inputError.Stack
    finally
    {
        if IsObject(ActiveInputDialog)
            CancelTranslationInput(ActiveInputDialog.Gui)
    }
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
    Assert(!(MenuItemState(A_TrayMenu, "停止朗读") & 3), "Stop item enabled during synthesis")
}

CompleteTestChunk(audio := "audio", errorMessage := "")
{
    global SpeechAudioPath, SpeechErrorPath, SpeechDonePath, SpeechWorkerRequestPath
    if FileExist(SpeechWorkerRequestPath)
        FileDelete(SpeechWorkerRequestPath)
    if audio != ""
        FileAppend(audio, SpeechAudioPath)
    if errorMessage != ""
        FileAppend(errorMessage, SpeechErrorPath, "UTF-8")
    FileAppend("1", SpeechDonePath)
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
    global SpeechSession, SpeechBusy, SpeechSynthesisPending, SpeechStartedAt
    global SpeechWorkerRequestPath, TestPlaybackCount, ResultSpeakButton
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
    firstPath := SpeechSession.PlayingChunk.AudioPath
    Assert(TestPlaybackCount = 1 && SpeechSynthesisPending, "First playback and prefetch")
    request := StrSplit(Trim(FileRead(SpeechWorkerRequestPath, "UTF-8")), "`n", "`r")
    Assert(request[6] = Base64EncodeUtf8("+50%"), "Prefetched chunk keeps session speed")
    Assert(SpeechSession.NextIndex = 3, "Exactly one prefetched chunk")
    Assert(A_TickCount - SpeechStartedAt < 1000, "Per-chunk timeout reset")
    CompleteTestChunk()
    Assert(TestPlaybackCount = 1 && IsObject(SpeechSession.ReadyChunk), "Prefetch waits for playback")
    Assert(!SpeechSynthesisPending && SpeechSession.NextIndex = 3, "Bounded prefetch")
    FinishTestPlayback()
    Assert(!FileExist(firstPath), "Played audio removed")
    Assert(TestPlaybackCount = 2 && SpeechSynthesisPending, "Second playback and third synthesis")
    FinishTestPlayback()
    Assert(SpeechBusy && !IsObject(SpeechSession.PlayingChunk), "Wait for slow synthesis")
    CompleteTestChunk()
    Assert(TestPlaybackCount = 3 && !SpeechSynthesisPending, "Resume after slow synthesis")
    FinishTestPlayback()
    Assert(!SpeechBusy && !IsObject(SpeechSession), "Final playback finishes session")
    Assert(ResultSpeakButton.Text = "朗读译文", "Button reset")
    Assert(MenuItemState(A_TrayMenu, "停止朗读") & 3, "Stop item disabled after completion")
    StartTestSpeech(20)
    Assert(SpeechSession.Rate = "+100%", "Next session uses changed speed")
    StopSpeech()
}

AssertSpeechControls(paused := false, busy := true)
{
    global ResultStopButton, ResultSpeakButton, SpeechBusy, SpeechSession
    global ResultGui, ResultIconButtons, ResultView
    pauseLabel := paused ? "继续朗读" : "暂停朗读"
    Assert(SpeechBusy = busy, "Speech busy state")
    Assert(!!(MenuItemState(A_TrayMenu, pauseLabel) & 3) = !busy, "Pause menu availability")
    Assert(!!(MenuItemState(A_TrayMenu, "停止朗读") & 3) = !busy, "Stop menu availability")
    readingResult := busy && SpeechSession.Origin = "translation"
    playbackText := paused ? "继续" : "暂停"
    playbackIcon := paused ? 0xE768 : 0xE769
    Assert(ResultSpeakButton.Text = (readingResult ? playbackText : "朗读译文"), "Result play/pause state")
    if IsObject(ResultView)
    {
        readingSource := busy && SpeechSession.Origin = "source"
        Assert(ResultView.SourceSpeakButton.Text = (readingSource ? playbackText : "朗读原文"),
            "Source play/pause state")
        Assert(ResultGui.Element("stopSource").Visible = readingSource, "Original stop follows playback")
        Assert(ResultGui.Element("stopResult").Visible = readingResult, "Result stop follows playback")
    }
    if busy
        Assert(SpeechSession.Paused = paused, "Session pause state")
}

TestSpeechPause()
{
    global SpeechSession, SpeechMciAlias, SpeechSynthesisPending, TestPlaybackCount
    global TestPlaybackMode, TestMciErrorCommand, TestNotifications

    StopSpeech()
    ToggleSpeechPause()
    AssertSpeechControls(false, false)
    StartTestSpeech()
    ToggleSpeechPause()
    AssertSpeechControls(true)
    count := TestPlaybackCount
    CompleteTestChunk()
    readyPath := SpeechSession.ReadyChunk.AudioPath
    CheckSpeechPlayback()
    QueueNextSpeechChunk()
    Assert(TestPlaybackCount = count && SpeechMciAlias = "" && FileExist(readyPath), "Pause before first audio prevents playback")
    Assert(!SpeechSynthesisPending && SpeechSession.NextIndex = 2, "Paused synthesis keeps one ready segment")
    ToggleSpeechPause()
    AssertSpeechControls()
    Assert(TestPlaybackCount = count + 1 && SpeechSynthesisPending, "Resume starts ready segment and prefetch")
    playingPath := SpeechSession.PlayingChunk.AudioPath
    alias := SpeechMciAlias
    rate := SpeechSession.Rate
    ToggleSpeechPause()
    AssertSpeechControls(true)
    Assert(TestPlaybackMode = "paused", "MCI pause sent")
    CompleteTestChunk()
    readyPath := SpeechSession.ReadyChunk.AudioPath
    CheckSpeechPlayback()
    StartReadySpeechChunk()
    Assert(FileExist(playingPath) && FileExist(readyPath) && SpeechMciAlias = alias, "Paused playback retains audio and device")
    Assert(TestPlaybackCount = count + 1 && SpeechSession.NextIndex = 3, "Prefetch cannot advance during pause")
    SetSpeechSpeed(0.75)
    for attempt in [1, 2, 3]
    {
        ToggleSpeechPause()
        AssertSpeechControls()
        Assert(TestPlaybackMode = "playing" && SpeechMciAlias = alias
            && SpeechSession.PlayingChunk.AudioPath = playingPath, "Resume keeps current segment and device")
        Assert(TestPlaybackCount = count + 1 && SpeechSession.Rate = rate, "Resume does not restart or change session rate")
        ToggleSpeechPause()
    }
    StopSpeech()
    AssertSpeechControls(false, false)
    Assert(!FileExist(playingPath) && !FileExist(readyPath), "Stop while paused cleans current and prefetched audio")

    StartTestSpeech()
    CompleteTestChunk()
    FinishTestPlayback()
    Assert(SpeechMciAlias = "" && SpeechSynthesisPending, "Waiting at segment boundary")
    ToggleSpeechPause()
    count := TestPlaybackCount
    CompleteTestChunk()
    AssertSpeechControls(true)
    Assert(TestPlaybackCount = count, "Boundary pause holds next segment")
    ToggleSpeechPause()
    Assert(TestPlaybackCount = count + 1 && SpeechSynthesisPending, "Boundary resume starts next segment")
    StopSpeech()

    StartTestSpeech()
    CompleteTestChunk()
    CompleteTestChunk()
    playingPath := SpeechSession.PlayingChunk.AudioPath
    TestPlaybackMode := "stopped"
    count := TestPlaybackCount
    ToggleSpeechPause()
    CheckSpeechPlayback()
    AssertSpeechControls(true)
    Assert(FileExist(playingPath), "Pause at completed segment retains queue until resumed")
    ToggleSpeechPause()
    Assert(!FileExist(playingPath) && TestPlaybackCount = count + 1, "Resume advances completed segment exactly once")
    StopSpeech()

    StartTestSpeech(20)
    ToggleSpeechPause()
    ToggleSpeechPause()
    CompleteTestChunk()
    ToggleSpeechPause()
    ToggleSpeechPause()
    FinishTestPlayback()
    AssertSpeechControls(false, false)

    StartTestSpeech(20)
    ToggleSpeechPause()
    CompleteTestChunk()
    readyPath := SpeechSession.ReadyChunk.AudioPath
    StartEdgeSpeech("replacement", "en-US-JennyNeural")
    AssertSpeechControls()
    Assert(!FileExist(readyPath), "Replacement clears paused audio")
    StopSpeech()

    for failedCommand in ["pause ", "resume "]
    {
        StartTestSpeech()
        CompleteTestChunk()
        playingPath := SpeechSession.PlayingChunk.AudioPath
        if failedCommand = "resume "
            ToggleSpeechPause()
        TestMciErrorCommand := failedCommand
        ToggleSpeechPause()
        TestMciErrorCommand := ""
        AssertSpeechControls(false, false)
        Assert(TestNotifications.Length = 1 && !FileExist(playingPath), "Pause or resume failure reports error and cleans audio")
    }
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
        Assert(WinGetClass(ResultGui.View) = Sciter.ClassName && (WinGetStyle(ResultGui) & 0xC40000) = 0xC40000,
            "Sciter child inside a resizable captioned native window")
        DispatchInputButton(ResultView.ToggleButton)
        Assert(!ResultView.Expanded && !ResultView.SourceEdit.Visible, "Collapse via DOM click")
        PasteTranslationSource()
        Assert(ResultView.Expanded && ResultView.SourceEdit.Value == A_Clipboard, "Paste expands source")
        WinMaximize(ResultGui)
        Assert(DllCall("IsZoomed", "Ptr", ResultGui.Hwnd), "Maximized before the first result")
        RenderTranslationResult("翻译中…", true)
        AssertEqualTranslationPanes()
        RenderTranslationResult(RepeatText("长译文", 300))
        AssertEqualTranslationPanes()
        SetTranslationSourceExpanded(false)
        fullHeight := RenderedPaneHeight(ResultEdit)
        SetTranslationSourceExpanded(true)
        AssertEqualTranslationPanes()
        Assert(fullHeight > RenderedPaneHeight(ResultEdit), "Collapsing the source gives its space to the result")
        Critical "Off"
        WinRestore(ResultGui)
        Loop 50 {
            if !ResultView.FitOnRestore
                break
            Sleep(10)
        }
        Critical
        AssertEqualTranslationPanes()
        Assert(RenderedPaneHeight(ResultEdit) >= 63, "Restoring after a background result leaves readable editors")
        RenderTranslationResult("Unicode <b>原文</b> & " Chr(0x1F642))
        Assert(ResultEdit.Value == "Unicode <b>原文</b> & " Chr(0x1F642), "Unicode text stays literal")
        TestTranslationEditingAndSpeech()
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

AssertEqualTranslationPanes()
{
    global ResultView, ResultEdit
    source := RenderedPaneHeight(ResultView.SourceEdit), result := RenderedPaneHeight(ResultEdit)
    Assert(ResultEdit.Visible && source > 0 && Abs(source - result) <= 1,
        "Expanded editors share available height, source=" source ", result=" result)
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
        Assert(!(WinGetExStyle("ahk_id " . ResultGui.Hwnd) & 0x80),
            "Translation keeps a normal title bar and close button")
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
        SetTranslationSourceExpanded(false)
        for translated in [RepeatText("新的设备帧和视频预览。`n", 32), "短译文"] {
            RenderTranslationResult("翻译中…", true)
            RenderTranslationResult(translated)
            ResultGui.GetClientPos(, , , &frameHeight)
            WinGetClientPos(, , , &viewPixels, ResultGui.View)
            dpi := DllCall("GetDpiForWindow", "Ptr", ResultGui.Hwnd, "UInt")
            Assert(!DllCall("GetUpdateRect", "Ptr", ResultGui.View, "Ptr", 0, "Int", false)
                && Abs(viewPixels * 96 / dpi - frameHeight) <= 1
                && Abs(ResultGui.Element("translation").Op("height") - frameHeight) <= 1,
                "A background result fills the native client as soon as its height changes")
            Assert(WinActive(other) && ResultEdit.Value = translated, "Replacing a pinned result preserves focus")
            if A_Index = 1
                longHeight := frameHeight
            else
                Assert(frameHeight < longHeight, "The same pinned window grows and shrinks with its results")
        }
        ResultEdit.Value := "retained translation"
        SetTranslationSourceExpanded(true)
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
    global ResultGui, ResultView, ResultEdit, TranslationBusy, ActiveTranslationRequest
    global TestTranslationTransport, ResultIconButtons
    OnMessage(0x0100, HandleInputKeyDown)
    try
    {
        ClearTranslationSource()
        ResultGui.Show()
        WinActivate("ahk_id " . ResultGui.Hwnd)
        WinWaitActive("ahk_id " . ResultGui.Hwnd, , 2)
        ResultView.SourceEdit.Focus()
        loop 40 {
            if ResultGui.Call("focused") = "source"
                break
            Sleep(10)
        }
        ResultView.SourceEdit.Value := "first line"
        sourceLength := StrLen(ResultView.SourceEdit.Value)
        ResultView.SourceEdit.Select(sourceLength, sourceLength)
        SendTranslationInputKeys("{Enter}")
        Assert(StrReplace(ResultView.SourceEdit.Value, "`r") = "first line`n" && !TranslationBusy,
            "Enter inserts a native newline without submitting (text=" . StrReplace(ResultView.SourceEdit.Value, "`n", "<LF>")
                . ", busy=" . TranslationBusy . ")")
        SendTranslationInputKeys("+{Enter}")
        Assert(StrReplace(ResultView.SourceEdit.Value, "`r") = "first line`n`n" && !TranslationBusy,
            "Shift Enter continues to insert a newline")

        ResultView.SourceEdit.Value := "first line`r`nsecond line"
        original := ResultView.SourceEdit.Value
        TestTranslationTransport := TestTranslationHttp()
        SendTranslationInputKeys("^{Enter}")
        Assert(TranslationBusy && StrReplace(ActiveTranslationRequest.Chunks[1], "`r") = StrReplace(original, "`r")
            && ResultView.SourceEdit.Value = original, "Ctrl Enter submits multiline source without adding a newline")
        request := ActiveTranslationRequest
        transport := TestTranslationTransport
        sourceLength := StrLen(ResultView.SourceEdit.Value)
        ResultView.SourceEdit.Select(sourceLength, sourceLength)
        SendTranslationInputKeys("{Enter}")
        Assert(ActiveTranslationRequest = request && transport.Aborts = 0
            && StrReplace(ResultView.SourceEdit.Value, "`r") = "first line`nsecond line`n",
            "Enter during translation only edits source and preserves the request (same=" . (ActiveTranslationRequest = request)
                . ", aborts=" . transport.Aborts . ", text=" . StrReplace(ResultView.SourceEdit.Value, "`n", "<LF>")
                . ", DOM focus=" ResultGui.Call("focused") ", focus=" . DllCall("GetFocus", "Ptr") . ", edit=" . ResultGui.View . ")")

        TestTranslationTransport := TestTranslationHttp()
        SendTranslationInputKeys("^{Enter}")
        Assert(transport.Aborts = 1 && ActiveTranslationRequest != request,
            "Ctrl Enter replaces a pending request instead of cancelling the action")
        ClearTranslationSource()
        SendTranslationInputKeys("^{Enter}")
        Assert(!TranslationBusy && !IsObject(ActiveTranslationRequest), "Ctrl Enter ignores empty source")
        FileAppend("PASS: native Enter and Shift Enter newlines, Ctrl Enter translation and pending request replacement`n", "*")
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
    global ResultGui, ResultView, ResultEdit, ResultCopyButton, ResultSpeakButton, TranslationBusy
    global ActiveTranslationRequest, TestTranslationTransport, TestTranslationErrors
    ResultView.SourceEdit.Value := "hello world"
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
        Assert(ResultView.TranslateButton.Enabled && ResultView.TranslateButton.Text = "取消翻译",
            "Pending translation replaces action with cancel button")
        Assert(IsReadOnly(ResultEdit), "Pending translation stays read-only")
        Assert(ResultEdit.Visible && ResultGui.Element("resultHead").Visible && ResultCopyButton.Visible
            && ResultSpeakButton.Visible && !ResultCopyButton.Enabled && !ResultSpeakButton.Enabled,
            "Submitting reveals result area and disables unfinished result actions")
        TestTranslationTransport.Completed := true
        CheckTranslationRequest()
        Assert(!TranslationBusy && ResultView.TranslateButton.Enabled && ResultView.TranslateButton.Text = "翻译",
            "Completion restores translation action")
        Assert(!(IsReadOnly(ResultEdit)), "Completed translation allows editing")
        result := ResultEdit.Value
        ResultEdit.Focus()
        SendTranslationInputKeys("x")
        Assert(ResultEdit.Value != result, "Character input modifies translation")
        TestTranslationEditingAndSpeech()

        ResultEdit.Value := RepeatText("A long previous translation.`n", 50)
        FitTranslationWindow()
        previousResultHeight := RenderedPaneHeight(ResultEdit)
        ResultGui.GetClientPos(, , , &previousWindowHeight)
        TestTranslationTransport := TestTranslationHttp()
        RetranslateFromWindow()
        pendingResultHeight := RenderedPaneHeight(ResultEdit)
        ResultGui.GetClientPos(, , , &pendingWindowHeight)
        Assert(ResultEdit.Visible && pendingResultHeight = previousResultHeight
            && pendingWindowHeight = previousWindowHeight,
            "Retranslating keeps the previous result area and window height steady")
        TestTranslationTransport.Completed := true
        CheckTranslationRequest()

        ResultView.SourceList.Choose(1)
        ResultView.TargetList.Choose(2)
        TestTranslationTransport := TestTranslationHttp()
        SwapTranslationLanguages()
        Assert(ResultView.SourceList.Value = 2 && ResultView.TargetList.Value = 3,
            "Swap resolves automatic English source to Chinese-English pair")
        oldTransport := TestTranslationTransport
        TestTranslationTransport := TestTranslationHttp()
        SwapTranslationLanguages()
        Assert(oldTransport.Aborts = 1 && ResultView.TranslateButton.Text = "取消翻译",
            "Swapping pending request cancels old transport and preserves cancel action")
        cancelledTransport := TestTranslationTransport
        DispatchInputButton(ResultView.TranslateButton)
        Assert(cancelledTransport.Aborts = 1 && !TranslationBusy && !IsObject(ActiveTranslationRequest),
            "Clicking cancel aborts active translation")
        Assert(ResultView.TranslateButton.Text = "翻译" && InStr(ResultEdit.Value, "翻译已取消")
            && DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd), "Cancel restores action and keeps window open")
        cancelledTransport.Completed := true
        CheckTranslationRequest()
        Assert(InStr(ResultEdit.Value, "翻译已取消"), "Cancelled result cannot overwrite cancellation status")
        TestTranslationTransport := TestTranslationHttp()
        DispatchInputButton(ResultView.TranslateButton)
        Assert(TranslationBusy && ResultView.TranslateButton.Text = "取消翻译",
            "Same button starts a fresh translation after cancellation")
        ClearTranslationSource()
        Assert(!TranslationBusy && ResultView.TranslateButton.Text = "翻译", "Clear restores translate action")
        Assert(IsReadOnly(ResultEdit), "Clear retains read-only result")
        Assert(!ResultEdit.Visible && !ResultGui.Element("resultHead").Visible && !ResultCopyButton.Visible
            && !ResultSpeakButton.Visible, "Clear hides result and its actions again")

        ResultView.SourceEdit.Value := "你好世界"
        ResultView.SourceList.Choose(1)
        ResultView.TargetList.Choose(1)
        TestTranslationTransport := TestTranslationHttp()
        SwapTranslationLanguages()
        Assert(ResultView.SourceList.Value = 3 && ResultView.TargetList.Value = 2,
            "Swap resolves automatic Chinese-English direction")
        HideResultWindow()
        Assert(ResultView.TranslateButton.Enabled && ResultView.TranslateButton.Text = "翻译",
            "Closing cancels and restores action")
        Assert(IsReadOnly(ResultEdit), "Cancelled translation stays read-only")

        TestTranslationTransport := TestTranslationHttp()
        RetranslateFromWindow()
        ActiveTranslationRequest.MaximumAttempts := 1
        ActiveTranslationRequest.Attempt := 1
        ActiveTranslationRequest.StartedAt := 0
        CheckTranslationRequest()
        Assert(!TranslationBusy && ResultView.TranslateButton.Enabled
            && InStr(ResultEdit.Value, "翻译失败"), "Timeout restores action and read-only error")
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
    global SpeechSession, SpeechBusy, ResultIconButtons, ResultStopButton
    edited := "Edited translation for reading and copying."
    ResultEdit.Value := edited
    HandleTranslationTextChange(ResultEdit)
    CopyCurrentTranslation()
    Assert(A_Clipboard = edited, "Copy uses the edited translation")
    SpeakCurrentTranslation()
    Assert(SpeechSession.Origin = "translation" && SpeechSession.Chunks[1] = edited,
        "Speech uses the edited translation")
    AssertSpeechControls()
    previousSession := SpeechSession
    SpeakCurrentSource()
    Assert(SpeechSession != previousSession && SpeechSession.Origin = "source"
        && SpeechSession.Chunks[1] = ResultView.SourceEdit.Value,
        "Source playback origin=" SpeechSession.Origin ", chunk=" SpeechSession.Chunks[1] ", source=" ResultView.SourceEdit.Value)
    AssertSpeechControls()
    ToggleSpeechPause()
    SpeakCurrentTranslation()
    Assert(SpeechSession.Origin = "translation" && !SpeechSession.Paused
        && SpeechSession.Chunks[1] = edited, "Switching panes replaces paused speech and starts the new text")
    AssertSpeechControls()
    ResultEdit.Value := "Changed while speaking."
    HandleTranslationTextChange(ResultEdit)
    Assert(SpeechSession.Chunks[1] = edited, "Editing leaves current playback intact")
    previousSession := SpeechSession
    SpeakCurrentTranslation()
    AssertSpeechControls(true)
    SpeakCurrentTranslation()
    AssertSpeechControls()
    Assert(SpeechSession = previousSession && SpeechSession.Chunks[1] = edited,
        "Pause and resume keep the existing session and original spoken text")
    DispatchInputButton(ResultGui.Element("stopResult"))
    AssertSpeechControls(false, false)
    SpeakCurrentTranslation()
    Assert(SpeechSession.Chunks[1] = ResultEdit.Value, "Next playback reads the latest edit")
    CompleteTestChunk()
    FinishTestPlayback()
    AssertSpeechControls(false, false)
    ResultEdit.Value := ""
    HandleTranslationTextChange(ResultEdit)
    FitTranslationWindow()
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
    global SpeechSession, SpeechBusy, SpeechSynthesisPending, SpeechStartedAt
    global SpeechWorkerProcessId, SpeechWorkerRequestPath, SpeechAudioPath
    global TestWorkerStops, TestPlaybackError, TestNotifications, TestConsent
    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.PlayingChunk.AudioPath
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
    playingPath := SpeechSession.PlayingChunk.AudioPath
    CompleteTestChunk()
    readyPath := SpeechSession.ReadyChunk.AudioPath
    StopSpeech()
    Assert(!FileExist(playingPath) && !FileExist(readyPath), "Stop clears ready and playing audio")

    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.PlayingChunk.AudioPath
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
    SpeechWorkerRequestPath := TestDirectory . "\missing\request"
    FinishTestPlayback()
    Assert(!SpeechBusy && TestNotifications.Length = 1, "Request submission failure cleanup")

    TestConsent := false
    StartEdgeSpeech("No consent.", "en-US-JennyNeural")
    Assert(!SpeechBusy && !SpeechSynthesisPending, "Consent respected")
    TestConsent := true

    StartTestSpeech()
    CompleteTestChunk()
    playingPath := SpeechSession.PlayingChunk.AudioPath
    commandId := DllCall("GetMenuItemID", "Ptr", A_TrayMenu.Handle,
        "Int", MenuItemPosition(A_TrayMenu, "停止朗读"), "UInt")
    Assert(DllCall("PostMessageW", "Ptr", A_ScriptHwnd, "UInt", 0x111,
        "UPtr", commandId, "Ptr", 0), "Dispatch tray stop command")
    Critical "Off"
    Sleep(50)
    Critical
    Assert(!SpeechBusy && !FileExist(playingPath), "Tray stop callback cancels playback and prefetch")
    Assert(MenuItemState(A_TrayMenu, "停止朗读") & 3, "Tray stop callback disables item")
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

TestSettingsMessage(message, *)
{
    global TestSettingsErrors
    TestSettingsErrors.Push(message)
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


PositionResultWindowAtMouse()
{
    global TestResultPositionCalls
    TestResultPositionCalls += 1
}

MoveWindowPhysical(*)
{
}

ShowAboutDialog(*)
{
    global TestHelpCalls
    TestHelpCalls.Push("about")
}

OpenOnlineServicesPrivacyDialog(firstRun)
{
    global TestFirstRunCount
    Assert(firstRun, "First-run dialog argument")
    TestFirstRunCount += 1
}

ApplyAppearanceToOpenWindows()
{
    global TestAppearanceUpdates
    TestAppearanceUpdates += 1
    RenderAppearanceToOpenWindows()
}

EnsureOnlineServicesConsent()
{
    global TestConsent
    return TestConsent
}

EnsureSpeechWorker(*)
{
    global SpeechWorkerProcessId, SpeechWorkerRequestPath, TestDirectory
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

MciGetMode(alias)
{
    global TestPlaybackMode
    return TestPlaybackMode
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
