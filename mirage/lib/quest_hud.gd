extends CanvasLayer
class_name QuestHud

@export var quest_manager_path: NodePath

var _panel: PanelContainer
var _container: VBoxContainer
var _title_label: Label
var _desc_label: Label
var _objectives_container: VBoxContainer
var _manager_ref: QuestManager
var _custom_font: Font

func _ready() -> void:
	layer = 10
	_load_font()
	_build_ui()
	visible = false

	if not quest_manager_path.is_empty():
		var node: Node = get_node_or_null(quest_manager_path)
		if node is QuestManager:
			bind_manager(node as QuestManager)

func _load_font() -> void:
	const FONT_PATH: String = "res://font.ttf"
	if ResourceLoader.exists(FONT_PATH):
		var res: Resource = ResourceLoader.load(FONT_PATH)
		if res is Font:
			_custom_font = res as Font

func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = "QuestPanel"
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -340.0
	_panel.offset_top = 20.0
	_panel.offset_right = -20.0
	_panel.offset_bottom = 180.0
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_panel.grow_vertical = Control.GROW_DIRECTION_END

	var style_box: StyleBoxFlat = StyleBoxFlat.new()
	style_box.bg_color = Color(0.08, 0.09, 0.1, 0.85)
	style_box.border_color = Color(0.7, 0.55, 0.2, 0.9)
	style_box.set_border_width_all(2)
	style_box.set_corner_radius_all(4)
	style_box.content_margin_left = 12.0
	style_box.content_margin_right = 12.0
	style_box.content_margin_top = 10.0
	style_box.content_margin_bottom = 10.0
	_panel.add_theme_stylebox_override("panel", style_box)

	_container = VBoxContainer.new()
	_container.name = "MainVBox"
	_container.alignment = BoxContainer.ALIGNMENT_BEGIN
	_panel.add_child(_container)

	_title_label = Label.new()
	_title_label.name = "QuestTitle"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_label.text_direction = Control.TEXT_DIRECTION_RTL
	_title_label.add_theme_color_override("font_color", Color(0.95, 0.78, 0.35, 1.0))
	_title_label.add_theme_font_size_override("font_size", 16)
	if is_instance_valid(_custom_font):
		_title_label.add_theme_font_override("font", _custom_font)
	_container.add_child(_title_label)

	_desc_label = Label.new()
	_desc_label.name = "QuestDesc"
	_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_desc_label.text_direction = Control.TEXT_DIRECTION_RTL
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75, 1.0))
	_desc_label.add_theme_font_size_override("font_size", 12)
	if is_instance_valid(_custom_font):
		_desc_label.add_theme_font_override("font", _custom_font)
	_container.add_child(_desc_label)

	var separator: HSeparator = HSeparator.new()
	separator.add_theme_constant_override("separation", 8)
	_container.add_child(separator)

	_objectives_container = VBoxContainer.new()
	_objectives_container.name = "ObjectivesVBox"
	_container.add_child(_objectives_container)

	add_child(_panel)

func bind_manager(manager: QuestManager) -> void:
	if is_instance_valid(_manager_ref):
		if _manager_ref.quest_started.is_connected(_on_quest_started):
			_manager_ref.quest_started.disconnect(_on_quest_started)
		if _manager_ref.quest_progress.is_connected(_on_quest_progress):
			_manager_ref.quest_progress.disconnect(_on_quest_progress)
		if _manager_ref.quest_completed.is_connected(_on_quest_completed):
			_manager_ref.quest_completed.disconnect(_on_quest_completed)

	_manager_ref = manager
	if is_instance_valid(_manager_ref):
		_manager_ref.quest_started.connect(_on_quest_started)
		_manager_ref.quest_progress.connect(_on_quest_progress)
		_manager_ref.quest_completed.connect(_on_quest_completed)
		_refresh_display()

func _on_quest_started(_quest_id: String) -> void:
	_refresh_display()

func _on_quest_progress(_quest_id: String, _obj_id: String, _current: int, _total: int) -> void:
	_refresh_display()

func _on_quest_completed(_quest_id: String) -> void:
	_refresh_display()

func _refresh_display() -> void:
	if not is_instance_valid(_manager_ref):
		visible = false
		return

	var active_quests: Array[Dictionary] = _manager_ref.get_active()
	if active_quests.is_empty():
		visible = false
		return

	var current_quest: Dictionary = active_quests[0]
	_title_label.text = str(current_quest.get("title", ""))
	_desc_label.text = str(current_quest.get("desc", ""))
	if _title_label.text == "" or (current_quest.get("objectives", []) as Array).is_empty():
		visible = false
		return

	for child: Node in _objectives_container.get_children():
		child.queue_free()

	var objectives: Array = current_quest.get("objectives", []) as Array
	for obj_v: Variant in objectives:
		if not (obj_v is Dictionary):
			continue
		var obj: Dictionary = obj_v as Dictionary
		var obj_text: String = str(obj.get("text", ""))
		var current: int = int(obj.get("current", 0))
		var total: int = int(obj.get("count", 1))

		var obj_label: Label = Label.new()
		obj_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		obj_label.text_direction = Control.TEXT_DIRECTION_RTL
		obj_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_instance_valid(_custom_font):
			obj_label.add_theme_font_override("font", _custom_font)

		if current >= total:
			obj_label.text = "✓ " + obj_text + " [" + str(current) + "/" + str(total) + "]"
			obj_label.add_theme_color_override("font_color", Color(0.4, 0.85, 0.4, 0.8))
			obj_label.add_theme_font_size_override("font_size", 12)
		else:
			obj_label.text = "• " + obj_text + " [" + str(current) + "/" + str(total) + "]"
			obj_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1.0))
			obj_label.add_theme_font_size_override("font_size", 13)

		_objectives_container.add_child(obj_label)

	visible = true
