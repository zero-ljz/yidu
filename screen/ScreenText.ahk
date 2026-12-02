global ScreenTextGui := 0

ScreenTextCursorPoint() {
    point := Buffer(8)
    if !DllCall("GetPhysicalCursorPos", "Ptr", point)
        throw OSError()
    return NumGet(point, "Int64")
}

ScreenTextAutomation() {
    static automation := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
    return automation
}

ScreenTextElementAt(point) {
    ComCall(7, ScreenTextAutomation(), "Int64", point, "Ptr*", &ptr := 0) ; ElementFromPoint
    if !ptr
        throw Error("此处没有可读取的控件")
    return ComValue(13, ptr, 1)
}

CaptureScreenText(*) {
    capture := {Text: "", ReadFullText: 0}
    try {
        point := ScreenTextCursorPoint()
        capture := ReadScreenTextAtPoint(point)
    }
    ShowScreenText(capture, point?)
}

ReadScreenTextAtPoint(point) {
    ; A provider can briefly return an empty or stale element as the page updates.
    window := ScreenTextWindowAt(point)
    for delay in [0, 60, 120] {
        if delay {
            Sleep(delay)
            if ScreenTextWindowAt(point) != window
                break
        }
        try {
            element := ScreenTextElementAt(point)
            if capture := ReadScreenTextElement(element, point, true)
                return capture
        }
    }
    return {Text: "", ReadFullText: 0}
}

ScreenTextWindowAt(point) {
    hwnd := DllCall("WindowFromPhysicalPoint", "Int64", point, "Ptr")
    return DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr") ; GA_ROOT
}

ReadScreenTextElement(element, point, checkWebLayout := false) {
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
    if capture.Text != ""
        return capture
    if checkWebLayout && (controlType = 50006 || controlType = 50020 || controlType = 50025 || controlType = 50026)
        return ReadScreenTextWebLayout(element, controlType, point)
    return 0
}

ScreenTextRelative(element, method) {
    static walker := 0
    if !walker {
        ComCall(16, ScreenTextAutomation(), "Ptr*", &ptr := 0) ; get_RawViewWalker
        walker := ComValue(13, ptr, 1)
    }
    ComCall(method, walker, "Ptr", element, "Ptr*", &ptr := 0)
    return ptr ? ComValue(13, ptr, 1) : 0
}

