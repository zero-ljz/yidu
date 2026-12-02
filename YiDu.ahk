#Requires AutoHotkey v2.0
#SingleInstance Off
#Include speech\EdgeSpeechToken.ahk
#Include settings\Hotkeys.ahk
#Include ui\Sciter.ahk
#Include ui\ResultWindowPlacement.ahk
#Include settings\Settings.ahk
#Include screen\ScreenText.ahk
;@Ahk2Exe-SetName 译读
;@Ahk2Exe-SetCompanyName zero-ljz（空心）
;@Ahk2Exe-SetDescription 译读
;@Ahk2Exe-SetCopyright Copyright (c) 2026 zero-ljz
;@Ahk2Exe-SetVersion 1.6.0.0

SendMode "Input"
CoordMode "Mouse", "Screen"

global APP_VERSION := "1.6.0"
global CONFIG := {
    Hotkey: "^F1",
    SpeakHotkey: "^F2",
    ScreenTextHotkey: "^MButton",
    SpeechVoice: "zh-CN-XiaoyiNeural",
    SpeechSpeed: 1,
    TranslationService: "tencent",
    RunAsAdmin: false,
    ShowResultAtMouse: true,
    ColorTheme: "system",
    WindowTransparency: false,
    PrivacyChoiceMade: false,
    OnlineServicesConsent: false,
    RequestTimeoutMs: 10000,
    RequestPollIntervalMs: 50,
    SelectionTimeoutSeconds: 0.5,
    ApiUrl: "https://wxapp.translator.qq.com/api/translate",
    Referer: "https://servicewechat.com/wxb1070eabc6f9107e/117/page-frame.html",
    UserAgent: "Mozilla/5.0 (iPhone; CPU iPhone OS 16_3_1 like Mac OS X) "
        . "AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 "
        . "MicroMessenger/8.0.32(0x18002035) NetType/WIFI Language/zh_TW"
}

global APP_HOTKEYS := [
    {Field: "Translation", Key: "Hotkey", Label: "翻译", Default: CONFIG.Hotkey, Action: TranslateFromHotkey},
    {Field: "Speech", Key: "SpeakHotkey", Label: "朗读", Default: CONFIG.SpeakHotkey, Action: SpeakFromHotkey},
    {Field: "ScreenText", Key: "ScreenTextHotkey", Label: "屏幕取字", Default: CONFIG.ScreenTextHotkey, Action: CaptureScreenText}
]

global SPEECH_VOICES := [
    {Label: "云希 Yunxi · 自然男声", Voice: "zh-CN-YunxiNeural"},
    {Label: "晓晓 Xiaoxiao · 自然女声", Voice: "zh-CN-XiaoxiaoNeural"},
    {Label: "晓臻 HsiaoChen · 台湾女声", Voice: "zh-TW-HsiaoChenNeural"},
    {Label: "云哲 YunJhe · 台湾男声", Voice: "zh-TW-YunJheNeural"},
    {Label: "晓北 Xiaobei · 东北话", Voice: "zh-CN-liaoning-XiaobeiNeural"},
    {Label: "晓佳 HiuGaai · 粤语", Voice: "zh-HK-HiuGaaiNeural"},
    {Label: "云健 Yunjian · 新闻播报", Voice: "zh-CN-YunjianNeural"},
    {Label: "云扬 Yunyang · 短视频旁白", Voice: "zh-CN-YunyangNeural"},
    {Label: "晓伊 Xiaoyi · 萝莉音", Voice: "zh-CN-XiaoyiNeural"},
    {Label: "晓妮 Xiaoni · 陕西话（俏皮）", Voice: "zh-CN-shaanxi-XiaoniNeural"},
    {Label: "晓曼 HiuMaan · 港式女声", Voice: "zh-HK-HiuMaanNeural"},
    {Label: "万龙 WanLung · 港式男声", Voice: "zh-HK-WanLungNeural"},
    {Label: "晓雨 HsiaoYu · 台味女声", Voice: "zh-TW-HsiaoYuNeural"},
    {Label: "Jenny · 英语女声", Voice: "en-US-JennyNeural"},
    {Label: "Guy · 英语男声", Voice: "en-US-GuyNeural"}
]

global SPEECH_SPEEDS := [
    {Value: 0.75, Label: "0.75×", Rate: "-25%"},
    {Value: 1, Label: "1×", Rate: "+0%"},
    {Value: 1.25, Label: "1.25×", Rate: "+25%"},
    {Value: 1.5, Label: "1.5×", Rate: "+50%"},
    {Value: 2, Label: "2×", Rate: "+100%"}
]

global TRANSLATION_SERVICES := [
    {Label: "腾讯", Service: "tencent"},
    {Label: "有道", Service: "youdao"},
    {Label: "谷歌", Service: "google"},
    {Label: "必应", Service: "bing"},
    {Label: "MyMemory", Service: "mymemory"},
    {Label: "UApiPro", Service: "uapipro"}
]

global TRANSLATION_LANGUAGES := [
    {Label: "中文", Code: "zh", Youdao: "zh-CHS"},
    {Label: "英语", Code: "en", Youdao: "en"},
    {Label: "日语", Code: "ja", Youdao: "ja"},
    {Label: "韩语", Code: "ko", Youdao: "ko"},
    {Label: "法语", Code: "fr", Youdao: "fr"},
    {Label: "德语", Code: "de", Youdao: "de"},
    {Label: "西班牙语", Code: "es", Youdao: "es"},
    {Label: "俄语", Code: "ru", Youdao: "ru"}
]

global IS_PACKAGED := IsPackagedApplication()
global CONFIG_DIRECTORY := IS_PACKAGED ? A_AppData . "\YiDu" : A_ScriptDir
global CONFIG_PATH := CONFIG_DIRECTORY . "\YiDu.ini"
global AUTOSTART_SHORTCUT := A_Startup . "\YiDu.lnk"
global PACKAGED_STARTUP_HELPER := A_ScriptDir . "\tools\YiDuStartupTask.exe"

global TranslationBusy := false
global ResultGui := 0
global ResultView := 0
global ResultEdit := 0
global ResultPinButton := 0
global ResultSpeakButton := 0
global ResultCopyButton := 0
global ResultPinned := false
global ShowResultAtMouse := true
global ResultManualPosition := 0
global AboutGui := 0
global PrivacyGui := 0
global ActiveInputDialog := 0
global InputDrafts := Map()
global ActiveTranslationRequest := 0
global SettingsDialog := 0
global SpeechAudioPath := ""
global SpeechErrorPath := ""
global SpeechDonePath := ""
global SpeechBusy := false
global SpeechTrayMenuReady := false
global SpeechPauseMenuLabel := ""
global SpeechStartedAt := 0
global SpeechTimeoutMs := 60000
global SpeechPendingIndex := 0
global SpeechMciAlias := ""
global SpeechWorkerProcessId := 0
global SpeechWorkerScriptPath := ""
global SpeechWorkerRequestPath := ""
global SpeechWorkerReadyPath := ""
global SpeechSession := 0

LoadConfig()
SetApplicationIcon()
EnsureConfiguredElevation()
ReplacePreviousInstance()
RegisterConfiguredHotkeys()
MonitorApplicationWindows(true)
OnExit(ShutdownApplication)
SetupTrayMenu()
if CONFIG.OnlineServicesConsent
    SetTimer(EnsureSpeechWorker, -1)

if !CONFIG.PrivacyChoiceMade
    SetTimer(OpenOnlineServicesPrivacyDialog.Bind(true), -1)


SetApplicationIcon()
{
    iconPath := A_ScriptDir . "\YiDu.ico"

    if FileExist(iconPath)
        try TraySetIcon(iconPath)
}


LoadConfig()
{
    global CONFIG, CONFIG_PATH, IS_PACKAGED, ShowResultAtMouse, SPEECH_SPEEDS

    EnsureConfigDirectory()

    if !FileExist(CONFIG_PATH)
        CreateDefaultConfig()

    for binding in APP_HOTKEYS
        CONFIG.%binding.Key% := Trim(IniRead(CONFIG_PATH, "Settings", binding.Key, binding.Default))
    CONFIG.SpeechVoice := Trim(IniRead(
        CONFIG_PATH,
        "Settings",
        "SpeechVoice",
        CONFIG.SpeechVoice
    ))

    if GetSpeechVoiceIndex(CONFIG.SpeechVoice) = 0
        CONFIG.SpeechVoice := "zh-CN-XiaoyiNeural"

    speedIndex := GetSpeechSpeedIndex(Trim(IniRead(
        CONFIG_PATH, "Settings", "SpeechSpeed", 1
    )))
    CONFIG.SpeechSpeed := speedIndex ? SPEECH_SPEEDS[speedIndex].Value : 1

    CONFIG.TranslationService := Trim(IniRead(
        CONFIG_PATH,
        "Settings",
        "TranslationService",
        CONFIG.TranslationService
    ))

    if GetTranslationServiceIndex(CONFIG.TranslationService) = 0
        CONFIG.TranslationService := "tencent"

    CONFIG.RunAsAdmin := IS_PACKAGED
        ? false
        : ReadBooleanSetting("RunAsAdmin", CONFIG.RunAsAdmin)
    CONFIG.ShowResultAtMouse := ReadBooleanSetting(
        "ShowResultAtMouse",
        CONFIG.ShowResultAtMouse
    )
    CONFIG.ColorTheme := StrLower(Trim(IniRead(
        CONFIG_PATH,
        "Settings",
        "ColorTheme",
        CONFIG.ColorTheme
    )))

    if CONFIG.ColorTheme != "system"
        && CONFIG.ColorTheme != "dark"
        && CONFIG.ColorTheme != "light"
    {
        CONFIG.ColorTheme := "system"
    }

    CONFIG.WindowTransparency := ReadBooleanSetting(
        "WindowTransparency",
        CONFIG.WindowTransparency
    )
    CONFIG.PrivacyChoiceMade := ReadBooleanSetting(
        "PrivacyChoiceMade",
        CONFIG.PrivacyChoiceMade
    )
    CONFIG.OnlineServicesConsent := ReadBooleanSetting(
        "OnlineServicesConsent",
        CONFIG.OnlineServicesConsent
    )
    ShowResultAtMouse := CONFIG.ShowResultAtMouse
}


CreateDefaultConfig()
{
    global CONFIG, CONFIG_PATH

    EnsureConfigDirectory()

    for binding in APP_HOTKEYS
        IniWrite(binding.Default, CONFIG_PATH, "Settings", binding.Key)
    IniWrite(CONFIG.SpeechVoice, CONFIG_PATH, "Settings", "SpeechVoice")
    IniWrite(CONFIG.SpeechSpeed, CONFIG_PATH, "Settings", "SpeechSpeed")
    IniWrite(
        CONFIG.TranslationService,
        CONFIG_PATH,
        "Settings",
        "TranslationService"
    )
    IniWrite(CONFIG.RunAsAdmin ? 1 : 0, CONFIG_PATH, "Settings", "RunAsAdmin")
    IniWrite(
        CONFIG.ShowResultAtMouse ? 1 : 0,
        CONFIG_PATH,
        "Settings",
        "ShowResultAtMouse"
    )
    IniWrite(CONFIG.ColorTheme, CONFIG_PATH, "Settings", "ColorTheme")
    IniWrite(
        CONFIG.WindowTransparency ? 1 : 0,
        CONFIG_PATH,
        "Settings",
        "WindowTransparency"
    )
    IniWrite(
        CONFIG.PrivacyChoiceMade ? 1 : 0,
        CONFIG_PATH,
        "Settings",
        "PrivacyChoiceMade"
    )
    IniWrite(
        CONFIG.OnlineServicesConsent ? 1 : 0,
        CONFIG_PATH,
        "Settings",
        "OnlineServicesConsent"
    )
}


EnsureConfigDirectory()
{
    global CONFIG_DIRECTORY

    if !DirExist(CONFIG_DIRECTORY)
        DirCreate(CONFIG_DIRECTORY)
}


GetSpeechVoiceIndex(voice)
{
    global SPEECH_VOICES

    for index, item in SPEECH_VOICES
    {
        if item.Voice = voice
            return index
    }

    return 0
}


GetSpeechSpeedIndex(speed)
{
    global SPEECH_SPEEDS

    if !IsNumber(speed)
        return 0

    for index, item in SPEECH_SPEEDS
    {
        if item.Value = speed + 0
            return index
    }
    return 0
}


GetTranslationServiceIndex(service)
{
    global TRANSLATION_SERVICES

    for index, item in TRANSLATION_SERVICES
    {
        if item.Service = service
            return index
    }

    return 0
}


ReadBooleanSetting(name, defaultValue)
{
    global CONFIG_PATH

    value := Trim(IniRead(
        CONFIG_PATH,
        "Settings",
        name,
        defaultValue ? "1" : "0"
    ))

    return value = "1"
        || StrLower(value) = "true"
        || StrLower(value) = "yes"
        || StrLower(value) = "on"
}


WriteConfigSetting(name, value)
{
    global CONFIG_PATH

    EnsureConfigDirectory()
    IniWrite(value, CONFIG_PATH, "Settings", name)
}


EnsureConfiguredElevation()
{
    global CONFIG, IS_PACKAGED

    if IS_PACKAGED || !CONFIG.RunAsAdmin || A_IsAdmin
        return

    try
    {
        Run(GetLaunchCommand(true), A_ScriptDir)
        ExitApp()
    }
    catch Error as err
    {
        MsgBox(
            "无法以管理员身份启动：`n" . err.Message,
            "译读",
            "Icon!"
        )
        ExitApp()
    }
}


IsPackagedApplication()
{
    packageNameLength := 0
    result := DllCall(
        "kernel32\GetCurrentPackageFullName",
        "UInt*", &packageNameLength,
        "Ptr", 0,
        "UInt"
    )
    return result = 122
}


ReplacePreviousInstance()
{
    currentProcessId := DllCall("GetCurrentProcessId", "UInt")
    previousDetectHiddenWindows := A_DetectHiddenWindows
    previousProcessIds := []

    DetectHiddenWindows(true)

    try
    {
        for hwnd in WinGetList("ahk_class AutoHotkey")
        {
            try processId := WinGetPID("ahk_id " . hwnd)
            catch
                continue

            if processId = currentProcessId
                continue

            if !IsSameApplicationInstance(hwnd, processId)
                continue

            if !HasValue(previousProcessIds, processId)
                previousProcessIds.Push(processId)
        }

        for processId in previousProcessIds
        {
            try WinClose("ahk_pid " . processId . " ahk_class AutoHotkey")

            try
            {
                if ProcessWaitClose(processId, 3)
                    continue
            }

            try ProcessClose(processId)
            try ProcessWaitClose(processId, 2)
        }
    }
    finally
        DetectHiddenWindows(previousDetectHiddenWindows)
}


IsSameApplicationInstance(hwnd, processId)
{
    if A_IsCompiled
    {
        try processPath := ProcessGetPath(processId)
        catch
            return false

        return StrLower(processPath) = StrLower(A_ScriptFullPath)
    }

    try windowTitle := WinGetTitle("ahk_id " . hwnd)
    catch
        return false

    expectedTitlePrefix := A_ScriptFullPath . " - AutoHotkey"
    return InStr(windowTitle, expectedTitlePrefix, false) = 1
}


HasValue(values, expectedValue)
{
    for value in values
    {
        if value = expectedValue
            return true
    }

    return false
}


RegisterConfiguredHotkeys()
{
    global CONFIG
    registered := Map()
    for binding in APP_HOTKEYS {
        key := CONFIG.%binding.Key%
        try {
            if registered.Has(CanonicalHotkey(key))
                throw Error("快捷键重复")
            Hotkey(key, binding.Action)
        } catch {
            for candidate in [binding.Default, "+" binding.Default, "!" binding.Default] {
                if !registered.Has(CanonicalHotkey(candidate)) {
                    Hotkey(candidate, binding.Action)
                    break
                }
            }
            CONFIG.%binding.Key% := candidate
            WriteConfigSetting(binding.Key, candidate)
            TrayTip(binding.Label "快捷键已恢复为 " FormatHotkey(candidate) "。", "译读")
        }
        registered[CanonicalHotkey(CONFIG.%binding.Key%)] := true
    }
}


