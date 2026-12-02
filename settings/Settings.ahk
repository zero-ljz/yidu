ShowSettings(page := 1, *)
{
    global CONFIG, IS_PACKAGED, SettingsDialog, TRANSLATION_SERVICES, SPEECH_VOICES, SPEECH_SPEEDS
    if IsObject(SettingsDialog) {
        SelectSettingsPage(SettingsDialog, page)
        WinActivate(SettingsDialog.Gui)
        return
    }

    window := SciterWindow("settings", "-MinimizeBox -MaximizeBox", "译读设置")
    dialog := {Gui: window, Page: page, ThemeList: window.Element("theme"),
        Transparency: window.Element("transparency"), ResultPosition: window.Element("atMouse"),
        Autostart: window.Element("startup"), Admin: IS_PACKAGED ? 0 : window.Element("admin"),
        ServiceList: window.Element("service"), VoiceList: window.Element("voice"), SpeedList: window.Element("speed"),
        Consent: window.Element("consent"), SaveButton: window.Element("save"), ErrorText: window.Element("error"),
        Hook: 0, Recording: ""}
    dialog.ThemeList.Options(["跟随系统", "深色", "浅色"], CONFIG.ColorTheme = "dark" ? 2 : CONFIG.ColorTheme = "light" ? 3 : 1)
    dialog.Transparency.Value := CONFIG.WindowTransparency
    dialog.ResultPosition.Value := CONFIG.ShowResultAtMouse
    dialog.Autostart.Value := IsAutostartEnabled()
    window.Element("adminRow").Visible := !IS_PACKAGED
    if IsObject(dialog.Admin)
        dialog.Admin.Value := CONFIG.RunAsAdmin
    dialog.ServiceList.Options(TRANSLATION_SERVICES, GetTranslationServiceIndex(CONFIG.TranslationService))
    dialog.VoiceList.Options(SPEECH_VOICES, GetSpeechVoiceIndex(CONFIG.SpeechVoice))
    dialog.SpeedList.Options(SPEECH_SPEEDS, GetSpeechSpeedIndex(CONFIG.SpeechSpeed))
    dialog.Consent.Value := CONFIG.OnlineServicesConsent
    window.Actions := Map("policy", OpenPrivacyPolicy, "preview", ApplyAppearanceToOpenWindows,
        "save", SaveSettings.Bind(dialog), "close", CloseSettings.Bind(dialog), "defaults", RestoreSettingsDefaults.Bind(dialog))
    for binding in APP_HOTKEYS {
        field := binding.Field
        button := window.Element(field "Key")
        key := CONFIG.%binding.Key%
        button.Text := key = "" ? "点击录入" : FormatHotkey(key)
        dialog.%field "Hotkey"% := key
        dialog.%field "Button"% := button
        window.Actions[field "Key"] := StartHotkeyRecording.Bind(dialog, field)
    }
    presets := [{Key: "", Label: "鼠标组合…"}]
    for modifier in ["^", "!", "+"] {
        for button in ["LButton", "MButton", "RButton"] {
            key := modifier button
            presets.Push({Key: key, Label: FormatHotkey(key)})
        }
    }
    window.Element("mousePresets").Options(presets, 1)
    window.Actions["mousePreset"] := SelectScreenTextMousePreset.Bind(dialog, presets)
    loop 3
        window.Actions["page" A_Index] := SelectSettingsPage.Bind(dialog, A_Index)
    window.OnEvent("Close", CloseSettings.Bind(dialog))
    window.OnEvent("Escape", CloseSettings.Bind(dialog))
    SettingsDialog := dialog
    try {
        SetConfiguredHotkeysEnabled(false)
        OnMessage(0x0006, HandleSettingsActivation)
        OnMessage(0x0100, HandleSettingsPageKeyDown)
        SelectSettingsPage(dialog, page)
        ApplyWindowTheme(window)
        window.Show("w460 h400")
        window.Element("tab" page).Focus()
        ApplyWindowTransparency(window)
    } catch {
        CloseSettings(dialog)
        throw
    }
}

SelectScreenTextMousePreset(dialog, presets)
{
    list := dialog.Gui.Element("mousePresets")
    key := presets[list.Value].Key
    if key = ""
        return
    StopHotkeyRecording(dialog)
    dialog.ScreenTextHotkey := key
    dialog.ScreenTextButton.Text := FormatHotkey(key)
    list.Choose(1)
    SetSettingsMessage(dialog, "")
}

