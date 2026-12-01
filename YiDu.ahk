#Requires AutoHotkey v2.0
#SingleInstance Off
#Include speech\EdgeSpeechToken.ahk
#Include settings\Hotkeys.ahk
#Include settings\Settings.ahk
;@Ahk2Exe-SetName 译读
;@Ahk2Exe-SetCompanyName zero-ljz（空心）
;@Ahk2Exe-SetDescription 译读
;@Ahk2Exe-SetCopyright Copyright (c) 2026 zero-ljz
;@Ahk2Exe-SetVersion 1.5.2.0

SendMode "Input"
CoordMode "Mouse", "Screen"

global APP_VERSION := "1.5.2"
global CONFIG := {
    Hotkey: "^F1",
    SpeakHotkey: "^F2",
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
    {Label: "谷歌", Service: "google"}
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
global ResultStopButton := 0
global ResultCopyButton := 0
global ResultCloseButton := 0
global ResultIconButtons := Map()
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
global SpeechPauseMenuLabel := "暂停朗读"
global SpeechStartedAt := 0
global SpeechTimeoutMs := 60000
global SpeechSynthesisPending := false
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
RegisterTranslationHotkey()
RegisterSpeakHotkey()
OnMessage(0x0100, HandleInputKeyDown)
OnMessage(0x002B, DrawDropDownItem)
OnMessage(0x0201, HandleWindowBackgroundDrag)
OnMessage(0x0006, HandleWindowActivation)
OnMessage(0x001A, HandleSystemSettingChange)
OnExit(CleanupSpeech)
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

    CONFIG.Hotkey := Trim(IniRead(CONFIG_PATH, "Settings", "Hotkey", CONFIG.Hotkey))
    CONFIG.SpeakHotkey := Trim(IniRead(
        CONFIG_PATH,
        "Settings",
        "SpeakHotkey",
        CONFIG.SpeakHotkey
    ))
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

    IniWrite(CONFIG.Hotkey, CONFIG_PATH, "Settings", "Hotkey")
    IniWrite(CONFIG.SpeakHotkey, CONFIG_PATH, "Settings", "SpeakHotkey")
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


RegisterTranslationHotkey()
{
    global CONFIG

    try Hotkey(CONFIG.Hotkey, TranslateFromHotkey)
    catch Error
    {
        invalidHotkey := CONFIG.Hotkey
        CONFIG.Hotkey := "^F1"
        WriteConfigSetting("Hotkey", CONFIG.Hotkey)
        Hotkey(CONFIG.Hotkey, TranslateFromHotkey)
        MsgBox(
            "配置文件中的翻译快捷键无效：" . invalidHotkey
                . "`n已恢复为 " . FormatHotkey(CONFIG.Hotkey) . "。",
            "译读",
            "Icon!"
        )
    }
}


RegisterSpeakHotkey()
{
    global CONFIG

    try
    {
        if StrLower(CONFIG.SpeakHotkey) = StrLower(CONFIG.Hotkey)
            throw Error("朗读快捷键不能与翻译快捷键相同。")

        Hotkey(CONFIG.SpeakHotkey, SpeakFromHotkey)
    }
    catch Error
    {
        invalidHotkey := CONFIG.SpeakHotkey
        CONFIG.SpeakHotkey := StrLower(CONFIG.Hotkey) = "^f2"
            ? "^+F2"
            : "^F2"
        WriteConfigSetting("SpeakHotkey", CONFIG.SpeakHotkey)
        Hotkey(CONFIG.SpeakHotkey, SpeakFromHotkey)
        MsgBox(
            "配置文件中的朗读快捷键无效：" . invalidHotkey
                . "`n已恢复为 " . FormatHotkey(CONFIG.SpeakHotkey) . "。",
            "译读",
            "Icon!"
        )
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
    SpeechPauseMenuLabel := "暂停朗读"
    A_TrayMenu.Add(SpeechPauseMenuLabel, ToggleSpeechPause)
    A_TrayMenu.Add("停止朗读", StopSpeech)
    SpeechTrayMenuReady := true
    UpdateSpeechTrayState()
    A_TrayMenu.Add()

    A_TrayMenu.Add("设置", ShowSettings.Bind(1))
    A_TrayMenu.Add("打开数据目录", OpenDataDirectory)
    A_TrayMenu.Add("关于译读", ShowAboutDialog)
    A_TrayMenu.Add()
    A_TrayMenu.Add("退出", (*) => ExitApp())
    A_TrayMenu.Default := translateMenuText
    A_TrayMenu.ClickCount := 1
    A_IconTip := SubStr(
        "译读 (翻译 " . translateHotkeyText
            . "，朗读 " . speakHotkeyText . ")",
        1,
        127
    )
}


UpdateSpeechTrayState()
{
    global SpeechBusy, SpeechTrayMenuReady, SpeechSession, SpeechPauseMenuLabel

    if !SpeechTrayMenuReady
        return

    pauseLabel := IsObject(SpeechSession) && SpeechSession.Paused ? "继续朗读" : "暂停朗读"
    if SpeechPauseMenuLabel != pauseLabel
    {
        A_TrayMenu.Rename(SpeechPauseMenuLabel, pauseLabel)
        SpeechPauseMenuLabel := pauseLabel
    }

    if SpeechBusy
    {
        A_TrayMenu.Enable(SpeechPauseMenuLabel)
        A_TrayMenu.Enable("停止朗读")
    }
    else
    {
        A_TrayMenu.Disable(SpeechPauseMenuLabel)
        A_TrayMenu.Disable("停止朗读")
    }
}


UpdateSpeechControls()
{
    global SpeechBusy, SpeechSession, ResultSpeakButton, ActiveInputDialog
    global ResultView, ResultEdit, ResultCopyButton

    paused := IsObject(SpeechSession) && SpeechSession.Paused
    origin := IsObject(SpeechSession) ? SpeechSession.Origin : ""
    playbackText := paused ? "继续" : "暂停"
    playbackIcon := paused ? 0xE768 : 0xE769
    UpdateSpeechTrayState()
    if IsObject(ResultSpeakButton)
    {
        readingResult := SpeechBusy && origin = "translation"
        ResultSpeakButton.Text := readingResult ? playbackText : "朗读译文"
        UpdateIconButton(ResultSpeakButton, readingResult ? playbackIcon : 0xE767, readingResult)
        if IsObject(ResultView)
        {
            hasText := ResultView.ResultEditable && Trim(ResultEdit.Value) != ""
            ResultSpeakButton.Enabled := readingResult || hasText
            ResultCopyButton.Enabled := hasText
            readingSource := SpeechBusy && origin = "source"
            sourceButton := ResultView.SourceSpeakButton
            sourceButton.Text := readingSource ? playbackText : "朗读原文"
            sourceButton.Enabled := readingSource || Trim(ResultView.SourceEdit.Value) != ""
            UpdateIconButton(sourceButton, readingSource ? playbackIcon : 0xE767, readingSource)
        }
    }
    UpdateTranslationStopButton()
    if IsObject(ActiveInputDialog) && ActiveInputDialog.State.DraftKey = "voice"
    {
        ActiveInputDialog.SubmitButton.Text := SpeechBusy ? (paused ? "继续" : "暂停") : "朗读"
        ActiveInputDialog.CancelButton.Text := SpeechBusy ? "停止" : "关闭"
        UpdateIconButton(ActiveInputDialog.SubmitButton, SpeechBusy ? (paused ? 0xE768 : 0xE769) : 0xE767)
        UpdateIconButton(ActiveInputDialog.CancelButton, SpeechBusy ? 0xE71A : 0xE711)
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

    if IsObject(AboutGui)
    {
        try
        {
            WinActivate("ahk_id " . AboutGui.Hwnd)
            return
        }

        AboutGui := 0
    }

    palette := GetAppearancePalette()
    aboutWindow := Gui("-MinimizeBox -MaximizeBox", "关于译读")
    aboutWindow.MarginX := 18
    aboutWindow.MarginY := 16
    aboutWindow.BackColor := palette.WindowBackground

    aboutWindow.SetFont("s16 w600 c" . palette.Text, "Microsoft YaHei UI")
    aboutWindow.AddText("xm ym", "译读")
    aboutWindow.SetFont("s9 c" . palette.MutedText, "Microsoft YaHei UI")
    aboutWindow.AddText(
        "xm y+4 w394",
        "Windows 划词翻译与在线朗读工具"
    )

    aboutWindow.SetFont("s10 c" . palette.Text, "Microsoft YaHei UI")
    aboutWindow.AddText("xm y+18 w76", "软件版本")
    aboutWindow.AddText("x+8 yp w300", APP_VERSION)
    aboutWindow.AddText("xm y+12 w76", "软件作者")
    aboutWindow.AddText("x+8 yp w300", "zero-ljz（空心）")
    aboutWindow.AddText("xm y+12 w76", "开源仓库")
    repositoryLink := aboutWindow.AddLink(
        "x+8 yp w300",
        "<a href=`"https://github.com/zero-ljz/yidu`">"
            . "github.com/zero-ljz/yidu</a>"
    )
    aboutWindow.AddText("xm y+12 w76", "官方网站")
    websiteLink := aboutWindow.AddLink(
        "x+8 yp w300",
        "<a href=`"https://yidu.iapp.run`">yidu.iapp.run</a>"
    )
    aboutWindow.AddText("xm y+12 w76", "隐私政策")
    privacyLink := aboutWindow.AddLink(
        "x+8 yp w300",
        "<a href=`"https://yidu.iapp.run/privacy.html`">"
            . "查看隐私政策</a>"
    )
    aboutWindow.AddText("xm y+12 w76", "反馈邮箱")
    emailLink := aboutWindow.AddLink(
        "x+8 yp w300",
        "<a href=`"mailto:hi@iapp.run`">hi@iapp.run</a>"
    )

    closeButton := aboutWindow.AddButton("x334 y+20 w78 h28 Default", "关闭")
    closeButton.OnEvent("Click", CloseAboutDialog.Bind(aboutWindow))
    aboutWindow.OnEvent("Close", CloseAboutDialog)
    aboutWindow.OnEvent("Escape", CloseAboutDialog)
    ApplyWindowTheme(
        aboutWindow,
        repositoryLink,
        websiteLink,
        privacyLink,
        emailLink,
        closeButton
    )

    AboutGui := aboutWindow
    aboutWindow.Show("w430 h308")
    ApplyWindowTransparency(aboutWindow)
    RedrawGuiWindow(aboutWindow)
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

    if IsObject(PrivacyGui)
    {
        try
        {
            WinActivate("ahk_id " . PrivacyGui.Hwnd)
            return
        }

        PrivacyGui := 0
    }

    palette := GetAppearancePalette()
    windowTitle := firstRun ? "开始使用译读" : "在线服务与隐私"
    privacyWindow := Gui("-MinimizeBox -MaximizeBox", windowTitle)
    privacyWindow.MarginX := 20
    privacyWindow.MarginY := 18
    privacyWindow.BackColor := palette.WindowBackground

    privacyWindow.SetFont("s16 w600 c" . palette.Text, "Microsoft YaHei UI")
    privacyWindow.AddText(
        "xm ym",
        firstRun ? "开始使用译读" : "在线服务与隐私"
    )
    privacyWindow.SetFont("s10 c" . palette.Text, "Microsoft YaHei UI")
    privacyWindow.AddText(
        "xm y+16 w500",
        "选择文字后按 " . FormatHotkey(CONFIG.Hotkey) . " 翻译，按 "
            . FormatHotkey(CONFIG.SpeakHotkey)
            . " 朗读；没有选中文字时会打开输入窗口。"
    )
    privacyWindow.AddText(
        "xm y+12 w500",
        "译读只会在你主动按下翻译或朗读快捷键后处理选中的文本。"
    )
    privacyWindow.AddText(
        "xm y+12 w500",
        "在线翻译会将待翻译文本发送给你选择的腾讯、有道或 Google；"
            . "在线朗读会将待朗读文本和音色发送给 Microsoft 在线语音服务。"
    )
    privacyWindow.AddText(
        "xm y+12 w500",
        "文本可能包含个人或敏感信息。译读不保存翻译历史，"
            . "你可以随时在设置的‘翻译与朗读’页撤回同意。"
    )
    privacyWindow.SetFont("s9 c" . palette.MutedText, "Microsoft YaHei UI")
    privacyLink := privacyWindow.AddLink(
        "xm y+12 w500",
        "<a href=`"https://yidu.iapp.run/privacy.html`">查看完整隐私政策</a>"
    )
    statusText := CONFIG.OnlineServicesConsent
        ? "当前状态：在线翻译和在线朗读已启用"
        : "当前状态：在线翻译和在线朗读未启用"
    privacyWindow.AddText("xm y+16 w500", statusText)

    privacyWindow.SetFont("s10 c" . palette.Text, "Microsoft YaHei UI")
    if CONFIG.OnlineServicesConsent
    {
        primaryButton := privacyWindow.AddButton(
            "xm y+20 w100 h30",
            "撤回同意"
        )
        primaryButton.OnEvent(
            "Click",
            SetOnlineServicesConsent.Bind(false, privacyWindow)
        )
        closeButton := privacyWindow.AddButton("x+10 yp w78 h30 Default", "关闭")
        closeButton.OnEvent(
            "Click",
            CloseOnlineServicesPrivacyDialog.Bind(privacyWindow)
        )
        privacyWindow.OnEvent(
            "Close",
            CloseOnlineServicesPrivacyDialog.Bind(privacyWindow)
        )
        privacyWindow.OnEvent(
            "Escape",
            CloseOnlineServicesPrivacyDialog.Bind(privacyWindow)
        )
    }
    else
    {
        primaryButton := privacyWindow.AddButton(
            "xm y+20 w120 h30 Default",
            "同意并启用"
        )
        primaryButton.OnEvent(
            "Click",
            SetOnlineServicesConsent.Bind(true, privacyWindow)
        )
        closeButton := privacyWindow.AddButton("x+10 yp w100 h30", "暂不使用")
        closeButton.OnEvent(
            "Click",
            SetOnlineServicesConsent.Bind(false, privacyWindow)
        )
        privacyWindow.OnEvent(
            "Close",
            SetOnlineServicesConsent.Bind(false, privacyWindow)
        )
        privacyWindow.OnEvent(
            "Escape",
            SetOnlineServicesConsent.Bind(false, privacyWindow)
        )
    }

    ApplyWindowTheme(privacyWindow, privacyLink, primaryButton, closeButton)
    PrivacyGui := privacyWindow
    privacyWindow.Show("w540 h382")
    ApplyWindowTransparency(privacyWindow)
    RedrawGuiWindow(privacyWindow)
}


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
    global ResultGui, ShowResultAtMouse, ResultManualPosition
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

                if DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
                    PositionResultWindowAtMouse()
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
    if !EnsureOnlineServicesConsent()
        return

    try
    {
        sourceText := readSelection ? GetSelectedText() : ""
        OpenTranslationWindow(sourceText)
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

    if IsObject(ActiveInputDialog)
    {
        try WinActivate("ahk_id " . ActiveInputDialog.Gui.Hwnd)
        return
    }

    if !EnsureOnlineServicesConsent()
        return

    try
    {
        sourceText := readSelection ? GetSelectedText() : ""

        if sourceText = ""
        {
            PromptForText("译读 · 朗读", "朗读", "voice")
            return
        }

        if sourceText != ""
            StartEdgeSpeech(sourceText, CONFIG.SpeechVoice)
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
    global CONFIG, SPEECH_VOICES, TRANSLATION_SERVICES, ActiveInputDialog
    global InputDrafts

    state := {
        Confirmed: false,
        Text: "",
        Pinned: false,
        DraftKey: selectorType,
        InitialText: ""
    }

    palette := GetAppearancePalette()
    useIcons := HasInputIconFont()
    pinWidth := useIcons ? 28 : 72
    submitWidth := useIcons && selectorType = "voice" ? 28 : 72
    cancelWidth := useIcons ? 28 : 52
    rightWidth := submitWidth + cancelWidth + 18
    minimumWidth := selectorType = "translation"
        ? 300
        : (selectorType = "voice" ? (useIcons ? 412 : 524) : 360)
    inputWidth := Max(460, minimumWidth)
    ; WS_CLIPCHILDREN keeps background painting outside the controls during live resize.
    inputGui := Gui(
        "+Resize +0x02000000 -MinimizeBox -MaximizeBox +MinSize"
            . minimumWidth . "x200",
        windowTitle
    )
    inputGui.MarginX := 10
    inputGui.MarginY := 10
    inputGui.BackColor := palette.WindowBackground
    inputGui.SetFont("s10 c" . palette.Text, "Microsoft YaHei UI")

    inputEdit := inputGui.AddEdit(
        "xm ym w" . (inputWidth - 20) . " h204 +Multi +WantReturn Background"
            . palette.FieldBackground . " c" . palette.Text
    )
    draft := InputDrafts.Has(selectorType) ? InputDrafts[selectorType] : 0
    inputEdit.Value := IsObject(draft) ? draft.Text : A_Clipboard
    state.InitialText := inputEdit.Value
    pinButton := inputGui.AddButton("xm y+10 w" . pinWidth . " h26", "钉住")
    selectorList := 0
    speedButton := 0
    speedTooltip := 0
    ; CBS_OWNERDRAWFIXED | CBS_HASSTRINGS keeps owner-drawn labels as Unicode.

    if selectorType = "voice"
    {
        voiceLabels := []
        for item in SPEECH_VOICES
            voiceLabels.Push(item.Label)

        selectorList := inputGui.AddDropDownList(
            "x" . (inputWidth - rightWidth - 292) . " yp w220 +0x210", voiceLabels
        )
        speedButton := inputGui.AddButton("x" . (inputWidth - rightWidth - 64) . " yp w56 h26", GetSpeechSpeedLabel())
        speedButton.OnEvent("Click", ShowSpeechSpeedMenu)
        speedTooltip := CreateControlTooltip(inputGui, speedButton, "朗读速度，点击选择；下次朗读生效")
        selectorList.Choose(GetSpeechVoiceIndex(CONFIG.SpeechVoice))
        selectorList.OnEvent("Change", ChangeSpeechVoice)
    }
    else if selectorType = "translation"
    {
        serviceLabels := []

        for item in TRANSLATION_SERVICES
            serviceLabels.Push(item.Label)

        selectorList := inputGui.AddDropDownList(
            "x" . (inputWidth - rightWidth - 68) . " yp w60 +0x210",
            serviceLabels
        )
        selectorList.Choose(GetTranslationServiceIndex(CONFIG.TranslationService))
        selectorList.OnEvent("Change", ChangeTranslationService)
    }

    submitButton := inputGui.AddButton(
        "x" . (inputWidth - rightWidth) . " yp w" . submitWidth . " h26 Default",
        submitLabel
    )
    cancelButton := inputGui.AddButton("x+8 yp w" . cancelWidth . " h26", selectorType = "voice" ? "关闭" : "取消")

    ActiveInputDialog := {
        Gui: inputGui,
        Edit: inputEdit,
        PinButton: pinButton,
        SelectorList: selectorList,
        SpeedButton: speedButton,
        SpeedTooltip: speedTooltip,
        SpeedMenu: 0,
        SubmitButton: submitButton,
        CancelButton: cancelButton,
        IconButtons: Map(),
        State: state
    }

    if useIcons
    {
        InitializeIconButton(inputGui, ActiveInputDialog.IconButtons, pinButton, 0xE718)
        InitializeIconButton(inputGui, ActiveInputDialog.IconButtons, cancelButton, 0xE711)
        if selectorType = "voice"
            InitializeIconButton(inputGui, ActiveInputDialog.IconButtons, submitButton, 0xE767)
    }

    pinButton.OnEvent(
        "Click",
        ToggleInputPinned.Bind(state, inputGui, pinButton)
    )
    submitButton.OnEvent(
        "Click",
        SubmitTextInput.Bind(state, inputEdit, inputGui)
    )
    cancelButton.OnEvent("Click", HandleInputSecondaryButton.Bind(inputGui))
    inputGui.OnEvent("Close", CancelTranslationInput.Bind(inputGui))
    inputGui.OnEvent("Escape", CancelTranslationInput.Bind(inputGui))
    RegisterWindowResize(inputGui)

    themedControls := [inputEdit, pinButton, submitButton, cancelButton]
    if IsObject(speedButton)
        themedControls.Push(speedButton)

    if IsObject(selectorList)
        themedControls.Push(selectorList)

    ApplyWindowTheme(inputGui, themedControls*)

    if IsObject(selectorList)
    {
        ApplyDropDownTheme(selectorList)
        MatchDropDownHeight(pinButton, selectorList)
        CenterControlVertically(pinButton, selectorList)
    }

    if selectorType = "voice"
        UpdateSpeechControls()
    inputGui.Show("w" . inputWidth . " h260")
    ApplyWindowTransparency(inputGui)
    inputEdit.Focus()
    SendMessage(0x00B1, IsObject(draft) ? draft.SelectionStart : 0,
        IsObject(draft) ? draft.SelectionEnd : -1, , "ahk_id " . inputEdit.Hwnd)
    RedrawGuiWindow(inputGui)

    WinWaitClose("ahk_id " . inputGui.Hwnd)
    if IsObject(ActiveInputDialog) && ActiveInputDialog.State = state
        ActiveInputDialog := 0
    return state.Confirmed ? state.Text : ""
}


CreateControlTooltip(guiObject, control, text)
{
    tooltipHwnd := DllCall("CreateWindowExW", "UInt", 8, "Str", "tooltips_class32",
        "Ptr", 0, "UInt", 0x80000003, "Int", 0, "Int", 0, "Int", 0, "Int", 0,
        "Ptr", guiObject.Hwnd, "Ptr", 0, "Ptr", 0, "Ptr", 0, "Ptr")
    if !tooltipHwnd
        return 0

    textBuffer := Buffer(StrPut(text, "UTF-16") * 2)
    StrPut(text, textBuffer, "UTF-16")
    toolInfo := Buffer(A_PtrSize = 8 ? 72 : 48, 0)
    ; TTF_IDISHWND | TTF_SUBCLASS lets the native tooltip follow control hover.
    NumPut("UInt", toolInfo.Size, "UInt", 0x11, toolInfo)
    NumPut("Ptr", guiObject.Hwnd, "UPtr", control.Hwnd, toolInfo, 8)
    NumPut("Ptr", textBuffer.Ptr, toolInfo, 8 + (3 * A_PtrSize) + 16)
    if !DllCall("SendMessageW", "Ptr", tooltipHwnd, "UInt", 0x0432,
        "Ptr", 0, "Ptr", toolInfo.Ptr, "Ptr")
    {
        DllCall("DestroyWindow", "Ptr", tooltipHwnd)
        return 0
    }
    return {Hwnd: tooltipHwnd, TextBuffer: textBuffer}
}


UpdateControlTooltip(guiObject, control, tooltip, text)
{
    if !IsObject(tooltip)
        return
    tooltip.TextBuffer := Buffer(StrPut(text, "UTF-16") * 2)
    StrPut(text, tooltip.TextBuffer, "UTF-16")
    toolInfo := Buffer(A_PtrSize = 8 ? 72 : 48, 0)
    NumPut("UInt", toolInfo.Size, "UInt", 0x11, toolInfo)
    NumPut("Ptr", guiObject.Hwnd, "UPtr", control.Hwnd, toolInfo, 8)
    NumPut("Ptr", tooltip.TextBuffer.Ptr, toolInfo, 8 + (3 * A_PtrSize) + 16)
    DllCall("SendMessageW", "Ptr", tooltip.Hwnd, "UInt", 0x0439,
        "Ptr", 0, "Ptr", toolInfo.Ptr)
}


GetInputIconFontName()
{
    static selectedFont := 0
    if selectedFont = 0
    {
        selectedFont := ""
        for fontName in ["Segoe Fluent Icons", "Segoe MDL2 Assets"]
        {
            if HasInputIconFont(fontName)
            {
                selectedFont := fontName
                break
            }
        }
    }
    return selectedFont
}


HasInputIconFont(fontName := "")
{
    if fontName = ""
        return GetInputIconFontName() != ""
    dc := DllCall("user32\GetDC", "Ptr", 0, "Ptr")
    font := CreateInputIconFont(96, fontName)
    if !dc || !font
    {
        if font
            DllCall("gdi32\DeleteObject", "Ptr", font)
        if dc
            DllCall("user32\ReleaseDC", "Ptr", 0, "Ptr", dc)
        return false
    }
    previousFont := DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font, "Ptr")
    try
    {
        face := Buffer(128, 0)
        DllCall("gdi32\GetTextFaceW", "Ptr", dc, "Int", 64, "Ptr", face.Ptr)
        if StrGet(face, "UTF-16") != fontName
            return false
        glyphs := Chr(0xE718) . Chr(0xE77A) . Chr(0xE768) . Chr(0xE769) . Chr(0xE71A) . Chr(0xE711)
            . Chr(0xE8C8) . Chr(0xE73E) . Chr(0xE767) . Chr(0xE77F)
            . Chr(0xE74D) . Chr(0xE72C) . Chr(0xE70E) . Chr(0xE70D) . Chr(0xE8AB)
        indices := Buffer(StrLen(glyphs) * 2, 0)
        if DllCall("gdi32\GetGlyphIndicesW", "Ptr", dc, "Str", glyphs,
            "Int", StrLen(glyphs), "Ptr", indices.Ptr, "UInt", 1, "UInt") = 0xFFFFFFFF
            return false
        Loop StrLen(glyphs)
            if NumGet(indices, (A_Index - 1) * 2, "UShort") = 0xFFFF
                return false
        return true
    }
    finally
    {
        DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", previousFont)
        DllCall("gdi32\DeleteObject", "Ptr", font)
        DllCall("user32\ReleaseDC", "Ptr", 0, "Ptr", dc)
    }
}


CreateInputIconFont(dpi, fontName := "")
{
    if fontName = ""
        fontName := GetInputIconFontName()
    return DllCall("gdi32\CreateFontW", "Int", -Round(14 * dpi / 96),
        "Int", 0, "Int", 0, "Int", 0, "Int", 400, "UInt", 0, "UInt", 0,
        "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 5, "UInt", 0,
        "Str", fontName, "Ptr")
}


InitializeIconButton(guiObject, buttons, control, glyph)
{
    buttons[control.Hwnd] := {
        Gui: guiObject, Control: control, Glyph: glyph, Hovered: false, Selected: false,
        Tooltip: CreateControlTooltip(guiObject, control, control.Text)
    }
    ; Owner drawing preserves the native caption as the accessible name.
    DllCall(A_PtrSize = 8 ? "user32\SetWindowLongPtrW" : "user32\SetWindowLongW",
        "Ptr", control.Hwnd, "Int", -16, "Ptr", (ControlGetStyle(control) & ~0xF) | 0xB, "Ptr")
    OnMessage(0x0200, HandleIconButtonHover)
    OnMessage(0x02A3, HandleIconButtonHover)
}


GetIconButton(hwnd)
{
    global ActiveInputDialog, ResultIconButtons
    if IsObject(ActiveInputDialog) && ActiveInputDialog.IconButtons.Has(hwnd)
        return ActiveInputDialog.IconButtons[hwnd]
    return ResultIconButtons.Has(hwnd) ? ResultIconButtons[hwnd] : 0
}


UpdateIconButton(control, glyph, selected := false, tooltipText := "")
{
    if !IsObject(control) || !control.HasProp("Hwnd")
        return
    button := GetIconButton(control.Hwnd)
    if !IsObject(button)
        return
    button.Glyph := glyph
    button.Selected := selected
    UpdateControlTooltip(button.Gui, control, button.Tooltip,
        tooltipText != "" ? tooltipText : control.Text)
    DllCall("user32\InvalidateRect", "Ptr", control.Hwnd, "Ptr", 0, "Int", true)
}


HandleIconButtonHover(wParam, lParam, message, hwnd)
{
    button := GetIconButton(hwnd)
    if !IsObject(button)
        return
    hovered := message = 0x0200
    if button.Hovered = hovered
        return
    button.Hovered := hovered
    if hovered
    {
        tracking := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
        NumPut("UInt", tracking.Size, "UInt", 2, "Ptr", hwnd, tracking)
        DllCall("user32\TrackMouseEvent", "Ptr", tracking.Ptr)
    }
    DllCall("user32\InvalidateRect", "Ptr", hwnd, "Ptr", 0, "Int", true)
}


DrawIconButton(lParam)
{
    hwndOffset := A_PtrSize = 8 ? 24 : 20
    controlHwnd := NumGet(lParam, hwndOffset, "Ptr")
    button := GetIconButton(controlHwnd)
    if !IsObject(button)
        return
    dc := NumGet(lParam, hwndOffset + A_PtrSize, "Ptr")
    itemState := NumGet(lParam, 16, "UInt")
    rect := Buffer(16, 0)
    DllCall("RtlMoveMemory", "Ptr", rect.Ptr, "Ptr", lParam + hwndOffset + 2 * A_PtrSize, "UPtr", 16)
    palette := GetAppearancePalette()
    selected := button.Selected
    disabled := itemState & 0x4
    savedDc := DllCall("gdi32\SaveDC", "Ptr", dc, "Int")
    font := 0
    try
    {
        dpi := 96
        try dpi := DllCall("user32\GetDpiForWindow", "Ptr", controlHwnd, "UInt")
        background := DllCall("gdi32\CreateSolidBrush", "UInt", RgbToColorRef(palette.WindowBackground), "Ptr")
        DllCall("user32\FillRect", "Ptr", dc, "Ptr", rect.Ptr, "Ptr", background)
        DllCall("gdi32\DeleteObject", "Ptr", background)
        if !disabled && (selected || button.Hovered || itemState & 1)
        {
            brush := DllCall("gdi32\CreateSolidBrush", "UInt",
                RgbToColorRef(selected || itemState & 1 ? palette.SelectionBackground : palette.FieldBackground), "Ptr")
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", brush)
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", DllCall("gdi32\GetStockObject", "Int", 8, "Ptr")) ; NULL_PEN
            radius := Round(8 * dpi / 96)
            DllCall("gdi32\RoundRect", "Ptr", dc, "Int", 0, "Int", 0,
                "Int", NumGet(rect, 8, "Int"), "Int", NumGet(rect, 12, "Int"), "Int", radius, "Int", radius)
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", DllCall("gdi32\GetStockObject", "Int", 0, "Ptr"))
            DllCall("gdi32\DeleteObject", "Ptr", brush)
        }
        DllCall("gdi32\SetBkMode", "Ptr", dc, "Int", 1)
        DllCall("gdi32\SetTextColor", "Ptr", dc, "UInt",
            RgbToColorRef(disabled ? palette.MutedText : palette.Text))
        font := CreateInputIconFont(dpi)
        DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font)
        DllCall("user32\DrawTextW", "Ptr", dc, "Str", Chr(button.Glyph),
            "Int", -1, "Ptr", rect.Ptr, "UInt", 0x825, "Int")
        if itemState & 0x10 && !(itemState & 0x200)
        {
            inset := Max(2, Round(3 * dpi / 96))
            DllCall("user32\InflateRect", "Ptr", rect.Ptr, "Int", -inset, "Int", -inset)
            DllCall("user32\DrawFocusRect", "Ptr", dc, "Ptr", rect.Ptr)
        }
    }
    finally
    {
        DllCall("gdi32\RestoreDC", "Ptr", dc, "Int", savedDc)
        if font
            DllCall("gdi32\DeleteObject", "Ptr", font)
    }
    return true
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


GetSpeechSpeedLabel()
{
    global CONFIG, SPEECH_SPEEDS
    return SPEECH_SPEEDS[GetSpeechSpeedIndex(CONFIG.SpeechSpeed)].Label
}


BuildSpeechSpeedMenu()
{
    global CONFIG, SPEECH_SPEEDS
    speedMenu := Menu()
    for speed in SPEECH_SPEEDS
    {
        speedMenu.Add(speed.Label, SetSpeechSpeed.Bind(speed.Value))
        if speed.Value = CONFIG.SpeechSpeed
            speedMenu.Check(speed.Label)
    }
    return speedMenu
}


ShowSpeechSpeedMenu(*)
{
    global ActiveInputDialog
    if !IsObject(ActiveInputDialog) || !IsObject(ActiveInputDialog.SpeedButton)
        return

    dialog := ActiveInputDialog
    dialog.SpeedMenu := BuildSpeechSpeedMenu()
    GetPhysicalWindowRect(dialog.SpeedButton.Hwnd, &x, &y, , &height)
    previousMode := A_CoordModeMenu
    CoordMode "Menu", "Screen"
    try dialog.SpeedMenu.Show(x, y + height)
    finally CoordMode "Menu", previousMode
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
    global ActiveInputDialog, SPEECH_SPEEDS, CONFIG

    if IsObject(ActiveInputDialog) && IsObject(ActiveInputDialog.SpeedButton)
    {
        ActiveInputDialog.SpeedButton.Text := GetSpeechSpeedLabel()
        if IsObject(ActiveInputDialog.SpeedMenu)
        {
            for speed in SPEECH_SPEEDS
                if speed.Value = CONFIG.SpeechSpeed
                    ActiveInputDialog.SpeedMenu.Check(speed.Label)
                else
                    ActiveInputDialog.SpeedMenu.Uncheck(speed.Label)
        }
    }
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
    UpdateIconButton(pinButton, state.Pinned ? 0xE77A : 0xE718, state.Pinned)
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
            try StartEdgeSpeech(text, CONFIG.SpeechVoice)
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
                selection := Buffer(8, 0)
                SendMessage(0x00B0, selection.Ptr, selection.Ptr + 4,
                    , "ahk_id " . dialog.Edit.Hwnd)
                InputDrafts[key] := {
                    Text: text,
                    SelectionStart: NumGet(selection, 0, "UInt"),
                    SelectionEnd: NumGet(selection, 4, "UInt")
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
    global ActiveInputDialog, ResultView

    if IsObject(ResultView) && hwnd = ResultView.SourceEdit.Hwnd && wParam = 0x0D
    {
        ; Let the native multiline edit and IME handle ordinary Enter.
        if !GetKeyState("Ctrl") || IsInputComposing(hwnd)
            return
        RetranslateFromWindow()
        return 0
    }

    if !IsObject(ActiveInputDialog)
        return

    if hwnd != ActiveInputDialog.Edit.Hwnd || wParam != 0x0D
        return

    if GetKeyState("Shift")
    {
        newline := "`r`n"
        SendMessage(
            0x00C2,
            true,
            StrPtr(newline),
            ,
            "ahk_id " . hwnd
        )
    }
    else
    {
        SubmitTextInput(
            ActiveInputDialog.State,
            ActiveInputDialog.Edit,
            ActiveInputDialog.Gui
        )
    }

    return 0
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


HandleWindowBackgroundDrag(wParam, lParam, message, hwnd)
{
    global ResultGui, ActiveInputDialog

    isResultBackground := IsObject(ResultGui)
        && hwnd = ResultGui.Hwnd

    isInputBackground := IsObject(ActiveInputDialog)
        && hwnd = ActiveInputDialog.Gui.Hwnd

    if !isResultBackground && !isInputBackground
        return

    PostMessage(
        0x00A1,
        2,
        0,
        ,
        "ahk_id " . hwnd
    )

    return 0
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
    global CONFIG

    if CONFIG.ColorTheme = "system"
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

    if !WinActive("ahk_id " . hwnd)
        CloseTextInput(ActiveInputDialog.Gui, true)
}


CloseInactiveResultWindow(hwnd)
{
    global ResultGui, ResultPinned

    if !IsObject(ResultGui) || ResultGui.Hwnd != hwnd || ResultPinned
        return

    activeHwnd := WinExist("A")
    if activeHwnd = hwnd
        return
    ; An owned popup, such as a selector list, is still part of this window.
    if activeHwnd && DllCall("user32\GetAncestor", "Ptr", activeHwnd, "UInt", 3, "Ptr") = hwnd
        return

    HideResultWindow()
}


RegisterWindowResize(guiObject)
{
    guiObject.ResizeStartHeight := 0
    guiObject.LastLayout := 0
    guiObject.OnEvent("Size", HandleWindowSize)
    OnMessage(0x0214, HandleInteractiveResize) ; WM_SIZING
    OnMessage(0x0113, HandleInteractiveResize) ; WM_TIMER
    OnMessage(0x0232, HandleInteractiveResize) ; WM_EXITSIZEMOVE
}


HandleWindowSize(guiObject, *)
{
    if !guiObject.ResizeStartHeight
        ApplyWindowResize(guiObject)
}


ApplyWindowResize(guiObject)
{
    global ResultGui
    if DllCall("user32\IsIconic", "Ptr", guiObject.Hwnd)
        return

    ; Queued Size events can still describe intermediate sizes after the mouse is released.
    guiObject.GetClientPos(, , &width, &height)
    maximized := DllCall("user32\IsZoomed", "Ptr", guiObject.Hwnd) != 0
    last := guiObject.LastLayout
    if !guiObject.ResizeStartHeight && last && last.Width = width && last.Height = height && last.Maximized = maximized
        return

    if guiObject != ResultGui
        ResizeInputWindow(guiObject, width, height)
    else if guiObject.ResizeStartHeight
        ResizeResultWindow(guiObject, maximized, width, height)
    else
        FitTranslationWindow()
    if guiObject.ResizeStartHeight
    {
        ; Windows can copy clipped pixels when moving a control. Invalidate its entire
        ; face so the owner-drawn glyph or dropdown arrow is painted at its new position.
        for control in guiObject
        {
            if control.Type != "Edit" && control.Visible
                DllCall("user32\InvalidateRect", "Ptr", control.Hwnd, "Ptr", 0, "Int", false)
        }
        DllCall("user32\RedrawWindow", "Ptr", guiObject.Hwnd, "Ptr", 0, "Ptr", 0,
            "UInt", 0x0180) ; RDW_ALLCHILDREN | RDW_UPDATENOW
    }
    else
    {
        ; Content fitting may have changed the translation window's height.
        guiObject.GetClientPos(, , &width, &height)
    }
    guiObject.LastLayout := {Width: width, Height: height, Maximized: maximized}
}


HandleInteractiveResize(wParam, lParam, message, hwnd)
{
    global ResultGui, ResultView
    static resizeTimerId := 0x5944535A
    static resizeInterval := 150
    if message = 0x0113 && wParam != resizeTimerId
        return
    window := GuiFromHwnd(hwnd)
    if !window || !window.HasOwnProp("ResizeStartHeight")
        return

    if message = 0x0214 && !window.ResizeStartHeight
    {
        window.GetClientPos(, , , &height)
        window.ResizeStartHeight := height
        window.NextResizePaint := DllCall("kernel32\GetTickCount64", "Int64") + resizeInterval
        DllCall("user32\SetTimer", "Ptr", hwnd, "UPtr", resizeTimerId, "UInt", resizeInterval, "Ptr", 0, "UPtr")
        return
    }
    if !window.ResizeStartHeight
        return

    if message != 0x0232
    {
        ; Continuous sizing messages can delay WM_TIMER. Either message can draw the next frame.
        now := DllCall("kernel32\GetTickCount64", "Int64")
        if now >= window.NextResizePaint
        {
            window.NextResizePaint := now + resizeInterval
            ApplyWindowResize(window)
        }
        return
    }
    DllCall("user32\KillTimer", "Ptr", hwnd, "UPtr", resizeTimerId)
    window.GetClientPos(, , , &height)
    if window = ResultGui && height != window.ResizeStartHeight && !DllCall("user32\IsZoomed", "Ptr", hwnd)
        ResultView.ManualHeight := height
    window.ResizeStartHeight := 0
    window.LastLayout := 0
    ApplyWindowResize(window)
    RedrawGuiWindow(window)
}


ResizeInputWindow(guiObject, width, height)
{
    global ActiveInputDialog
    dialog := ActiveInputDialog
    if !IsObject(dialog) || dialog.Gui != guiObject
        return

    dialog.Edit.Move(10, 10, Max(200, width - 20), Max(100, height - 56))
    dialog.PinButton.Move(10, height - 36)
    dialog.SubmitButton.GetPos(, , &submitWidth)
    dialog.CancelButton.GetPos(, , &cancelWidth)
    submitX := width - 18 - submitWidth - cancelWidth

    if IsObject(dialog.SelectorList)
    {
        dialog.SelectorList.GetPos(, , &selectorWidth)
        selectorRight := submitX - (IsObject(dialog.SpeedButton) ? 72 : 8)
        dialog.SelectorList.Move(selectorRight - selectorWidth)
        CenterControlVertically(dialog.PinButton, dialog.SelectorList)
    }

    if IsObject(dialog.SpeedButton)
        dialog.SpeedButton.Move(submitX - 64, height - 36)

    dialog.SubmitButton.Move(submitX, height - 36)
    dialog.CancelButton.Move(width - 10 - cancelWidth, height - 36)
}


CenterControlVertically(referenceControl, targetControl)
{
    referenceControl.GetPos(, &referenceY, , &referenceHeight)
    targetControl.GetPos(, , , &targetHeight)
    targetY := referenceY + Round((referenceHeight - targetHeight) / 2)
    targetControl.Move(, targetY)
}


MatchDropDownHeight(referenceControl, dropDownControl)
{
    static MAX_VISIBLE_ITEMS := 8
    static CB_SETITEMHEIGHT := 0x0153
    static CB_GETITEMHEIGHT := 0x0154
    static CB_GETCOUNT := 0x0146
    static CB_SETMINVISIBLE := 0x1701

    GetPhysicalWindowRect(referenceControl.Hwnd, , , , &referenceHeight)
    GetPhysicalWindowRect(dropDownControl.Hwnd, , , , &dropDownHeight)
    selectionHeight := SendMessage(
        CB_GETITEMHEIGHT,
        -1,
        ,
        ,
        "ahk_id " . dropDownControl.Hwnd
    )
    borderHeight := Max(0, dropDownHeight - selectionHeight)
    targetSelectionHeight := Max(1, referenceHeight - borderHeight)

    SendMessage(
        CB_SETITEMHEIGHT,
        -1,
        targetSelectionHeight,
        ,
        "ahk_id " . dropDownControl.Hwnd
    )

    ; Item 0 sets every list row for a CBS_OWNERDRAWFIXED combo box.
    dpi := DllCall("user32\GetDpiForWindow", "Ptr", dropDownControl.Hwnd, "UInt")
    SendMessage(
        CB_SETITEMHEIGHT,
        0,
        Max(targetSelectionHeight, Round(28 * dpi / 96)),
        ,
        "ahk_id " . dropDownControl.Hwnd
    )

    itemCount := SendMessage(
        CB_GETCOUNT,
        ,
        ,
        ,
        "ahk_id " . dropDownControl.Hwnd
    )

    if itemCount > 0
    {
        SendMessage(
            CB_SETMINVISIBLE,
            Min(MAX_VISIBLE_ITEMS, itemCount),
            ,
            ,
            "ahk_id " . dropDownControl.Hwnd
        )
        FitDropDownPopupWidth(dropDownControl, itemCount, dpi)
    }
}


FitDropDownPopupWidth(control, itemCount, dpi)
{
    dc := DllCall("user32\GetDC", "Ptr", control.Hwnd, "Ptr")
    if !dc
        return
    font := SendMessage(0x0031, , , , "ahk_id " . control.Hwnd)
    oldFont := font ? DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font, "Ptr") : 0
    try
    {
        GetPhysicalWindowRect(control.Hwnd, , , &width)
        size := Buffer(8, 0)
        Loop itemCount
        {
            text := GetDropDownItemText(control.Hwnd, A_Index - 1)
            if DllCall("gdi32\GetTextExtentPoint32W", "Ptr", dc, "Str", text, "Int", StrLen(text), "Ptr", size)
                width := Max(width, NumGet(size, 0, "Int") + Round(32 * dpi / 96))
        }
        SendMessage(0x0160, width, , , "ahk_id " . control.Hwnd) ; CB_SETDROPPEDWIDTH
    }
    finally
    {
        if oldFont
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldFont)
        DllCall("user32\ReleaseDC", "Ptr", control.Hwnd, "Ptr", dc)
    }
}


DrawDropDownItem(wParam, lParam, message, hwnd)
{
    static ODT_COMBOBOX := 3
    static ODS_SELECTED := 0x0001
    static CB_GETCURSEL := 0x0147
    static WM_GETFONT := 0x0031
    static DT_VCENTER_SINGLELINE_END_ELLIPSIS_NOPREFIX := 0x8824

    if NumGet(lParam, 0, "UInt") = 4
    {
        if DrawSettingsPageButton(lParam)
            return true
        return DrawIconButton(lParam)
    }
    if NumGet(lParam, 0, "UInt") != ODT_COMBOBOX
        return

    itemId := NumGet(lParam, 8, "UInt")
    itemState := NumGet(lParam, 16, "UInt")
    hwndOffset := A_PtrSize = 8 ? 24 : 20
    rectOffset := hwndOffset + (2 * A_PtrSize)
    controlHwnd := NumGet(lParam, hwndOffset, "Ptr")
    deviceContext := NumGet(lParam, hwndOffset + A_PtrSize, "Ptr")
    if itemState & 0x1000 ; ODS_COMBOBOXEDIT: repaint the whole closed field, including its arrow.
    {
        DllCall("user32\InvalidateRect", "Ptr", controlHwnd, "Ptr", 0, "Int", false)
        return true
    }

    if itemId = 0xFFFFFFFF
    {
        itemId := SendMessage(
            CB_GETCURSEL,
            ,
            ,
            ,
            "ahk_id " . controlHwnd
        )
    }

    itemText := GetDropDownItemText(controlHwnd, itemId)
    palette := GetAppearancePalette()
    backgroundColor := itemState & ODS_SELECTED
        ? palette.SelectionBackground
        : palette.FieldBackground
    rect := Buffer(16, 0)

    Loop 4
        NumPut(
            "Int",
            NumGet(lParam, rectOffset + ((A_Index - 1) * 4), "Int"),
            rect,
            (A_Index - 1) * 4
        )

    brush := DllCall(
        "gdi32\CreateSolidBrush",
        "UInt", RgbToColorRef(backgroundColor),
        "Ptr"
    )
    DllCall("user32\FillRect", "Ptr", deviceContext, "Ptr", rect.Ptr, "Ptr", brush)
    DllCall("gdi32\DeleteObject", "Ptr", brush)

    dpi := 96
    try dpi := DllCall("user32\GetDpiForWindow", "Ptr", controlHwnd, "UInt")
    textPadding := DllCall("MulDiv", "Int", 8, "Int", dpi, "Int", 96, "Int")
    NumPut("Int", NumGet(rect, 0, "Int") + textPadding, rect, 0)

    oldBackgroundMode := DllCall(
        "gdi32\SetBkMode",
        "Ptr", deviceContext,
        "Int", 1,
        "Int"
    )
    oldTextColor := DllCall(
        "gdi32\SetTextColor",
        "Ptr", deviceContext,
        "UInt", RgbToColorRef(palette.Text),
        "UInt"
    )
    font := SendMessage(WM_GETFONT, , , , "ahk_id " . controlHwnd)
    oldFont := font
        ? DllCall("gdi32\SelectObject", "Ptr", deviceContext, "Ptr", font, "Ptr")
        : 0

    DllCall(
        "user32\DrawTextW",
        "Ptr", deviceContext,
        "Str", itemText,
        "Int", -1,
        "Ptr", rect.Ptr,
        "UInt", DT_VCENTER_SINGLELINE_END_ELLIPSIS_NOPREFIX,
        "Int"
    )

    if oldFont
        DllCall("gdi32\SelectObject", "Ptr", deviceContext, "Ptr", oldFont)

    DllCall("gdi32\SetTextColor", "Ptr", deviceContext, "UInt", oldTextColor)
    DllCall("gdi32\SetBkMode", "Ptr", deviceContext, "Int", oldBackgroundMode)
    return true
}


GetDropDownItemText(controlHwnd, itemId)
{
    static CB_ERR := -1
    static CB_GETLBTEXT := 0x0148
    static CB_GETLBTEXTLEN := 0x0149

    if itemId = CB_ERR || itemId = 0xFFFFFFFF
        return ""

    textLength := SendMessage(
        CB_GETLBTEXTLEN,
        itemId,
        ,
        ,
        "ahk_id " . controlHwnd
    )

    if textLength < 0
        return ""

    textBuffer := Buffer((textLength + 1) * 2, 0)
    SendMessage(
        CB_GETLBTEXT,
        itemId,
        textBuffer.Ptr,
        ,
        "ahk_id " . controlHwnd
    )
    return StrGet(textBuffer, "UTF-16")
}


RgbToColorRef(rgbHex)
{
    rgb := ("0x" . rgbHex) + 0
    return ((rgb & 0x0000FF) << 16)
        | (rgb & 0x00FF00)
        | ((rgb & 0xFF0000) >> 16)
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
    chunks := SplitTranslationText(sourceText)
    TranslationBusy := true
    ActiveTranslationRequest := {
        Chunks: chunks,
        ChunkIndex: 0,
        Results: [],
        TargetLanguage: targetLanguage,
        SourceLanguage: sourceLanguage,
        Service: service = "" ? CONFIG.TranslationService : service,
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
            CONFIG.RequestTimeoutMs
        )
    }

    request.Open(requestOptions.Method, requestOptions.Url, true)
    request.SetRequestHeader("Content-Type", requestOptions.ContentType)
    request.SetRequestHeader("User-Agent", CONFIG.UserAgent)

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

    if A_TickCount - requestState.StartedAt >= CONFIG.RequestTimeoutMs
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

        if retryable && RetryCurrentTranslationChunk()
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
            ContentType: "application/json",
            Referer: "",
            Body: ""
        }
    }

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
        ContentType: "application/json",
        Referer: CONFIG.Referer,
        Body: ""
    }
}


