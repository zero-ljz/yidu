global ScreenTextGui := 0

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
        point := GetPhysicalCursorPoint()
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
        ; UIA hit tests and text ranges use the same physical point as the popup.
        previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
        try {
            if window && WinGetClass(window) = "Chrome_WidgetWin_1" && WinGetProcessName(window) = "msedge.exe" {
                try {
                    if capture := ReadEdgeTabAtPoint(window, point)
                        return capture
                }
            }
            element := ScreenTextElementAt(point)
            if capture := ReadScreenTextElement(element, point, true)
                return capture
        } catch Error {
            continue
        } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
    }
    return {Text: "", ReadFullText: 0}
}

ReadEdgeTabAtPoint(window, point) {
    ; A renderer HWND can overlap Edge's vertical tab strip and send UIA to an
    ; unrelated document. The browser's own MSAA hit test sees its native tabs.
    ; Retain oleacc for the lifetime of the COM objects it returns.
    static oleacc := DllCall("LoadLibraryExW", "Str", "oleacc.dll", "Ptr", 0, "UInt", 0x800, "Ptr")
    static fromWindow := DllCall("GetProcAddress", "Ptr", oleacc, "AStr", "AccessibleObjectFromWindow", "Ptr")
    static iid := Buffer(16, 0)
    if !NumGet(iid, "UInt")
        DllCall("ole32\IIDFromString", "Str", "{618736E0-3C3D-11CF-810C-00AA00389B71}", "Ptr", iid, "HRESULT")
    DllCall(fromWindow, "Ptr", window, "UInt", 0xfffffffc, ; OBJID_CLIENT
        "Ptr", iid, "Ptr*", &ptr := 0, "HRESULT")
    if !ptr
        return 0
    browser := ComValue(9, ptr, 1)
    hit := browser.accHitTest((point << 32) >> 32, point >> 32)
    if !IsObject(hit)
        return 0
    role := hit.accRole(0)
    if role = 0x25 ; ROLE_SYSTEM_PAGETAB
        tab := hit
    else {
        if !(role = 0x10 || role = 0x28 || role = 0x29 || role = 0x2b) ; Client, Graphic, StaticText, PushButton
            return 0
        tab := hit.accParent
        if !IsObject(tab) || tab.accRole(0) != 0x25
            return 0
    }
    if (hit.accState(0) | tab.accState(0)) & 0x20000000 ; STATE_SYSTEM_PROTECTED
        return {Text: "", ReadFullText: 0}
    ; The title label has the displayed caption. The tab's accessible name
    ; also identifies the row when the pointer is on its icon or padding.
    text := (role = 0x29 || role = 0x2b) ? hit.accName(0) : ""
    if text = ""
        text := tab.accName(0)
    return text != "" ? {Text: NormalizeScreenText(text), ReadFullText: 0} : 0
}

ScreenTextWindowAt(point) {
    previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try hwnd := DllCall("WindowFromPoint", "Int64", point, "Ptr")
    finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
    return DllCall("GetAncestor", "Ptr", hwnd, "UInt", 2, "Ptr") ; GA_ROOT
}

ReadScreenTextElement(element, point, checkLayout := false) {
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
    if checkLayout && (controlType = 50006 || controlType = 50020 || controlType = 50025 || controlType = 50026)
        return ReadScreenTextLayout(element, controlType, point)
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

ReadScreenTextLayout(element, controlType, point) {
    rect := Buffer(16)
    ; An unnamed image can be the visible icon of a named button (e.g. the notification area).
    if controlType = 50006 {
        parent := ScreenTextRelative(element, 3)
        if parent {
            ComCall(21, parent, "Int*", &parentType := 0)
            if parentType = 50000 {
                ComCall(43, parent, "Ptr", rect)
                if DllCall("PtInRect", "Ptr", rect, "Int64", point)
                    return ReadScreenTextElement(parent, point)
            }
        }
    }
    ComCall(40, element, "Ptr*", &framework := 0) ; get_CurrentFrameworkId
    try {
        if !framework || StrGet(framework, "UTF-16") != "Chrome"
            return 0
    } finally DllCall("OleAut32\SysFreeString", "Ptr", framework)

    ; Chromium can hit a decorative child of a link/button or a transparent
    ; layer over a text node. Stay within the local group and the original point.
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
    global ScreenTextGui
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
    FitScreenTextWindow(window, point?, isNew)
    window.Show()
    window.Element("text").Focus()
}

FitRestoredScreenTextWindow(window, state, *) {
    if state = 0 && window.FitOnRestore
        FitScreenTextWindow(window)
}

FitScreenTextWindow(window, point := unset, center := false) {
    global ShowResultAtMouse
    window.FitOnRestore := DllCall("IsZoomed", "Ptr", window.Hwnd)
    if window.FitOnRestore
        return

    placement := ResultWindowPlacement(window, point?)
    ; Resolve the scope button's new visibility and caption before measuring the footer.
    DllCall(Sciter.Fn(19), "Ptr", window.View) ; SciterUpdateWindow
    size := StrSplit(window.Call("screenTextSize", placement.MaxWidth), ",")
    window.Opt("+MinSize" Min(placement.MaxWidth, size[3]) "x" Min(placement.MaxHeight, 120))
    placement.Fit(size[1], size[2], ShowResultAtMouse, center)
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
    try point := GetPhysicalCursorPoint()
    text := window.Element("text").Op("selectedOrAll")
    if Trim(text, " `t`r`n") != "" && EnsureOnlineServicesConsent()
        OpenTranslationWindow(text, point?)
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