SetupTrayMenu()
{
    global CONFIG, SpeechTrayMenuReady, SpeechPauseMenuLabel

    A_TrayMenu.Delete()
    translateHotkeyText := FormatHotkey(CONFIG.Hotkey)
    speakHotkeyText := FormatHotkey(CONFIG.SpeakHotkey)
    translateMenuText := "翻译`t" . translateHotkeyText
    speakMenuText := "朗读`t" . speakHotkeyText
    A_TrayMenu.Add(translateMenuText, TranslateFromTray)
    A_TrayMenu.Add(speakMenuText, SpeakFromTray)
    screenTextKey := FormatHotkey(CONFIG.ScreenTextHotkey)
    A_TrayMenu.Add()

    A_TrayMenu.Add("设置", ShowSettings.Bind(1))
    A_TrayMenu.Add("打开数据目录", OpenDataDirectory)
    A_TrayMenu.Add("关于译读", ShowAboutDialog)
    A_TrayMenu.Add()
    A_TrayMenu.Add("退出", (*) => ExitApp())
    SpeechPauseMenuLabel := ""
    SpeechTrayMenuReady := true
    UpdateSpeechTrayState()
    A_TrayMenu.Default := translateMenuText
    A_TrayMenu.ClickCount := 1
    A_IconTip := SubStr(
        "译读 (翻译 " . translateHotkeyText
            . "，朗读 " . speakHotkeyText . "，屏幕取字 " . screenTextKey . ")",
        1,
        127
    )
}


UpdateSpeechTrayState()
{
    global SpeechBusy, SpeechTrayMenuReady, SpeechSession, SpeechPauseMenuLabel

    if !SpeechTrayMenuReady
        return

    pauseLabel := SpeechBusy ? (SpeechSession.Paused ? "继续朗读" : "暂停朗读") : ""
    if pauseLabel = SpeechPauseMenuLabel
        return

    if pauseLabel = "" {
        A_TrayMenu.Delete(SpeechPauseMenuLabel)
        A_TrayMenu.Delete("停止朗读")
    } else if SpeechPauseMenuLabel = "" {
        ; The separator after the two launcher commands is the third menu item.
        A_TrayMenu.Insert("3&", "停止朗读", StopSpeech)
        A_TrayMenu.Insert("停止朗读", pauseLabel, ToggleSpeechPause)
    } else
        A_TrayMenu.Rename(SpeechPauseMenuLabel, pauseLabel)
    SpeechPauseMenuLabel := pauseLabel
}


UpdateSpeechControls()
{
    global SpeechBusy, SpeechSession, ResultSpeakButton, ActiveInputDialog
    global ResultView, ResultGui, ResultEdit, ResultCopyButton

    paused := IsObject(SpeechSession) && SpeechSession.Paused
    origin := IsObject(SpeechSession) ? SpeechSession.Origin : ""
    playbackText := paused ? "继续" : "暂停"
    UpdateSpeechTrayState()
    if IsObject(ResultSpeakButton)
    {
        readingResult := SpeechBusy && origin = "translation"
        ResultSpeakButton.Text := readingResult ? playbackText : "朗读译文"
        if IsObject(ResultView)
        {
            hasText := ResultView.ResultEditable && Trim(ResultEdit.Value) != ""
            ResultSpeakButton.Enabled := readingResult || hasText
            ResultCopyButton.Enabled := hasText
            readingSource := SpeechBusy && origin = "source"
            sourceButton := ResultView.SourceSpeakButton
            sourceButton.Text := readingSource ? playbackText : "朗读原文"
            sourceButton.Enabled := readingSource || Trim(ResultView.SourceEdit.Value) != ""
            ResultGui.Element("stopSource").Visible := readingSource
            ResultGui.Element("stopResult").Visible := readingResult
            UpdateSpeechNavigation(ResultGui, readingSource || readingResult)
        }
    }
    if IsObject(ActiveInputDialog) && ActiveInputDialog.State.DraftKey = "voice"
    {
        ActiveInputDialog.SubmitButton.Text := SpeechBusy ? (paused ? "继续" : "暂停") : "朗读"
        ActiveInputDialog.CancelButton.Text := SpeechBusy ? "停止" : "关闭"
        UpdateSpeechNavigation(ActiveInputDialog.Gui, SpeechBusy)
        dialog := ActiveInputDialog
        if dialog.PlaybackSession != SpeechSession {
            transferFocus := WinActive(dialog.Gui) && dialog.Gui.Call("focused") = (SpeechBusy ? "input" : "reading")
            dialog.PlaybackSession := SpeechSession
            dialog.HighlightStart := dialog.HighlightEnd := -1
            dialog.Reading.Value := SpeechBusy ? SpeechSession.Text : ""
            dialog.Reading.Visible := SpeechBusy
            dialog.Edit.Visible := !SpeechBusy
            if transferFocus
                (SpeechBusy ? dialog.Reading : dialog.Edit).Focus()
        }
        UpdateSpeechHighlight()
    }
}


UpdateSpeechNavigation(window, active)
{
    global SpeechSession
    visible := active && IsObject(SpeechSession) && SpeechSession.Chunks.Length > 1
    window.Element("chunkNavigation").Visible := visible
    if visible {
        index := SpeechSession.CurrentIndex
        total := SpeechSession.Chunks.Length
        window.Element("chunkPosition").Text := index " / " total
        window.Element("previousChunk").Enabled := index > 1
        window.Element("nextChunk").Enabled := index < total
    }
}


OpenDataDirectory(*)
{
    global CONFIG_DIRECTORY

    try
    {
        EnsureConfigDirectory()
        Run("explorer.exe " . QuoteCommandArgument(CONFIG_DIRECTORY))
    }
    catch Error as err
    {
        MsgBox("打开数据目录失败：`n" . err.Message, "译读", "Icon!")
    }
}


ShowAboutDialog(*)
{
    global APP_VERSION, AboutGui
    if IsObject(AboutGui) {
        WinActivate("ahk_id " AboutGui.Hwnd)
        return
    }
    window := SciterWindow("about", "-MinimizeBox -MaximizeBox", "关于译读")
    window.Element("version").Text := "版本 " APP_VERSION
    window.Actions := Map("repo", Run.Bind("https://github.com/zero-ljz/yidu"),
        "site", Run.Bind("https://yidu.iapp.run"), "policy", OpenPrivacyPolicy,
        "sciter", Run.Bind("https://sciter.com"), "close", CloseAboutDialog.Bind(window))
    window.OnEvent("Close", CloseAboutDialog)
    window.OnEvent("Escape", CloseAboutDialog)
    AboutGui := window
    ApplyWindowAppearance(window)
    window.Show("w400 h272")
}


CloseAboutDialog(aboutWindow, *)
{
    global AboutGui

    AboutGui := 0
    try aboutWindow.Destroy()
}


OpenOnlineServicesPrivacyDialog(firstRun := false)
{
    global CONFIG, PrivacyGui
    if IsObject(PrivacyGui) {
        WinActivate("ahk_id " PrivacyGui.Hwnd)
        return
    }
    window := SciterWindow("privacy", "-MinimizeBox -MaximizeBox", firstRun ? "开始使用译读" : "在线服务与隐私")
    window.Element("shortcuts").Text := "选中文字后按 " FormatHotkey(CONFIG.Hotkey) " 翻译，按 "
        . FormatHotkey(CONFIG.SpeakHotkey) " 朗读。没有选中文字时会打开输入窗口。"
    enabled := CONFIG.OnlineServicesConsent
    window.Element("status").Text := "当前状态：" (enabled ? "在线服务已启用" : "在线服务未启用")
    if enabled {
        window.Element("decision").Text := "撤回同意"
        window.Element("alternative").Text := "关闭"
    }
    close := enabled ? CloseOnlineServicesPrivacyDialog.Bind(window) : SetOnlineServicesConsent.Bind(false, window)
    window.Actions := Map("policy", OpenPrivacyPolicy, "decision", SetOnlineServicesConsent.Bind(!enabled, window),
        "alternative", close, "close", close)
    window.OnEvent("Close", close)
    window.OnEvent("Escape", close)
    PrivacyGui := window
    ApplyWindowAppearance(window)
    window.Show("w480 h400")
}


OpenPrivacyPolicy(*) => Run("https://yidu.iapp.run/privacy.html")

SetOnlineServicesConsent(enabled, privacyWindow, *)
{
    global CONFIG, SettingsDialog

    WriteSettingsConfig(Map("PrivacyChoiceMade", 1, "OnlineServicesConsent", enabled ? 1 : 0))
    CONFIG.PrivacyChoiceMade := true
    CONFIG.OnlineServicesConsent := enabled
    if IsObject(SettingsDialog)
        SettingsDialog.Consent.Value := enabled

    if enabled
        SetTimer(EnsureSpeechWorker, -1)
    else
        CancelActiveOnlineOperations()

    CloseOnlineServicesPrivacyDialog(privacyWindow)
    TrayTip(
        enabled
            ? "在线翻译和在线朗读已启用。"
            : "在线翻译和在线朗读已关闭。",
        "译读",
        1
    )
}


CloseOnlineServicesPrivacyDialog(privacyWindow, *)
{
    global PrivacyGui

    PrivacyGui := 0
    try privacyWindow.Destroy()
}


EnsureOnlineServicesConsent()
{
    global CONFIG

    if CONFIG.OnlineServicesConsent
        return true

    if CONFIG.PrivacyChoiceMade
        ShowSettings(2)
    else
        OpenOnlineServicesPrivacyDialog(true)
    TrayTip("请先决定是否启用在线服务。", "译读", 1)
    return false
}


CancelActiveOnlineOperations()
{
    CancelTranslationRequest()
    StopSpeech()
    StopSpeechWorker()
}


FormatHotkey(hotkey)
{
    hotkey := Trim(hotkey)

    if hotkey = ""
        return ""

    keyUpPosition := RegExMatch(hotkey, "i)\s+up$")
    isKeyUp := keyUpPosition > 0

    if isKeyUp
        hotkey := RTrim(SubStr(hotkey, 1, keyUpPosition - 1))

    if RegExMatch(hotkey, "^(.*?)\s+&\s+(.*?)$", &combination)
    {
        displayText := FormatHotkeyChord(combination[1])
            . " + " . FormatHotkeyChord(combination[2])
    }
    else
        displayText := FormatHotkeyChord(hotkey)

    return displayText . (isKeyUp ? "（松开时）" : "")
}


FormatHotkeyChord(chord)
{
    chord := Trim(chord)
    modifiers := []
    position := 1
    chordLength := StrLen(chord)
    lastModifierSymbol := ""
    lastModifierSide := ""

    while position <= chordLength
    {
        symbol := SubStr(chord, position, 1)

        if symbol = "*" || symbol = "~" || symbol = "$"
        {
            position += 1
            continue
        }

        side := ""

        if (symbol = "<" || symbol = ">")
            && IsHotkeyModifierSymbol(SubStr(chord, position + 1, 1))
        {
            side := symbol
            symbol := SubStr(chord, position + 1, 1)
            position += 2
        }
        else if IsHotkeyModifierSymbol(symbol)
            position += 1
        else
            break

        lastModifierSymbol := symbol
        lastModifierSide := side
        modifiers.Push(FormatHotkeyModifier(symbol, side))
    }

    key := Trim(SubStr(chord, position))

    if key = ""
    {
        if modifiers.Length = 0
            return chord

        modifiers.Pop()
        keyText := lastModifierSide = ""
            ? lastModifierSymbol
            : FormatHotkeyModifier(lastModifierSymbol, lastModifierSide)
    }
    else
        keyText := FormatHotkeyKey(key)

    displayText := ""

    for modifier in modifiers
        displayText .= (displayText = "" ? "" : " + ") . modifier

    return displayText . (displayText = "" ? "" : " + ") . keyText
}


IsHotkeyModifierSymbol(symbol)
{
    return symbol = "#" || symbol = "!" || symbol = "^" || symbol = "+"
}


FormatHotkeyModifier(symbol, side := "")
{
    switch symbol
    {
        case "#": name := "Win"
        case "!": name := "Alt"
        case "^": name := "Ctrl"
        case "+": name := "Shift"
        default: return symbol
    }

    if side = "<"
        return "左 " . name

    if side = ">"
        return "右 " . name

    return name
}


FormatHotkeyKey(key)
{
    static names := Map(
        "esc", "Esc",
        "escape", "Esc",
        "space", "空格",
        "tab", "Tab",
        "enter", "Enter",
        "return", "Enter",
        "backspace", "Backspace",
        "bs", "Backspace",
        "delete", "Delete",
        "del", "Delete",
        "insert", "Insert",
        "ins", "Insert",
        "home", "Home",
        "end", "End",
        "pgup", "Page Up",
        "pgdn", "Page Down",
        "up", "↑",
        "down", "↓",
        "left", "←",
        "right", "→",
        "capslock", "Caps Lock",
        "scrolllock", "Scroll Lock",
        "numlock", "Num Lock",
        "printscreen", "Print Screen",
        "pause", "Pause",
        "break", "Break",
        "ctrlbreak", "Ctrl + Break",
        "appskey", "菜单键",
        "help", "Help",
        "sleep", "Sleep",
        "ctrl", "Ctrl",
        "control", "Ctrl",
        "lctrl", "左 Ctrl",
        "lcontrol", "左 Ctrl",
        "rctrl", "右 Ctrl",
        "rcontrol", "右 Ctrl",
        "shift", "Shift",
        "lshift", "左 Shift",
        "rshift", "右 Shift",
        "alt", "Alt",
        "lalt", "左 Alt",
        "ralt", "右 Alt",
        "altgr", "AltGr",
        "lwin", "左 Win",
        "rwin", "右 Win",
        "numpaddot", "小键盘 .",
        "numpaddiv", "小键盘 /",
        "numpadmult", "小键盘 *",
        "numpadadd", "小键盘 +",
        "numpadsub", "小键盘 -",
        "numpadenter", "小键盘 Enter",
        "numpadins", "小键盘 Insert",
        "numpadend", "小键盘 End",
        "numpaddown", "小键盘 ↓",
        "numpadpgdn", "小键盘 Page Down",
        "numpadleft", "小键盘 ←",
        "numpadclear", "小键盘 Clear",
        "numpadright", "小键盘 →",
        "numpadhome", "小键盘 Home",
        "numpadup", "小键盘 ↑",
        "numpadpgup", "小键盘 Page Up",
        "numpaddel", "小键盘 Delete",
        "lbutton", "鼠标左键",
        "rbutton", "鼠标右键",
        "mbutton", "鼠标中键",
        "xbutton1", "鼠标侧键 1",
        "xbutton2", "鼠标侧键 2",
        "wheelup", "滚轮向上",
        "wheeldown", "滚轮向下",
        "wheelleft", "滚轮向左",
        "wheelright", "滚轮向右",
        "browser_back", "浏览器后退",
        "browser_forward", "浏览器前进",
        "browser_refresh", "浏览器刷新",
        "browser_stop", "浏览器停止",
        "browser_search", "浏览器搜索",
        "browser_favorites", "浏览器收藏夹",
        "browser_home", "浏览器主页",
        "volume_mute", "静音",
        "volume_down", "降低音量",
        "volume_up", "提高音量",
        "media_next", "下一曲",
        "media_prev", "上一曲",
        "media_stop", "停止播放",
        "media_play_pause", "播放/暂停",
        "launch_mail", "启动邮件",
        "launch_media", "启动媒体播放器",
        "launch_app1", "启动应用 1",
        "launch_app2", "启动应用 2"
    )

    resolvedKey := key

    try
    {
        canonicalName := GetKeyName(key)

        if canonicalName != ""
            resolvedKey := canonicalName
    }

    lowerKey := StrLower(resolvedKey)

    if names.Has(lowerKey)
        return names[lowerKey]

    if RegExMatch(lowerKey, "^numpad([0-9])$", &numpadMatch)
        return "小键盘 " . numpadMatch[1]

    if RegExMatch(lowerKey, "^([0-9]*)joy([0-9]+)$", &joystickMatch)
    {
        joystickNumber := joystickMatch[1]
        buttonNumber := joystickMatch[2]
        return (joystickNumber = "" ? "手柄" : "手柄 " . joystickNumber)
            . " 按钮 " . buttonNumber
    }

    if RegExMatch(lowerKey, "^f([1-9]|1[0-9]|2[0-4])$")
        return StrUpper(resolvedKey)

    if RegExMatch(
        lowerKey,
        "^(vk[0-9a-f]{2}|sc[0-9a-f]{3}|vk[0-9a-f]{2}sc[0-9a-f]{3})$"
    )
        return StrUpper(resolvedKey)

    if StrLen(resolvedKey) = 1
        return StrUpper(resolvedKey)

    return resolvedKey
}