ParseTranslationResponse(request, service)
{
    status := request.Status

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


SplitTranslationText(text, maximumEncodedLength := 6000)
{
    chunks := []
    remaining := text

    while remaining != ""
    {
        if StrLen(UrlEncode(remaining)) <= maximumEncodedLength
        {
            chunks.Push(remaining)
            break
        }

        low := 1
        high := StrLen(remaining)
        maximumCharacters := 1

        while low <= high
        {
            middle := Floor((low + high) / 2)
            candidate := SubStr(remaining, 1, middle)

            if StrLen(UrlEncode(candidate)) <= maximumEncodedLength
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
    global ResultGui, ResultEdit, ResultPinButton, ResultSpeakButton
    global ResultStopButton, ResultCopyButton, ResultCloseButton
    global ShowResultAtMouse, ResultView

    isNewWindow := !IsObject(ResultGui)
    wasVisible := !isNewWindow
        && DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)

    if isNewWindow
        CreateResultWindow()

    ; Keep the previous result area steady while a replacement request is running.
    if pending && ResultEdit.Value != "" && !ResultView.PendingResultHeight
    {
        ResultEdit.GetPos(, , , &resultHeight)
        ResultView.PendingResultHeight := Min(resultHeight, ResultView.ResultMaxHeight)
    }
    else if !pending
        ResultView.PendingResultHeight := 0
    ResultView.ResultEditable := !pending && editable
    ResultEdit.Value := translatedText
    ResultEdit.Opt(ResultView.ResultEditable ? "-ReadOnly" : "+ReadOnly")
    RestoreCopyButtonFeedback()
    UpdateSpeechControls()
    FitTranslationWindow()

    if isNewWindow
    {
        ResultGui.Show()
        ApplyWindowTransparency(ResultGui)
    }
    else
    {
        try
        {
            if WinGetMinMax("ahk_id " . ResultGui.Hwnd) = -1
                WinRestore("ahk_id " . ResultGui.Hwnd)
        }

        ResultGui.Show()
    }

    if ShowResultAtMouse && !wasVisible
        PositionResultWindowAtMouse()

    if !wasVisible
        WinActivate("ahk_id " . ResultGui.Hwnd)
    RedrawGuiWindow(ResultGui)
}


PositionResultWindowAtMouse()
{
    global ResultGui, ResultPinned

    if !IsObject(ResultGui) || ResultPinned
        return

    try
    {
        if WinGetMinMax("ahk_id " . ResultGui.Hwnd) != 0
            WinRestore("ahk_id " . ResultGui.Hwnd)

        cursorPoint := Buffer(8, 0)

        if !DllCall("GetCursorPos", "Ptr", cursorPoint.Ptr)
            return

        mouseX := NumGet(cursorPoint, 0, "Int")
        mouseY := NumGet(cursorPoint, 4, "Int")
        GetPhysicalWindowRect(
            ResultGui.Hwnd,
            ,
            ,
            &windowWidth,
            &windowHeight
        )

        monitor := GetMonitorAtPoint(mouseX, mouseY)
        MonitorGetWorkArea(
            monitor,
            &workLeft,
            &workTop,
            &workRight,
            &workBottom
        )

        gap := 12
        targetX := mouseX + gap
        targetY := mouseY + gap

        if targetX + windowWidth > workRight
            targetX := mouseX - windowWidth - gap

        if targetY + windowHeight > workBottom
            targetY := mouseY - windowHeight - gap

        maxX := workRight - windowWidth
        maxY := workBottom - windowHeight
        targetX := maxX < workLeft
            ? workLeft
            : Min(Max(targetX, workLeft), maxX)
        targetY := maxY < workTop
            ? workTop
            : Min(Max(targetY, workTop), maxY)

        MoveWindowPhysical(
            ResultGui.Hwnd,
            targetX,
            targetY
        )
    }
}


GetPhysicalWindowRect(
    hwnd,
    &x := 0,
    &y := 0,
    &width := 0,
    &height := 0
)
{
    rect := Buffer(16, 0)

    if !DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rect.Ptr)
        throw OSError()

    left := NumGet(rect, 0, "Int")
    top := NumGet(rect, 4, "Int")
    right := NumGet(rect, 8, "Int")
    bottom := NumGet(rect, 12, "Int")

    x := left
    y := top
    width := right - left
    height := bottom - top
}


MoveWindowPhysical(hwnd, x, y)
{
    static SWP_NOSIZE_NOZORDER_NOACTIVATE := 0x0015

    if !DllCall(
        "SetWindowPos",
        "Ptr", hwnd,
        "Ptr", 0,
        "Int", Round(x),
        "Int", Round(y),
        "Int", 0,
        "Int", 0,
        "UInt", SWP_NOSIZE_NOZORDER_NOACTIVATE
    )
    {
        throw OSError()
    }
}


GetMonitorAtPoint(x, y)
{
    monitorCount := MonitorGetCount()

    Loop monitorCount
    {
        MonitorGet(
            A_Index,
            &monitorLeft,
            &monitorTop,
            &monitorRight,
            &monitorBottom
        )

        if x >= monitorLeft
            && x < monitorRight
            && y >= monitorTop
            && y < monitorBottom
        {
            return A_Index
        }
    }

    return MonitorGetPrimary()
}


ShowTranslationError(message)
{
    ShowTranslationResult("翻译失败：`r`n" . message, false, false)
}


CreateResultWindow()
{
    global ResultGui, ResultEdit, ResultPinButton, ResultSpeakButton
    global ResultStopButton, ResultCopyButton, ResultCloseButton
    global ResultIconButtons, ResultPinned, ResultView
    global CONFIG, TRANSLATION_LANGUAGES, TRANSLATION_SERVICES

    palette := GetAppearancePalette()
    layout := GetTranslationLayout()
    ResultGui := Gui(
        "+Resize +0x02000000 +MinSize440x" . (layout.SourceOnlySpace + 64), ; WS_CLIPCHILDREN
        "译读 · 翻译"
    )
    ResultGui.MarginX := 10
    ResultGui.MarginY := 10
    ResultGui.BackColor := palette.WindowBackground
    ResultGui.SetFont("s10 c" . palette.Text, "Microsoft YaHei UI")

    sourceLabels := ["自动检测"]
    targetLabels := ["自动中英互译"]
    for language in TRANSLATION_LANGUAGES
    {
        sourceLabels.Push(language.Label)
        targetLabels.Push(language.Label)
    }
    serviceLabels := []
    for item in TRANSLATION_SERVICES
        serviceLabels.Push(item.Label)

    ResultView := {
        Expanded: true,
        AutoSizing: false,
        ManualHeight: 0,
        Initialized: false,
        SourceMinHeight: 64,
        SourceMaxHeight: 220,
        ResultMinHeight: 64,
        ResultMaxHeight: 360,
        PendingResultHeight: 0,
        ResultEditable: false,
        SourceList: ResultGui.AddDropDownList("x10 y10 w88 +0x210", sourceLabels),
        SwapButton: ResultGui.AddButton("x122 y10 w28 h26", "交换语言"),
        TargetList: ResultGui.AddDropDownList("x162 y10 w112 +0x210", targetLabels),
        ServiceList: ResultGui.AddDropDownList("x406 y10 w64 +0x210", serviceLabels),
        SourceHeading: ResultGui.AddText("x10 y46 w32 h26 +0x200", "原文"),
        ToggleButton: ResultGui.AddButton("x208 y46 w64 h26", "收起原文"),
        SourceSpeakButton: ResultGui.AddButton("x44 y46 w80 h26", "朗读原文"),
        ClearButton: ResultGui.AddButton("x310 y46 w44 h26", "清空"),
        PasteButton: ResultGui.AddButton("x362 y46 w44 h26", "粘贴"),
        TranslateButton: ResultGui.AddButton("x414 y46 w56 h26 Default", "翻译"),
        SourceEdit: ResultGui.AddEdit("x10 y" . layout.SourceY . " w460 h64 +Multi +WantReturn Background"
            . palette.FieldBackground . " c" . palette.Text),
        ResultLabel: ResultGui.AddText("x10 y150 w32 h26 +0x200 Hidden", "译文")
    }
    ResultView.SourceList.Choose(1)
    ResultView.TargetList.Choose(1)
    ResultView.SourceTooltip := CreateControlTooltip(ResultGui, ResultView.SourceList, "源语言")
    ResultView.TargetTooltip := CreateControlTooltip(ResultGui, ResultView.TargetList, "目标语言")
    ResultView.ServiceTooltip := CreateControlTooltip(ResultGui, ResultView.ServiceList, "翻译服务，点击切换")
    ResultView.ServiceList.Choose(GetTranslationServiceIndex(CONFIG.TranslationService))
    ResultEdit := ResultGui.AddEdit(
        "x10 y178 w460 h64 +Multi +WantReturn +ReadOnly Hidden Background"
            . palette.FieldBackground . " c" . palette.Text
    )
    useIcons := HasInputIconFont()
    ResultIconButtons := Map()
    ResultSpeakButton := ResultGui.AddButton("x44 y150 w" . (useIcons ? 28 : 80) . " h26 Hidden", "朗读译文")
    ResultCopyButton := ResultGui.AddButton("x398 y150 w" . (useIcons ? 28 : 72) . " h26 Hidden", "复制结果")
    ResultPinButton := ResultGui.AddButton("x10 y254 w" . (useIcons ? 28 : 72) . " h26", "钉住")
    ResultStopButton := ResultGui.AddButton("x78 y150 w" . (useIcons ? 28 : 48) . " h26 Hidden", "停止")
    ResultCloseButton := ResultGui.AddButton("x418 y254 w" . (useIcons ? 28 : 52) . " h26", "关闭")
    ResultSpeakButton.Enabled := false
    ResultCopyButton.Enabled := false
    ResultView.SourceEdit.OnEvent("Change", HandleTranslationTextChange)
    ResultEdit.OnEvent("Change", HandleTranslationTextChange)
    if useIcons
    {
        InitializeIconButton(ResultGui, ResultIconButtons, ResultView.SwapButton, 0xE8AB)
        for control in [ResultView.ToggleButton, ResultView.SourceSpeakButton,
            ResultView.ClearButton, ResultView.PasteButton, ResultView.TranslateButton]
            control.Move(, , 28)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultView.ToggleButton, 0xE70E)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultView.SourceSpeakButton, 0xE767)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultView.PasteButton, 0xE77F)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultView.ClearButton, 0xE74D)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultView.TranslateButton, 0xE72C)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultPinButton, 0xE718)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultStopButton, 0xE71A)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultSpeakButton, 0xE767)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultCopyButton, 0xE8C8)
        InitializeIconButton(ResultGui, ResultIconButtons, ResultCloseButton, 0xE711)
    }
    else
    {
        ResultView.SwapButton.Text := "⇄"
        ResultView.SwapTooltip := CreateControlTooltip(ResultGui, ResultView.SwapButton, "交换语言")
        ResultView.TranslateTooltip := CreateControlTooltip(ResultGui, ResultView.TranslateButton, "翻译（Ctrl+Enter）")
    }
    UpdateTranslationButton(false)
    if ResultPinned
    {
        WinSetAlwaysOnTop(true, "ahk_id " . ResultGui.Hwnd)
        ResultPinButton.Text := "取消钉住"
        UpdateIconButton(ResultPinButton, 0xE77A, true)
    }

    ResultPinButton.OnEvent("Click", ToggleResultPinned)
    ResultView.ToggleButton.OnEvent("Click", ToggleTranslationSource)
    ResultView.PasteButton.OnEvent("Click", PasteTranslationSource)
    ResultView.ClearButton.OnEvent("Click", ClearTranslationSource)
    ResultView.TranslateButton.OnEvent("Click", HandleTranslationButton)
    ResultView.SourceSpeakButton.OnEvent("Click", SpeakCurrentSource)
    ResultView.SwapButton.OnEvent("Click", SwapTranslationLanguages)
    for selector in [ResultView.SourceList, ResultView.TargetList, ResultView.ServiceList]
        selector.OnEvent("Change", ChangeTranslationOptions)
    ResultSpeakButton.OnEvent("Click", SpeakCurrentTranslation)
    ResultStopButton.OnEvent("Click", StopSpeech)
    ResultCopyButton.OnEvent("Click", CopyCurrentTranslation)
    ResultCloseButton.OnEvent("Click", HideResultWindow)
    ResultGui.OnEvent("Close", HideResultWindow)
    ResultGui.OnEvent("Escape", HideResultWindow)
    RegisterWindowResize(ResultGui)
    ApplyAppearanceToExistingWindow(ResultGui)
    ThemeTranslationSelectors()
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


