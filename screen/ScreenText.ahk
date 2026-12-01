global ScreenTextGui := 0
global ScreenTextPicker := 0

PickScreenTextFromTray(*) {
    global ScreenTextPicker
    CancelScreenTextPick()
    hook := InputHook("V L0 T30", "{Enter}{Escape}")
    hook.KeyOpt("{Enter}{Escape}", "S")
    hook.OnEnd := FinishScreenTextPick
    outline := Gui("-Caption +ToolWindow +AlwaysOnTop -DPIScale +E0x08080020")
    outline.BackColor := "1677FF"
    ; A layered, input-transparent, non-activating window with a hollow region.
    WinSetTransparent(235, outline)
    ScreenTextPicker := {Hook: hook, Outline: outline, Bounds: ""}
    ToolTip("将鼠标移到目标文字上，按 Enter 取字，Esc 取消。")
    hook.Start()
    SetTimer(UpdateScreenTextOutline, 100)
    UpdateScreenTextOutline()
}

CancelScreenTextPick() {
    global ScreenTextPicker
    if IsObject(ScreenTextPicker) {
        picker := ScreenTextPicker
        ScreenTextPicker := 0
        SetTimer(UpdateScreenTextOutline, 0)
        picker.Hook.Stop()
        picker.Outline.Destroy()
        ToolTip()
    }
}

FinishScreenTextPick(hook) {
    if !IsObject(ScreenTextPicker) || hook != ScreenTextPicker.Hook
        return
    confirmed := hook.EndKey = "Enter"
    CancelScreenTextPick()
    if confirmed
        CaptureScreenText()
}

ScreenTextCursorPoint() {
    point := Buffer(8)
    if !DllCall("GetPhysicalCursorPos", "Ptr", point)
        throw OSError()
    return NumGet(point, "Int64")
}

ScreenTextElementAt(point) {
    static automation := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
    ComCall(7, automation, "Int64", point, "Ptr*", &ptr := 0) ; ElementFromPoint
    if !ptr
        throw Error("此处没有可读取的控件")
    return ComValue(13, ptr, 1)
}

UpdateScreenTextOutline() {
    picker := ScreenTextPicker
    if !IsObject(picker)
        return
    try {
        element := ScreenTextElementAt(ScreenTextCursorPoint())
        rect := Buffer(16)
        ComCall(43, element, "Ptr", rect) ; get_CurrentBoundingRectangle (physical RECT)
        x := NumGet(rect, 0, "Int"), y := NumGet(rect, 4, "Int")
        w := NumGet(rect, 8, "Int") - x, h := NumGet(rect, 12, "Int") - y
        if w <= 0 || h <= 0
            throw Error("控件没有可见边界")
        bounds := Format("{},{},{},{}", x, y, w, h)
        if picker != ScreenTextPicker || picker.Bounds = bounds
            return
        ; Put the two-pixel stroke outside the target, leaving its entire surface accessible.
        outerW := w + 4, outerH := h + 4
        region := Format("0-0 {1}-0 {1}-{2} 0-{2} 0-0 2-2 {3}-2 {3}-{4} 2-{4} 2-2", outerW, outerH, w + 2, h + 2)
        WinSetRegion(region, picker.Outline)
        previousDpi := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
        try {
            if !DllCall("SetWindowPos", "Ptr", picker.Outline.Hwnd, "Ptr", -1,
                "Int", x - 2, "Int", y - 2, "Int", outerW, "Int", outerH, "UInt", 0x50) ; SHOWWINDOW | NOACTIVATE
                throw OSError()
        } finally {
            if previousDpi
                DllCall("SetThreadDpiAwarenessContext", "Ptr", previousDpi)
        }
        picker.Bounds := bounds
    } catch {
        if picker = ScreenTextPicker && picker.Bounds != "" {
            picker.Outline.Hide()
            picker.Bounds := ""
        }
    }
}

CaptureScreenText(*) {
    CancelScreenTextPick()
    capture := {Text: "", ReadFullText: 0}
    try capture := ReadScreenTextAtPoint(ScreenTextCursorPoint())
    ShowScreenText(capture)
}

