package xenocore

Mode :: enum {
	Borderless_Fullscreen,
	Windowed,
}

Description :: struct {
	title 		: string,
	mode 		: Mode,
	size 		: [2]i32,
	show_cursor : bool,
}

Window :: struct {
	width 			: i32,
	height 			: i32,
	asked_to_close 	: bool,
	focused 		: bool,
	//input
	os				: Window_OS,
}

window_open :: proc (window: ^Window, description: Description) -> Error {
	window^ = {}
	//TODO: set stick deadzone to default
	return _window_open(window, description)
}

window_close :: proc(window: ^Window) {
	_window_close(window)
}