OpenTranslationWindow(sourceText := "")
{
    global ResultGui, ResultView, ResultEdit, CONFIG, ShowResultAtMouse, ResultPinned

    isNewWindow := !IsObject(ResultGui)
    if isNewWindow
        CreateResultWindow()

    if sourceText != ""
    {
        CancelTranslationRequest()
        ResultView.SourceEdit.Value := sourceText
        ResultView.ResultEditable := false
        ResultEdit.Opt("+ReadOnly")
        ResultEdit.Value := ""
        SetTranslationSourceExpanded(false)
    }
    else if isNewWindow
        ResultView.SourceEdit.Value := A_Clipboard

    ResultView.ServiceList.Choose(GetTranslationServiceIndex(CONFIG.TranslationService))
    wasVisible := DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
    UpdateSpeechControls()
    FitTranslationWindow()
    if DllCall("user32\IsIconic", "Ptr", ResultGui.Hwnd)
        WinRestore("ahk_id " . ResultGui.Hwnd)
    ResultGui.Show(sourceText = "" && !ResultPinned ? "Center" : "")
    ApplyWindowTransparency(ResultGui)
    if sourceText != "" && !wasVisible && ShowResultAtMouse
        PositionResultWindowAtMouse()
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
    global ResultGui, ResultView, ResultEdit, ResultPinButton, ResultStopButton
    global ResultSpeakButton, ResultCopyButton, ResultCloseButton
    ResultView.Expanded := expanded
    ResultView.SourceEdit.Visible := expanded
    ResultView.ToggleButton.Text := expanded ? "收起原文" : "展开原文"
    UpdateIconButton(ResultView.ToggleButton, expanded ? 0xE70E : 0xE70D)
    FitTranslationWindow()
}