SetAutostartEnabled(enabled)
{
    global AUTOSTART_SHORTCUT, IS_PACKAGED

    if IS_PACKAGED
        SetPackagedAutostart(enabled)
    else if enabled
        CreateAutostartShortcut()
    else if FileExist(AUTOSTART_SHORTCUT)
        FileDelete(AUTOSTART_SHORTCUT)
}


IsAutostartEnabled()
{
    global AUTOSTART_SHORTCUT, IS_PACKAGED, PACKAGED_STARTUP_HELPER

    if IS_PACKAGED
    {
        if !FileExist(PACKAGED_STARTUP_HELPER)
            return false

        try return RunWait(
            QuoteCommandArgument(PACKAGED_STARTUP_HELPER) . " --status",
            A_ScriptDir,
            "Hide"
        ) = 0
        catch
            return false
    }

    return FileExist(AUTOSTART_SHORTCUT) != ""
}


SetPackagedAutostart(enable)
{
    global PACKAGED_STARTUP_HELPER

    if !A_IsCompiled || !FileExist(PACKAGED_STARTUP_HELPER)
        throw Error("MSIX 开机启动组件不可用。")

    action := enable ? "--enable" : "--disable"
    exitCode := RunWait(
        QuoteCommandArgument(PACKAGED_STARTUP_HELPER) . " " . action,
        A_ScriptDir,
        "Hide"
    )

    if enable && exitCode = 0
        return

    if !enable && (exitCode = 10 || exitCode = 11 || exitCode = 12)
        return

    if exitCode = 11
        throw Error("启动任务已在 Windows 启动应用设置中禁用。")

    if exitCode = 12
        throw Error("启动任务已被系统策略禁用。")

    throw Error("无法修改 MSIX 开机启动任务，错误代码 " . exitCode . "。")
}


CreateAutostartShortcut()
{
    global AUTOSTART_SHORTCUT

    shortcut := ComObject("WScript.Shell").CreateShortcut(AUTOSTART_SHORTCUT)

    if A_IsCompiled
    {
        shortcut.TargetPath := A_ScriptFullPath
        shortcut.Arguments := ""
    }
    else
    {
        shortcut.TargetPath := A_AhkPath
        shortcut.Arguments := QuoteCommandArgument(A_ScriptFullPath)
    }

    shortcut.WorkingDirectory := A_ScriptDir
    shortcut.Description := "译读"
    shortcut.IconLocation := A_IsCompiled ? A_ScriptFullPath : A_AhkPath
    shortcut.Save()
}


GetLaunchCommand(runAsAdmin := false)
{
    prefix := runAsAdmin ? "*RunAs " : ""

    if A_IsCompiled
        return prefix . QuoteCommandArgument(A_ScriptFullPath)
            . (runAsAdmin ? " /restart" : "")

    return prefix . QuoteCommandArgument(A_AhkPath)
        . (runAsAdmin ? " /restart " : " ")
        . QuoteCommandArgument(A_ScriptFullPath)
}


QuoteCommandArgument(value)
{
    return Chr(34) . StrReplace(value, Chr(34), Chr(92) . Chr(34)) . Chr(34)
}


ApplyResultPositionSetting(enabled)
{
    global ResultGui, ShowResultAtMouse, ResultManualPosition, ResultPinned
    if ShowResultAtMouse = enabled
        return
    ShowResultAtMouse := enabled

    if ShowResultAtMouse
    {
        if IsObject(ResultGui)
        {
            try
            {
                GetPhysicalWindowRect(ResultGui.Hwnd, &windowX, &windowY)
                ResultManualPosition := {
                    X: windowX,
                    Y: windowY
                }

                if !ResultPinned && DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
                    FitTranslationWindow(GetPhysicalCursorPoint())
            }
        }
    }
    else
    {
        if IsObject(ResultGui) && IsObject(ResultManualPosition)
        {
            try MoveWindowPhysical(
                ResultGui.Hwnd,
                ResultManualPosition.X,
                ResultManualPosition.Y
            )
        }
    }
}


TranslateFromHotkey(*)
{
    TranslateText(true)
}


TranslateFromTray(*)
{
    TranslateText(false)
}


TranslateText(readSelection)
{
    try point := GetPhysicalCursorPoint()
    if !EnsureOnlineServicesConsent()
        return

    try
    {
        sourceText := readSelection ? GetSelectedText() : ""
        OpenTranslationWindow(sourceText, point?)
    }
    catch Error as err
    {
        CancelTranslationRequest()
        ShowTranslationError(err.Message)
    }
}


SpeakFromHotkey(*)
{
    SpeakText(true)
}


SpeakFromTray(*)
{
    SpeakText(false)
}


SpeakText(readSelection)
{
    global CONFIG, ActiveInputDialog

    if !EnsureOnlineServicesConsent()
        return

    try
    {
        ; Capture the selection before bringing the speech window to the foreground.
        inPlaybackView := IsObject(ActiveInputDialog) && SpeechBusy && WinActive(ActiveInputDialog.Gui)
        sourceText := readSelection && !inPlaybackView ? GetSelectedText() : ""
        if IsObject(ActiveInputDialog)
            WinActivate(ActiveInputDialog.Gui)
        else
            PromptForText("译读 · 朗读", "朗读", "voice")
        if sourceText != "" {
            ActiveInputDialog.Edit.Value := sourceText
            StartEdgeSpeech(sourceText, CONFIG.SpeechVoice)
        }
    }
    catch Error as err
    {
        TrayTip("无法朗读：" . err.Message, "译读朗读", 2)
    }
}


GetSelectedText()
{
    global CONFIG

    savedClipboard := ClipboardAll()
    selectedText := ""

    try
    {
        A_Clipboard := ""
        Send "^c"

        if ClipWait(CONFIG.SelectionTimeoutSeconds)
            selectedText := A_Clipboard
    }
    finally
    {
        A_Clipboard := savedClipboard
    }

    return Trim(selectedText)
}


PromptForText(windowTitle, submitLabel, selectorType := "")
{
    global CONFIG, SPEECH_VOICES, SPEECH_SPEEDS, TRANSLATION_SERVICES, ActiveInputDialog, InputDrafts
    inputGui := SciterWindow("speech", "+Resize +MinSize420x220", windowTitle)
    inputEdit := inputGui.Element("input")
    draft := InputDrafts.Has(selectorType) ? InputDrafts[selectorType] : 0
    inputEdit.Value := IsObject(draft) ? draft.Text : A_Clipboard
    state := {Confirmed: false, Text: "", Pinned: false, DraftKey: selectorType, InitialText: inputEdit.Value}
    pin := inputGui.Element("pin"), selector := inputGui.Element("selector"), speed := inputGui.Element("speed")
    voice := selectorType = "voice"
    showSelector := voice || selectorType = "translation"
    inputGui.Element("selectorLabel").Visible := showSelector
    selector.Visible := showSelector
    inputGui.Element("speedLabel").Visible := voice
    speed.Visible := voice
    if voice {
        selector.Options(SPEECH_VOICES, GetSpeechVoiceIndex(CONFIG.SpeechVoice))
        speed.Options(SPEECH_SPEEDS, GetSpeechSpeedIndex(CONFIG.SpeechSpeed))
    } else if selectorType = "translation" {
        inputGui.Element("selectorLabel").Text := "服务"
        selector.Options(TRANSLATION_SERVICES, GetTranslationServiceIndex(CONFIG.TranslationService))
    }
    submit := inputGui.Element("submit"), secondary := inputGui.Element("secondary")
    submit.Text := submitLabel
    secondary.Text := voice ? "关闭" : "取消"
    ActiveInputDialog := {Gui: inputGui, State: state, Edit: inputEdit, PinButton: pin,
        SelectorList: selector, SpeedList: speed, SubmitButton: submit, CancelButton: secondary,
        Reading: inputGui.Element("reading"), PlaybackSession: 0, HighlightStart: -1, HighlightEnd: -1}
    inputGui.Actions := Map("pin", ToggleInputPinned.Bind(state, inputGui, pin),
        "previousChunk", ChangeSpeechChunk.Bind(-1), "nextChunk", ChangeSpeechChunk.Bind(1),
        "selector", voice ? ChangeSpeechVoice.Bind(selector) : ChangeTranslationService.Bind(selector),
        "speed", () => SetSpeechSpeed(SPEECH_SPEEDS[speed.Value].Value),
        "submit", SubmitTextInput.Bind(state, inputEdit, inputGui),
        "secondary", HandleInputSecondaryButton.Bind(inputGui), "close", CancelTranslationInput.Bind(inputGui))
    inputGui.OnEvent("Close", CancelTranslationInput.Bind(inputGui))
    inputGui.OnEvent("Escape", CancelTranslationInput.Bind(inputGui))
    ApplyWindowAppearance(inputGui)
    inputGui.Show("w480 h260")
    inputEdit.Focus()
    inputEdit.Select(IsObject(draft) ? draft.SelectionStart : 0, IsObject(draft) ? draft.SelectionEnd : -1)
    if voice {
        UpdateSpeechControls()
        return
    }
    WinWaitClose("ahk_id " . inputGui.Hwnd)
    return state.Confirmed ? state.Text : ""
}


ChangeSpeechVoice(voiceList, *)
{
    global SPEECH_VOICES

    if voiceList.Value < 1 || voiceList.Value > SPEECH_VOICES.Length
        return

    SetSpeechVoice(SPEECH_VOICES[voiceList.Value].Voice)
}


ChangeTranslationService(serviceList, *)
{
    global TRANSLATION_SERVICES

    if serviceList.Value < 1
        || serviceList.Value > TRANSLATION_SERVICES.Length
    {
        return
    }

    SetTranslationService(TRANSLATION_SERVICES[serviceList.Value].Service)
}


SetSpeechVoice(voice, *)
{
    global CONFIG

    if GetSpeechVoiceIndex(voice) = 0
        return

    CONFIG.SpeechVoice := voice
    WriteConfigSetting("SpeechVoice", CONFIG.SpeechVoice)
}





SetSpeechSpeed(speed, *)
{
    global CONFIG, SPEECH_SPEEDS
    index := GetSpeechSpeedIndex(speed)
    if !index
        return

    speed := SPEECH_SPEEDS[index].Value
    WriteConfigSetting("SpeechSpeed", speed)
    CONFIG.SpeechSpeed := speed
    UpdateSpeechSpeedControls()
}


UpdateSpeechSpeedControls()
{
    global ActiveInputDialog, CONFIG
    if IsObject(ActiveInputDialog) && ActiveInputDialog.State.DraftKey = "voice"
        ActiveInputDialog.SpeedList.Choose(GetSpeechSpeedIndex(CONFIG.SpeechSpeed))
}


SetTranslationService(service, *)
{
    global CONFIG

    if GetTranslationServiceIndex(service) = 0
        return

    CONFIG.TranslationService := service
    WriteConfigSetting("TranslationService", CONFIG.TranslationService)
}


ToggleInputPinned(state, inputGui, pinButton, *)
{
    state.Pinned := !state.Pinned
    WinSetAlwaysOnTop(state.Pinned, "ahk_id " . inputGui.Hwnd)
    pinButton.Text := state.Pinned ? "取消钉住" : "钉住"
    pinButton.Op("attr", "active", (state.Pinned ? [""] : [])*)
}


SubmitTextInput(state, inputEdit, inputGui, *)
{
    global CONFIG, ActiveInputDialog, InputDrafts, SpeechBusy

    previousCritical := A_IsCritical
    Critical
    try
    {
        if !IsObject(ActiveInputDialog) || ActiveInputDialog.State != state
            return

        if state.DraftKey = "voice" && SpeechBusy
        {
            ToggleSpeechPause()
            return
        }

        text := Trim(inputEdit.Value)

        if text = ""
        {
            inputEdit.Focus()
            return
        }

        if state.DraftKey = "voice"
        {
            try StartEdgeSpeech(inputEdit.Value, CONFIG.SpeechVoice)
            catch Error as err
                TrayTip("无法朗读：" . err.Message, "译读朗读", 2)
            return
        }

        state.Text := text
        state.Confirmed := true
        if InputDrafts.Has(state.DraftKey)
            InputDrafts.Delete(state.DraftKey)
        ActiveInputDialog := 0
        inputGui.Destroy()
    }
    finally Critical(previousCritical)
}


HandleInputSecondaryButton(inputGui, *)
{
    global ActiveInputDialog, SpeechBusy

    previousCritical := A_IsCritical
    Critical
    try
    {
        if !IsObject(ActiveInputDialog) || ActiveInputDialog.Gui.Hwnd != inputGui.Hwnd
            return
        if ActiveInputDialog.State.DraftKey = "voice" && SpeechBusy
            StopSpeech()
        else
            CancelTranslationInput(inputGui)
    }
    finally Critical(previousCritical)
}


CancelTranslationInput(inputGui, *)
{
    global ActiveInputDialog

    preserveDraft := IsObject(ActiveInputDialog) && ActiveInputDialog.State.DraftKey = "voice"
    CloseTextInput(inputGui, preserveDraft)
}


CloseTextInput(inputGui, preserveDraft := false)
{
    global ActiveInputDialog, InputDrafts

    previousCritical := A_IsCritical
    Critical
    try
    {
        if !IsObject(ActiveInputDialog) || ActiveInputDialog.Gui.Hwnd != inputGui.Hwnd
            return

        dialog := ActiveInputDialog
        key := dialog.State.DraftKey
        if preserveDraft
        {
            text := dialog.Edit.Value
            if key = "voice" || text !== dialog.State.InitialText || InputDrafts.Has(key)
            {
                InputDrafts[key] := {
                    Text: text,
                    SelectionStart: dialog.Edit.Op("selection", "selectionStart"),
                    SelectionEnd: dialog.Edit.Op("selection", "selectionEnd")
                }
            }
        }
        else if InputDrafts.Has(key)
            InputDrafts.Delete(key)

        ActiveInputDialog := 0
        try inputGui.Destroy()
    }
    finally Critical(previousCritical)
}


HandleInputKeyDown(wParam, lParam, message, hwnd)
{
    global ActiveInputDialog, ResultView, ResultGui
    if wParam != 0x0D || IsInputComposing(hwnd)
        return
    if IsObject(ResultGui) && hwnd = ResultGui.View && GetKeyState("Ctrl") && ResultGui.Call("focused") = "source" {
        RetranslateFromWindow()
        if WinActive(ResultGui)
            ResultView.SourceEdit.Focus()
        return 0
    }
    if IsObject(ActiveInputDialog) && hwnd = ActiveInputDialog.Gui.View
        && !GetKeyState("Shift") && RegExMatch(ActiveInputDialog.Gui.Call("focused"), "^(input|reading)$") {
        SubmitTextInput(ActiveInputDialog.State, ActiveInputDialog.Edit, ActiveInputDialog.Gui)
        return 0
    }
}


IsInputComposing(hwnd)
{
    context := DllCall("imm32\ImmGetContext", "Ptr", hwnd, "Ptr")
    if !context
        return false
    try return DllCall("imm32\ImmGetCompositionStringW", "Ptr", context,
        "UInt", 8, "Ptr", 0, "UInt", 0, "Int") > 0 ; GCS_COMPSTR
    finally DllCall("imm32\ImmReleaseContext", "Ptr", hwnd, "Ptr", context)
}





MonitorApplicationWindows(enabled)
{
    OnMessage(0x0100, HandleInputKeyDown, enabled)
    OnMessage(0x0214, HandleResultSizing, enabled)
    OnMessage(0x0232, HandleResultSizing, enabled)
    OnMessage(0x0006, HandleWindowActivation, enabled)
    OnMessage(0x001A, HandleSystemSettingChange, enabled)
}

