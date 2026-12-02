; Windows ISciterAPI v9, from the pinned Sciter.JS SDK (see README).
; Slot 0 is the aligned version field. SCAPI uses stdcall on Win32.
class Sciter {
    static Directory := A_ScriptDir "\ui"
    static Initialize() {
        if this.HasOwnProp("Api")
            return
        path := this.Directory "\runtime\" (A_PtrSize = 8 ? "x64" : "x86") "\sciter.dll"
        module := DllCall("LoadLibraryExW", "Str", path, "Ptr", 0, "UInt", 0x900, "Ptr")
        if !module
            throw Error("无法加载 Sciter 界面。请检查运行库：" path, , A_LastError)
        try {
            entry := DllCall("GetProcAddress", "Ptr", module, "AStr", "SciterAPI", "Ptr")
            api := entry ? DllCall(entry, "Ptr") : 0
            if !api || NumGet(api, "UInt") != 9
                throw Error("Sciter 运行库版本不匹配，请使用随译读提供的 DLL。")
            this.Module := module
            this.Api := api
        } catch {
            DllCall("FreeLibrary", "Ptr", module)
            throw
        }
        this.ClassName := StrGet(DllCall(this.Fn(1), "Ptr"), "UTF-16")
        this.SizeProc := CallbackCreate(ObjBindMethod(this, "FrameProc"), , 6)
        OnMessage(0x0201, ObjBindMethod(this, "OnBackgroundDown"))
        OnMessage(0x0100, ObjBindMethod(this, "OnEscape"))
        this.EventProc := CallbackCreate(ObjBindMethod(this, "OnBehavior"), , 4)
    }

    static Attribute(element, attr) {
        name := []
        static receive := CallbackCreate((ptr, length, out) =>
            ObjFromPtrAddRef(out).Push(StrGet(ptr, length, "UTF-16")), , 3)
        DllCall(this.Fn(47), "Ptr", element, "AStr", attr, "Ptr", receive, "Ptr", ObjPtr(name))
        return name.Length ? name[1] : ""
    }

    static OnBackgroundDown(buttons, point, message, hwnd) {
        window := GuiFromHwnd(hwnd, true)
        if !(window is SciterWindow) || hwnd != window.View || DllCall("IsZoomed", "Ptr", window.Hwnd)
            return
        ; SciterFindElement receives a Win32 POINT by value in physical client coordinates.
        x := (point << 48) >> 48, y := (point << 32) >> 48
        target := 0
        if DllCall(this.Fn(37), "Ptr", hwnd, "Int64", (y << 32) | (x & 0xffffffff), "Ptr*", &target)
            return
        dragArea := target ? this.Attribute(target, "data-drag") : ""
        if dragArea = ""
            return
        if dragArea = "scroll-area" {
            ; Sciter reports the scrolling container itself when its scrollbar is hit.
            viewport := Buffer(16)
            if DllCall(this.Fn(55), "Ptr", target, "Ptr", viewport, "UInt", 0x64) ; VIEW_RELATIVE | SCROLLABLE_AREA
                || x >= NumGet(viewport, 8, "Int") || y >= NumGet(viewport, 12, "Int")
                return
        }
        pos := Buffer(8)
        NumPut("Int", x, "Int", y, pos)
        DllCall("ClientToScreen", "Ptr", hwnd, "Ptr", pos)
        screenPoint := (NumGet(pos, 4, "Int") << 16) | (NumGet(pos, 0, "Int") & 0xffff)
        DllCall("ReleaseCapture")
        PostMessage(0x00a1, 2, screenPoint, , window) ; WM_NCLBUTTONDOWN / HTCAPTION
        return 0
    }

    static FrameProc(hwnd, msg, wp, lp, id, view) {
        if msg = 0x0005 && wp != 1 { ; WM_SIZE, including inside the system's modal sizing loop
            this.SizeView(hwnd, view)
        } else if msg = 0x0082
            DllCall("comctl32\RemoveWindowSubclass", "Ptr", hwnd, "Ptr", this.SizeProc, "UPtr", id)
        return DllCall("comctl32\DefSubclassProc", "Ptr", hwnd, "UInt", msg, "UPtr", wp, "Ptr", lp, "Ptr")
    }