PasteTranslationSource(*)
{
    global ResultView
    ClearTranslationSource()
    ResultView.SourceEdit.Value := A_Clipboard
    UpdateSpeechControls()
    SendMessage(0x00B1, 0, -1, , "ahk_id " . ResultView.SourceEdit.Hwnd)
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
    ResultEdit.Opt("+ReadOnly")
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


MeasureTranslationEditHeight(edit, width, minimum, maximum)
{
    ; Native line counts include wrapping, explicit newlines and long unbroken words.
    edit.Move(, , width)
    lineCount := Max(1, SendMessage(0x00BA, , , , "ahk_id " . edit.Hwnd))
    dpi := DllCall("user32\GetDpiForWindow", "Ptr", edit.Hwnd, "UInt")
    dc := DllCall("user32\GetDC", "Ptr", edit.Hwnd, "Ptr")
    if !dc
        return minimum
    font := SendMessage(0x0031, , , , "ahk_id " . edit.Hwnd)
    oldFont := font ? DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font, "Ptr") : 0
    try
    {
        metrics := Buffer(60, 0)
        if !DllCall("gdi32\GetTextMetricsW", "Ptr", dc, "Ptr", metrics.Ptr)
            return minimum
        textHeight := Ceil(lineCount * NumGet(metrics, 0, "Int") * 96 / Max(96, dpi)) + 12
        return Min(maximum, Max(minimum, textHeight))
    }
    finally
    {
        if oldFont
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", oldFont)
        DllCall("user32\ReleaseDC", "Ptr", edit.Hwnd, "Ptr", dc)
    }
}