HandleWindowActivation(wParam, lParam, message, hwnd)
{
    global ActiveInputDialog, ResultGui, ResultPinned

    if (wParam & 0xFFFF) != 0
        return

    if IsObject(ResultGui) && hwnd = ResultGui.Hwnd
    {
        if !ResultPinned
            SetTimer(CloseInactiveResultWindow.Bind(hwnd), -1)
        return
    }

    if !IsObject(ActiveInputDialog)
        return

    if hwnd != ActiveInputDialog.Gui.Hwnd
        return

    if ActiveInputDialog.State.Pinned
        return

    SetTimer(CloseInactiveInputWindow.Bind(hwnd), -1)
}


HandleSystemSettingChange(*)
{
    global CONFIG, SettingsDialog

    if (IsObject(SettingsDialog) ? SettingsDialog.ThemeList.Value = 1 : CONFIG.ColorTheme = "system")
        SetTimer(ApplyAppearanceToOpenWindows, -1)
}


CloseInactiveInputWindow(hwnd)
{
    global ActiveInputDialog

    if !IsObject(ActiveInputDialog)
        return

    if ActiveInputDialog.Gui.Hwnd != hwnd
        return

    if ActiveInputDialog.State.Pinned
        return

    active := WinExist("A")
    if active != hwnd && (!active || DllCall("GetAncestor", "Ptr", active, "UInt", 3, "Ptr") != hwnd)
        CloseTextInput(ActiveInputDialog.Gui, true)
}


CloseInactiveResultWindow(hwnd)
{
    global ResultGui, ResultPinned

    if !IsObject(ResultGui) || ResultGui.Hwnd != hwnd || ResultPinned || DllCall("IsZoomed", "Ptr", hwnd)
        return

    activeHwnd := WinExist("A")
    if activeHwnd = hwnd
        return
    ; An owned popup, such as a selector list, is still part of this window.
    if activeHwnd && DllCall("user32\GetAncestor", "Ptr", activeHwnd, "UInt", 3, "Ptr") = hwnd
        return

    HideResultWindow()
}


HandleResultSizing(wParam, lParam, message, hwnd)
{
    global ResultGui, ResultView
    if !IsObject(ResultGui) || hwnd != ResultGui.Hwnd
        return
    if message = 0x0214 && !ResultView.ResizeStart {
        ResultGui.GetClientPos(, , , &height)
        ResultView.ResizeStart := height
    } else if message = 0x0232 && ResultView.ResizeStart {
        ResultGui.GetClientPos(, , , &height)
        if height != ResultView.ResizeStart
            ResultView.ManualHeight := height
        ResultView.ResizeStart := 0
        FitTranslationWindow()
    }
}


GetTranslationTargetLanguage(text)
{
    chineseCharacterCount := 0
    latinWordCount := 0
    position := 1

    while position := RegExMatch(
        text,
        "[\x{3400}-\x{4DBF}\x{4E00}-\x{9FFF}\x{F900}-\x{FAFF}]",
        ,
        position
    )
    {
        chineseCharacterCount++
        position++
    }

    position := 1

    while position := RegExMatch(text, "[A-Za-z]+", &match, position)
    {
        latinWordCount++
        position += StrLen(match[0])
    }

    return chineseCharacterCount >= latinWordCount ? "en" : "zh"
}


StartTranslationRequest(sourceText, targetLanguage, sourceLanguage := "auto", service := "")
{
    global CONFIG, ActiveTranslationRequest, TranslationBusy

    Critical

    CancelTranslationRequest()
    StopSpeech()
    if service = ""
        service := CONFIG.TranslationService
    chunks := SplitTranslationText(sourceText, service)
    TranslationBusy := true
    ActiveTranslationRequest := {
        Chunks: chunks,
        ChunkIndex: 0,
        Results: [],
        TargetLanguage: targetLanguage,
        SourceLanguage: sourceLanguage,
        Service: service,
        TimeoutMs: service = "uapipro" ? 45000 : CONFIG.RequestTimeoutMs,
        Http: 0,
        StartedAt: 0,
        Attempt: 0,
        MaximumAttempts: 3
    }
    ShowTranslationResult(
        chunks.Length > 1
            ? "翻译中...（共 " . chunks.Length . " 段）"
            : "翻译中...",
        true
    )
    UpdateTranslationButton(true)

    try StartNextTranslationChunk()
    catch Error
    {
        FinishTranslationRequest()
        throw
    }
}


StartNextTranslationChunk(retryCurrent := false)
{
    global CONFIG, ActiveTranslationRequest

    if !IsObject(ActiveTranslationRequest)
        throw Error("翻译请求状态无效。")

    requestState := ActiveTranslationRequest

    if retryCurrent
        requestState.Attempt++
    else
    {
        requestState.ChunkIndex++
        requestState.Attempt := 1
    }

    sourceText := requestState.Chunks[requestState.ChunkIndex]
    requestOptions := BuildTranslationRequest(
        requestState.Service,
        sourceText,
        requestState.TargetLanguage,
        requestState.ChunkIndex,
        requestState.Attempt,
        requestState.SourceLanguage
    )

    request := requestOptions.Transport = "xmlhttp"
        ? ComObject("MSXML2.XMLHTTP.6.0")
        : ComObject("WinHttp.WinHttpRequest.5.1")

    if requestOptions.Transport = "winhttp"
    {
        request.SetTimeouts(
            CONFIG.RequestTimeoutMs,
            CONFIG.RequestTimeoutMs,
            CONFIG.RequestTimeoutMs,
            requestState.TimeoutMs
        )
    }

    request.Open(requestOptions.Method, requestOptions.Url, true)
    request.SetRequestHeader("Content-Type", requestOptions.ContentType)
    if requestOptions.HasOwnProp("UserAgent")
        request.SetRequestHeader("User-Agent", requestOptions.UserAgent)

    if requestOptions.Referer != ""
        request.SetRequestHeader("Referer", requestOptions.Referer)

    request.SetRequestHeader("Cache-Control", "no-cache")

    try
    {
        if requestOptions.Body = ""
            request.Send()
        else
            request.Send(requestOptions.Body)
    }
    catch Error as err
    {
        if IsTimeoutError(err)
            throw Error("翻译请求超时，请稍后重试。")

        throw Error("翻译请求失败，请检查网络连接后重试。")
    }

    requestState.Http := request
    requestState.StartedAt := A_TickCount
    SetTimer(CheckTranslationRequest, CONFIG.RequestPollIntervalMs)
}


RetryCurrentTranslationChunk()
{
    global ActiveTranslationRequest

    if !IsObject(ActiveTranslationRequest)
        return false

    requestState := ActiveTranslationRequest

    if requestState.Attempt >= requestState.MaximumAttempts
        return false

    try requestState.Http.Abort()
    SetTimer(CheckTranslationRequest, 0)
    ShowTranslationResult(
        "翻译请求不稳定，正在重试（"
            . (requestState.Attempt + 1) . "/"
            . requestState.MaximumAttempts . "）...",
        true
    )

    try
    {
        StartNextTranslationChunk(true)
        return true
    }
    catch Error
    {
        return RetryCurrentTranslationChunk()
    }
}


CheckTranslationRequest()
{
    global CONFIG, ActiveTranslationRequest

    Critical

    if !IsObject(ActiveTranslationRequest)
    {
        SetTimer(CheckTranslationRequest, 0)
        return
    }

    requestState := ActiveTranslationRequest

    if A_TickCount - requestState.StartedAt >= requestState.TimeoutMs
    {
        try requestState.Http.Abort()

        if RetryCurrentTranslationChunk()
            return

        FinishTranslationRequest()
        ShowTranslationError("翻译请求超时，请稍后重试。")
        return
    }

    try
    {
        if !IsTranslationResponseReady(requestState)
            return
    }
    catch Error as err
    {
        if RetryCurrentTranslationChunk()
            return

        FinishTranslationRequest()

        if IsTimeoutError(err)
            ShowTranslationError("翻译请求超时，请稍后重试。")
        else
            ShowTranslationError("翻译请求失败，请检查网络连接后重试。")

        return
    }

    try
    {
        translatedText := ParseTranslationResponse(
            requestState.Http,
            requestState.Service
        )
        requestState.Results.Push(translatedText)

        if requestState.ChunkIndex < requestState.Chunks.Length
        {
            StartNextTranslationChunk()
            return
        }

        combinedResult := JoinTranslationResults(requestState.Results)
        FinishTranslationRequest()
        ShowTranslationResult(combinedResult)
    }
    catch Error as err
    {
        retryable := true

        try
        {
            status := requestState.Http.Status
            retryable := status < 400
                || status = 408
                || status = 429
                || status >= 500
        }

        if retryable && !(err is TranslationServiceError) && RetryCurrentTranslationChunk()
            return

        FinishTranslationRequest()
        ShowTranslationError(err.Message)
    }
}


IsTranslationResponseReady(requestState)
{
    if requestState.Service = "google"
        return requestState.Http.readyState = 4

    return requestState.Http.WaitForResponse(0)
}


CancelTranslationRequest()
{
    global TranslationBusy, ActiveTranslationRequest

    previousCritical := A_IsCritical
    Critical
    try
    {
        SetTimer(CheckTranslationRequest, 0)
        requestState := ActiveTranslationRequest
        ActiveTranslationRequest := 0
        TranslationBusy := false
        UpdateTranslationButton(false)
        if IsObject(requestState)
            try requestState.Http.Abort()
    }
    finally Critical(previousCritical)
}


FinishTranslationRequest()
{
    global TranslationBusy, ActiveTranslationRequest

    SetTimer(CheckTranslationRequest, 0)
    ActiveTranslationRequest := 0
    TranslationBusy := false
    UpdateTranslationButton(false)
}


BuildTranslationRequest(service, sourceText, targetLanguage, chunkIndex, attempt, sourceLanguage := "auto")
{
    global CONFIG, TRANSLATION_LANGUAGES

    if service = "bing"
    {
        target := targetLanguage = "zh" ? "zh-Hans" : targetLanguage
        source := sourceLanguage = "zh" ? "zh-Hans" : sourceLanguage
        return {
            Method: "POST", Transport: "winhttp", Referer: "",
            Url: "https://edge.microsoft.com/translate/translatetext?to=" . target
                . (source = "auto" ? "" : "&from=" . source),
            ContentType: "application/json; charset=UTF-8",
            Body: "[" . QuoteJsonString(sourceText) . "]"
        }
    }

    if service = "mymemory"
    {
        source := sourceLanguage = "auto" ? "Autodetect" : (sourceLanguage = "zh" ? "zh-CN" : sourceLanguage)
        target := targetLanguage = "zh" ? "zh-CN" : targetLanguage
        return {
            Method: "GET", Transport: "winhttp", Referer: "", Body: "",
            Url: "https://api.mymemory.translated.net/get?langpair=" . UrlEncode(source "|" target)
                . "&q=" . UrlEncode(sourceText),
            ContentType: "application/json"
        }
    }

    if service = "uapipro"
    {
        body := '{"text":' . QuoteJsonString(sourceText)
        if sourceLanguage != "auto"
            body .= ',"source_lang":' . QuoteJsonString(sourceLanguage)
        return {
            Method: "POST", Transport: "winhttp", Referer: "",
            Url: "https://uapis.cn/api/v1/ai/translate?target_lang=" . UrlEncode(targetLanguage),
            ContentType: "application/json; charset=UTF-8", Body: body . "}"
        }
    }

    if service = "youdao"
    {
        youdaoSource := "Auto"
        youdaoTarget := targetLanguage
        for language in TRANSLATION_LANGUAGES
        {
            if language.Code = sourceLanguage
                youdaoSource := language.Youdao
            if language.Code = targetLanguage
                youdaoTarget := language.Youdao
        }
        return {
            Method: "POST",
            Url: "https://aidemo.youdao.com/trans",
            Transport: "winhttp",
            UserAgent: CONFIG.UserAgent,
            ContentType: "application/x-www-form-urlencoded; charset=UTF-8",
            Referer: "https://ai.youdao.com/",
            Body: "q=" . UrlEncode(sourceText) . "&from=" . UrlEncode(youdaoSource)
                . "&to=" . UrlEncode(youdaoTarget)
        }
    }

    if service = "google"
    {
        googleTarget := targetLanguage = "zh" ? "zh-CN" : targetLanguage
        googleSource := sourceLanguage = "zh" ? "zh-CN" : sourceLanguage
        params := "client=dict-chrome-ex&sl=" . UrlEncode(googleSource) . "&tl="
            . UrlEncode(googleTarget) . "&q=" . UrlEncode(sourceText)

        return {
            Method: "GET",
            Url: "https://clients5.google.com/translate_a/t?" . params,
            Transport: "xmlhttp",
            UserAgent: CONFIG.UserAgent,
            ContentType: "application/json",
            Referer: "",
            Body: ""
        }
    }

    if service != "tencent"
        throw Error("未知的翻译服务。")

    params := "source=" . UrlEncode(sourceLanguage)
        . "&target=" . UrlEncode(targetLanguage)
        . "&sourceText=" . UrlEncode(sourceText)
        . "&platform=WeChat_APP"
        . "&candidateLangs=en%7Czh"
        . "&guid=ahk_v2_" . A_TickCount . "_"
        . chunkIndex . "_" . attempt

    return {
        Method: "GET",
        Url: CONFIG.ApiUrl . "?" . params,
        Transport: "winhttp",
        UserAgent: CONFIG.UserAgent,
        ContentType: "application/json",
        Referer: CONFIG.Referer,
        Body: ""
    }
}