ReadScreenTextAtPoint(point) {
    element := ScreenTextElementAt(point)
    capture := {Text: "", ReadFullText: 0}
    ComCall(35, element, "Int*", &password := 0) ; get_CurrentIsPassword
    if password
        return capture
    ComCall(21, element, "Int*", &controlType := 0)
    isEditor := controlType = 50004 || controlType = 50030 ; Edit or Document
    if isEditor {
        try {
            capture := ReadScreenTextDocument(element, point)
            if capture.Text != "" || capture.ReadFullText
                return capture
        }
        ; Classic Win32 Edit exposes ValuePattern but often has no UIA TextPattern.
        try return ReadNativeScreenTextLine(element, point)
    }
    ; Buttons, menu items and static labels have a single caption. Other widgets can expose both a name and a value.
    singleValue := isEditor || controlType = 50000 || controlType = 50011 || controlType = 50020
    values := []
    for propertyId in (isEditor ? [30045, 30093, 30005, 30092] : [30005, 30092, 30045, 30093]) {
        variant := Buffer(8 + 2 * A_PtrSize, 0)
        try {
            ComCall(10, element, "Int", propertyId, "Ptr", variant)
            if NumGet(variant, "UShort") = 8 && (ptr := NumGet(variant, 8, "Ptr")) {
                value := NormalizeScreenText(StrGet(ptr, "UTF-16"))
                if Trim(value, " `t`n") = ""
                    continue
                if singleValue
                    return {Text: value, ReadFullText: 0}
                for previous in values {
                    if StrCompare(previous, value, true) = 0
                        continue 2
                }
                values.Push(value)
                capture.Text .= (capture.Text = "" ? "" : "`n`n") value
            }
        } catch OSError {
            continue
        } finally DllCall("OleAut32\VariantClear", "Ptr", variant)
    }
    return capture
}

NormalizeScreenText(text) => StrReplace(StrReplace(text, "`r`n", "`n"), "`r", "`n")

ReadNativeScreenTextLine(element, point) {
    ComCall(36, element, "Ptr*", &hwnd := 0) ; get_CurrentNativeWindowHandle
    if !hwnd || WinGetClass(hwnd) != "Edit" || (ControlGetStyle(hwnd) & 0x20) ; ES_PASSWORD
        throw Error("控件不支持原生取行")
    coords := Buffer(8)
    NumPut("Int64", point, coords)
    context := DllCall("GetWindowDpiAwarenessContext", "Ptr", hwnd, "Ptr")
    previousDpi := DllCall("SetThreadDpiAwarenessContext", "Ptr", context, "Ptr")
    try {
        if !DllCall("PhysicalToLogicalPointForPerMonitorDPI", "Ptr", hwnd, "Ptr", coords)
            || !DllCall("ScreenToClient", "Ptr", hwnd, "Ptr", coords)
            throw OSError()
    } finally {
        if previousDpi
            DllCall("SetThreadDpiAwarenessContext", "Ptr", previousDpi)
    }
    clientPoint := (NumGet(coords, 4, "Int") << 16) | (NumGet(coords, 0, "Int") & 0xffff)
    lineCount := EditGetLineCount(hwnd)
    hit := SendMessage(0xD7, 0, clientPoint, hwnd) ; EM_CHARFROMPOS, high word is the zero-based line
    if (hit & 0xffffffff) = 0xffffffff || lineCount > 0xffff
        throw Error("无法定位当前行")
    line := EditGetLine(((hit >> 16) & 0xffff) + 1, hwnd)
    return {Text: line, ReadFullText: lineCount > 1 ? ReadNativeScreenText.Bind(hwnd) : 0, Element: element}
}

ReadNativeScreenText(hwnd) {
    if ControlGetStyle(hwnd) & 0x20
        throw Error("受保护的控件")
    return NormalizeScreenText(ControlGetText(hwnd))
}

ScreenTextRangeText(range) {
    bstr := 0
    try {
        ComCall(12, range, "Int", -1, "Ptr*", &bstr) ; IUIAutomationTextRange::GetText
        return bstr ? NormalizeScreenText(StrGet(bstr, "UTF-16")) : ""
    } finally DllCall("OleAut32\SysFreeString", "Ptr", bstr)
}

