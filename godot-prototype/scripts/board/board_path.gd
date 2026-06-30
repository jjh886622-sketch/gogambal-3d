extends RefCounted


static func make_rect_loop(tile_count: int) -> Array:
	var points := []
	var left := -2.9
	var right := 2.9
	var top := -8.0
	var step := 1.45
	for i in range(5):
		points.append(Vector3(left + i * step, 0, top))
	for i in range(1, 12):
		points.append(Vector3(right, 0, top + i * step))
	for i in range(4, -1, -1):
		points.append(Vector3(left + i * step, 0, top + 11 * step))
	for i in range(11, 0, -1):
		points.append(Vector3(left, 0, top + i * step))
	return points.slice(0, tile_count)