SelectSettingsPage(dialog, page, *)
{
    StopHotkeyRecording(dialog)
    dialog.Page := page
    loop 3 {
        dialog.Gui.Element("page" A_Index).Visible := A_Index = page
        tab := dialog.Gui.Element("tab" A_Index)
        if A_Index = page
            tab.Op("attr", "active", "")
        else
            tab.Op("attr", "active")
    }
}

HandleSettingsPageKeyDown(wParam, lParam, message, hwnd)
{
    global SettingsDialog
    if !IsObject(SettingsDialog) || hwnd != SettingsDialog.Gui.View
        return
    dialog := SettingsDialog
    if wParam = 0x09 && GetKeyState("Ctrl")
        page := Mod(dialog.Page + (GetKeyState("Shift") ? 1 : 0), 3) + 1
    else {
        if !RegExMatch(dialog.Gui.Call("focused"), "^tab([123])$", &match)
            return
        switch wParam {
            case 0x25: page := Mod(Integer(match[1]) + 1, 3) + 1
            case 0x27: page := Mod(Integer(match[1]), 3) + 1
            case 0x24: page := 1
            case 0x23: page := 3
            default: return
        }
    }
    SelectSettingsPage(dialog, page)
    dialog.Gui.Element("tab" page).Focus()
    return 0
}

SetSettingsMessage(dialog, message)
{
    dialog.ErrorText.Text := message
    dialog.ErrorText.Visible := message != ""
}


CloseSettings(dialog, *)
{
    global SettingsDialog
    if !IsObject(SettingsDialog) || SettingsDialog != dialog
        return
    StopHotkeyRecording(dialog)
    OnMessage(0x0006, HandleSettingsActivation, 0)
    OnMessage(0x0100, HandleSettingsPageKeyDown, 0)
    SettingsDialog := 0
    try dialog.Gui.Destroy()
    SetConfiguredHotkeysEnabled(true)
    ApplyAppearanceToOpenWindows()
}


HandleSettingsActivation(wParam, lParam, message, hwnd)
{
    global SettingsDialog
    if IsObject(SettingsDialog) && hwnd = SettingsDialog.Gui.Hwnd && (wParam & 0xFFFF) = 0
        StopHotkeyRecording(SettingsDialog)
}


RestoreSettingsDefaults(dialog, *)
{
    StopHotkeyRecording(dialog)
    switch dialog.Page
    {
        case 1:
            dialog.ThemeList.Choose(1)
            dialog.Transparency.Value := false
            dialog.ResultPosition.Value := true
            dialog.Autostart.Value := false
            if IsObject(dialog.Admin)
                dialog.Admin.Value := false
        case 2:
            dialog.ServiceList.Choose(GetTranslationServiceIndex("tencent"))
            dialog.VoiceList.Choose(GetSpeechVoiceIndex("zh-CN-XiaoyiNeural"))
            dialog.SpeedList.Choose(GetSpeechSpeedIndex(1))
            dialog.Consent.Value := false
        case 3:
            RestoreHotkeyDefaults(dialog)
    }
    SetSettingsMessage(dialog, "")
    if dialog.Page = 1
        ApplyAppearanceToOpenWindows()
}


SaveSettings(dialog, *)
{
    global SettingsDialog

    previousCritical := A_IsCritical
    Critical
    try
    {
        if !IsObject(SettingsDialog) || SettingsDialog != dialog
            return false
        ; RunWait in the StartupTask helper must not allow Close/Cancel to destroy the draft.
        return SaveSettingsDraft(dialog)
    }
    finally Critical(previousCritical)
}