QuoteJsonString(value)
{
    value := StrReplace(value, '\', '\\')
    value := StrReplace(value, '"', '\"')
    position := 1
    while position := RegExMatch(value, "[\x01-\x1f]", &control, position)
    {
        value := SubStr(value, 1, position - 1) . Format("\u{:04x}", Ord(control[0])) . SubStr(value, position + 1)
        position += 6
    }
    return '"' . value . '"'
}


class TranslationServiceError extends Error
{
}


ParseTranslationResponse(request, service)
{
    status := request.Status

    if service = "uapipro" && status = 402
        throw TranslationServiceError("UApiPro 的访客免费积分已用完，请切换服务或下月再试。")
    if status = 429 && (service = "bing" || service = "mymemory" || service = "uapipro")
        throw TranslationServiceError("所选翻译服务的请求已达限额，请稍后再试或切换服务。")
    if status < 200 || status >= 300
        throw Error("翻译服务返回 HTTP " . status . "。")

    try
    {
        responseText := service = "tencent"
            ? request.ResponseText
            : ReadUtf8HttpResponse(request)
        response := JsonParser.Parse(responseText)
    }
    catch Error
    {
        throw Error("翻译服务响应解析失败。")
    }

    if service = "youdao"
        return ParseYoudaoTranslationResponse(response)

    if service = "google"
        return ParseGoogleTranslationResponse(response)

    if service = "bing" || service = "uapipro"
    {
        try
        {
            translated := service = "bing" ? response[1]["translations"][1]["text"] : response["data"]["translated_text"]
            if Type(translated) = "String" && Trim(translated, " `t`r`n") != ""
                return translated
        }
        throw Error((service = "bing" ? "必应" : "UApiPro") . "未返回译文。")
    }

    if service = "mymemory"
    {
        providerStatus := response is Map ? response.Get("responseStatus", 0) : 0
        if response is Map && (response.Get("quotaFinished", false) || providerStatus = 429)
            throw TranslationServiceError("MyMemory 免费翻译额度已用完，请稍后再试或切换服务。")
        if providerStatus >= 400 && providerStatus < 500
            throw TranslationServiceError("MyMemory 拒绝了翻译请求（" . providerStatus . "）。")
        if providerStatus = 200
        {
            try
            {
                translated := response["responseData"]["translatedText"]
                if Type(translated) = "String" && Trim(translated, " `t`r`n") != ""
                    return translated
            }
        }
        throw Error("MyMemory 未返回译文。")
    }

    if !(response is Map)
        || !response.Has("targetText")
        || Type(response["targetText"]) != "String"
        || Trim(response["targetText"]) = ""
    {
        throw Error("翻译服务接口返回异常。")
    }

    return response["targetText"]
}


ReadUtf8HttpResponse(request)
{
    stream := ComObject("ADODB.Stream")
    stream.Type := 1
    stream.Open()

    try
    {
        stream.Write(request.ResponseBody)
        stream.Position := 0
        stream.Type := 2
        stream.Charset := "utf-8"
        responseText := stream.ReadText()
    }
    finally
    {
        stream.Close()
    }

    if SubStr(responseText, 1, 1) = Chr(0xFEFF)
        responseText := SubStr(responseText, 2)

    return responseText
}


ParseYoudaoTranslationResponse(response)
{
    if !(response is Map)
        || !response.Has("errorCode")
        || response["errorCode"] != "0"
        || !response.Has("translation")
        || !(response["translation"] is Array)
    {
        throw Error("有道翻译接口返回异常。")
    }

    translatedText := ""

    for item in response["translation"]
    {
        if Type(item) != "String" || Trim(item) = ""
            continue

        if translatedText != ""
            translatedText .= "`r`n"

        translatedText .= item
    }

    if translatedText = ""
        throw Error("有道翻译接口未返回翻译结果。")

    return translatedText
}


ParseGoogleTranslationResponse(response)
{
    if !(response is Array)
        || response.Length = 0
        || !(response[1] is Array)
    {
        throw Error("谷歌翻译接口返回异常。")
    }

    translatedText := ""

    if response[1].Length > 0 && Type(response[1][1]) = "String"
        return response[1][1]

    for segment in response[1]
    {
        if !(segment is Array)
            || segment.Length = 0
            || Type(segment[1]) != "String"
        {
            continue
        }

        translatedText .= segment[1]
    }

    if Trim(translatedText) = ""
        throw Error("谷歌翻译接口未返回翻译结果。")

    return translatedText
}


SplitTranslationText(text, service := "tencent")
{
    chunks := []
    remaining := text
    ; MyMemory limits q to 500 UTF-8 bytes before URL encoding.
    maximumLength := service = "mymemory" ? 500 : 6000
    measure := service = "mymemory" ? (s => StrPut(s, "UTF-8") - 1) : (s => StrLen(UrlEncode(s)))

    while remaining != ""
    {
        if StrLen(remaining) <= maximumLength && measure(remaining) <= maximumLength
        {
            chunks.Push(remaining)
            break
        }

        low := 1
        high := Min(maximumLength, StrLen(remaining))
        maximumCharacters := 1

        while low <= high
        {
            middle := Floor((low + high) / 2)
            candidate := SubStr(remaining, 1, middle)

            if measure(candidate) <= maximumLength
            {
                maximumCharacters := middle
                low := middle + 1
            }
            else
            {
                high := middle - 1
            }
        }

        if maximumCharacters < StrLen(remaining)
            && Ord(SubStr(remaining, maximumCharacters, 1)) >= 0xD800
            && Ord(SubStr(remaining, maximumCharacters, 1)) <= 0xDBFF
        {
            maximumCharacters--
        }

        splitPosition := FindTranslationSplitPosition(
            remaining,
            maximumCharacters
        )
        chunks.Push(SubStr(remaining, 1, splitPosition))
        remaining := SubStr(remaining, splitPosition + 1)
    }

    return chunks
}


FindTranslationSplitPosition(text, maximumCharacters)
{
    candidate := SubStr(text, 1, maximumCharacters)
    newlinePosition := InStr(candidate, "`n", false, -1)
    spacePosition := InStr(candidate, " ", false, -1)
    preferredPosition := Max(newlinePosition, spacePosition)

    if preferredPosition >= Floor(maximumCharacters / 2)
        return preferredPosition

    return maximumCharacters
}


JoinTranslationResults(results)
{
    combined := ""

    for translatedText in results
    {
        if combined != ""
            combined .= "`r`n"

        combined .= translatedText
    }

    return combined
}


IsTimeoutError(err)
{
    if InStr(err.Message, "timed out", false)
        || InStr(err.Message, "timeout", false)
        || InStr(err.Message, "超时")
    {
        return true
    }

    return err is OSError && (err.Number & 0xFFFF) = 12002
}


UrlEncode(text)
{
    bufferSize := StrPut(text, "UTF-8")
    utf8 := Buffer(bufferSize)
    byteCount := StrPut(text, utf8, "UTF-8") - 1
    encoded := ""

    Loop byteCount
    {
        byte := NumGet(utf8, A_Index - 1, "UChar")

        if (byte >= 0x30 && byte <= 0x39)
            || (byte >= 0x41 && byte <= 0x5A)
            || (byte >= 0x61 && byte <= 0x7A)
            || byte = 0x2D
            || byte = 0x2E
            || byte = 0x5F
            || byte = 0x7E
        {
            encoded .= Chr(byte)
        }
        else
        {
            encoded .= Format("%{:02X}", byte)
        }
    }

    return encoded
}


ShowTranslationResult(translatedText, pending := false, editable := true)
{
    global ResultGui, ResultEdit, ResultPinned, ResultView

    isNewWindow := !IsObject(ResultGui)
    wasVisible := !isNewWindow
        && DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)

    if isNewWindow
        CreateResultWindow()

    ; Retain the previous text's contribution to automatic window height while pending.
    if pending && ResultEdit.Value != "" && !ResultView.PendingResultHeight
    {
        ResultGui.GetClientPos(, , &width)
        ResultView.PendingResultHeight := Min(360, Integer(ResultEdit.Op("measure", width - 32)))
    }
    else if !pending
        ResultView.PendingResultHeight := 0
    ResultView.ResultEditable := !pending && editable
    ResultEdit.Value := translatedText
    SetResultReadOnly(!ResultView.ResultEditable)
    RestoreCopyButtonFeedback()
    UpdateSpeechControls()
    if DllCall("IsIconic", "Ptr", ResultGui.Hwnd)
        WinRestore("ahk_id " ResultGui.Hwnd)
    if !wasVisible && !ResultPinned
        try point := GetPhysicalCursorPoint()
    FitTranslationWindow(point?)
    if !wasVisible
        ResultGui.Show()

    if !wasVisible
        WinActivate("ahk_id " . ResultGui.Hwnd)

    ; Present the complete result even when a pinned window updates in the background.
    ResultGui.RefreshView()
}



ShowTranslationError(message)
{
    ShowTranslationResult("翻译失败：`r`n" . message, false, false)
}


CreateResultWindow()
{
    global ResultGui, ResultEdit, ResultPinButton, ResultSpeakButton, ResultCopyButton, ResultPinned, ResultView
    global CONFIG, TRANSLATION_LANGUAGES, TRANSLATION_SERVICES
    window := SciterWindow("translation", "+Resize +MinSize440x166", "译读 · 翻译")
    from := window.Element("from"), to := window.Element("to"), service := window.Element("service")
    from.Options(["自动检测", TRANSLATION_LANGUAGES*], 1)
    to.Options(["自动中英互译", TRANSLATION_LANGUAGES*], 1)
    service.Options(TRANSLATION_SERVICES, GetTranslationServiceIndex(CONFIG.TranslationService))
    ResultView := {Expanded: true, ManualHeight: 0, ResizeStart: 0, AutoSizing: false, FitOnRestore: false, Initialized: false,
        PendingResultHeight: 0, ResultEditable: false, SourceList: from, TargetList: to, ServiceList: service,
        ToggleButton: window.Element("toggle"), TranslateButton: window.Element("translate"),
        SourceSpeakButton: window.Element("saySource"), SourceEdit: window.Element("source")}
    ResultGui := window
    ResultEdit := window.Element("result"), ResultCopyButton := window.Element("copy")
    ResultPinButton := window.Element("pin"), ResultSpeakButton := window.Element("sayResult")
    window.Actions := Map("pin", ToggleResultPinned, "swap", SwapTranslationLanguages,
        "from", ChangeTranslationOptions.Bind(from), "to", ChangeTranslationOptions.Bind(to),
        "service", ChangeTranslationOptions.Bind(service), "toggle", ToggleTranslationSource,
        "source", HandleTranslationTextChange.Bind(ResultView.SourceEdit), "result", HandleTranslationTextChange.Bind(ResultEdit),
        "clear", ClearTranslationSource, "paste", PasteTranslationSource, "translate", HandleTranslationButton,
        "saySource", SpeakCurrentSource, "sayResult", SpeakCurrentTranslation, "stop", StopSpeech,
        "previousChunk", ChangeSpeechChunk.Bind(-1), "nextChunk", ChangeSpeechChunk.Bind(1),
        "copy", CopyCurrentTranslation, "close", HideResultWindow)
    window.Show("Hide w480 h260")
    window.OnEvent("Size", FitRestoredTranslationWindow)
    window.OnEvent("Close", HideResultWindow)
    window.OnEvent("Escape", HideResultWindow)
    if ResultPinned {
        WinSetAlwaysOnTop(true, window)
        ResultPinButton.Text := "取消钉住"
        ResultPinButton.Op("attr", "active", "")
    }
    ApplyWindowAppearance(window)
    UpdateSpeechControls()
}


SwapTranslationLanguages(*)
{
    global ResultView, TRANSLATION_LANGUAGES
    sourceIndex := ResultView.SourceList.Value
    targetIndex := ResultView.TargetList.Value
    if sourceIndex = 1
    {
        text := Trim(ResultView.SourceEdit.Value)
        if text = ""
            return
        ; Resolve automatic detection to the current Chinese/English direction.
        sourceCode := GetTranslationTargetLanguage(text) = "zh" ? "en" : "zh"
        for index, language in TRANSLATION_LANGUAGES
            if language.Code = sourceCode
                sourceIndex := index + 1
    }
    if targetIndex = 1
        targetIndex := sourceIndex = 2 ? 3 : 2
    ResultView.SourceList.Choose(targetIndex)
    ResultView.TargetList.Choose(sourceIndex)
    if Trim(ResultView.SourceEdit.Value) != ""
        RetranslateFromWindow()
}


OpenTranslationWindow(sourceText := "", point := unset)
{
    global ResultGui, ResultView, ResultEdit, CONFIG, ResultPinned

    if !IsSet(point)
        try point := GetPhysicalCursorPoint()
    isNewWindow := !IsObject(ResultGui)
    if isNewWindow
        CreateResultWindow()

    if sourceText != ""
    {
        CancelTranslationRequest()
        ResultView.SourceEdit.Value := sourceText
        ResultView.ResultEditable := false
        SetResultReadOnly(true)
        ResultEdit.Value := ""
        SetTranslationSourceExpanded(false)
    }
    else if isNewWindow
        ResultView.SourceEdit.Value := A_Clipboard

    ResultView.ServiceList.Choose(GetTranslationServiceIndex(CONFIG.TranslationService))
    UpdateSpeechControls()
    if DllCall("IsIconic", "Ptr", ResultGui.Hwnd)
        WinRestore("ahk_id " . ResultGui.Hwnd)
    if ResultPinned
        FitTranslationWindow()
    else
        FitTranslationWindow(point?, sourceText = "")
    ResultGui.Show()
    WinActivate("ahk_id " . ResultGui.Hwnd)
    if ResultView.Expanded
        ResultView.SourceEdit.Focus()
    else
        ResultView.TranslateButton.Focus()
    if sourceText != ""
        RetranslateFromWindow()
}


RetranslateFromWindow(*)
{
    global ResultView, TRANSLATION_LANGUAGES, TRANSLATION_SERVICES

    if !IsObject(ResultView)
        return
    sourceText := Trim(ResultView.SourceEdit.Value)
    if sourceText = ""
    {
        SetTranslationSourceExpanded(true)
        ResultView.SourceEdit.Focus()
        return
    }
    if !EnsureOnlineServicesConsent()
        return

    sourceIndex := ResultView.SourceList.Value
    targetIndex := ResultView.TargetList.Value
    sourceLanguage := sourceIndex = 1 ? "auto" : TRANSLATION_LANGUAGES[sourceIndex - 1].Code
    targetLanguage := targetIndex = 1
        ? (sourceLanguage = "zh" ? "en" : (sourceLanguage != "auto" ? "zh" : GetTranslationTargetLanguage(sourceText)))
        : TRANSLATION_LANGUAGES[targetIndex - 1].Code
    service := TRANSLATION_SERVICES[ResultView.ServiceList.Value].Service
    try StartTranslationRequest(sourceText, targetLanguage, sourceLanguage, service)
    catch Error as err
    {
        CancelTranslationRequest()
        ShowTranslationError(err.Message)
    }
}


ChangeTranslationOptions(selector, *)
{
    global ResultView, TRANSLATION_SERVICES
    if selector = ResultView.ServiceList
        SetTranslationService(TRANSLATION_SERVICES[selector.Value].Service)
    if Trim(ResultView.SourceEdit.Value) != ""
        RetranslateFromWindow()
}


ToggleTranslationSource(*)
{
    global ResultView
    SetTranslationSourceExpanded(!ResultView.Expanded)
}


SetTranslationSourceExpanded(expanded)
{
    global ResultView
    ResultView.Expanded := expanded
    ResultView.SourceEdit.Visible := expanded
    ResultView.ToggleButton.Text := expanded ? "收起原文" : "展开原文"
    FitTranslationWindow()
}


PasteTranslationSource(*)
{
    global ResultView
    ClearTranslationSource()
    ResultView.SourceEdit.Value := A_Clipboard
    UpdateSpeechControls()
    ResultView.SourceEdit.Select(0, -1)
    FitTranslationWindow()
}


ClearTranslationSource(*)
{
    global ResultView, ResultEdit, ResultSpeakButton, ResultCopyButton
    CancelTranslationRequest()
    StopSpeech()
    ResultView.ResultEditable := false
    ResultView.SourceEdit.Value := ""
    ResultEdit.Value := ""
    SetResultReadOnly(true)
    ResultSpeakButton.Enabled := false
    ResultCopyButton.Enabled := false
    RestoreCopyButtonFeedback()
    UpdateSpeechControls()
    SetTranslationSourceExpanded(true)
    ResultView.SourceEdit.Focus()
}


QueueTranslationWindowFit(*)
{
    global ResultGui, ResultView
    if IsObject(ResultView) && !ResultView.AutoSizing
        && IsObject(ResultGui) && DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
    {
        SetTimer(FitTranslationWindow, -100)
    }
}


HandleTranslationTextChange(control, *)
{
    global ResultEdit
    if control = ResultEdit
        RestoreCopyButtonFeedback()
    UpdateSpeechControls()
    QueueTranslationWindowFit()
}


SetResultReadOnly(readOnly)
{
    global ResultEdit
    if readOnly
        ResultEdit.Op("attr", "readonly", "")
    else
        ResultEdit.Op("attr", "readonly")
}

FitRestoredTranslationWindow(window, state, *)
{
    global ResultView
    if state = 0 && ResultView.FitOnRestore
        FitTranslationWindow()
}

FitTranslationWindow(point := unset, center := false)
{
    global ResultGui, ResultView, ResultEdit, ShowResultAtMouse
    if !IsObject(ResultGui) || !IsObject(ResultView) || ResultView.AutoSizing
        return
    SetTimer(FitTranslationWindow, 0)
    ResultView.AutoSizing := true
    try
    {
        hasResult := ResultView.ResultEditable || ResultEdit.Value != ""
        ResultGui.Element("resultHead").Visible := hasResult
        ResultEdit.Visible := hasResult
        if DllCall("IsZoomed", "Ptr", ResultGui.Hwnd) || DllCall("IsIconic", "Ptr", ResultGui.Hwnd) {
            ResultView.FitOnRestore := true
            return
        }
        if ResultView.ResizeStart
            return
        ResultView.FitOnRestore := false
        placement := ResultWindowPlacement(ResultGui, point?)
        ResultGui.GetClientPos(, , &width)
        width := Min(placement.MaxWidth, ResultView.Initialized ? Max(440, width) : 480)
        ; Header, workspace insets, pane heading and footer heights in theme.css.
        fixedSpace := 155 + (hasResult ? 40 : 0)
        minimum := fixedSpace + 64 * (ResultView.Expanded + hasResult)
        maximum := Min(740, fixedSpace + (ResultView.Expanded ? 220 : 0) + (hasResult ? 360 : 0))
        maximum := Min(maximum, Max(minimum, placement.MaxHeight - 20))
        if ResultView.ManualHeight
            desired := Max(minimum, ResultView.ManualHeight)
        else
        {
            sourceHeight := ResultView.Expanded ? Min(220, Max(64, Integer(ResultView.SourceEdit.Op("measure", width - 32)))) : 0
            resultHeight := hasResult ? Min(360, Max(64, ResultView.PendingResultHeight, Integer(ResultEdit.Op("measure", width - 32)))) : 0
            desired := fixedSpace + sourceHeight + resultHeight
            desired := Min(maximum, Max(minimum, desired))
        }
        ResultGui.Opt("+MinSize" Min(440, placement.MaxWidth) "x" Min(minimum, placement.MaxHeight))
        placement.Fit(width, desired, ShowResultAtMouse && !center, center)
        ResultView.Initialized := true
    }
    finally ResultView.AutoSizing := false
}


