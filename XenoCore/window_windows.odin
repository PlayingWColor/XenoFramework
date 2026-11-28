package xenocore

import "base:runtime"
import windows "core:sys/windows"

foreign import gdi32 "system:Gdi32.lib"
@(private, default_calling_convention = "system")
foreign gdi32 {
	SetStretchBltMode :: proc(hdc: windows.HDC, mode: i32) -> i32 ---
}

Window_OS :: struct	{
	hwnd : windows.HWND,
	hdc : windows.HDC,
	show_cursor : bool,
	//gamepad_retry_rate : [MAX_GAMEPADS]i64,
}

@(private = "file")
CLASS_NAME :: cstring16("XenoCoreWindow")

@(private = "file")
ERROR_CLASS_ALREADY_EXISTS :: 1410

@(private)
_window_open :: proc(w: ^Window, desc: Description) -> Error {
	windows.SetProcessDpiAwarenessContext(windows.DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2)

	instance := windows.HINSTANCE(windows.GetModuleHandleW(nil))
	class := windows.WNDCLASSEXW {
		cbSize 			= size_of(windows.WNDCLASSEXW),
		style 			= windows.CS_OWNDC,
		lpfnWndProc 	= window_proc,
		hInstance 		= instance,
		hCursor 		= windows.LoadCursorW(nil, windows.LPCWSTR(windows._IDC_ARROW)),
		lpszClassName 	= CLASS_NAME,
	}
	
	if windows.RegisterClassExW(&class) == 0 && windows.GetLastError() != ERROR_CLASS_ALREADY_EXISTS {
		return Error.Window_Class_Failed
	}
	
	style : windows.DWORD
	x, y, width, height : i32
	switch desc.mode {
	case .Borderless_Fullscreen:
		style = windows.WS_POPUP
		info := windows.MONITORINFO { cbSize = size_of(windows.MONITORINFO), }
		windows.GetMonitorInfoW(windows.MonitorFromPoint({0, 0}, windows.Monitor_From_Flags.MONITOR_DEFAULTTOPRIMARY), &info)
		x, y = info.rcMonitor.left, info.rcMonitor.top
		width = info.rcMonitor.right - info.rcMonitor.left
		height = info.rcMonitor.bottom - info.rcMonitor.top
	case .Windowed:
		style = windows.WS_OVERLAPPEDWINDOW
		frame := windows.RECT {
			0,
			0,
			desc.size.x,
			desc.size.y,
		}
		windows.AdjustWindowRectEx(&frame, style, false, 0)
		x, y = windows.CW_USEDEFAULT, windows.CW_USEDEFAULT
		width, height = frame.right - frame.left, frame.bottom - frame.top
	}

	title := windows.utf8_to_wstring(desc.title)
	hwnd := windows.CreateWindowExW(0, CLASS_NAME, title, style, x, y, width, height, nil, nil, instance, w)
	if hwnd == nil {
		return Error.Window_Create_Failed
	}
	w.os.hwnd = hwnd
	w.os.hdc = windows.GetDC(hwnd)
	
	windows.ShowCursor(windows.BOOL(desc.show_cursor))
	w.os.show_cursor = desc.show_cursor

	windows.ShowWindow(hwnd, windows.SW_SHOW)

	client : windows.RECT
	windows.GetClientRect(hwnd, &client)
	w.width, w.height = client.right - client.left, client.bottom - client.top
	return Error.None
}

@(private)
_window_close :: proc(w: ^Window) {
	if w.os.show_cursor == false {
		windows.ShowCursor(true)
	}
	if w.os.hwnd != nil {
		windows.ReleaseDC(w.os.hwnd, w.os.hdc)
		windows.DestroyWindow(w.os.hwnd)
	}
	windows.UnregisterClassW(CLASS_NAME, windows.HINSTANCE(windows.GetModuleHandleW(nil)))
	w.os = {}
}

@(private = "file")
window_proc :: proc "system" (hwnd: windows.HWND, msg: windows.UINT, wparam: windows.WPARAM, lparam: windows.LPARAM) -> windows.LRESULT {
	context = runtime.default_context()

	if msg == windows.WM_NCCREATE {
		create := transmute(^windows.CREATESTRUCTW)lparam
		windows.SetWindowLongPtrW(hwnd, windows.GWLP_USERDATA, transmute(windows.LONG_PTR)create.lpCreateParams)
		return windows.DefWindowProcW(hwnd, msg, wparam, lparam)
	}

	w := transmute(^Window)windows.GetWindowLongPtrW(hwnd,windows.GWLP_USERDATA)
	
	if w == nil {
		return windows.DefWindowProcW(hwnd, msg, wparam, lparam)
	}

	switch msg {
	case windows.WM_CLOSE:
		w.asked_to_close = true
		return 0
	case windows.WM_SIZE:
		w.width = i32(lparam & 0xFFFF)
		w.height = i32((lparam >> 16) & 0xFFFF)
		return 0
	case windows.WM_SETFOCUS:
		w.focused = true
		return 0
	case windows.WM_KILLFOCUS:
		w.focused = false
		//release_all_keys(&w.input)
		return 0
	case windows.WM_KEYDOWN, windows.WM_SYSKEYDOWN, windows.WM_KEYUP, windows.WM_SYSKEYUP:
		//is_down := msg == windows.WM_KEYDOWN || msg == windows.WM_SYSKEYDOWN
		//is_repeat := (lparam & (1 << 30)) != 0 //bit 30 = was key already down
		//TODO: Key inputs

		if msg == windows.WM_SYSKEYDOWN || msg == windows.WM_SYSKEYUP {
			return windows.DefWindowProcW(hwnd, msg, wparam, lparam) //required for alt+f4 to work
		}
		return 0
	case windows.WM_PAINT:
		paint : windows.PAINTSTRUCT
		windows.BeginPaint(hwnd, &paint)
		windows.EndPaint(hwnd, &paint)
		return 0
	case windows.WM_ERASEBKGND:
		return 1
	}
	return windows.DefWindowProcW(hwnd, msg, wparam, lparam)
}

@(private)
_scan_messages :: proc(w: ^Window) {
	message : windows.MSG
	for windows.PeekMessageW(&message, nil, 0, 0, windows.PM_REMOVE) {
		windows.DispatchMessageW(&message)
	}
}

@(private)
_present :: proc(w: ^Window, pixels: []u32, width: i32, height: i32) {
	info := windows.BITMAPINFO({
				bmiHeader = windows.BITMAPINFOHEADER({
					biSize = size_of(windows.BITMAPINFOHEADER),
					biWidth = width,
					biHeight = -height,
					biPlanes = 1,
					biBitCount = 32,
					biCompression = windows.BI_RGB,
				}),
			})
	SetStretchBltMode(w.os.hdc, windows.COLORONCOLOR)
	windows.StretchDIBits(w.os.hdc, 0, 0, w.width, w.height, 0, 0, width, height, raw_data(pixels), &info, windows.DIB_RGB_COLORS, windows.SRCCOPY)
}

@(private)
_display_sync:: proc() {
	windows.DwmFlush()
}