SaveSettingsDraft(dialog)
{
    global CONFIG, TRANSLATION_SERVICES, SPEECH_VOICES, SPEECH_SPEEDS, ActiveInputDialog, ResultView
    global PrivacyGui
    StopHotkeyRecording(dialog)
    settings := Map(
        "ColorTheme", ["system", "dark", "light"][dialog.ThemeList.Value],
        "WindowTransparency", dialog.Transparency.Value,
        "ShowResultAtMouse", dialog.ResultPosition.Value,
        "RunAsAdmin", IsObject(dialog.Admin) ? dialog.Admin.Value : CONFIG.RunAsAdmin,
        "TranslationService", TRANSLATION_SERVICES[dialog.ServiceList.Value].Service,
        "SpeechVoice", SPEECH_VOICES[dialog.VoiceList.Value].Voice,
        "SpeechSpeed", SPEECH_SPEEDS[dialog.SpeedList.Value].Value,
        "OnlineServicesConsent", dialog.Consent.Value,
        "PrivacyChoiceMade", CONFIG.PrivacyChoiceMade || dialog.Consent.Value != CONFIG.OnlineServicesConsent)
    adminChanged := settings["RunAsAdmin"] != CONFIG.RunAsAdmin
    consentChanged := settings["OnlineServicesConsent"] != CONFIG.OnlineServicesConsent
    oldAutostart := IsAutostartEnabled()
    autostartChanged := oldAutostart != dialog.Autostart.Value
    ; Validate before changing any Windows settings.
    try
    {
        for binding in APP_HOTKEYS
            settings[binding.Key] := dialog.%binding.Field "Hotkey"%
        ValidateHotkeySettings(settings)
    }
    catch Error as err
    {
        SetSettingsMessage(dialog, err.Message)
        return false
    }
    try
    {
        if autostartChanged
            SetAutostartEnabled(dialog.Autostart.Value)
        ApplyHotkeySettings(settings)
    }
    catch Error as err
    {
        message := err.Message
        if autostartChanged
        {
            try SetAutostartEnabled(oldAutostart)
            catch Error as rollbackError
                message .= "`n恢复开机自启失败：" . rollbackError.Message
        }
        SetSettingsMessage(dialog, message)
        return false
    }
    for key, value in settings
        CONFIG.%key% := value
    ApplyResultPositionSetting(CONFIG.ShowResultAtMouse)
    UpdateSpeechSpeedControls()
    if IsObject(ResultView)
        ResultView.ServiceList.Choose(GetTranslationServiceIndex(CONFIG.TranslationService))
    if IsObject(ActiveInputDialog) && IsObject(ActiveInputDialog.SelectorList)
    {
        if ActiveInputDialog.State.DraftKey = "voice"
            ActiveInputDialog.SelectorList.Choose(GetSpeechVoiceIndex(CONFIG.SpeechVoice))
        else if ActiveInputDialog.State.DraftKey = "translation"
            ActiveInputDialog.SelectorList.Choose(GetTranslationServiceIndex(CONFIG.TranslationService))
    }
    CloseSettings(dialog)
    if consentChanged
    {
        if IsObject(PrivacyGui)
            CloseOnlineServicesPrivacyDialog(PrivacyGui)
        if CONFIG.OnlineServicesConsent
            SetTimer(EnsureSpeechWorker, -1)
        else
            CancelActiveOnlineOperations()
    }
    if adminChanged
        OfferSettingsRestart(CONFIG.RunAsAdmin)
    return true
}


OfferSettingsRestart(runAsAdmin)
{
    if MsgBox("设置已保存。管理员启动方式将在下次启动时生效。`n现在重启译读？", "译读", "YesNo Icon? Default2") != "Yes"
        return
    try
    {
        ; Starting without elevation from an elevated process would retain its token.
        if A_IsAdmin && !runAsAdmin
        {
            shell := ComObject("Shell.Application")
            shell.ShellExecute(A_IsCompiled ? A_ScriptFullPath : A_AhkPath,
                A_IsCompiled ? "" : QuoteCommandArgument(A_ScriptFullPath), A_ScriptDir, "open", 1)
        }
        else
            Run(GetLaunchCommand(runAsAdmin), A_ScriptDir)
        ExitApp()
    }
    catch Error as err
        MsgBox("设置已保存，但重启失败。请手动重启译读。`n" . err.Message, "译读", "Icon!")
}


WriteSettingsConfig(settings)
{
    global CONFIG_PATH
    EnsureConfigDirectory()
    temporaryPath := CONFIG_PATH . ".settings." . DllCall("GetCurrentProcessId", "UInt") . ".tmp"
    try
    {
        if FileExist(CONFIG_PATH)
            FileCopy(CONFIG_PATH, temporaryPath, true)
        if FileExist(temporaryPath)
            FileSetAttrib("-R", temporaryPath)
        for key, value in settings
            IniWrite(value, temporaryPath, "Settings", key)
        FileMove(temporaryPath, CONFIG_PATH, true)
    }
    finally
    {
        if FileExist(temporaryPath)
            FileDelete(temporaryPath)
    }
}
