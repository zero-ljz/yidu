; Shortcut capture and transactional rebinding shared by the settings window.
SetConfiguredHotkeysEnabled(enabled)
{
    global CONFIG

    state := enabled ? "On" : "Off"
    for binding in APP_HOTKEYS
        Hotkey(CONFIG.%binding.Key%, binding.Action, state)
}


StartHotkeyRecording(dialog, field, *)
{
    StopHotkeyRecording(dialog)
    SetSettingsMessage(dialog, "")
    dialog.Recording := field
    dialog.Candidate := ""
    dialog.MainKeyDown := false
    dialog.Modifiers := Map()
    for key in ["LCtrl", "RCtrl", "LAlt", "RAlt", "LShift", "RShift", "LWin", "RWin"]
    {
        if GetKeyState(key, "P")
            dialog.Modifiers[GetKeyVK(key)] := HotkeyModifierForVK(GetKeyVK(key))
    }
    dialog.%field . "Button"%.Text := "请按下组合键…"
    hook := InputHook("T15")
    hook.KeyOpt("{All}", "NS")
    hook.OnKeyDown := RecordHotkeyKeyDown.Bind(dialog)
    hook.OnKeyUp := RecordHotkeyKeyUp.Bind(dialog)
    hook.OnEnd := FinishHotkeyRecording.Bind(dialog)
    dialog.Hook := hook
    hook.Start()
    if field = "ScreenText"
        MonitorRecordingMouseButtons(true)
}


StopHotkeyRecording(dialog)
{
    field := dialog.Recording
    dialog.Recording := ""
    if field = "ScreenText"
    {
        MonitorRecordingMouseButtons(false)
        if DllCall("GetCapture", "Ptr") = dialog.Gui.View
            DllCall("ReleaseCapture")
    }
    if IsObject(dialog.Hook)
    {
        hook := dialog.Hook
        dialog.Hook := 0
        hook.Stop()
    }
    if field != ""
    {
        hotkeyText := FormatHotkey(dialog.%field . "Hotkey"%)
        dialog.%field . "Button"%.Text := hotkeyText = "" ? "点击录入" : hotkeyText
    }
}


FinishHotkeyRecording(dialog, hook)
{
    if dialog.Hook = hook
        StopHotkeyRecording(dialog)
}

MonitorRecordingMouseButtons(enabled)
{
    ; Handle down, up and double-click before Sciter acts on the click or drags the window.
    loop 9 ; WM_LBUTTONDOWN through WM_MBUTTONDBLCLK
        OnMessage(0x200 + A_Index, RecordHotkeyMouseButton, enabled ? -1 : 0)
}

RecordHotkeyMouseButton(wParam, lParam, msg, hwnd)
{
    dialog := SettingsDialog
    if !IsObject(dialog) || dialog.Recording != "ScreenText" || hwnd != dialog.Gui.View
        return
    switch msg {
        case 0x201, 0x202, 0x203: vk := 0x01 ; VK_LBUTTON
        case 0x204, 0x205, 0x206: vk := 0x02 ; VK_RBUTTON
        case 0x207, 0x208, 0x209: vk := 0x04 ; VK_MBUTTON
    }
    if msg = 0x202 || msg = 0x205 || msg = 0x208 {
        if dialog.Candidate = "" || dialog.MainKey != vk
            return
        DllCall("ReleaseCapture")
        RecordHotkeyKeyUp(dialog, dialog.Hook, vk, 0)
    } else {
        if !dialog.Modifiers.Count || dialog.Candidate != ""
            return
        RecordHotkeyKeyDown(dialog, dialog.Hook, vk, 0)
        if dialog.Candidate != ""
            DllCall("SetCapture", "Ptr", hwnd)
    }
    return 0
}


HotkeyModifierForVK(vk)
{
    switch vk
    {
        case 0x11, 0xA2, 0xA3: return "^"
        case 0x12, 0xA4, 0xA5: return "!"
        case 0x10, 0xA0, 0xA1: return "+"
        case 0x5B, 0x5C: return "#"
    }
    return ""
}


