class_name Map extends Node2D

# Map contains TileMaps which are drawn in the world. Note
# that some tiles are background while other tiles may be
# drawn in front of units depending on their position. Map
# also contains extra non-visual map nodes which are used
# for gameplay purposes.
# 
# MainTileMap is for tiles which are aligned with the tile
# grid (256x128). Contains things like floors and walls.
# 
# DecorationTileMap is for tiles which need to have more
# free positioning. This TileMap has a smaller grid size
# (64x32). Contains things like vegetation, barrels, etc.

# There are two variants of the map: small and big. Small
# contains 2 lanes and is used for singleplayer. Big
# contains 8 lanes and is used for multiplayer. Small
# variant is used to get the best performance on browser
# build. Swapping is done in GameScene._ready().

# NOTE: explanation of z_index values for tilemap layers and units:
# - 0 = lvl1-flat tilemap layer, this is for floor tiles on
#   lvl1 elevation
# - 10 = lvl1-tall tilemap layer, this is for tall tiles
#   (walls) on lvl1 elevation
# - 10 = lvl2-flat tilemap layer, this is for floor tiles on
#   lvl2 elevation
# - 20 = lvl2-tall tilemap layer, this is for tall tiles
#   (walls) on lvl2 elevation
#
# Buildable area tiles have z_index of 12, so that they are:
# - above lvl2 flat tiles
# - above lvl2 flat decoration tiles
# - below lvl2 units and tall tiles
#
# Note that lvl2-flat layer has same z_index as lvl1-tall
# but it has y-sort origin of 192. This effectively makes
# the floor tiles placed on lvl2-flat act the same as
# lvl1-tall tiles. Imagine it as a transparent cube with a
# floor tile on top. Making lvl2-flat have z_index of 20
# would not work because lvl2 floor tiles would draw
# over tall decorations like trees, placed on lvl1.
# 
# For decoration tilemap, the z_indexes is similar, but for
# flat layers, the z_index is +1 greater than tilemap flat
# layers. This is so that flat decorations like vines are
# always drawn above tilemap flat tiles. For example:
# - 0 = lvl1-flat tilemap layer
# - 1 = lvl1-flat decoration layer
# 
# Ground creeps have z_index of 10, so that they are:
# - above lvl1 flat tiles
# - y-sorted with lvl1 tall tiles and lvl2 flat tiles
# - below lvl2 tall tiles
# 
# Ground creeps can be temporarily elevated with tower
# abilities. In such cases, their z_index gains a +10 and
# becomes 20. Elevated creeps are:
# - above all lvl1 tiles
# - above lvl2 flat tiles
# - y-sorted with lvl2 tall tiles
# 
# Air creeps have z_index of 21, so that they are:
# - above all tilemap and decoration tiles
# - above temporarily elevated creeps
# - above towers
# 
# Towers have z_index of 20, so that they are:
# - above lvl2 flat tiles
# - y-sorted with lvl2 tall tiles
# - below air creeps
# 
# Corpses have z_index of 10, so that they are:
# - above lvl1 flat tiles
# - above lvl1 decoration flat tiles
# - y-sorted with lvl1 tall tiles


@export var _camera_limits: Polygon2D
@export var _ground_indicator_map: TileMap

# These four pairs of roads cross in the four corners of the original map.
# Both sides of each junction form a single player's defense area.
const GATE_NAMES := ["东北门", "东南门", "西南门", "西北门"]
const Waypost := preload("res://src/map/alliance_waypost.gd")
const CROSSROADS := [Vector2(-639, 1287), Vector2(-638, 3848), Vector2(-5761, 3851), Vector2(-5760, 1286)]
var _gate_slots: Array[int] = []
var _inside_area_ids: Array[int] = []
var _relay_posts: Dictionary = {}


#########################
###     Built-in      ###
#########################

func _ready():
	EventBus.player_started_build_process.connect(_on_player_started_build_process)
	EventBus.player_stopped_build_process.connect(_on_player_stopped_build_process)


#########################
###       Public      ###
#########################

func get_camera_limits() -> Polygon2D:
	return _camera_limits