ReadScreenTextDocument(element, point) {
    ComCall(16, element, "Int", 10014, "Ptr*", &ptr := 0) ; GetCurrentPattern(UIA_TextPatternId)
    if !ptr
        throw Error("控件不支持文本范围")
    pattern := ComObjQuery(ComValue(13, ptr, 1), "{32EBA289-3583-42C9-9C59-3B6D9A1E9B6A}")
    ComCall(7, pattern, "Ptr*", &ptr := 0) ; get_DocumentRange
    if !ptr
        throw Error("控件没有文档范围")
    document := ComValue(13, ptr, 1)
    try {
        ComCall(3, pattern, "Int64", point, "Ptr*", &ptr := 0) ; RangeFromPoint
        if ptr {
            line := ComValue(13, ptr, 1)
            ComCall(6, line, "Int", 3) ; ExpandToEnclosingUnit(TextUnit_Line)
            ComCall(4, line, "Ptr", document, "Int*", &whole := 0) ; Compare
            text := RTrim(ScreenTextRangeText(line), "`n")
            return {Text: text, ReadFullText: whole ? 0 : ScreenTextRangeText.Bind(document), Element: element}
        }
    }
    ; Some providers expose a document but cannot locate a line at a screen point.
    return {Text: ScreenTextRangeText(document), ReadFullText: 0}
}

ShowScreenText(capture) {
    global ScreenTextGui
    if !IsObject(ScreenTextGui) {
        window := SciterWindow("screen-text", "+Resize +MinSize420x140", "屏幕取字")
        window.Actions := Map("copy", CopyScreenText.Bind(window), "close", CloseScreenText.Bind(window),
            "scope", ToggleScreenTextScope.Bind(window), "translate", TranslateScreenText.Bind(window),
            "speak", SpeakScreenText.Bind(window))
        window.OnEvent("Close", CloseScreenText)
        window.OnEvent("Escape", CloseScreenText)
        ApplyWindowTheme(window)
        ScreenTextGui := window
        size := "w460 h220"
    } else {
        window := ScreenTextGui
        size := ""
    }
    window.Capture := capture
    window.Expanded := false
    window.Element("scope").Visible := !!capture.ReadFullText
    DisplayScreenText(window, capture.Text)
    window.Show(size)
    ApplyWindowTransparency(window)
    window.Element("text").Focus()
}

DisplayScreenText(window, text) {
    output := window.Element("text")
    window.Call("setScreenText", text)
    output.Select(0, 0)
    output.Op("attr", "novalue", window.Capture.ReadFullText ? "此行为空" : "此处没有可读取的文字")
    window.Element("scope").Text := window.Expanded ? "返回当前行" : "查看全文"
    window.Element("copy").Text := "复制全部"
    for action in ["copy", "translate", "speak"]
        window.Element(action).Enabled := Trim(text, " `t`n") != ""
}

ToggleScreenTextScope(window) {
    capture := window.Capture
    if !capture.ReadFullText
        return
    if !capture.HasOwnProp("FullText") {
        try {
            ComCall(35, capture.Element, "Int*", &password := 0)
            if password
                throw Error("受保护的控件")
            capture.FullText := capture.ReadFullText.Call()
        } catch {
            window.Element("scope").Visible := false
            TrayTip("原控件的全文已无法读取，请重新取字。", "屏幕取字")
            return
        }
    }
    window.Expanded := !window.Expanded
    DisplayScreenText(window, window.Expanded ? capture.FullText : capture.Text)
    window.Element("text").Focus()
}

CopyScreenText(window) {
    text := window.Element("text").Value
    if text != "" {
        A_Clipboard := text
        window.Element("copy").Text := "已复制"
    }
}

TranslateScreenText(window) {
    text := window.Element("text").Op("selectedOrAll")
    if Trim(text, " `t`r`n") != "" && EnsureOnlineServicesConsent()
        OpenTranslationWindow(text)
}

SpeakScreenText(window) {
    text := window.Element("text").Op("selectedOrAll")
    if Trim(text, " `t`r`n") != ""
        StartEdgeSpeech(text, CONFIG.SpeechVoice, "screen-text")
}

CloseScreenText(window, *) {
    global ScreenTextGui
    if window = ScreenTextGui {
        ScreenTextGui := 0
        window.Destroy()
    }
}
