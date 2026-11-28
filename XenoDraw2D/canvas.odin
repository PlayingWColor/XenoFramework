package xenodraw2d

import math "../XenoMath"

Color :: distinct u32

rgb::proc(r:u8,g:u8,b:u8) -> Color {
	return Color((u32(r) << 16) | (u32(g) << 8) | u32(b))
}

BLACK :Color: 0x000000
WHITE :Color: 0xFFFFFF

Canvas :: struct {
	pixels : []Color, //all pixels, length = width * height
	width : i32,
	height : i32,
}

canvas_create::proc(width :i32, height: i32, allocator := context.allocator) -> Canvas {
	return Canvas{make([]Color, int(width) * int(height), allocator), width, height} //int conversion prevents multiply from overflowing
}

canvas_destroy::proc(canvas: ^Canvas, allocator := context.allocator) {
	delete(canvas.pixels, allocator)
	canvas^ = {}
}

canvas_clear::proc(canvas: ^Canvas, color: Color) {
	for &pixel in canvas.pixels {
		pixel = color
	}
}

draw_rect::proc(canvas: ^Canvas, rect: math.Rect, color: Color) {
	//x0 : f32 = max()
}