    static SizeView(hwnd, view) {
        frame := Buffer(16), child := Buffer(16)
        if !DllCall("GetClientRect", "Ptr", hwnd, "Ptr", frame)
            || !DllCall("GetClientRect", "Ptr", view, "Ptr", child)
            return
        width := NumGet(frame, 8, "Int"), height := NumGet(frame, 12, "Int")
        if width != NumGet(child, 8, "Int") || height != NumGet(child, 12, "Int")
            DllCall("MoveWindow", "Ptr", view, "Int", 0, "Int", 0, "Int", width, "Int", height, "Int", false)
        if DllCall("IsWindowVisible", "Ptr", hwnd) && !DllCall("IsIconic", "Ptr", hwnd) {
            ; Paint the resized view only after Sciter has laid out the new client area.
            DllCall(this.Fn(19), "Ptr", view) ; SciterUpdateWindow
            DllCall("RedrawWindow", "Ptr", view, "Ptr", 0, "Ptr", 0, "UInt", 0x101) ; RDW_INVALIDATE | RDW_UPDATENOW
        }
    }

    static OnEscape(key, lParam, message, hwnd) {
        if key != 0x1b
            return
        window := GuiFromHwnd(hwnd, true)
        if window is SciterWindow && hwnd = window.View && window.Actions.Has("close") {
            if window.Call("hasPopup") = "1"
                return
            SetTimer(window.Dispatch.Bind(window, "close"), -1)
            return 0
        }
    }

    static Fn(slot) => NumGet(this.Api, slot * A_PtrSize, "Ptr")

    static ReadString(value) {
        ptr := 0, length := 0
        if DllCall(this.Fn(135), "Ptr", value, "Ptr*", &ptr, "UInt*", &length) != 0
            throw Error("Sciter 返回了无效的界面数据。")
        return length ? StrGet(ptr, length, "UTF-16") : ""
    }

    static OnBehavior(tag, element, group, params) {
        if (group & 0xffffffff) = 0xffffffff { ; SUBSCRIPTIONS_REQUEST
            NumPut("UInt", 0x100, params)
            return true
        }
        if group != 0x100
            return false
        ; Listen in capture phase: built-in controls may consume the bubbling event.
        switch NumGet(params, "UInt") {
            case 0x8000: attr := "data-action" ; BUTTON_CLICK
            case 0x8004: attr := "data-input"  ; EDIT_VALUE_CHANGED
            case 0x8006: attr := "data-change" ; SELECT_VALUE_CHANGED on the dropdown
            default: return false
        }
        target := NumGet(params, A_PtrSize, "Ptr")
        name := this.Attribute(target, attr)
        window := GuiFromHwnd(tag)
        if name = "" || !window || !window.Actions.Has(name)
            return false
        if attr = "data-change" {
            ; One user selection may post multiple notifications for the same value.
            if window.PendingChanges.Has(name)
                return false
            window.PendingChanges[name] := true
        }
        SetTimer(window.Dispatch.Bind(window, name), -1)
        return false
    }
}

class SciterWindow extends Gui {
    __New(page, options, title) {
        Sciter.Initialize()
        super.__New("+0x02000000 " options, title)
        this.Actions := Map()
        this.PendingChanges := Map()
        try {
            this.View := DllCall("CreateWindowExW", "UInt", 0, "Str", Sciter.ClassName, "Ptr", 0,
                "UInt", 0x50010000, "Int", 0, "Int", 0, "Int", 1, "Int", 1,
                "Ptr", this.Hwnd, "Ptr", 0, "Ptr", Sciter.Module, "Ptr", 0, "Ptr")
            if !this.View
                throw OSError()
            if DllCall(Sciter.Fn(83), "Ptr", this.View, "Ptr", Sciter.EventProc,
                "Ptr", this.Hwnd, "UInt", 0x100)
                throw Error("无法连接 Sciter 界面事件。")
            this.Attached := true
            root := Sciter.Directory "\"
            html := '<html lang="zh-CN"><head><meta charset="utf-8"><style>'
                . FileRead(root "theme.css", "UTF-8") FileRead(root "fluent-icons.css", "UTF-8")
                . '</style></head><body id="' page '">'
                . FileRead(root page ".html", "UTF-8") '<script>'
                . FileRead(root "view.js", "UTF-8") '</script></body></html>'
            bytes := Buffer(StrPut(html, "UTF-8"))
            StrPut(html, bytes, "UTF-8")
            if !DllCall(Sciter.Fn(8), "Ptr", this.View, "Ptr", bytes, "UInt", bytes.Size-1, "Ptr", 0)
                throw Error("无法打开 Sciter 页面：" page)
            if !DllCall("comctl32\SetWindowSubclass", "Ptr", this.Hwnd, "Ptr", Sciter.SizeProc, "UPtr", 1, "UPtr", this.View)
                throw OSError()
        } catch {
            this.Destroy()
            throw
        }
    }