func configure_alliance_lanes(player_count: int):
	# Two defenders face each other across the city. Three/four take
	# successive gates around its perimeter. Player IDs stay contiguous.
	_gate_slots.assign([0, 2] if player_count == 2 else [0, 1, 2, 3])
	_gate_slots.resize(player_count)
	var lane_order: Array[int] = []
	for gate in _gate_slots:
		lane_order.append(gate * 2)
	for lane_id in range(8):
		if !lane_order.has(lane_id):
			lane_order.append(lane_id)
	for gate in _gate_slots:
		_inside_area_ids.append(lane_order.find(gate * 2 + 1))
	for group_name in ["wave_paths", "camera_origins", "buildable_areas"]:
		for marker in get_tree().get_nodes_in_group(group_name):
			marker.player_id = lane_order.find(marker.player_id)


func mark_alliance_lanes(players: Array[Player]):
	for player in players:
		var id := player.get_id()
		var gate: int = _gate_slots[id]
		var title: String = "%s · %d号防区" % [GATE_NAMES[gate], id + 1]
		var path := Utils.find_creep_path(player, false)
		_add_waypost(path.curve.get_point_position(0), GATE_NAMES[gate], "敌军入口", player.get_color())
		_add_waypost(CROSSROADS[gate], "十字路口", title, player.get_color())
		for origin in get_tree().get_nodes_in_group("camera_origins"):
			if origin.player_id == id:
				_relay_posts[id] = _add_waypost(origin.position + Vector2(0, -150), title, "", player.get_color())
				break
	_update_relay_posts()
	PlayerManager.player_dropped.connect(_update_relay_posts)
	var team := players[0].get_team()
	var city := _add_waypost(Vector2(-3200, 2560), "人族主城", "城防 " + team.get_lives_string(), Color("#eac880"))
	team.lives_changed.connect(func():
		city.caption = "城防 " + team.get_lives_string()
		city.queue_redraw())


func _update_relay_posts(_departed_id: int = -1):
	var remaining := PlayerManager.get_undropped_player_list()
	for id in _relay_posts:
		var post: Waypost = _relay_posts[id]
		var index := remaining.find(PlayerManager.get_player(id))
		if index < 0:
			post.caption = "守卫已离开"
		elif remaining.size() == 1:
			post.caption = "失守后扣城防"
		else:
			var next := remaining[(index + 1) % remaining.size()]
			post.caption = "下一防区 → %s" % GATE_NAMES[_gate_slots[next.get_id()]]
		post.queue_redraw()


func _add_waypost(pos: Vector2, title: String, detail: String, tint: Color) -> Waypost:
	var marker := Waypost.new()
	marker.position = pos
	marker.heading = title
	marker.caption = detail
	marker.tint = tint.lightened(0.25)
	add_child(marker)
	return marker


func get_buildable_cells(player: Player) -> Array[Vector2i]:
	var buildable_area: BuildableArea = _get_buildable_area(player.get_id())
	var buildable_cells: Array[Vector2i] = buildable_area.get_used_cells()
	if !_inside_area_ids.is_empty():
		buildable_cells.append_array(_get_buildable_area(_inside_area_ids[player.get_id()]).get_used_cells())

	return buildable_cells


func pos_is_on_ground(pos: Vector2) -> bool:
	var map_pos = _ground_indicator_map.local_to_map(pos)
	var tile_data_at_pos: TileData = _ground_indicator_map.get_cell_tile_data(0, map_pos)
	var tile_exists: bool = tile_data_at_pos != null

	return tile_exists


# NOTE: if "allow_shared_build_space" option is enabled,
# then need to make all local team's players buildable areas
# visible.
func _set_buildable_area_visible(value: bool):
	var local_player: Player = PlayerManager.get_local_player()
	var local_team: Team = local_player.get_team()
	var allow_shared_build_space: bool = local_team.get_allow_shared_build_space()

	var player_list: Array[Player] = []
	if allow_shared_build_space:
		player_list = local_team.get_players()
	else:
		player_list.append(local_player)

	for the_player in player_list:
		var buildable_area: BuildableArea = _get_buildable_area(the_player.get_id())
		buildable_area.visible = value
		if !_inside_area_ids.is_empty():
			_get_buildable_area(_inside_area_ids[the_player.get_id()]).visible = value


#########################
###      Private      ###
#########################

func _get_buildable_area(id: int) -> BuildableArea:
	var buildable_area_list: Array = get_tree().get_nodes_in_group("buildable_areas")

	for buildable_area in buildable_area_list:
		var player_match: bool = buildable_area.player_id == id

		if player_match:
			return buildable_area

	return null


#########################
###     Callbacks     ###
#########################

func _on_player_started_build_process():
	_set_buildable_area_visible(true)


func _on_player_stopped_build_process():
	_set_buildable_area_visible(false)
