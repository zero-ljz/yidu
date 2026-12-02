GetPhysicalCursorPoint() {
    ; Even GetPhysicalCursorPos can return virtualized coordinates on a system-DPI-aware thread.
    previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try {
        point := Buffer(8)
        if !DllCall("GetCursorPos", "Ptr", point)
            throw OSError()
        return NumGet(point, "Int64")
    } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
}

GetPhysicalWindowRect(hwnd, &x := 0, &y := 0, &width := 0, &height := 0) {
    previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try {
        rect := Buffer(16)
        if !DllCall("GetWindowRect", "Ptr", hwnd, "Ptr", rect)
            throw OSError()
        x := NumGet(rect, 0, "Int"), y := NumGet(rect, 4, "Int")
        width := NumGet(rect, 8, "Int") - x, height := NumGet(rect, 12, "Int") - y
    } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
}

MoveWindowPhysical(hwnd, x, y, width := 0, height := 0) {
    previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
    try {
        flags := width ? 0x114 : 0x15 ; NOZORDER | NOACTIVATE, with NOCOPYBITS or NOSIZE
        if !DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", x, "Int", y,
            "Int", width, "Int", height, "UInt", flags)
            throw OSError()
    } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
}

class ResultWindowPlacement {
    __New(window, point := unset) {
        this.Window := window
        if IsSet(point)
            this.Point := point
        previous := DllCall("SetThreadDpiAwarenessContext", "Ptr", -3, "Ptr")
        try {
            current := DllCall("MonitorFromWindow", "Ptr", window.Hwnd, "UInt", 2, "Ptr")
            monitor := IsSet(point) ? DllCall("MonitorFromPoint", "Int64", point, "UInt", 2, "Ptr") : current
            this.ChangedMonitor := monitor != current
            info := Buffer(40, 0)
            NumPut("UInt", info.Size, info)
            if !DllCall("GetMonitorInfoW", "Ptr", monitor, "Ptr", info)
                throw OSError()
            this.Left := NumGet(info, 20, "Int"), this.Top := NumGet(info, 24, "Int")
            this.Right := NumGet(info, 28, "Int"), this.Bottom := NumGet(info, 32, "Int")
            DllCall("Shcore\GetDpiForMonitor", "Ptr", monitor, "Int", 0, "UInt*", &dpi := 0, "UInt*", &dpiY := 0, "HRESULT")
            this.Scale := dpi / 96
            ; Windows scales the system-DPI-aware GUI's non-client frame on the destination monitor.
            windowDpi := DllCall("GetDpiForWindow", "Ptr", window.Hwnd, "UInt")
            frame := Buffer(16, 0)
            if !DllCall("AdjustWindowRectExForDpi", "Ptr", frame, "UInt", WinGetStyle(window), "Int", false,
                "UInt", WinGetExStyle(window), "UInt", windowDpi)
                throw OSError()
            this.FrameWidth := Round((NumGet(frame, 8, "Int") - NumGet(frame, 0, "Int")) * dpi / windowDpi)
            this.FrameHeight := Round((NumGet(frame, 12, "Int") - NumGet(frame, 4, "Int")) * dpi / windowDpi)
            this.MaxWidth := Max(1, Floor((this.Right - this.Left - this.FrameWidth) / this.Scale))
            this.MaxHeight := Max(1, Floor((this.Bottom - this.Top - this.FrameHeight) / this.Scale))
        } finally DllCall("SetThreadDpiAwarenessContext", "Ptr", previous)
    }

    Fit(clientWidth, clientHeight, nearPointer, center := false) {
        width := Round(Min(clientWidth, this.MaxWidth) * this.Scale) + this.FrameWidth
        height := Round(Min(clientHeight, this.MaxHeight) * this.Scale) + this.FrameHeight
        GetPhysicalWindowRect(this.Window.Hwnd, &oldX, &oldY, &oldWidth, &oldHeight)
        if nearPointer && this.HasOwnProp("Point") {
            gap := Round(12 * this.Scale)
            x := this.NearPointer((this.Point << 32) >> 32, width, this.Left, this.Right, gap)
            y := this.NearPointer(this.Point >> 32, height, this.Top, this.Bottom, gap)
        } else if center || this.ChangedMonitor {
            x := this.Left + (this.Right - this.Left - width) // 2
            y := this.Top + (this.Bottom - this.Top - height) // 2
        } else {
            x := Max(this.Left, Min(oldX, this.Right - width))
            y := Max(this.Top, Min(oldY, this.Bottom - height))
        }
        if x != oldX || y != oldY || width != oldWidth || height != oldHeight
            MoveWindowPhysical(this.Window.Hwnd, x, y, width, height)
    }

    NearPointer(pointer, size, lower, upper, gap) {
        position := pointer + gap
        if position + size > upper
            position := pointer - gap - size
        return Max(lower, Min(position, upper - size))
    }
}