RecordHotkeyKeyDown(dialog, hook, vk, sc)
{
    if dialog.Hook != hook || dialog.Recording = ""
        return
    modifier := HotkeyModifierForVK(vk)
    if modifier != ""
    {
        dialog.Modifiers[vk] := modifier
        return
    }
    if vk = 0x1B
    {
        StopHotkeyRecording(dialog)
        return
    }
    if dialog.Candidate != ""
        return

    modifiers := ""
    for symbol in ["#", "^", "!", "+"]
    {
        for pressedVK, pressedSymbol in dialog.Modifiers
        {
            if pressedSymbol = symbol
            {
                modifiers .= symbol
                break
            }
        }
    }
    if modifiers = "" && (vk = 0x08 || vk = 0x2E)
    {
        dialog.%dialog.Recording . "Hotkey"% := ""
        StopHotkeyRecording(dialog)
        return
    }
    if modifiers = "" && (vk = 0x09 || vk = 0x0D)
    {
        StopHotkeyRecording(dialog)
        dialog.SaveButton.Focus()
        return
    }

    key := GetKeyName(Format("vk{:02X}sc{:03X}", vk, sc))
    candidate := modifiers . key
    try ValidateHotkeySetting(candidate)
    catch Error as err
    {
        SetSettingsMessage(dialog, err.Message)
        return
    }
    SetSettingsMessage(dialog, "")
    dialog.Candidate := candidate
    dialog.MainKey := vk
    dialog.MainKeyDown := true
    dialog.%dialog.Recording . "Button"%.Text := FormatHotkey(candidate)
}


RecordHotkeyKeyUp(dialog, hook, vk, sc)
{
    if dialog.Hook != hook || dialog.Recording = ""
        return
    if dialog.Modifiers.Has(vk)
        dialog.Modifiers.Delete(vk)
    if dialog.Candidate = ""
        return
    if vk = dialog.MainKey
        dialog.MainKeyDown := false
    if !dialog.MainKeyDown && dialog.Modifiers.Count = 0
    {
        dialog.%dialog.Recording . "Hotkey"% := dialog.Candidate
        StopHotkeyRecording(dialog)
    }
}


RestoreHotkeyDefaults(dialog, *)
{
    StopHotkeyRecording(dialog)
    for binding in APP_HOTKEYS {
        dialog.%binding.Field "Hotkey"% := binding.Default
        dialog.%binding.Field "Button"%.Text := FormatHotkey(binding.Default)
    }
    SetSettingsMessage(dialog, "")
}


ValidateHotkeySetting(hotkey)
{
    if hotkey = ""
        throw Error("请为每项操作设置快捷键。")
    if !RegExMatch(hotkey, "^([#^!+]*)([^#^!+]+)$", &parts)
        || (!GetKeyVK(parts[2]) && !GetKeySC(parts[2]))
        || HotkeyModifierForVK(GetKeyVK(parts[2])) != ""
        throw Error("快捷键无效，请重新录入。")
    if parts[1] != "" && RegExMatch(parts[2], "i)^(LButton|MButton|RButton)$")
        return
    if !RegExMatch(parts[1], "[#^!]") && !RegExMatch(parts[2], "i)^F([1-9]|1\d|2[0-4])$")
        throw Error("请使用 Ctrl、Alt 或 Win 组合键，或 F1–F24。")
}


CanonicalHotkey(hotkey)
{
    if !RegExMatch(Trim(hotkey), "^[$~]*([#^!+]*)(.+)$", &parts)
        return StrLower(Trim(hotkey))
    modifiers := ""
    for symbol in ["#", "^", "!", "+"]
    {
        if InStr(parts[1], symbol)
            modifiers .= symbol
    }
    key := parts[2]
    if GetKeyVK(key) || GetKeySC(key)
        return modifiers . ":" . GetKeyVK(key) . ":" . GetKeySC(key)
    return StrLower(Trim(hotkey))
}


ValidateHotkeySettings(settings)
{
    used := Map()
    for binding in APP_HOTKEYS {
        key := settings[binding.Key]
        ; Preserve manually configured advanced bindings unless that field was edited.
        if key != CONFIG.%binding.Key%
            ValidateHotkeySetting(key)
        canonical := CanonicalHotkey(key)
        if used.Has(canonical)
            throw Error(used[canonical] "和" binding.Label "不能使用相同的快捷键。")
        used[canonical] := binding.Label
    }
}


ApplyHotkeySettings(settings)
{
    global CONFIG, SettingsDialog
    previousCritical := A_IsCritical
    Critical
    try
    {
        SetConfiguredHotkeysEnabled(false)
        try
        {
            for binding in APP_HOTKEYS
                Hotkey(settings[binding.Key], binding.Action, "On")
            WriteSettingsConfig(settings)
        }
        catch Error
        {
            for binding in APP_HOTKEYS {
                try Hotkey(settings[binding.Key], "Off")
            }
            SetConfiguredHotkeysEnabled(!IsObject(SettingsDialog))
            throw Error("无法保存设置，原设置已保留。`n请检查组合键或配置文件是否可写。")
        }
        for binding in APP_HOTKEYS
            CONFIG.%binding.Key% := settings[binding.Key]
        SetupTrayMenu()
    }
    finally Critical(previousCritical)
}