UpdateTranslationButton(busy)
{
    global ResultView
    if !IsObject(ResultView)
        return
    if !busy
        ResultView.PendingResultHeight := 0
    ResultView.TranslateButton.Text := busy ? "取消翻译" : "翻译"
    ResultView.TranslateButton.Op("attr", "title", busy ? "取消翻译" : "翻译（Ctrl+Enter）")
}


HandleTranslationButton(*)
{
    global TranslationBusy, ResultEdit, ResultSpeakButton, ResultCopyButton
    previousCritical := A_IsCritical
    Critical
    try
    {
        if !TranslationBusy
        {
            RetranslateFromWindow()
            return
        }
        CancelTranslationRequest()
        ResultEdit.Value := "翻译已取消，点击“翻译”重试。"
        ResultSpeakButton.Enabled := false
        ResultCopyButton.Enabled := false
        FitTranslationWindow()
    }
    finally Critical(previousCritical)
}





HideResultWindow(*)
{
    global ResultGui, ResultEdit, ResultSpeakButton, ResultCopyButton, TranslationBusy

    wasPending := TranslationBusy
    SetTimer(FitTranslationWindow, 0)
    CancelTranslationRequest()
    if wasPending && IsObject(ResultEdit)
    {
        ResultEdit.Value := "翻译已取消，点击“翻译”重试。"
        SetResultReadOnly(true)
        ResultSpeakButton.Enabled := false
        ResultCopyButton.Enabled := false
    }
    if IsObject(ResultGui)
        ResultGui.Hide()
}


CopyCurrentTranslation(*)
{
    global ResultEdit, ResultCopyButton

    if IsObject(ResultEdit)
    {
        A_Clipboard := ResultEdit.Value
        ResultCopyButton.Text := "已复制"
        SetTimer(RestoreCopyButtonFeedback, -900)
    }
}


RestoreCopyButtonFeedback()
{
    global ResultCopyButton

    if !IsObject(ResultCopyButton)
        return

    ResultCopyButton.Text := "复制结果"
}


ToggleResultPinned(*)
{
    global ResultGui, ResultPinButton, ResultPinned

    if !IsObject(ResultGui)
        return

    ResultPinned := !ResultPinned
    WinSetAlwaysOnTop(ResultPinned, "ahk_id " . ResultGui.Hwnd)
    ResultPinButton.Text := ResultPinned ? "取消钉住" : "钉住"
    ResultPinButton.Op("attr", "active", (ResultPinned ? [""] : [])*)
}


SpeakCurrentSource(*)
{
    global ResultView
    if IsObject(ResultView)
        SpeakTranslationPane(ResultView.SourceEdit, "source")
}


SpeakCurrentTranslation(*)
{
    global ResultView, ResultEdit
    if IsObject(ResultView) && ResultView.ResultEditable
        SpeakTranslationPane(ResultEdit, "translation")
}


SpeakTranslationPane(edit, origin)
{
    global CONFIG, SpeechBusy, SpeechSession

    if SpeechBusy && IsObject(SpeechSession) && SpeechSession.Origin = origin
    {
        ToggleSpeechPause()
        return
    }

    if !IsObject(edit)
        return

    text := Trim(edit.Value)

    if text = ""
        return

    StartEdgeSpeech(text, CONFIG.SpeechVoice, origin)
}


StartEdgeSpeech(text, voice, origin := "")
{
    global CONFIG, SPEECH_SPEEDS, SpeechBusy, SpeechSession

    Critical

    if !EnsureOnlineServicesConsent()
        return

    StopSpeech()

    text := StrReplace(StrReplace(text, "`r`n", "`n"), "`r", "`n")
    starts := []
    chunks := SplitSpeechText(text, starts)
    if chunks.Length = 0
        return

    uniqueId := DllCall("GetCurrentProcessId", "UInt") . "_" . A_TickCount
    SpeechSession := {
        Text: text,
        Chunks: chunks,
        ChunkStarts: starts,
        WordTimings: Map(),
        Voice: voice,
        Origin: origin,
        Rate: SPEECH_SPEEDS[GetSpeechSpeedIndex(CONFIG.SpeechSpeed)].Rate,
        BasePath: A_Temp . "\YiDuTTS_" . uniqueId,
        CurrentIndex: 1,
        AudioPaths: Map(),
        Paused: false
    }
    SpeechBusy := true
    UpdateSpeechControls()
    UpdateSpeechQueue()
}


ChangeSpeechChunk(offset, *)
{
    global SpeechSession
    previousCritical := A_IsCritical
    Critical
    try {
        if !IsObject(SpeechSession)
            return
        index := SpeechSession.CurrentIndex + offset
        if index < 1 || index > SpeechSession.Chunks.Length
            return
        CloseSpeechPlayback()
        SpeechSession.CurrentIndex := index
        UpdateSpeechControls()
        UpdateSpeechQueue()
    }
    finally Critical(previousCritical)
}


ToggleSpeechPause(*)
{
    global SpeechBusy, SpeechSession, SpeechMciAlias

    previousCritical := A_IsCritical
    Critical
    try
    {
        if !SpeechBusy || !IsObject(SpeechSession)
            return

        paused := !SpeechSession.Paused
        try
        {
            if SpeechMciAlias != ""
            {
                mode := MciGetStatus(SpeechMciAlias, "mode")
                if mode = "playing" || mode = "seeking" || mode = "paused"
                {
                    result := MciSend((paused ? "pause " : "resume ") . SpeechMciAlias)
                    if result
                        throw Error(GetMciErrorMessage(result))
                }
                else if mode != "stopped" && mode != "open"
                    throw Error("无法获取播放状态。")
            }

            SpeechSession.Paused := paused
            UpdateSpeechControls()
            if paused
                SetTimer(CheckSpeechPlayback, 0)
            else if SpeechMciAlias != ""
            {
                SetTimer(CheckSpeechPlayback, 50)
                CheckSpeechPlayback()
            }
            else
                UpdateSpeechQueue()
        }
        catch Error as err
        {
            StopSpeech()
            TrayTip("无法" . (paused ? "暂停" : "继续") . "朗读：" . err.Message, "译读朗读", 2)
        }
    }
    finally Critical(previousCritical)
}


SplitSpeechText(text, starts := unset)
{
    chunks := []
    start := 1
    textLength := StrLen(text)

    while start <= textLength
    {
        maximumLength := chunks.Length = 0 ? 200 : 500
        minimumLength := chunks.Length = 0 ? 100 : 300
        length := Min(maximumLength, textLength - start + 1)

        if start + length <= textLength
        {
            ; Prefer sentence endings, then clauses or whitespace near the limit.
            window := SubStr(text, start, length)
            splitPosition := 0
            position := 1
            while position := RegExMatch(
                window, "[。！？!?]+[”’」』）)]*|\.(?=\s)|\r?\n", &boundary, position
            )
            {
                endPosition := position + boundary.Len - 1
                if endPosition >= minimumLength
                    splitPosition := endPosition
                position += boundary.Len
            }

            if !splitPosition
            {
                position := 1
                while position := RegExMatch(window, "[，、；,:;\s]+", &boundary, position)
                {
                    endPosition := position + boundary.Len - 1
                    if endPosition >= minimumLength
                        splitPosition := endPosition
                    position += boundary.Len
                }
            }

            if splitPosition
                length := splitPosition

            lastCodeUnit := Ord(SubStr(text, start + length - 1, 1))
            if lastCodeUnit >= 0xD800 && lastCodeUnit <= 0xDBFF
                length -= 1
        }

        chunk := SubStr(text, start, length)
        if RegExMatch(chunk, "\S") {
            chunks.Push(chunk)
            if IsSet(starts)
                starts.Push(start - 1)
        }
        start += length
    }

    return chunks
}


UpdateSpeechQueue()
{
    global SpeechSession, SpeechMciAlias, SpeechPendingIndex

    if !IsObject(SpeechSession)
        return
    index := SpeechSession.CurrentIndex
    if SpeechSession.AudioPaths.Has(index) {
        if !SpeechSession.Paused && SpeechMciAlias = "" {
            try PlaySpeechAudio(SpeechSession.AudioPaths[index])
            catch Error as err {
                StopSpeech()
                TrayTip("无法播放语音：" . err.Message, "译读朗读", 2)
                return
            }
        }
        index += 1 ; Prefetch just one chunk ahead of the selected one.
    }
    if SpeechPendingIndex && SpeechPendingIndex != index
        ClearSpeechRequest()
    if !SpeechSession.Paused && !SpeechPendingIndex && index <= SpeechSession.Chunks.Length
        && !SpeechSession.AudioPaths.Has(index)
        QueueSpeechChunk(index)
}


QueueSpeechChunk(index)
{
    global SpeechSession, SpeechAudioPath, SpeechErrorPath, SpeechDonePath
    global SpeechWorkerRequestPath, SpeechPendingIndex, SpeechStartedAt

    if !EnsureSpeechWorker() {
        StopSpeech()
        TrayTip("无法启动系统语音工作进程。", "译读朗读", 2)
        return
    }

    chunkPath := SpeechSession.BasePath . "_" . index
    SpeechAudioPath := chunkPath . ".mp3"
    SpeechErrorPath := chunkPath . ".error"
    SpeechDonePath := chunkPath . ".done"
    requestTempPath := SpeechWorkerRequestPath . ".tmp"
    payload := Base64EncodeUtf8(SpeechSession.Chunks[index]) . "`n"
        . Base64EncodeUtf8(SpeechSession.Voice) . "`n"
        . Base64EncodeUtf8(SpeechAudioPath) . "`n"
        . Base64EncodeUtf8(SpeechErrorPath) . "`n"
        . Base64EncodeUtf8(SpeechDonePath) . "`n"
        . Base64EncodeUtf8(SpeechSession.Rate)

    try
    {
        if FileExist(requestTempPath)
            FileDelete(requestTempPath)

        if FileExist(SpeechWorkerRequestPath)
            FileDelete(SpeechWorkerRequestPath)

        FileAppend(payload, requestTempPath, "UTF-8")
        FileMove(requestTempPath, SpeechWorkerRequestPath, true)
    }
    catch Error as err
    {
        StopSpeech()
        TrayTip(
            "无法提交语音合成任务：" . err.Message,
            "译读朗读",
            2
        )
        return
    }

    SpeechPendingIndex := index
    SpeechStartedAt := A_TickCount
    SetTimer(CheckSpeechSynthesis, 50)
}


CheckSpeechSynthesis()
{
    global SpeechAudioPath, SpeechErrorPath, SpeechDonePath
    global SpeechStartedAt, SpeechTimeoutMs
    global SpeechPendingIndex, SpeechWorkerProcessId
    global SpeechSession

    Critical

    if !SpeechPendingIndex
    {
        SetTimer(CheckSpeechSynthesis, 0)
        return
    }

    if !FileExist(SpeechDonePath)
    {
        if A_TickCount - SpeechStartedAt >= SpeechTimeoutMs
        {
            StopSpeech()
            TrayTip("在线语音合成超时，请稍后重试。", "译读朗读", 2)
            return
        }

        if !SpeechWorkerProcessId || !ProcessExist(SpeechWorkerProcessId)
        {
            StopSpeech()
            TrayTip("在线语音工作进程意外退出。", "译读朗读", 2)
        }
        return
    }

    SetTimer(CheckSpeechSynthesis, 0)
    index := SpeechPendingIndex
    SpeechPendingIndex := 0
    timings := []
    try {
        for row in StrSplit(FileRead(SpeechDonePath, "UTF-8"), "`n", "`r") {
            if RegExMatch(row, "^(\d+) (\d+) (\d+)$", &cue)
                timings.Push({Time: Integer(cue[1]), Start: Integer(cue[2]), Length: Integer(cue[3])})
        }
    }
    SpeechSession.WordTimings[index] := timings
    try FileDelete(SpeechDonePath)
    SpeechDonePath := ""
    errorMessage := ""

    if FileExist(SpeechErrorPath)
    {
        try errorMessage := Trim(FileRead(SpeechErrorPath, "UTF-8"))
        try FileDelete(SpeechErrorPath)
        SpeechErrorPath := ""
    }

    if errorMessage != ""
    {
        StopSpeech()
        TrayTip(
            "在线语音合成失败：" . errorMessage,
            "译读朗读",
            2
        )
        return
    }

    try
    {
        if !FileExist(SpeechAudioPath) || FileGetSize(SpeechAudioPath) = 0
            throw Error("语音服务没有生成音频。")

        SpeechSession.AudioPaths[index] := SpeechAudioPath
        SpeechAudioPath := ""
        UpdateSpeechQueue()
    }
    catch Error as err
    {
        StopSpeech()
        TrayTip("无法播放语音：" . err.Message, "译读朗读", 2)
    }
}


PlaySpeechAudio(audioPath)
{
    global SpeechMciAlias

    SpeechMciAlias := "YiDuTTS"
        . DllCall("GetCurrentProcessId", "UInt")
    quotedPath := Chr(34) . audioPath . Chr(34)
    result := MciSend(
        "open " . quotedPath . " type mpegvideo alias " . SpeechMciAlias
    )

    if result
        throw Error(GetMciErrorMessage(result))

    result := MciSend("set " . SpeechMciAlias . " time format milliseconds")
    if !result
        result := MciSend("play " . SpeechMciAlias)

    if result
    {
        MciSend("close " . SpeechMciAlias)
        SpeechMciAlias := ""
        throw Error(GetMciErrorMessage(result))
    }

    SetTimer(CheckSpeechPlayback, 50)
    UpdateSpeechHighlight()
}


UpdateSpeechHighlight()
{
    global SpeechSession, ActiveInputDialog, SpeechMciAlias
    if !IsObject(SpeechSession) || !IsObject(ActiveInputDialog)
        || ActiveInputDialog.PlaybackSession != SpeechSession
        return
    index := SpeechSession.CurrentIndex
    start := SpeechSession.ChunkStarts[index]
    length := 0
    if SpeechMciAlias != "" {
        cues := SpeechSession.WordTimings[index]
        if !cues.Length
            length := StrLen(SpeechSession.Chunks[index])
        else {
            position := MciGetStatus(SpeechMciAlias, "position")
            if !IsNumber(position)
                return
            for cue in cues {
                if cue.Time > Integer(position)
                    break
                start := SpeechSession.ChunkStarts[index] + cue.Start
                length := cue.Length
            }
        }
    }
    if start != ActiveInputDialog.HighlightStart || start + length != ActiveInputDialog.HighlightEnd {
        ActiveInputDialog.Reading.Select(start, start + length)
        ActiveInputDialog.HighlightStart := start
        ActiveInputDialog.HighlightEnd := start + length
    }
}


CheckSpeechPlayback()
{
    global SpeechMciAlias, SpeechSession

    Critical

    if IsObject(SpeechSession) && SpeechSession.Paused
        return

    if SpeechMciAlias = ""
    {
        SetTimer(CheckSpeechPlayback, 0)
        return
    }

    mode := MciGetStatus(SpeechMciAlias, "mode")

    if mode = "playing"
        UpdateSpeechHighlight()
    if mode = "playing" || mode = "seeking" || mode = "paused"
        return

    if SpeechSession.CurrentIndex = SpeechSession.Chunks.Length
        StopSpeech()
    else
        ChangeSpeechChunk(1)
}


CloseSpeechPlayback()
{
    global SpeechMciAlias
    SetTimer(CheckSpeechPlayback, 0)
    if SpeechMciAlias != "" {
        MciSend("close " . SpeechMciAlias)
        SpeechMciAlias := ""
    }
}