    Dispatch(name) {
        if this.PendingChanges.Has(name)
            this.PendingChanges.Delete(name)
        if this.Actions.Has(name)
            this.Actions[name].Call()
    }

    Element(id) => SciterElement(this, id)

    SetDwmAttribute(attribute, value) => DllCall("dwmapi\DwmSetWindowAttribute",
        "Ptr", this.Hwnd, "UInt", attribute, "UInt*", &value, "UInt", 4, "Int")

    SetMica(enabled) {
        if VerCompare(A_OSVersion, "10.0.22000") < 0
            return false
        ; Windows 11 21H2 uses a boolean Mica attribute. From 22H2 use DWMWA_SYSTEMBACKDROP_TYPE.
        static legacy := VerCompare(A_OSVersion, "10.0.22621") < 0
        attribute := legacy ? 1029 : 38
        if enabled && DllCall(Sciter.Fn(21), "Ptr", this.View, "UInt", 6, "UPtr", 1) ; SCITER_TRANSPARENT_WINDOW
            && this.SetDwmAttribute(attribute, legacy ? 1 : 2) = 0 ; DWMSBT_MAINWINDOW
            && DllCall("dwmapi\DwmExtendFrameIntoClientArea", "Ptr", this.Hwnd, "Ptr", Buffer(16, 0xff)) = 0
            return true

        this.SetDwmAttribute(attribute, legacy ? 0 : 1) ; DWMSBT_NONE
        DllCall("dwmapi\DwmExtendFrameIntoClientArea", "Ptr", this.Hwnd, "Ptr", Buffer(16, 0))
        DllCall(Sciter.Fn(21), "Ptr", this.View, "UInt", 6, "UPtr", 0)
        return false
    }

    Show(options := "") {
        super.Show(options)
        ; A view sized while hidden may be shown without another WM_SIZE.
        this.RefreshView()
    }

    RefreshView() => Sciter.SizeView(this.Hwnd, this.View)

    ; Pass all application text as length-delimited VALUEs, including clipboard and network text.
    Call(method, args*) {
        values := Buffer(Max(1, args.Length) * 16, 0), result := Buffer(16, 0)
        try {
            for index, arg in args {
                value := String(arg)
                if DllCall(Sciter.Fn(136), "Ptr", values.Ptr + (index-1)*16,
                    "Str", value, "UInt", StrLen(value), "UInt", 0)
                    throw Error("无法传递 Sciter 界面数据。")
            }
            if !DllCall(Sciter.Fn(17), "Ptr", this.View, "AStr", method, "UInt", args.Length,
                "Ptr", values, "Ptr", result) || NumGet(result, "UInt") != 5 || NumGet(result, 4, "UInt") != 0
                throw Error("Sciter 页面调用失败：" method, , args.Length ? args[1] : "")
            return Sciter.ReadString(result.Ptr)
        } finally {
            loop args.Length
                DllCall(Sciter.Fn(130), "Ptr", values.Ptr + (A_Index-1)*16)
            DllCall(Sciter.Fn(130), "Ptr", result)
        }
    }

    Destroy() {
        this.Actions.Clear()
        if this.HasOwnProp("Attached") && this.Attached {
            DllCall(Sciter.Fn(84), "Ptr", this.View, "Ptr", Sciter.EventProc, "Ptr", this.Hwnd)
            this.Attached := false
        }
        super.Destroy()
    }
}

class SciterElement {
    __New(window, id) {
        this.Window := window
        this.Id := id
    }
    Op(name, args*) => this.Window.Call("field", this.Id, name, args*)
    Text {
        get => this.Op("text")
        set => this.Op("text", value)
    }
    Value {
        get => this.Op("value")
        set => this.Op("value", value)
    }
    Enabled {
        get => Integer(this.Op("enabled"))
        set => this.Op("enabled", value)
    }
    Visible {
        get => Integer(this.Op("visible"))
        set => this.Op("visible", value)
    }
    Choose(index) => this.Op("value", index)
    Options(items, index) {
        labels := []
        for item in items
            labels.Push(IsObject(item) ? item.Label : item)
        this.Op("options", labels*)
        this.Choose(index)
    }
    Focus() {
        DllCall("SetFocus", "Ptr", this.Window.View)
        this.Op("focus")
    }
    Select(start, end) => this.Op("select", start, end)
}
