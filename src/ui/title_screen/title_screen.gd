class_name TitleScreen extends Node

# Main menu for the game. Opens when the game starts.


enum Tab {
	MAIN,
	CONFIGURE_SINGLEPLAYER,
	ONLINE_MATCH_LIST,
	LAN_CONNECT_MENU,
	CREATE_ONLINE_MATCH,
	CREATE_LAN_MATCH,
	ONLINE_LOBBY,
	LAN_LOBBY,
	PROFILE,
	ENCYCLOPEDIA,
	MISSIONS,
	SETTINGS,
	CREDITS,
	LOADING,
}

@export var _tab_container: TabContainer
@export var _configure_singleplayer_menu: ConfigureSinglePlayerMenu
@export var _spacer_before_quit_button: VBoxContainer
@export var _quit_button: Button
@export var _notification_panel: NotificationPanel


#########################
###     Built-in      ###
#########################

func _ready():
	print(" \n")
	print("The messages about Basis universal can be ignored: \"Basis universal cannot unpack level 1.\".")
	print(" \n")
	
#	NOTE: show quit button only on pc platform because quit
#	function is not needed on web
	_quit_button.visible = OS.has_feature("pc")
	_spacer_before_quit_button.visible = OS.has_feature("pc")
	
	_tab_container.tab_changed.connect(_position_menu)
	_position_menu(_tab_container.current_tab)

	var notification_list: Array[String] = Globals.get_title_screen_notification_list()
	
	if !notification_list.is_empty():
		var notification_text: String = notification_list[0]
		
		_notification_panel.display_text(notification_text)
		_notification_panel.show()
		
		Globals.clear_title_screen_notification_list()
		

#########################
###       Public      ###
#########################

func _position_menu(tab_index: int):
	var center_x := 0.24 if tab_index == Tab.MAIN else 0.5
	_tab_container.anchor_left = center_x
	_tab_container.anchor_right = center_x
	_tab_container.offset_left = -265.0
	_tab_container.offset_right = 265.0
	_tab_container.offset_top = -400.0 if tab_index == Tab.MAIN else -210.0
	_tab_container.offset_bottom = 400.0 if tab_index == Tab.MAIN else 210.0


func switch_to_tab(tab: TitleScreen.Tab):
	_tab_container.current_tab = tab


# NOTE: this function transitions the game from title screen to game scene. Can be called either by client itself or the host if the game is in multiplayer mode.
@rpc("authority", "call_local", "reliable")
func start_game(player_mode: PlayerMode.enm, wave_count: int, game_mode: GameMode.enm, difficulty: Difficulty.enm, team_mode: TeamMode.enm, origin_seed: int, connection_type: Globals.ConnectionType, peer_id_list: Array, player_name_map: Dictionary):
#	NOTE: save game settings into globals so that GameScene
#	can access them
	Globals._player_mode = player_mode
	Globals._difficulty = difficulty
	Globals._wave_count = wave_count
	Globals._game_mode = game_mode
	Globals._team_mode = team_mode
	Globals._origin_seed = origin_seed
	Globals._connection_type = connection_type
#	NOTE: store the host-provided authoritative peer list so
#	that all clients set up the same player roster.
	Globals._game_peer_id_list = peer_id_list
	Globals._enet_peer_id_to_player_name = player_name_map
#	NOTE: need to add a delay so that the game properly
#	switches to displaying LOADING tab before starting
#	change_scene_to_packed()
	_tab_container.current_tab = Tab.LOADING
	await get_tree().create_timer(0.1).timeout
	
	get_tree().change_scene_to_packed(Preloads.game_scene_scene)


#########################
###     Callbacks     ###
#########################

func _on_quit_button_pressed():
	get_tree().quit()


func _on_singleplayer_button_pressed():
	_tab_container.current_tab = Tab.CONFIGURE_SINGLEPLAYER


func _on_settings_button_pressed():
	_tab_container.current_tab = Tab.SETTINGS


func _on_credits_button_pressed():
	_tab_container.current_tab = Tab.CREDITS


func _on_configure_singleplayer_menu_start_button_pressed():
	var difficulty: Difficulty.enm = _configure_singleplayer_menu.get_difficulty()
	var origin_seed: int = randi()
	Settings.set_setting(Settings.CACHED_GAME_DIFFICULTY, Difficulty.convert_to_string(difficulty))
	Settings.flush()

	var peer_id_list: Array = [multiplayer.get_unique_id()]

	start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_HUMAN, GameMode.enm.BUILD, difficulty, TeamMode.enm.HUMAN_ALLIANCE, origin_seed, Globals.ConnectionType.ENET, peer_id_list, {})


func _on_generic_tab_cancel_pressed():
	switch_to_tab(TitleScreen.Tab.MAIN)


func _on_settings_menu_ok_pressed():
	switch_to_tab(TitleScreen.Tab.MAIN)


func _on_lan_lobby_menu_back_pressed():
	_tab_container.current_tab = Tab.LAN_CONNECT_MENU


func _on_create_lan_match_menu_cancel_pressed():
	_tab_container.current_tab = Tab.LAN_CONNECT_MENU


func _on_profile_button_pressed():
	_tab_container.current_tab = Tab.PROFILE


func _on_profile_menu_close_pressed():
	_tab_container.current_tab = Tab.MAIN


func _on_create_online_match_menu_cancel_pressed():
	_tab_container.current_tab = Tab.ONLINE_MATCH_LIST


func _on_online_match_list_menu_lan_pressed() -> void:
	_tab_container.current_tab = Tab.LAN_CONNECT_MENU


func _on_profile_menu_missions_button_pressed() -> void:
	_tab_container.current_tab = Tab.MISSIONS


func _on_missions_menu_close_pressed() -> void:
	_tab_container.current_tab = Tab.PROFILE


func _on_encyclopedia_button_pressed() -> void:
	_tab_container.current_tab = Tab.ENCYCLOPEDIA


func _on_encyclopedia_menu_close_pressed() -> void:
	switch_to_tab(TitleScreen.Tab.MAIN)