UpdateTranslationResultVisibility()
{
    global ResultView, ResultEdit, ResultSpeakButton, ResultCopyButton
    visible := ResultView.ResultEditable || ResultEdit.Value != ""
    for control in [ResultView.ResultLabel, ResultEdit, ResultSpeakButton, ResultCopyButton]
        if control.Visible != visible
            control.Visible := visible
    return visible
}


UpdateTranslationStopButton()
{
    global ResultView, ResultSpeakButton, ResultStopButton, SpeechBusy, SpeechSession
    if !IsObject(ResultView) || !IsObject(ResultStopButton)
        return

    origin := SpeechBusy && IsObject(SpeechSession) ? SpeechSession.Origin : ""
    anchor := origin = "source" ? ResultView.SourceSpeakButton
        : (origin = "translation" ? ResultSpeakButton : 0)
    visible := IsObject(anchor) && anchor.Visible
    if visible
    {
        anchor.GetPos(&x, &y, &width)
        ResultStopButton.Move(x + width + 6, y)
    }
    ResultStopButton.Enabled := visible
    if ResultStopButton.Visible != visible
        ResultStopButton.Visible := visible
}


GetTranslationPaneHeights(width)
{
    global ResultView, ResultEdit
    return {
        Source: MeasureTranslationEditHeight(ResultView.SourceEdit, width - 20,
            ResultView.SourceMinHeight, ResultView.SourceMaxHeight),
        Result: Max(ResultView.PendingResultHeight, MeasureTranslationEditHeight(ResultEdit, width - 20,
            ResultView.ResultMinHeight, ResultView.ResultMaxHeight))
    }
}


