class_name MapArt
extends RefCounted
## What the minimap and the full map share: a picture of the world drawn from WorldMap,
## and the marks on top of it. North is -Z, so the picture is north-up with x to the east.

const SIZE := 384  # pixels per side: one pixel is 2 m
const WATER := Color(0.22, 0.45, 0.62)
const ROAD := Color(0.93, 0.80, 0.55)
const LAND := {
	WorldMap.Biome.RIVERBED: Color(0.45, 0.46, 0.40),
	WorldMap.Biome.SAND: Color(0.66, 0.57, 0.39),
	WorldMap.Biome.MEADOW: Color(0.40, 0.48, 0.24),
	WorldMap.Biome.FOREST: Color(0.18, 0.31, 0.17),
	WorldMap.Biome.ROCK: Color(0.46, 0.41, 0.35),
	WorldMap.Biome.MOUNTAIN: Color(0.55, 0.52, 0.49),
	WorldMap.Biome.FIELD: Color(0.57, 0.55, 0.26),
	WorldMap.Biome.VILLAGE: Color(0.55, 0.42, 0.28),
	WorldMap.Biome.PATH: ROAD,
}

static var _cache: Dictionary = {}  # WorldMap instance id -> ImageTexture


static func texture(map: WorldMap) -> ImageTexture:
	var key := map.get_instance_id()
	if not _cache.has(key):
		_cache.clear()
		_cache[key] = ImageTexture.create_from_image(image(map))
	return _cache[key]


static func image(map: WorldMap) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for py in range(SIZE):
		for px in range(SIZE):
			var w := pixel_to_world(Vector2(px, py))
			img.set_pixel(px, py, colour_at(map, w))
	return img


static func colour_at(map: WorldMap, w: Vector2) -> Color:
	if map.water_depth_at(w.x, w.y) > 0.0:
		return WATER
	if map.path_at(w.x, w.y) > 0.3:
		return ROAD
	var base: Color = LAND.get(map.biome_at(w.x, w.y), LAND[WorldMap.Biome.MEADOW])
	# Hill shading, lit from the north-west, so ridges and valleys read at a glance.
	var rise := map.height_at(w.x, w.y) - map.height_at(w.x - 4.0, w.y - 4.0)
	return base.lightened(clampf(rise * 0.09, 0.0, 0.35)).darkened(clampf(-rise * 0.09, 0.0, 0.40))


static func pixel_to_world(p: Vector2) -> Vector2:
	return (p + Vector2(0.5, 0.5)) / float(SIZE) * WorldMap.WORLD_SIZE - Vector2.ONE * WorldMap.HALF


## World XZ to 0..1 across the picture.
static func uv(w: Vector2) -> Vector2:
	return (w + Vector2.ONE * WorldMap.HALF) / WorldMap.WORLD_SIZE


## An arrowhead at `at` pointing along `dir` (screen space).
static func arrow(ci: CanvasItem, at: Vector2, dir: Vector2, r: float, col: Color) -> void:
	var d := dir.normalized()
	var side := d.orthogonal()
	var pts := PackedVector2Array([at + d * r, at - d * r * 0.8 + side * r * 0.7, at - d * r * 0.35, at - d * r * 0.8 - side * r * 0.7])
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0, 0, 0, col.a * 0.85), 1.5, true)


static func diamond(ci: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0, 0, 0, col.a * 0.85), 1.5, true)
