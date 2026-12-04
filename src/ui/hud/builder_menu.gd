class_name BuilderMenu extends PanelContainer


# NOTE: the buttons for this menu are created
# programmatically inside _ready().


signal finished()


@export var _beginner_container: GridContainer
@export var _advanced_container: GridContainer
@export var _specialist_container: GridContainer
@export var _hardcore_container: GridContainer


var _builder_id: int


func _ready():
	if HumanDefense.active():
		_create_profession_menu()
		return

	var builder_list: Array = BuilderProperties.get_id_list()
	
	for builder in builder_list:
		var short_name: String = BuilderProperties.get_short_name(builder)

		if short_name == "none":
			continue

		var display_name: String = BuilderProperties.get_display_name(builder)
		var description: String = BuilderProperties.get_description(builder)
		var required_level: int = BuilderProperties.get_required_level(builder)
		var local_player_level: int = Utils.get_local_player_level()
		var builder_is_unlocked: bool = local_player_level >= required_level

		var builder_tooltip: String
		if builder_is_unlocked:
			builder_tooltip = "%s\n \n%s" % [display_name, description]
		else:
			builder_tooltip = "[color=GOLD]%s[/color] [color=RED]%d[/color]\n \n%s\n \n%s" % [tr("BUILDER_REQUIRED_LEVEL"), required_level, display_name, description]
		
		var button: Button = Preloads.builder_button_scene.instantiate()
		var icon_path: String = BuilderProperties.get_icon_path(builder)
		button.icon = load(icon_path)
		button.tooltip_text = builder_tooltip
		button.pressed.connect(_on_generic_button_pressed.bind(builder))
		button.disabled = !builder_is_unlocked
		
		var container_for_button: GridContainer
		var builder_tier: BuilderTier.enm = BuilderProperties.get_tier(builder)
		match builder_tier:
			BuilderTier.enm.BEGINNER: container_for_button = _beginner_container
			BuilderTier.enm.ADVANCED: container_for_button = _advanced_container
			BuilderTier.enm.SPECIALIST: container_for_button = _specialist_container
			BuilderTier.enm.HARDCORE: container_for_button = _hardcore_container
		
		container_for_button.add_child(button)


func _create_profession_menu():
	var title: Label = $VBoxContainer/Label
	title.text = "选择守城职业"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var section: VBoxContainer = _beginner_container.get_parent()
	for control in section.get_children():
		control.hide()

	var roster: GridContainer = _beginner_container
	roster.columns = 2
	roster.show()
	roster.add_theme_constant_override("h_separation", 12)
	roster.add_theme_constant_override("v_separation", 12)

	var details: Label = Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size.y = 90
	details.add_theme_font_size_override("font_size", 22)
	section.add_child(details)

	for id in HumanDefense.ROLES:
		var role: Dictionary = HumanDefense.ROLES[id]
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(280, 95)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.icon = TowerProperties.get_icon(role.towers[0])
		button.add_theme_constant_override("icon_max_width", 58)
		button.text = "%s\n%s" % [role.name, role.specialty]
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(_on_generic_button_pressed.bind(id))
		button.mouse_entered.connect(_describe_profession.bind(id, details))
		button.focus_entered.connect(_describe_profession.bind(id, details))
		roster.add_child(button)

	_describe_profession(HumanDefense.DEFAULT_ROLE, details)


func _describe_profession(builder_id: int, details: Label):
	var role: Dictionary = HumanDefense.ROLES[builder_id]
	var names: PackedStringArray = []
	for base in role.towers:
		names.append(TowerProperties.get_display_name(base))
	details.text = "%s\n\n开局可建：%s、%s　｜　第 %d 波解锁：%s" % [
		role.description, names[0], names[1], HumanDefense.ELITE_WAVE, names[2]]


func get_builder_id() -> int:
	return _builder_id

func _on_generic_button_pressed(builder_id: int):
	_builder_id = builder_id
	finished.emit()