GetTranslationLayout()
{
    toolbarY := 46
    toolbarHeight := 26
    toolbarGap := 2
    paneGap := 12
    footerSpace := 46
    sourceY := toolbarY + toolbarHeight + toolbarGap
    resultOffset := toolbarHeight + toolbarGap
    collapsedToolbarY := toolbarY + toolbarHeight + paneGap
    return {
        SourceY: sourceY,
        PaneGap: paneGap,
        ResultOffset: resultOffset,
        CollapsedToolbarY: collapsedToolbarY,
        SourceOnlySpace: sourceY + footerSpace,
        ExpandedResultSpace: sourceY + paneGap + resultOffset + footerSpace,
        CollapsedResultSpace: collapsedToolbarY + resultOffset + footerSpace,
        EmptyCollapsedHeight: toolbarY + toolbarHeight + footerSpace
    }
}


FitTranslationWindow(*)
{
    global ResultGui, ResultView
    if !IsObject(ResultGui) || !IsObject(ResultView) || ResultView.AutoSizing || ResultGui.ResizeStartHeight
        return
    SetTimer(FitTranslationWindow, 0)
    ResultView.AutoSizing := true
    try
    {
        hasResult := UpdateTranslationResultVisibility()
        ResultGui.GetClientPos(, , &width, &height)
        if DllCall("user32\IsZoomed", "Ptr", ResultGui.Hwnd)
        {
            ResizeResultWindow(ResultGui, 1, width, height)
            return
        }
        width := ResultView.Initialized ? Max(440, width) : 480
        layout := GetTranslationLayout()
        if hasResult
        {
            fixedSpace := ResultView.Expanded ? layout.ExpandedResultSpace : layout.CollapsedResultSpace
            minimum := fixedSpace + ResultView.ResultMinHeight
                + (ResultView.Expanded ? ResultView.SourceMinHeight : 0)
            maximum := fixedSpace + ResultView.ResultMaxHeight
                + (ResultView.Expanded ? ResultView.SourceMaxHeight : 0)
        }
        else
        {
            fixedSpace := ResultView.Expanded ? layout.SourceOnlySpace : layout.EmptyCollapsedHeight
            minimum := fixedSpace + (ResultView.Expanded ? ResultView.SourceMinHeight : 0)
            maximum := fixedSpace + (ResultView.Expanded ? ResultView.SourceMaxHeight : 0)
        }

        ; Limit the entire window to the current monitor's usable height as well.
        monitor := DllCall("user32\MonitorFromWindow", "Ptr", ResultGui.Hwnd, "UInt", 2, "Ptr")
        monitorInfo := Buffer(40, 0)
        NumPut("UInt", 40, monitorInfo)
        if DllCall("user32\GetMonitorInfoW", "Ptr", monitor, "Ptr", monitorInfo.Ptr)
        {
            dpi := DllCall("user32\GetDpiForWindow", "Ptr", ResultGui.Hwnd, "UInt")
            GetPhysicalWindowRect(ResultGui.Hwnd, , , , &outerHeight)
            workHeight := NumGet(monitorInfo, 32, "Int") - NumGet(monitorInfo, 24, "Int")
            frameHeight := Max(0, outerHeight - Round(height * dpi / 96))
            maximum := Min(maximum, Max(minimum, Floor((workHeight - frameHeight - 20) * 96 / Max(96, dpi))))
        }
        if ResultView.ManualHeight
            desired := Max(minimum, ResultView.ManualHeight)
        else
        {
            paneHeights := GetTranslationPaneHeights(width)
            desired := fixedSpace + (hasResult ? paneHeights.Result : 0)
                + (ResultView.Expanded ? paneHeights.Source : 0)
            desired := Min(maximum, Max(minimum, desired))
        }
        ResultGui.Opt("+MinSize440x" . minimum)
        visible := DllCall("IsWindowVisible", "Ptr", ResultGui.Hwnd)
        if height != desired || !ResultView.Initialized
        {
            ResultGui.Show((visible ? "NA " : "Hide ") . "w" . width . " h" . desired)
        }
        ResultGui.GetClientPos(, , &width, &height)
        ResultView.Initialized := true
        ResizeResultWindow(ResultGui, 0, width, height)
        if visible
        {
            GetPhysicalWindowRect(ResultGui.Hwnd, &windowX, &windowY, , &outerHeight)
            workTop := NumGet(monitorInfo, 24, "Int")
            workBottom := NumGet(monitorInfo, 32, "Int")
            if workBottom > workTop
            {
                targetY := Min(Max(windowY, workTop), Max(workTop, workBottom - outerHeight))
                if targetY != windowY
                    MoveWindowPhysical(ResultGui.Hwnd, windowX, targetY)
            }
        }
    }
    finally ResultView.AutoSizing := false
}


UpdateTranslationButton(busy)
{
    global ResultGui, ResultView
    if !IsObject(ResultView)
        return
    if !busy
        ResultView.PendingResultHeight := 0
    control := ResultView.TranslateButton
    control.Enabled := true
    control.Text := busy ? "取消翻译" : "翻译"
    tooltipText := busy ? "取消翻译" : "翻译（Ctrl+Enter）"
    UpdateIconButton(control, busy ? 0xE71A : 0xE72C, false, tooltipText)
    if ResultView.HasProp("TranslateTooltip")
        UpdateControlTooltip(ResultGui, control, ResultView.TranslateTooltip, tooltipText)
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


ThemeTranslationSelectors()
{
    global ResultView
    if !IsObject(ResultView)
        return
    for selector in [ResultView.SourceList, ResultView.TargetList, ResultView.ServiceList]
    {
        ApplyDropDownTheme(selector)
        MatchDropDownHeight(ResultView.TranslateButton, selector)
        CenterControlVertically(ResultView.SwapButton, selector)
    }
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
        ResultEdit.Opt("+ReadOnly")
        ResultSpeakButton.Enabled := false
        ResultCopyButton.Enabled := false
    }
    if IsObject(ResultGui)
        ResultGui.Hide()
}


CopyCurrentTranslation(*)
{
    global ResultGui, ResultEdit, ResultCopyButton

    if IsObject(ResultEdit)
    {
        A_Clipboard := ResultEdit.Value
        ResultCopyButton.Text := "已复制"
        UpdateIconButton(ResultCopyButton, 0xE73E)
        SetTimer(RestoreCopyButtonFeedback, -900)
        RedrawGuiWindow(ResultGui)
    }
}


RestoreCopyButtonFeedback()
{
    global ResultGui, ResultCopyButton

    if !IsObject(ResultCopyButton)
        return

    ResultCopyButton.Text := "复制结果"
    UpdateIconButton(ResultCopyButton, 0xE8C8)

    if IsObject(ResultGui)
        RedrawGuiWindow(ResultGui)
}


ToggleResultPinned(*)
{
    global ResultGui, ResultPinButton, ResultPinned

    if !IsObject(ResultGui)
        return

    ResultPinned := !ResultPinned
    WinSetAlwaysOnTop(ResultPinned, "ahk_id " . ResultGui.Hwnd)
    ResultPinButton.Text := ResultPinned ? "取消钉住" : "钉住"
    UpdateIconButton(ResultPinButton, ResultPinned ? 0xE77A : 0xE718, ResultPinned)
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

    chunks := SplitSpeechText(text)
    if chunks.Length = 0
        return

    if !EnsureSpeechWorker()
    {
        TrayTip("无法启动系统语音工作进程。", "译读朗读", 2)
        return
    }

    uniqueId := DllCall("GetCurrentProcessId", "UInt") . "_" . A_TickCount
    SpeechSession := {
        Chunks: chunks,
        Voice: voice,
        Origin: origin,
        Rate: SPEECH_SPEEDS[GetSpeechSpeedIndex(CONFIG.SpeechSpeed)].Rate,
        BasePath: A_Temp . "\YiDuTTS_" . uniqueId,
        NextIndex: 1,
        PendingChunk: 0,
        ReadyChunk: 0,
        PlayingChunk: 0,
        Paused: false
    }
    SpeechBusy := true
    UpdateSpeechControls()
    QueueNextSpeechChunk()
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
                mode := MciGetMode(SpeechMciAlias)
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
                QueueNextSpeechChunk()
            }
            else
            {
                StartReadySpeechChunk()
                QueueNextSpeechChunk()
            }
        }
        catch Error as err
        {
            StopSpeech()
            TrayTip("无法" . (paused ? "暂停" : "继续") . "朗读：" . err.Message, "译读朗读", 2)
        }
    }
    finally Critical(previousCritical)
}


SplitSpeechText(text)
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
        if RegExMatch(chunk, "\S")
            chunks.Push(chunk)
        start += length
    }

    return chunks
}


QueueNextSpeechChunk()
{
    global SpeechSession, SpeechAudioPath, SpeechErrorPath, SpeechDonePath
    global SpeechWorkerRequestPath, SpeechSynthesisPending, SpeechStartedAt

    if !IsObject(SpeechSession) || SpeechSession.Paused || SpeechSynthesisPending
        || IsObject(SpeechSession.ReadyChunk)
        || SpeechSession.NextIndex > SpeechSession.Chunks.Length
        return

    index := SpeechSession.NextIndex
    chunkPath := SpeechSession.BasePath . "_" . index
    SpeechAudioPath := chunkPath . ".mp3"
    SpeechErrorPath := chunkPath . ".error"
    SpeechDonePath := chunkPath . ".done"
    SpeechSession.PendingChunk := {AudioPath: SpeechAudioPath}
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

    SpeechSession.NextIndex += 1
    SpeechSynthesisPending := true
    SpeechStartedAt := A_TickCount
    SetTimer(CheckSpeechSynthesis, 50)
}