ClearSpeechRequest()
{
    global SpeechAudioPath, SpeechErrorPath, SpeechDonePath, SpeechPendingIndex
    SetTimer(CheckSpeechSynthesis, 0)
    if SpeechPendingIndex
        StopSpeechWorker()
    for path in [SpeechAudioPath, SpeechErrorPath, SpeechDonePath, SpeechDonePath ? SpeechDonePath ".tmp" : ""] {
        if path != "" && FileExist(path)
            try FileDelete(path)
    }
    SpeechPendingIndex := 0
    SpeechAudioPath := SpeechErrorPath := SpeechDonePath := ""
}


StopSpeech(*)
{
    global SpeechBusy, SpeechStartedAt, SpeechTimeoutMs, SpeechSession

    previousCritical := A_IsCritical
    Critical
    try
    {
        CloseSpeechPlayback()
        ClearSpeechRequest()
        if IsObject(SpeechSession)
        {
            for index, path in SpeechSession.AudioPaths
                try FileDelete(path)
        }
        SpeechSession := 0
        SpeechBusy := false
        UpdateSpeechControls()
        SpeechStartedAt := 0
        SpeechTimeoutMs := 60000
    }
    finally Critical(previousCritical)
}


ShutdownApplication(*)
{
    global SettingsDialog
    ; Destroying active windows can send WM_ACTIVATE after AHK releases GUI globals.
    MonitorApplicationWindows(false)
    if IsObject(SettingsDialog) {
        MonitorSettingsWindow(false)
        StopHotkeyRecording(SettingsDialog)
    }
    try StopSpeech()
    finally StopSpeechWorker()
}


EnsureSpeechWorker(*)
{
    global SpeechWorkerProcessId, SpeechWorkerScriptPath
    global SpeechWorkerRequestPath, SpeechWorkerReadyPath

    if SpeechWorkerProcessId && ProcessExist(SpeechWorkerProcessId)
        return true

    StopSpeechWorker()
    workerId := DllCall("GetCurrentProcessId", "UInt")
    SpeechWorkerScriptPath := A_Temp
        . "\YiDuTTS_Worker_" . workerId . ".ps1"
    SpeechWorkerRequestPath := A_Temp
        . "\YiDuTTS_Worker_" . workerId . ".request"
    SpeechWorkerReadyPath := A_Temp
        . "\YiDuTTS_Worker_" . workerId . ".ready"

    for staleWorkerFile in [
        SpeechWorkerScriptPath,
        SpeechWorkerRequestPath,
        SpeechWorkerRequestPath . ".tmp",
        SpeechWorkerReadyPath
    ]
    {
        if FileExist(staleWorkerFile)
            try FileDelete(staleWorkerFile)
    }

    script := BuildEdgeSpeechWorkerPowerShell(
        SpeechWorkerRequestPath,
        SpeechWorkerReadyPath,
        workerId
    )

    try
    {
        FileAppend(script, SpeechWorkerScriptPath, "UTF-8")
        command := "powershell.exe -NoLogo -NoProfile -NonInteractive "
            . "-ExecutionPolicy Bypass -File "
            . QuoteCommandArgument(SpeechWorkerScriptPath)
        Run(command, , "Hide", &SpeechWorkerProcessId)
        return true
    }
    catch Error
    {
        StopSpeechWorker()
        return false
    }
}


StopSpeechWorker(*)
{
    global SpeechWorkerProcessId, SpeechWorkerScriptPath
    global SpeechWorkerRequestPath, SpeechWorkerReadyPath

    if SpeechWorkerProcessId && ProcessExist(SpeechWorkerProcessId)
    {
        try ProcessClose(SpeechWorkerProcessId)
        try ProcessWaitClose(SpeechWorkerProcessId, 2)
    }

    workerFiles := [
        SpeechWorkerScriptPath,
        SpeechWorkerRequestPath,
        SpeechWorkerRequestPath != "" ? SpeechWorkerRequestPath . ".tmp" : "",
        SpeechWorkerReadyPath
    ]

    for workerFile in workerFiles
    {
        if workerFile != "" && FileExist(workerFile)
            try FileDelete(workerFile)
    }

    SpeechWorkerProcessId := 0
    SpeechWorkerScriptPath := ""
    SpeechWorkerRequestPath := ""
    SpeechWorkerReadyPath := ""
}


MciSend(command)
{
    return DllCall(
        "winmm\mciSendStringW",
        "Str", command,
        "Ptr", 0,
        "UInt", 0,
        "Ptr", 0,
        "UInt"
    )
}


MciGetStatus(alias, item)
{
    resultBuffer := Buffer(64 * 2, 0)
    result := DllCall(
        "winmm\mciSendStringW",
        "Str", "status " . alias . " " . item,
        "Ptr", resultBuffer.Ptr,
        "UInt", 64,
        "Ptr", 0,
        "UInt"
    )

    return result ? "" : StrGet(resultBuffer, "UTF-16")
}


GetMciErrorMessage(errorCode)
{
    messageBuffer := Buffer(256 * 2, 0)

    if DllCall(
        "winmm\mciGetErrorStringW",
        "UInt", errorCode,
        "Ptr", messageBuffer.Ptr,
        "UInt", 256
    )
    {
        return StrGet(messageBuffer, "UTF-16")
    }

    return "MCI 错误 " . errorCode
}


BuildEdgeSpeechWorkerPowerShell(requestPath, readyPath, parentProcessId)
{
    script := '
(
$ErrorActionPreference = 'Stop'
$requestPath = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('__REQUEST__'))
$readyPath = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('__READY__'))
$parentProcessId = __PARENT_PROCESS_ID__
try { $parentProcess = [Diagnostics.Process]::GetProcessById($parentProcessId) }
catch { exit }
Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

__TOKEN_HELPER__

public sealed class PrefixStream : Stream
{
    private readonly Stream inner;
    private readonly byte[] prefix;
    private int position;

    public PrefixStream(Stream inner, byte[] source, int offset, int count)
    {
        this.inner = inner;
        prefix = new byte[count];
        Buffer.BlockCopy(source, offset, prefix, 0, count);
    }

    public override bool CanRead { get { return true; } }
    public override bool CanSeek { get { return false; } }
    public override bool CanWrite { get { return true; } }
    public override long Length { get { throw new NotSupportedException(); } }
    public override long Position {
        get { throw new NotSupportedException(); }
        set { throw new NotSupportedException(); }
    }

    public override int Read(byte[] buffer, int offset, int count)
    {
        if (position < prefix.Length) {
            int available = Math.Min(count, prefix.Length - position);
            Buffer.BlockCopy(prefix, position, buffer, offset, available);
            position += available;
            return available;
        }
        return inner.Read(buffer, offset, count);
    }

    public override void Write(byte[] buffer, int offset, int count)
    {
        inner.Write(buffer, offset, count);
    }

    public override void Flush() { inner.Flush(); }
    public override long Seek(long offset, SeekOrigin origin)
    {
        throw new NotSupportedException();
    }
    public override void SetLength(long value)
    {
        throw new NotSupportedException();
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) inner.Dispose();
        base.Dispose(disposing);
    }
}

'@
$trustedToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4'
# Keep the tested protocol version and User-Agent paired, independently of local Edge updates.
$edgeVersion = '143.0.3650.75'
$script:edgeClockSkewSeconds = 0L
$edgeMajor = $edgeVersion.Split('.')[0]
$userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) ' +
    'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/' + $edgeMajor +
    '.0.0.0 Safari/537.36 Edg/' + $edgeMajor + '.0.0.0'

function Get-SecMsGec {
    $seconds = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + $script:edgeClockSkewSeconds
    return [EdgeSpeechToken]::Generate($seconds, $trustedToken)
}

function Update-EdgeSpeechClock([string]$responseHeaders) {
    if ($responseHeaders -match '(?im)^Date:\s*([^\r\n]+)\r?$') {
        $serverTime = [DateTimeOffset]::MinValue
        if ([DateTimeOffset]::TryParseExact($Matches[1].Trim(), 'r',
            [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$serverTime)) {
            $script:edgeClockSkewSeconds = $serverTime.ToUnixTimeSeconds() -
                [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
        }
    }
}

function Get-EdgeTimestamp {
    return [DateTime]::UtcNow.ToString(
        "ddd MMM dd yyyy HH:mm:ss 'GMT+0000 (Coordinated Universal Time)'",
        [Globalization.CultureInfo]::InvariantCulture)
}

function Send-WebSocketText($socket, [string]$message) {
    $bytes = [Text.Encoding]::UTF8.GetBytes($message)
    $segment = [ArraySegment[byte]]::new($bytes)
    $null = $socket.SendAsync(
        $segment,
        [Net.WebSockets.WebSocketMessageType]::Text,
        $true,
        [Threading.CancellationToken]::None).GetAwaiter().GetResult()
}

function Open-EdgeWebSocket([string]$uri) {
    $requestUri = [Uri]$uri
    $tcp = [Net.Sockets.TcpClient]::new()
    $ssl = $null
    $headerStream = $null
    try {
        $tcp.Connect($requestUri.Host, 443)
        $ssl = [Net.Security.SslStream]::new($tcp.GetStream(), $false)
        $ssl.AuthenticateAsClient($requestUri.Host)
        $ssl.ReadTimeout = 15000
        $ssl.WriteTimeout = 15000
        $keyBytes = [byte[]]::new(16)
        $random = [Security.Cryptography.RandomNumberGenerator]::Create()
        try { $random.GetBytes($keyBytes) } finally { $random.Dispose() }
        $webSocketKey = [Convert]::ToBase64String($keyBytes)
        $crlf = [char]13 + [char]10
        $handshake = 'GET ' + $requestUri.PathAndQuery + ' HTTP/1.1' + $crlf +
            'Host: ' + $requestUri.Host + $crlf +
            'Connection: Upgrade' + $crlf +
            'Pragma: no-cache' + $crlf +
            'Cache-Control: no-cache' + $crlf +
            'User-Agent: ' + $userAgent + $crlf +
            'Upgrade: websocket' + $crlf +
            'Origin: chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold' + $crlf +
            'Sec-WebSocket-Version: 13' + $crlf +
            'Accept-Encoding: gzip, deflate, br' + $crlf +
            'Accept-Language: en-US,en;q=0.9' + $crlf +
            'Cookie: muid=' + [Guid]::NewGuid().ToString('N').ToUpperInvariant() + ';' +
            $crlf + 'Sec-WebSocket-Key: ' + $webSocketKey + $crlf + $crlf
        $requestBytes = [Text.Encoding]::ASCII.GetBytes($handshake)
        $ssl.Write($requestBytes, 0, $requestBytes.Length)
        $ssl.Flush()

        $headerStream = [IO.MemoryStream]::new()
        $headerBuffer = [byte[]]::new(4096)
        $responseHeaders = ''
        $headerEnd = -1
        while ($headerStream.Length -lt 16384) {
            $bytesRead = $ssl.Read($headerBuffer, 0, $headerBuffer.Length)
            if ($bytesRead -le 0) {
                throw '语音服务在 WebSocket 握手时断开连接。'
            }
            $headerStream.Write($headerBuffer, 0, $bytesRead)
            $allBytes = $headerStream.ToArray()
            $responseText = [Text.Encoding]::ASCII.GetString($allBytes)
            $headerEnd = $responseText.IndexOf($crlf + $crlf)
            if ($headerEnd -ge 0) {
                $headerEnd += 4
                $responseHeaders = $responseText.Substring(0, $headerEnd)
                break
            }
        }
        if ($headerEnd -lt 0) {
            throw 'WebSocket 握手响应头过大。'
        }

        if (-not $responseHeaders.StartsWith('HTTP/1.1 101')) {
            if ($responseHeaders -match '^HTTP/1\.1 403\s') {
                # The existing bounded chunk retry will regenerate the token with server time.
                Update-EdgeSpeechClock $responseHeaders
            }
            throw 'WebSocket 握手失败：' + $responseHeaders.Split($crlf)[0]
        }

        $acceptSource = [Text.Encoding]::ASCII.GetBytes(
            $webSocketKey + '258EAFA5-E914-47DA-95CA-C5AB0DC85B11')
        $sha1 = [Security.Cryptography.SHA1]::Create()
        try { $expectedAccept = [Convert]::ToBase64String($sha1.ComputeHash($acceptSource)) }
        finally { $sha1.Dispose() }
        if ($responseHeaders -notmatch
            ('(?im)^Sec-WebSocket-Accept:\s*' + [Regex]::Escape($expectedAccept) + '\s*$')) {
            throw '语音服务返回了无效的 WebSocket 握手。'
        }

        $internalBuffer = [byte[]]::new(65536)
        $webSocketStream = [PrefixStream]::new(
            $ssl,
            $allBytes,
            $headerEnd,
            $allBytes.Length - $headerEnd)
        $createMethod = [Net.WebSockets.WebSocket].GetMethod('CreateClientWebSocket')
        $socket = $createMethod.Invoke(
            $null,
            [object[]]@(
                $webSocketStream,
                $null,
                16384,
                16384,
                [TimeSpan]::FromSeconds(20),
                $false,
                [ArraySegment[byte]]::new($internalBuffer)))
        # WebSocket receive uses asynchronous reads after the HTTP handshake.
        $ssl.ReadTimeout = -1
        $ssl.WriteTimeout = -1
        return [PSCustomObject]@{
            Socket = $socket
            Stream = $webSocketStream
            Tcp = $tcp
        }
    }
    catch {
        if ($null -ne $ssl) { $ssl.Dispose() }
        $tcp.Dispose()
        throw
    }
    finally {
        if ($null -ne $headerStream) { $headerStream.Dispose() }
    }
}

function Close-EdgeSpeechConnection {
    if ($null -eq $script:edgeConnection) { return }
    try { $script:edgeConnection.Socket.Abort() } catch {}
    try { $script:edgeConnection.Socket.Dispose() } catch {}
    try { $script:edgeConnection.Stream.Dispose() } catch {}
    try { $script:edgeConnection.Tcp.Dispose() } catch {}
    $script:edgeConnection = $null
}

function Open-EdgeSpeechConnection {
    $connectionId = [Guid]::NewGuid().ToString('N')
    $gec = Get-SecMsGec
    $uri = 'wss://speech.platform.bing.com/consumer/speech/synthesize/' +
        'readaloud/edge/v1?TrustedClientToken=' + $trustedToken +
        '&ConnectionId=' + $connectionId + '&Sec-MS-GEC=' + $gec +
        '&Sec-MS-GEC-Version=2-' + $edgeVersion
    $script:edgeConnection = Open-EdgeWebSocket $uri
    $crlf = [char]13 + [char]10
    $config = 'X-Timestamp:' + (Get-EdgeTimestamp) + $crlf +
        'Content-Type:application/json; charset=utf-8' + $crlf +
        'Path:speech.config' + $crlf + $crlf +
        '{"context":{"synthesis":{"audio":{"metadataoptions":' +
        '{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"true"},' +
        '"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}' + $crlf
    Send-WebSocketText $script:edgeConnection.Socket $config
}

function Get-EdgeSpeechSocket {
    if ($null -eq $script:edgeConnection -or
        $script:edgeConnection.Socket.State -ne [Net.WebSockets.WebSocketState]::Open) {
        Close-EdgeSpeechConnection
        Open-EdgeSpeechConnection
    }
    return $script:edgeConnection.Socket
}

function Add-EdgeWordTimings([string]$json, [string]$chunk, [ref]$cursor, $timings) {
    try { $events = (ConvertFrom-Json -InputObject $json).Metadata } catch { return }
    foreach ($event in $events) {
        if ($event.Type -ne 'WordBoundary' -or $null -eq $event.Data.Offset) { continue }
        $word = [string]$event.Data.text.Text
        if (-not $word) { continue }
        $start = $chunk.IndexOf($word, $cursor.Value, [StringComparison]::OrdinalIgnoreCase)
        if ($start -lt 0) {
            $word = [Net.WebUtility]::HtmlDecode($word)
            $start = $chunk.IndexOf($word, $cursor.Value, [StringComparison]::OrdinalIgnoreCase)
        }
        if ($start -lt 0) { continue }
        $millis = [long][Math]::Floor($event.Data.Offset / 10000)
        $timings.Add("$millis $start $($word.Length)")
        $cursor.Value = $start + $word.Length
    }
}

function Invoke-EdgeTtsChunk([string]$chunk, [IO.Stream]$audioStream, $timings) {
    $chunkStart = $audioStream.Position
    $audioBytesBefore = $script:audioBytes

    for ($attempt = 1; $attempt -le 2; $attempt++) {
        try {
            $cursor = 0
            $timings.Clear()
            $requestId = [Guid]::NewGuid().ToString('N')
            $socket = Get-EdgeSpeechSocket
            $crlf = [char]13 + [char]10
            $escapedText = [Security.SecurityElement]::Escape($chunk)
            $ssml = "<speak version='1.0' " +
                "xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'>" +
                "<voice name='$voice'><prosody pitch='+0Hz' rate='$rate' volume='+0%'>" +
                $escapedText + '</prosody></voice></speak>'
            $request = 'X-RequestId:' + $requestId + $crlf +
                'Content-Type:application/ssml+xml' + $crlf +
                'X-Timestamp:' + (Get-EdgeTimestamp) + 'Z' + $crlf +
                'Path:ssml' + $crlf + $crlf + $ssml
            Send-WebSocketText $socket $request

            :receiveLoop while ($true) {
                $message = [IO.MemoryStream]::new()
                try {
                    do {
                        $buffer = [byte[]]::new(16384)
                        $segment = [ArraySegment[byte]]::new($buffer)
                        $received = $socket.ReceiveAsync(
                            $segment,
                            [Threading.CancellationToken]::None).GetAwaiter().GetResult()
                        if ($received.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Close) {
                            throw '语音服务提前关闭了连接。'
                        }
                        $message.Write($buffer, 0, $received.Count)
                    } while (-not $received.EndOfMessage)

                    $data = $message.ToArray()
                    if ($received.MessageType -eq [Net.WebSockets.WebSocketMessageType]::Text) {
                        $responseText = [Text.Encoding]::UTF8.GetString($data)
                        $separator = $responseText.IndexOf($crlf + $crlf)
                        if ($separator -ge 0) {
                            $headers = $responseText.Substring(0, $separator)
                            if ($headers -match '(?im)^Path:turn\.end\s*$') { break receiveLoop }
                            if ($headers -match '(?im)^Path:audio\.metadata\s*$') {
                                Add-EdgeWordTimings $responseText.Substring($separator + 4) $chunk ([ref]$cursor) $timings
                            }
                        }
                    }
                    elseif ($data.Length -ge 2) {
                        $headerLength = ([int]$data[0] * 256) + [int]$data[1]
                        $audioOffset = 2 + $headerLength
                        if ($audioOffset -lt $data.Length) {
                            $audioLength = $data.Length - $audioOffset
                            $audioStream.Write($data, $audioOffset, $audioLength)
                            $script:audioBytes += $audioLength
                        }
                    }
                }
                finally { $message.Dispose() }
            }

            return
        }
        catch {
            Close-EdgeSpeechConnection
            $audioStream.SetLength($chunkStart)
            $audioStream.Position = $chunkStart
            $script:audioBytes = $audioBytesBefore
            if ($attempt -ge 2) { throw }
        }
    }
}

function Invoke-EdgeSpeechRequest(
    [string]$text,
    [string]$voice,
    [string]$audioPath,
    [string]$errorPath,
    [string]$donePath,
    [string]$rate = '+0%') {
    $timings = [Collections.Generic.List[string]]::new()
    try {
    if ($rate -notin @('-25%', '+0%', '+25%', '+50%', '+100%')) {
        throw '朗读速度无效。'
    }
    if (Test-Path -LiteralPath $audioPath) { Remove-Item -LiteralPath $audioPath -Force }
    if (Test-Path -LiteralPath $errorPath) { Remove-Item -LiteralPath $errorPath -Force }
    if (Test-Path -LiteralPath $donePath) { Remove-Item -LiteralPath $donePath -Force }
    $text = [Text.RegularExpressions.Regex]::Replace(
        $text,
        '[\x00-\x08\x0B\x0C\x0E-\x1F]',
        ' ')
    $script:audioBytes = 0
    $audioStream = [IO.File]::Open(
        $audioPath,
        [IO.FileMode]::Create,
        [IO.FileAccess]::Write,
        [IO.FileShare]::Read)
    try {
        Invoke-EdgeTtsChunk $text $audioStream $timings
    }
    finally { $audioStream.Dispose() }
    if ($script:audioBytes -eq 0) {
        throw '语音服务没有返回音频。'
    }
    }
    catch {
        try {
            [IO.File]::WriteAllText(
                $errorPath,
                $_.Exception.Message,
                [Text.UTF8Encoding]::new($false))
        }
        catch {}
    }
    finally {
        try {
            # Publish only after all cue rows have been written.
            [IO.File]::WriteAllLines($donePath + '.tmp', $timings, [Text.UTF8Encoding]::new($false))
            [IO.File]::Move($donePath + '.tmp', $donePath)
        }
        catch {}
    }
}

if (Test-Path -LiteralPath $readyPath) { Remove-Item -LiteralPath $readyPath -Force }
$script:edgeConnection = $null
try { Open-EdgeSpeechConnection } catch { Close-EdgeSpeechConnection }
[IO.File]::WriteAllText($readyPath, '1', [Text.UTF8Encoding]::new($false))

try {
    while (-not $parentProcess.HasExited) {
        if (Test-Path -LiteralPath $requestPath) {
            $audioPath = $null
            $errorPath = $null
            $donePath = $null
            try {
                $requestLines = [IO.File]::ReadAllLines(
                    $requestPath,
                    [Text.Encoding]::UTF8)
                Remove-Item -LiteralPath $requestPath -Force
                if ($requestLines.Length -ne 6) {
                    throw '语音任务格式无效。'
                }

                $text = [Text.Encoding]::UTF8.GetString(
                    [Convert]::FromBase64String($requestLines[0]))
                $voice = [Text.Encoding]::UTF8.GetString(
                    [Convert]::FromBase64String($requestLines[1]))
                $audioPath = [Text.Encoding]::UTF8.GetString(
                    [Convert]::FromBase64String($requestLines[2]))
                $errorPath = [Text.Encoding]::UTF8.GetString(
                    [Convert]::FromBase64String($requestLines[3]))
                $donePath = [Text.Encoding]::UTF8.GetString(
                    [Convert]::FromBase64String($requestLines[4]))
                $rate = [Text.Encoding]::UTF8.GetString(
                    [Convert]::FromBase64String($requestLines[5]))
                Invoke-EdgeSpeechRequest $text $voice $audioPath $errorPath $donePath $rate
            }
            catch {
                if ($errorPath) {
                    try {
                        [IO.File]::WriteAllText(
                            $errorPath,
                            $_.Exception.Message,
                            [Text.UTF8Encoding]::new($false))
                    }
                    catch {}
                }
                if ($donePath) {
                    try {
                        [IO.File]::WriteAllText(
                            $donePath,
                            '1',
                            [Text.UTF8Encoding]::new($false))
                    }
                    catch {}
                }
            }
        }

        Start-Sleep -Milliseconds 20
    }
}
finally {
    Close-EdgeSpeechConnection
    try { $parentProcess.Dispose() } catch {}
    foreach ($workerFile in @($requestPath, $requestPath + '.tmp', $readyPath)) {
        if (Test-Path -LiteralPath $workerFile) {
            Remove-Item -LiteralPath $workerFile -Force -ErrorAction SilentlyContinue
        }
    }
    if ($PSCommandPath -and (Test-Path -LiteralPath $PSCommandPath)) {
        Remove-Item -LiteralPath $PSCommandPath -Force -ErrorAction SilentlyContinue
    }
}
)'

    script := StrReplace(script, "__TOKEN_HELPER__", BuildEdgeSpeechTokenCSharp())
    script := StrReplace(script, "__REQUEST__", Base64EncodeUtf8(requestPath))
    script := StrReplace(script, "__READY__", Base64EncodeUtf8(readyPath))
    return StrReplace(script, "__PARENT_PROCESS_ID__", parentProcessId)
}