ReadScreenTextWebLayout(element, controlType, point) {
    ComCall(40, element, "Ptr*", &framework := 0) ; get_CurrentFrameworkId
    try {
        if !framework || StrGet(framework, "UTF-16") != "Chrome"
            return 0
    } finally DllCall("OleAut32\SysFreeString", "Ptr", framework)

    ; Chromium can hit a decorative child of a link/button or a transparent
    ; layer over a text node. Stay within the local group and the original point.
    rect := Buffer(16)
    Loop 3 {
        if controlType = 50000 || controlType = 50005 ; Button or Hyperlink
            return ReadScreenTextElement(element, point)
        if controlType = 50026 { ; Group
            child := ScreenTextRelative(element, 4) ; GetFirstChildElement
            Loop 16 {
                if !child
                    break
                ComCall(21, child, "Int*", &childType := 0)
                if childType = 50020 { ; Text
                    ComCall(43, child, "Ptr", rect) ; get_CurrentBoundingRectangle
                    if DllCall("PtInRect", "Ptr", rect, "Int64", point) && (capture := ReadScreenTextElement(child, point))
                        return capture
                }
                child := ScreenTextRelative(child, 6) ; GetNextSiblingElement
            }
        }
        element := ScreenTextRelative(element, 3) ; GetParentElement
        if !element
            break
        ComCall(35, element, "Int*", &password := 0)
        ComCall(21, element, "Int*", &controlType := 0)
        if password || !(controlType = 50000 || controlType = 50005 || controlType = 50026)
            break
    }
    return 0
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

ShowScreenText(capture, point := unset) {
    global ScreenTextGui, ShowResultAtMouse
    isNew := !IsObject(ScreenTextGui)
    if isNew {
        window := SciterWindow("screen-text", "+Resize", "屏幕取字")
        window.Actions := Map("copy", CopyScreenText.Bind(window), "close", CloseScreenText.Bind(window),
            "scope", ToggleScreenTextScope.Bind(window), "translate", TranslateScreenText.Bind(window),
            "speak", SpeakScreenText.Bind(window))
        window.OnEvent("Close", CloseScreenText)
        window.OnEvent("Escape", CloseScreenText)
        ApplyWindowAppearance(window)
        window.Show("Hide w320 h120")
        window.FitOnRestore := false
        window.OnEvent("Size", FitRestoredScreenTextWindow)
        ScreenTextGui := window
    } else
        window := ScreenTextGui
    window.Capture := capture
    window.Expanded := false
    window.Element("scope").Visible := !!capture.ReadFullText
    DisplayScreenText(window, capture.Text)
    if DllCall("IsIconic", "Ptr", window.Hwnd)
        WinRestore(window)
    if ShowResultAtMouse && IsSet(point)
        FitScreenTextWindow(window, point)
    else
        FitScreenTextWindow(window, , isNew)
    window.Show()
    window.Element("text").Focus()
}

FitRestoredScreenTextWindow(window, state, *) {
    if state = 0 && window.FitOnRestore
        FitScreenTextWindow(window)
}

FitScreenTextWindow(window, point := unset, center := false) {
    window.FitOnRestore := DllCall("IsZoomed", "Ptr", window.Hwnd)
    if window.FitOnRestore
        return

    ; UI Automation supplies a physical screen point. Use physical coordinates for
    ; the monitor work area and native window, and measure Sciter content in DIPs.
    previousDpi := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try {
        monitor := IsSet(point) ? DllCall("MonitorFromPoint", "Int64", point, "UInt", 2, "Ptr")
            : DllCall("MonitorFromWindow", "Ptr", window.Hwnd, "UInt", 2, "Ptr")
        info := Buffer(40, 0)
        NumPut("UInt", info.Size, info)
        if !DllCall("GetMonitorInfoW", "Ptr", monitor, "Ptr", info)
            throw OSError()
        left := NumGet(info, 20, "Int"), top := NumGet(info, 24, "Int")
        right := NumGet(info, 28, "Int"), bottom := NumGet(info, 32, "Int")
        DllCall("Shcore\GetDpiForMonitor", "Ptr", monitor, "Int", 0, "UInt*", &dpi := 0, "UInt*", &dpiY := 0, "HRESULT")
        scale := dpi / 96
        frame := Buffer(16, 0)
        if !DllCall("AdjustWindowRectExForDpi", "Ptr", frame, "UInt", WinGetStyle(window), "Int", false,
            "UInt", WinGetExStyle(window), "UInt", dpi)
            throw OSError()
        frameWidth := NumGet(frame, 8, "Int") - NumGet(frame, 0, "Int")
        frameHeight := NumGet(frame, 12, "Int") - NumGet(frame, 4, "Int")
        maxWidth := Max(1, Floor((right - left - frameWidth) / scale))
        maxHeight := Max(1, Floor((bottom - top - frameHeight) / scale))
        ; Resolve the scope button's new visibility and caption before measuring the footer.
        DllCall(Sciter.Fn(19), "Ptr", window.View) ; SciterUpdateWindow
        size := StrSplit(window.Call("screenTextSize", maxWidth), ",")
        window.Opt("+MinSize" Min(maxWidth, size[3]) "x" Min(maxHeight, 120))
        width := Round(size[1] * scale) + frameWidth
        height := Round(Min(maxHeight, size[2]) * scale) + frameHeight
        if IsSet(point) {
            gap := Round(12 * scale)
            x := WindowPositionNearPointer((point << 32) >> 32, width, left, right, gap)
            y := WindowPositionNearPointer(point >> 32, height, top, bottom, gap)
        } else if center {
            x := left + (right - left - width) // 2
            y := top + (bottom - top - height) // 2
        } else {
            GetPhysicalWindowRect(window.Hwnd, &x, &y)
            x := Max(left, Min(x, right - width))
            y := Max(top, Min(y, bottom - height))
        }
        if !DllCall("SetWindowPos", "Ptr", window.Hwnd, "Ptr", 0, "Int", x, "Int", y,
            "Int", width, "Int", height, "UInt", 0x114) ; SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOCOPYBITS
            throw OSError()
    } finally {
        if previousDpi
            DllCall("SetThreadDpiAwarenessContext", "Ptr", previousDpi)
    }
}

DisplayScreenText(window, text) {
    output := window.Element("text")
    output.Value := text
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
            FitScreenTextWindow(window)
            TrayTip("原控件的全文已无法读取，请重新取字。", "屏幕取字")
            return
        }
    }
    window.Expanded := !window.Expanded
    DisplayScreenText(window, window.Expanded ? capture.FullText : capture.Text)
    FitScreenTextWindow(window)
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