CheckSpeechSynthesis()
{
    global SpeechAudioPath, SpeechErrorPath, SpeechDonePath
    global SpeechStartedAt, SpeechTimeoutMs
    global SpeechSynthesisPending, SpeechWorkerProcessId
    global SpeechSession

    Critical

    if !SpeechSynthesisPending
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
    SpeechSynthesisPending := false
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

        SpeechSession.ReadyChunk := SpeechSession.PendingChunk
        SpeechSession.PendingChunk := 0
        SpeechAudioPath := ""
        StartReadySpeechChunk()
    }
    catch Error as err
    {
        StopSpeech()
        TrayTip("无法播放语音：" . err.Message, "译读朗读", 2)
    }
}


StartReadySpeechChunk()
{
    global SpeechSession

    if !IsObject(SpeechSession) || SpeechSession.Paused || IsObject(SpeechSession.PlayingChunk)
        || !IsObject(SpeechSession.ReadyChunk)
        return

    SpeechSession.PlayingChunk := SpeechSession.ReadyChunk
    SpeechSession.ReadyChunk := 0
    PlaySpeechAudio(SpeechSession.PlayingChunk.AudioPath)
    QueueNextSpeechChunk()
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

    result := MciSend("play " . SpeechMciAlias)

    if result
    {
        MciSend("close " . SpeechMciAlias)
        SpeechMciAlias := ""
        throw Error(GetMciErrorMessage(result))
    }

    SetTimer(CheckSpeechPlayback, 50)
}


CheckSpeechPlayback()
{
    global SpeechMciAlias, SpeechSession, SpeechSynthesisPending

    Critical

    if IsObject(SpeechSession) && SpeechSession.Paused
        return

    if SpeechMciAlias = ""
    {
        SetTimer(CheckSpeechPlayback, 0)
        return
    }

    mode := MciGetMode(SpeechMciAlias)

    if mode = "playing" || mode = "seeking" || mode = "paused"
        return

    SetTimer(CheckSpeechPlayback, 0)
    MciSend("close " . SpeechMciAlias)
    SpeechMciAlias := ""
    if IsObject(SpeechSession) && IsObject(SpeechSession.PlayingChunk)
    {
        try FileDelete(SpeechSession.PlayingChunk.AudioPath)
        SpeechSession.PlayingChunk := 0
    }

    try StartReadySpeechChunk()
    catch Error as err
    {
        StopSpeech()
        TrayTip("无法播放语音：" . err.Message, "译读朗读", 2)
        return
    }

    if IsObject(SpeechSession) && !IsObject(SpeechSession.PlayingChunk)
        && !SpeechSynthesisPending && !IsObject(SpeechSession.ReadyChunk)
        StopSpeech()
}


StopSpeech(*)
{
    global SpeechAudioPath, SpeechErrorPath, SpeechDonePath
    global SpeechBusy, SpeechStartedAt, SpeechMciAlias
    global SpeechTimeoutMs, SpeechSynthesisPending
    global SpeechSession

    previousCritical := A_IsCritical
    Critical
    try
    {
        SetTimer(CheckSpeechSynthesis, 0)
        SetTimer(CheckSpeechPlayback, 0)

        if SpeechSynthesisPending
            StopSpeechWorker()

        if SpeechMciAlias != ""
        {
            MciSend("stop " . SpeechMciAlias)
            MciSend("close " . SpeechMciAlias)
            SpeechMciAlias := ""
        }

        if SpeechAudioPath != "" && FileExist(SpeechAudioPath)
            try FileDelete(SpeechAudioPath)

        if SpeechErrorPath != "" && FileExist(SpeechErrorPath)
            try FileDelete(SpeechErrorPath)

        if SpeechDonePath != "" && FileExist(SpeechDonePath)
            try FileDelete(SpeechDonePath)

        if IsObject(SpeechSession)
        {
            for chunk in [SpeechSession.PlayingChunk, SpeechSession.ReadyChunk]
            {
                if IsObject(chunk) && FileExist(chunk.AudioPath)
                    try FileDelete(chunk.AudioPath)
            }
        }
        SpeechSession := 0

        SpeechAudioPath := ""
        SpeechErrorPath := ""
        SpeechDonePath := ""
        SpeechBusy := false
        UpdateSpeechControls()
        SpeechStartedAt := 0
        SpeechTimeoutMs := 60000
        SpeechSynthesisPending := false
    }
    finally Critical(previousCritical)
}