Base64EncodeUtf8(value)
{
    bufferSize := StrPut(value, "UTF-8")
    utf8Buffer := Buffer(bufferSize)
    byteCount := StrPut(value, utf8Buffer, "UTF-8") - 1
    return Base64EncodeBuffer(utf8Buffer.Ptr, byteCount)
}


Base64EncodeBuffer(dataPointer, byteCount)
{
    static CRYPT_STRING_BASE64_NOCRLF := 0x40000001
    characterCount := 0

    if !DllCall(
        "crypt32\CryptBinaryToStringW",
        "Ptr", dataPointer,
        "UInt", byteCount,
        "UInt", CRYPT_STRING_BASE64_NOCRLF,
        "Ptr", 0,
        "UIntP", &characterCount
    )
    {
        throw OSError()
    }

    encoded := Buffer(characterCount * 2, 0)

    if !DllCall(
        "crypt32\CryptBinaryToStringW",
        "Ptr", dataPointer,
        "UInt", byteCount,
        "UInt", CRYPT_STRING_BASE64_NOCRLF,
        "Ptr", encoded.Ptr,
        "UIntP", &characterCount
    )
    {
        throw OSError()
    }

    return StrGet(encoded, "UTF-16")
}





GetEffectiveColorTheme()
{
    global CONFIG, SettingsDialog

    theme := IsObject(SettingsDialog)
        ? ["system", "dark", "light"][SettingsDialog.ThemeList.Value]
        : CONFIG.ColorTheme
    if theme != "system"
        return theme

    try
    {
        appsUseLightTheme := RegRead(
            "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize",
            "AppsUseLightTheme"
        )
        return appsUseLightTheme = 0 ? "dark" : "light"
    }

    return "light"
}


ApplyWindowAppearance(window)
{
    global CONFIG, SettingsDialog

    dark := GetEffectiveColorTheme() = "dark"
    translucent := IsObject(SettingsDialog)
        ? SettingsDialog.Transparency.Value
        : CONFIG.WindowTransparency

    try WinSetTransparent(translucent ? 235 : "Off", window.Hwnd)
    if window.SetDwmAttribute(20, dark) ; DWMWA_USE_IMMERSIVE_DARK_MODE
        window.SetDwmAttribute(19, dark) ; Earlier Windows 10 builds
    mica := window.SetMica(!translucent)
    caption := dark ? 0x202020 : 0xf3f3f3
    window.SetDwmAttribute(35, mica ? 0xffffffff : caption) ; DWMWA_CAPTION_COLOR
    window.Call("appearance", dark, mica)
}


ApplyAppearanceToOpenWindows()
{
    global ResultGui, AboutGui, PrivacyGui, ActiveInputDialog, SettingsDialog
    for window in [ResultGui, AboutGui, PrivacyGui, ScreenTextGui, IsObject(ActiveInputDialog) ? ActiveInputDialog.Gui : 0,
        IsObject(SettingsDialog) ? SettingsDialog.Gui : 0] {
        if IsObject(window)
            ApplyWindowAppearance(window)
    }
}


class JsonParser
{
    static Parse(source)
    {
        parser := JsonParser(source)
        value := parser.ParseValue()
        parser.SkipWhitespace()

        if parser.Position <= parser.Length
            parser.Fail("JSON 根值后存在多余内容")

        return value
    }


    __New(source)
    {
        this.Source := source
        this.Position := 1
        this.Length := StrLen(source)
    }


    ParseValue()
    {
        this.SkipWhitespace()

        if this.Position > this.Length
            this.Fail("缺少 JSON 值")

        character := SubStr(this.Source, this.Position, 1)

        switch character
        {
            case "{":
                return this.ParseObject()
            case "[":
                return this.ParseArray()
            case Chr(34):
                return this.ParseString()
            case "t":
                return this.ParseLiteral("true", true)
            case "f":
                return this.ParseLiteral("false", false)
            case "n":
                return this.ParseLiteral("null", "")
            default:
                return this.ParseNumber()
        }
    }


    ParseObject()
    {
        result := Map()
        this.Position++
        this.SkipWhitespace()

        if this.Consume("}")
            return result

        loop
        {
            this.SkipWhitespace()

            if SubStr(this.Source, this.Position, 1) != Chr(34)
                this.Fail("JSON 对象键必须是字符串")

            key := this.ParseString()
            this.SkipWhitespace()
            this.Expect(":")
            result[key] := this.ParseValue()
            this.SkipWhitespace()

            if this.Consume("}")
                return result

            this.Expect(",")
        }
    }


    ParseArray()
    {
        result := []
        this.Position++
        this.SkipWhitespace()

        if this.Consume("]")
            return result

        loop
        {
            result.Push(this.ParseValue())
            this.SkipWhitespace()

            if this.Consume("]")
                return result

            this.Expect(",")
        }
    }


    ParseString()
    {
        quote := Chr(34)
        backslash := Chr(92)
        this.Expect(quote)
        result := ""

        while this.Position <= this.Length
        {
            character := SubStr(this.Source, this.Position, 1)
            this.Position++

            if character = quote
                return result

            if character != backslash
            {
                if Ord(character) < 0x20
                    this.Fail("JSON 字符串包含无效控制字符")

                result .= character
                continue
            }

            if this.Position > this.Length
                this.Fail("JSON 转义序列不完整")

            escape := SubStr(this.Source, this.Position, 1)
            this.Position++

            switch escape
            {
                case Chr(34), backslash, "/":
                    result .= escape
                case "b":
                    result .= Chr(8)
                case "f":
                    result .= Chr(12)
                case "n":
                    result .= "`n"
                case "r":
                    result .= "`r"
                case "t":
                    result .= "`t"
                case "u":
                    result .= this.ParseUnicodeEscape()
                default:
                    this.Fail("JSON 转义序列无效")
            }
        }

        this.Fail("JSON 字符串未结束")
    }


    ParseUnicodeEscape()
    {
        codePoint := this.ReadHexCodeUnit()

        if codePoint >= 0xD800 && codePoint <= 0xDBFF
        {
            if SubStr(this.Source, this.Position, 2) != Chr(92) . "u"
                this.Fail("JSON Unicode 高代理项后缺少低代理项")

            this.Position += 2
            lowSurrogate := this.ReadHexCodeUnit()

            if lowSurrogate < 0xDC00 || lowSurrogate > 0xDFFF
                this.Fail("JSON Unicode 低代理项无效")

            codePoint := 0x10000
                + ((codePoint - 0xD800) << 10)
                + (lowSurrogate - 0xDC00)
        }
        else if codePoint >= 0xDC00 && codePoint <= 0xDFFF
        {
            this.Fail("JSON Unicode 低代理项缺少高代理项")
        }

        return Chr(codePoint)
    }


    ReadHexCodeUnit()
    {
        hex := SubStr(this.Source, this.Position, 4)

        if StrLen(hex) != 4 || !RegExMatch(hex, "^[0-9A-Fa-f]{4}$")
            this.Fail("JSON Unicode 转义无效")

        this.Position += 4
        return Integer("0x" . hex)
    }


    ParseNumber()
    {
        remaining := SubStr(this.Source, this.Position)

        if !RegExMatch(
            remaining,
            "^-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?",
            &match
        )
        {
            this.Fail("JSON 数值无效")
        }

        literal := match[0]
        this.Position += StrLen(literal)
        return literal + 0
    }


    ParseLiteral(literal, value)
    {
        if SubStr(this.Source, this.Position, StrLen(literal)) != literal
            this.Fail("JSON 字面量无效")

        this.Position += StrLen(literal)
        return value
    }


    SkipWhitespace()
    {
        while this.Position <= this.Length
        {
            character := SubStr(this.Source, this.Position, 1)

            if character != " "
                && character != "`t"
                && character != "`r"
                && character != "`n"
            {
                return
            }

            this.Position++
        }
    }


    Consume(expected)
    {
        if SubStr(this.Source, this.Position, 1) != expected
            return false

        this.Position++
        return true
    }


    Expect(expected)
    {
        if !this.Consume(expected)
            this.Fail("预期字符 " . expected)
    }


    Fail(message)
    {
        throw Error(message . "（位置 " . this.Position . "）")
    }
}
