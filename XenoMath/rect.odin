package xenomath

Rect::struct {
	pos : Vector2,
	size : Vector2,
}

rect_min::proc(rect: Rect) -> Vector2 {
	return rect.pos
}

rect_max::proc(rect: Rect) -> Vector2 {
	return rect.pos + rect.size
}

rect_center::proc(rect: Rect) -> Vector2 {
	return rect.pos + rect.size * 0.5
}

rect_expand::proc(rect: Rect, amount: Vector2) -> Rect {
	return Rect({rect.pos - amount, rect.size + amount * 2})
}
