class_name Grid

const TILE_SIZE = 16

static func grid_to_world(grid_pos: Vector2i) -> Vector2:
	return Vector2(grid_pos) * TILE_SIZE + Vector2(TILE_SIZE / 2, TILE_SIZE / 2)

static func world_to_grid(world_pos: Vector2) -> Vector2i:
	return Vector2i(world_pos / TILE_SIZE)