CleanupSpeech(*)
{
    StopSpeech()
    StopSpeechWorker()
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


MciGetMode(alias)
{
    resultBuffer := Buffer(64 * 2, 0)
    result := DllCall(
        "winmm\mciSendStringW",
        "Str", "status " . alias . " mode",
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
        '{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},' +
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

function Invoke-EdgeTtsChunk([string]$chunk, [IO.Stream]$audioStream) {
    $chunkStart = $audioStream.Position
    $audioBytesBefore = $script:audioBytes

    for ($attempt = 1; $attempt -le 2; $attempt++) {
        try {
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
                        if ($responseText.Contains('Path:turn.end')) { break receiveLoop }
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
        Invoke-EdgeTtsChunk $text $audioStream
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
            [IO.File]::WriteAllText(
                $donePath,
                '1',
                [Text.UTF8Encoding]::new($false))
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


GetAppearancePalette()
{
    if GetEffectiveColorTheme() = "light"
    {
        return {
            WindowBackground: "F5F7FA",
            FieldBackground: "FFFFFF",
            SelectionBackground: "DCEAF7",
            Text: "202124",
            MutedText: "5F6B73",
            ControlTheme: "Explorer",
            DarkTitleBar: false
        }
    }

    return {
        WindowBackground: "171A1F",
        FieldBackground: "20242B",
        SelectionBackground: "365B79",
        Text: "F1F3F5",
        MutedText: "A7ADB7",
        ControlTheme: "DarkMode_Explorer",
        DarkTitleBar: true
    }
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


ApplyWindowTheme(guiObject, controls*)
{
    palette := GetAppearancePalette()
    darkModeEnabled := palette.DarkTitleBar
    enabled := Buffer(4, 0)
    NumPut("Int", darkModeEnabled ? 1 : 0, enabled)

    SetPreferredAppColorMode(darkModeEnabled)
    AllowDarkModeForWindow(guiObject.Hwnd, darkModeEnabled)
    OnMessage(0x004E, HandleThemeCustomDraw)

    try
    {
        result := DllCall(
            "dwmapi\DwmSetWindowAttribute",
            "Ptr", guiObject.Hwnd,
            "Int", 20,
            "Ptr", enabled.Ptr,
            "Int", enabled.Size,
            "Int"
        )

        if result != 0
        {
            DllCall(
                "dwmapi\DwmSetWindowAttribute",
                "Ptr", guiObject.Hwnd,
                "Int", 19,
                "Ptr", enabled.Ptr,
                "Int", enabled.Size,
                "Int"
            )
        }
    }

    for control in controls
    {
        AllowDarkModeForWindow(control.Hwnd, darkModeEnabled)

        try DllCall(
            "uxtheme\SetWindowTheme",
            "Ptr", control.Hwnd,
            "Str", palette.ControlTheme,
            "Ptr", 0
        )
    }
    ; Refresh cached non-client colors when previewing a theme on an open window.
    DllCall("user32\SetWindowPos", "Ptr", guiObject.Hwnd, "Ptr", 0,
        "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x37)
}


ApplyWindowTransparency(guiObject)
{
    global CONFIG, SettingsDialog

    enabled := IsObject(SettingsDialog)
        ? SettingsDialog.Transparency.Value
        : CONFIG.WindowTransparency

    try WinSetTransparent(
        enabled ? 235 : "Off",
        "ahk_id " . guiObject.Hwnd
    )
}


ApplyAppearanceToOpenWindows()
{
    global ResultGui, AboutGui, PrivacyGui, ActiveInputDialog
    global SettingsDialog

    if IsObject(SettingsDialog)
        ApplySettingsAppearance(SettingsDialog)

    if IsObject(ResultGui)
    {
        ApplyAppearanceToExistingWindow(ResultGui)
        ThemeTranslationSelectors()
    }

    if IsObject(AboutGui)
        ApplyAppearanceToExistingWindow(AboutGui)

    if IsObject(PrivacyGui)
        ApplyAppearanceToExistingWindow(PrivacyGui)

    if IsObject(ActiveInputDialog) && IsObject(ActiveInputDialog.Gui)
    {
        ApplyAppearanceToExistingWindow(ActiveInputDialog.Gui)

        if IsObject(ActiveInputDialog.SelectorList)
        {
            control := ActiveInputDialog.SelectorList
            ApplyDropDownTheme(control)
            MatchDropDownHeight(ActiveInputDialog.PinButton, control)
            CenterControlVertically(ActiveInputDialog.PinButton, control)
        }
        RedrawGuiWindow(ActiveInputDialog.Gui)
    }
}


SetPreferredAppColorMode(darkModeEnabled)
{
    setMode := GetUxThemeFunction(135)
    if !setMode
        return false
    ; Since Windows 10 1903 this export takes PreferredAppMode, not a Boolean.
    mode := VerCompare(A_OSVersion, "10.0.18362") >= 0
        ? (darkModeEnabled ? 2 : 3) ; ForceDark / ForceLight follows the app preview.
        : (darkModeEnabled ? 1 : 0)
    try
    {
        DllCall(setMode, "Int", mode, "Int")
        flushThemes := GetUxThemeFunction(136)
        if flushThemes
            DllCall(flushThemes)
        return true
    }
    return false
}


AllowDarkModeForWindow(hwnd, enabled)
{
    allowDarkMode := GetUxThemeFunction(133)
    if allowDarkMode
        try return DllCall(allowDarkMode, "Ptr", hwnd, "Int", enabled ? 1 : 0, "UChar")
    return false
}


GetUxThemeFunction(ordinal)
{
    ; DllCall cannot resolve "#133" as an ordinal export. Pass the function address.
    static module := DllCall("kernel32\LoadLibraryW", "Str", "uxtheme.dll", "Ptr")
    return module ? DllCall("kernel32\GetProcAddress", "Ptr", module, "Ptr", ordinal, "Ptr") : 0
}


HandleThemeCustomDraw(wParam, lParam, message, hwnd)
{
    if !lParam || NumGet(lParam, 2 * A_PtrSize, "Int") != -12 ; NM_CUSTOMDRAW
        return
    controlHwnd := NumGet(lParam, 0, "Ptr")
    try control := GuiCtrlFromHwnd(controlHwnd)
    catch
        return
    if !IsObject(control) || control.Type != "CheckBox"
        return
    palette := GetAppearancePalette()
    if !palette.DarkTitleBar
        return
    stageOffset := A_PtrSize = 8 ? 24 : 12
    if NumGet(lParam, stageOffset, "UInt") != 1 ; CDDS_PREPAINT
        return
    DrawDarkCheckbox(control, lParam, palette)
    return 4 ; CDRF_SKIPDEFAULT: native checkbox state and keyboard behavior remain intact.
}


DrawDarkCheckbox(control, customDraw, palette)
{
    dcOffset := A_PtrSize = 8 ? 32 : 16
    dc := NumGet(customDraw, dcOffset, "Ptr")
    rect := Buffer(16, 0)
    DllCall("RtlMoveMemory", "Ptr", rect, "Ptr", customDraw + dcOffset + A_PtrSize, "UPtr", 16)
    savedDc := DllCall("gdi32\SaveDC", "Ptr", dc, "Int")
    theme := 0
    try
    {
        brush := DllCall("gdi32\CreateSolidBrush", "UInt", RgbToColorRef(palette.WindowBackground), "Ptr")
        DllCall("user32\FillRect", "Ptr", dc, "Ptr", rect, "Ptr", brush)
        DllCall("gdi32\DeleteObject", "Ptr", brush)
        dpi := DllCall("user32\GetDpiForWindow", "Ptr", control.Hwnd, "UInt")
        size := Round(13 * dpi / 96)
        top := NumGet(rect, 4, "Int") + Floor((NumGet(rect, 12, "Int") - NumGet(rect, 4, "Int") - size) / 2)
        box := Buffer(16, 0)
        left := NumGet(rect, 0, "Int")
        NumPut("Int", left, "Int", top, "Int", left + size, "Int", top + size, box)
        itemState := NumGet(customDraw, dcOffset + A_PtrSize + 16 + A_PtrSize, "UInt")
        disabled := !control.Enabled
        state := (control.Value = -1 ? 8 : (control.Value ? 4 : 0))
            + (disabled ? 4 : (itemState & 1 ? 3 : (itemState & 0x40 ? 2 : 1)))
        theme := DllCall("uxtheme\OpenThemeData", "Ptr", control.Hwnd, "Str", "Button", "Ptr")
        drawn := theme && DllCall("uxtheme\DrawThemeBackground", "Ptr", theme, "Ptr", dc,
            "Int", 3, "Int", state, "Ptr", box, "Ptr", 0, "Int") = 0
        if !drawn
            DllCall("user32\DrawFrameControl", "Ptr", dc, "Ptr", box, "UInt", 4,
                "UInt", (control.Value ? 0x400 : 0) | (disabled ? 0x100 : 0))
        NumPut("Int", left + size + Round(6 * dpi / 96), rect, 0)
        font := SendMessage(0x0031, , , , "ahk_id " . control.Hwnd)
        if font
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font)
        DllCall("gdi32\SetBkMode", "Ptr", dc, "Int", 1)
        DllCall("gdi32\SetTextColor", "Ptr", dc, "UInt", RgbToColorRef(disabled ? palette.MutedText : palette.Text))
        DllCall("user32\DrawTextW", "Ptr", dc, "Str", control.Text, "Int", -1,
            "Ptr", rect, "UInt", 0x8824)
        if itemState & 0x10 && !(SendMessage(0x0129, , , , "ahk_id " . control.Hwnd) & 1)
            DllCall("user32\DrawFocusRect", "Ptr", dc, "Ptr", rect)
    }
    finally
    {
        DllCall("gdi32\RestoreDC", "Ptr", dc, "Int", savedDc)
        if theme
            DllCall("uxtheme\CloseThemeData", "Ptr", theme)
    }
}


ApplyDropDownTheme(dropDownControl)
{
    static subclass := CallbackCreate(DropDownWindowProc, , 6)
    ; Keep the native combo for keyboard access and popup selection; paint a borderless field.
    DllCall("comctl32\SetWindowSubclass", "Ptr", dropDownControl.Hwnd,
        "Ptr", subclass, "UPtr", 1, "UPtr", subclass)
    palette := GetAppearancePalette()
    darkModeEnabled := palette.DarkTitleBar
    comboBoxInfo := Buffer(A_PtrSize = 8 ? 64 : 52, 0)
    NumPut("UInt", comboBoxInfo.Size, comboBoxInfo, 0)

    AllowDarkModeForWindow(dropDownControl.Hwnd, darkModeEnabled)

    try DllCall(
        "uxtheme\SetWindowTheme",
        "Ptr", dropDownControl.Hwnd,
        "Str", darkModeEnabled ? "DarkMode_CFD" : "Explorer",
        "Ptr", 0
    )

    if !DllCall(
        "user32\GetComboBoxInfo",
        "Ptr", dropDownControl.Hwnd,
        "Ptr", comboBoxInfo.Ptr,
        "Int"
    )
    {
        return
    }

    childOffset := A_PtrSize = 8 ? 48 : 44

    Loop 2
    {
        childHwnd := NumGet(
            comboBoxInfo,
            childOffset + ((A_Index - 1) * A_PtrSize),
            "Ptr"
        )

        if !childHwnd
            continue

        AllowDarkModeForWindow(childHwnd, darkModeEnabled)

        try DllCall(
            "uxtheme\SetWindowTheme",
            "Ptr", childHwnd,
            "Str", palette.ControlTheme,
            "Ptr", 0
        )
    }
}


DropDownWindowProc(hwnd, message, wParam, lParam, subclassId, referenceData)
{
    if message = 0x0082 ; WM_NCDESTROY
    {
        DllCall("user32\RemovePropW", "Ptr", hwnd, "Str", "YiDu.DropDownHover")
        DllCall("comctl32\RemoveWindowSubclass", "Ptr", hwnd,
            "Ptr", referenceData, "UPtr", subclassId)
    }
    else if message = 0x000F ; WM_PAINT
    {
        paint := Buffer(A_PtrSize = 8 ? 72 : 64, 0)
        dc := DllCall("user32\BeginPaint", "Ptr", hwnd, "Ptr", paint, "Ptr")
        try DrawDropDownField(hwnd, dc)
        finally DllCall("user32\EndPaint", "Ptr", hwnd, "Ptr", paint)
        return 0
    }
    else if message = 0x0318 ; WM_PRINTCLIENT
    {
        DrawDropDownField(hwnd, wParam)
        return 0
    }
    else if message = 0x0014 ; WM_ERASEBKGND
        return 1
    else if message = 0x0200 && !DllCall("user32\GetPropW", "Ptr", hwnd, "Str", "YiDu.DropDownHover", "Ptr")
    {
        DllCall("user32\SetPropW", "Ptr", hwnd, "Str", "YiDu.DropDownHover", "Ptr", 1)
        tracking := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
        NumPut("UInt", tracking.Size, "UInt", 2, "Ptr", hwnd, tracking)
        DllCall("user32\TrackMouseEvent", "Ptr", tracking)
        DllCall("user32\InvalidateRect", "Ptr", hwnd, "Ptr", 0, "Int", false)
    }
    else if message = 0x02A3 ; WM_MOUSELEAVE
    {
        DllCall("user32\RemovePropW", "Ptr", hwnd, "Str", "YiDu.DropDownHover")
        DllCall("user32\InvalidateRect", "Ptr", hwnd, "Ptr", 0, "Int", false)
    }
    result := DllCall("comctl32\DefSubclassProc", "Ptr", hwnd, "UInt", message,
        "UPtr", wParam, "Ptr", lParam, "Ptr")
    if message = 0x0007 || message = 0x0008 || message = 0x000A || message = 0x014E
        DllCall("user32\InvalidateRect", "Ptr", hwnd, "Ptr", 0, "Int", false)
    return result
}


DrawDropDownField(hwnd, dc)
{
    if !dc
        return
    palette := GetAppearancePalette()
    dpi := DllCall("user32\GetDpiForWindow", "Ptr", hwnd, "UInt")
    enabled := DllCall("user32\IsWindowEnabled", "Ptr", hwnd)
    focused := DllCall("user32\GetFocus", "Ptr") = hwnd
    opened := DllCall("user32\SendMessageW", "Ptr", hwnd, "UInt", 0x0157, "Ptr", 0, "Ptr", 0)
    hovered := DllCall("user32\GetPropW", "Ptr", hwnd, "Str", "YiDu.DropDownHover", "Ptr")
    rect := Buffer(16, 0)
    DllCall("user32\GetClientRect", "Ptr", hwnd, "Ptr", rect)
    width := NumGet(rect, 8, "Int"), height := NumGet(rect, 12, "Int")
    savedDc := DllCall("gdi32\SaveDC", "Ptr", dc, "Int")
    background := !enabled ? palette.WindowBackground
        : (focused || opened || hovered ? palette.SelectionBackground : palette.FieldBackground)
    brush := DllCall("gdi32\CreateSolidBrush", "UInt", RgbToColorRef(background), "Ptr")
    pen := 0
    try
    {
        DllCall("user32\FillRect", "Ptr", dc, "Ptr", rect, "Ptr", brush)
        NumPut("Int", Round(8 * dpi / 96), rect, 0)
        NumPut("Int", width - Round(22 * dpi / 96), rect, 8)
        font := DllCall("user32\SendMessageW", "Ptr", hwnd, "UInt", 0x0031, "Ptr", 0, "Ptr", 0, "Ptr")
        if font
            DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", font)
        DllCall("gdi32\SetBkMode", "Ptr", dc, "Int", 1)
        DllCall("gdi32\SetTextColor", "Ptr", dc, "UInt", RgbToColorRef(enabled ? palette.Text : palette.MutedText))
        itemId := DllCall("user32\SendMessageW", "Ptr", hwnd, "UInt", 0x0147, "Ptr", 0, "Ptr", 0, "Int")
        DllCall("user32\DrawTextW", "Ptr", dc, "Str", GetDropDownItemText(hwnd, itemId),
            "Int", -1, "Ptr", rect, "UInt", 0x8824)
        pen := DllCall("gdi32\CreatePen", "Int", 0, "Int", Max(1, Round(dpi / 96)),
            "UInt", RgbToColorRef(palette.MutedText), "Ptr")
        DllCall("gdi32\SelectObject", "Ptr", dc, "Ptr", pen)
        centerX := width - Round(12 * dpi / 96), centerY := Floor(height / 2)
        span := Round(3 * dpi / 96)
        DllCall("gdi32\MoveToEx", "Ptr", dc, "Int", centerX - span, "Int", centerY - 1, "Ptr", 0)
        DllCall("gdi32\LineTo", "Ptr", dc, "Int", centerX, "Int", centerY + span - 1)
        DllCall("gdi32\LineTo", "Ptr", dc, "Int", centerX + span, "Int", centerY - 1)
    }
    finally
    {
        DllCall("gdi32\RestoreDC", "Ptr", dc, "Int", savedDc)
        DllCall("gdi32\DeleteObject", "Ptr", brush)
        if pen
            DllCall("gdi32\DeleteObject", "Ptr", pen)
    }
}


ApplyAppearanceToExistingWindow(guiObject, redraw := true)
{
    palette := GetAppearancePalette()
    controls := []

    try
    {
        for control in guiObject
            controls.Push(control)
    }

    guiObject.BackColor := palette.WindowBackground

    for control in controls
    {
        try control.SetFont("c" . palette.Text)

        try
        {
            if control.Type = "Edit"
            {
                control.Opt(
                    "Background" . palette.FieldBackground
                        . " c" . palette.Text
                )
            }
        }
    }

    ApplyWindowTheme(guiObject, controls*)
    ApplyWindowTransparency(guiObject)
    if redraw
        RedrawGuiWindow(guiObject)
}


RedrawGuiWindow(guiObject)
{
    static RDW_INVALIDATE := 0x0001
    static RDW_ERASE := 0x0004
    static RDW_ALLCHILDREN := 0x0080
    static RDW_UPDATENOW := 0x0100
    static RDW_FRAME := 0x0400

    try DllCall(
        "RedrawWindow",
        "Ptr", guiObject.Hwnd,
        "Ptr", 0,
        "Ptr", 0,
        "UInt", RDW_INVALIDATE
            | RDW_ERASE
            | RDW_ALLCHILDREN
            | RDW_UPDATENOW
            | RDW_FRAME
    )
}


ResizeResultWindow(guiObject, minMax, width, height)
{
    global ResultView, ResultEdit, ResultPinButton, ResultSpeakButton, ResultCopyButton, ResultCloseButton

    ; Keep the language controls together and the service selector at the right edge.
    nextX := 10
    for control in [ResultView.SourceList, ResultView.SwapButton, ResultView.TargetList]
    {
        control.GetPos(, , &controlWidth)
        control.Move(nextX, 10)
        nextX += controlWidth + 12
    }
    ResultView.ServiceList.GetPos(, , &selectorWidth)
    ResultView.ServiceList.Move(width - 10 - selectorWidth, 10)
    ResultView.ToggleButton.GetPos(, , &toggleWidth)
    ResultView.ToggleButton.Move(Floor((width - toggleWidth) / 2), 46)
    nextX := width - 10
    for control in [ResultView.TranslateButton, ResultView.PasteButton, ResultView.ClearButton]
    {
        control.GetPos(, , &controlWidth)
        nextX -= controlWidth
        control.Move(nextX, 46)
        nextX -= 8
    }
    fillHeight := minMax = 1 || ResultView.ManualHeight
        || (guiObject.ResizeStartHeight && height != guiObject.ResizeStartHeight)
    hasResult := UpdateTranslationResultVisibility()
    layout := GetTranslationLayout()
    if fillHeight
        sourceHeight := Max(ResultView.SourceMinHeight,
            hasResult ? Floor((height - layout.ExpandedResultSpace) / 2) : height - layout.SourceOnlySpace)
    else
    {
        paneHeights := GetTranslationPaneHeights(width)
        sourceHeight := Min(paneHeights.Source,
            Max(ResultView.SourceMinHeight, hasResult ? height - layout.ExpandedResultSpace - ResultView.ResultMinHeight
                : height - layout.SourceOnlySpace))
    }
    ResultView.SourceEdit.Move(10, layout.SourceY, width - 20, sourceHeight)
    labelY := ResultView.Expanded ? layout.SourceY + sourceHeight + layout.PaneGap : layout.CollapsedToolbarY
    if hasResult
    {
        ResultView.ResultLabel.Move(10, labelY)
        ResultSpeakButton.Move(44, labelY)
        ResultCopyButton.GetPos(, , &copyWidth)
        ResultCopyButton.Move(width - 10 - copyWidth, labelY)
        resultY := labelY + layout.ResultOffset
        resultHeight := Max(ResultView.ResultMinHeight, height - 46 - resultY)
        if !fillHeight
            resultHeight := Min(ResultView.ResultMaxHeight, resultHeight)
        ResultEdit.Move(10, resultY, width - 20, resultHeight)
    }
    ResultPinButton.Move(10, height - 36)
    nextX := width - 10
    ResultCloseButton.GetPos(, , &controlWidth)
    ResultCloseButton.Move(nextX - controlWidth, height - 36)
    UpdateTranslationStopButton()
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
