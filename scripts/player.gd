extends CharacterBody3D
## First-person survival player with 9-slot inventory, harvesting, sapling planting,
## campfire fueling, and workbench crafting/upgrading.

@export var walk_speed: float = 5.5
@export var sprint_speed: float = 9.0
@export var jump_velocity: float = 5.2
@export var mouse_sensitivity: float = 0.0022
@export var acceleration: float = 12.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _pitch: float = 0.0
var _swing_cooldown: float = 0.0
var _toast_timer: float = 0.0
var _swing_tween: Tween
var _slot_panels: Array[PanelContainer] = []
var _slot_badges: Array[ColorRect] = []
var _slot_shorts: Array[Label] = []
var _slot_counts: Array[Label] = []

@onready var _head: Node3D = $Head
@onready var _raycast: RayCast3D = $Head/Camera3D/InteractRay
@onready var _held_anchor: Node3D = $Head/Camera3D/HeldItemAnchor
@onready var _pickup_area: Area3D = $PickupArea
@onready var _inventory: Inventory = $Inventory
@onready var _day_label: Label = $HUD/TopLeft/DayLabel
@onready var _prompt_label: Label = $HUD/CenterPrompt
@onready var _toast_label: Label = $HUD/ToastLabel
@onready var _selected_name_label: Label = $HUD/BottomArea/SelectedNameLabel
@onready var _hotbar_container: HBoxContainer = $HUD/BottomArea/Hotbar
@onready var _workbench_ui: Control = $HUD/WorkbenchUI


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_build_hotbar_ui()
	_inventory.inventory_changed.connect(_refresh_hotbar_ui)
	_inventory.selection_changed.connect(_on_selection_changed)
	_refresh_hotbar_ui()
	_refresh_held_item()


func _unhandled_input(event: InputEvent) -> void:
	if _workbench_ui.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			_workbench_ui.close_menu()
			get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clamp(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-85.0), deg_to_rad(85.0))
		_head.rotation.x = _pitch
		return

	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if event.button_index == MOUSE_BUTTON_LEFT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return

		match event.button_index:
			MOUSE_BUTTON_LEFT:
				_try_primary_action()
			MOUSE_BUTTON_RIGHT:
				_try_secondary_action()
			MOUSE_BUTTON_WHEEL_UP:
				_inventory.cycle_slot(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_inventory.cycle_slot(1)
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
			_inventory.select_slot(event.physical_keycode - KEY_1)
			return

	if event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if _swing_cooldown > 0.0:
		_swing_cooldown = maxf(0.0, _swing_cooldown - delta)

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_label.text = ""

	_update_day_hud()
	_update_target_prompt()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif not _workbench_ui.visible and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var direction := Vector3.ZERO
	if not _workbench_ui.visible:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		direction = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var target_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	if direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta * target_speed * 0.25)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta * target_speed * 0.25)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta * walk_speed * 0.35)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta * walk_speed * 0.35)

	move_and_slide()
	_collect_nearby_drops()

	if global_position.y < -15.0:
		global_position = Vector3(0.0, 2.0, 4.8)
		velocity = Vector3.ZERO


func _collect_nearby_drops() -> void:
	for area in _pickup_area.get_overlapping_areas():
		if area.is_in_group("dropped_item") and area.has_method("try_collect"):
			var item_name := ItemDB.get_item_name(String(area.item_id))
			var amt: int = int(area.amount)
			if area.try_collect(_inventory):
				_show_toast("+%d %s" % [amt, item_name])


func _try_primary_action() -> void:
	if _swing_cooldown > 0.0:
		return
	_swing_cooldown = 0.28
	_play_hand_swing()

	if not _raycast.is_colliding():
		return

	var target := _raycast.get_collider()
	if target == null:
		return

	var selected_id := _inventory.get_selected_item_id()
	var world := get_parent()

	if target.is_in_group("breakable_tree") and target.has_method("take_hit"):
		var dmg := ItemDB.get_tree_damage(selected_id)
		var felled: bool = target.take_hit(dmg, world)
		if felled:
			_show_toast("Дерево срублено: +3 бревна, +1 саженец")
	elif target.is_in_group("breakable_rock") and target.has_method("take_hit"):
		var dmg := ItemDB.get_rock_damage(selected_id)
		var bonus := ItemDB.get_bonus_stone(selected_id)
		var broken: bool = target.take_hit(dmg, world, bonus)
		if broken:
			_show_toast("Камень разбит: +%d камня" % (2 + bonus))


func _try_secondary_action() -> void:
	if _inventory.get_selected_item_id() != "sapling":
		return
	if not _raycast.is_colliding():
		return

	var target := _raycast.get_collider()
	if target == null or not target.is_in_group("terrain"):
		return
	if _raycast.get_collision_normal().y < 0.65:
		_show_toast("Слишком крутой склон для посадки")
		return

	var hit_point := _raycast.get_collision_point()
	var world := get_parent()
	if world != null and world.has_method("plant_sapling"):
		if _inventory.consume_selected(1):
			world.plant_sapling(hit_point)
			_show_toast("Саженец посажен! Вырастет через 1 день")


func _try_interact() -> void:
	if not _raycast.is_colliding():
		return
	var target := _raycast.get_collider()
	if target == null:
		return

	if target.is_in_group("workbench"):
		_workbench_ui.open_for(target, _inventory)
	elif target.is_in_group("campfire"):
		if int(target.fire_level) >= int(target.MAX_LEVEL):
			_show_toast("Костёр уже горит на максимуме!")
		elif _inventory.remove_item("log", 1):
			target.add_fuel()
			_show_toast("Костёр усилен: %s" % target.get_level_label())
		else:
			_show_toast("Нужно бревно, чтобы разжечь костёр сильнее")
	elif target.is_in_group("dropped_item") and target.has_method("try_collect"):
		var item_name := ItemDB.get_item_name(String(target.item_id))
		var amt: int = int(target.amount)
		if target.try_collect(_inventory):
			_show_toast("+%d %s" % [amt, item_name])


func _update_day_hud() -> void:
	var world := get_parent()
	if world == null or not world.has_method("get_time_info"):
		return
	var info: Dictionary = world.get_time_info()
	_day_label.text = "День %d  •  %s  (%s)" % [
		int(info["day"]),
		String(info["phase_label"]),
		_format_seconds(int(info["remaining_sec"])),
	]


func _update_target_prompt() -> void:
	if _workbench_ui.visible or not _raycast.is_colliding():
		_prompt_label.text = ""
		return

	var target := _raycast.get_collider()
	if target == null:
		_prompt_label.text = ""
		return

	if target.is_in_group("breakable_tree"):
		_prompt_label.text = "[ЛКМ] Рубить дерево (%d/%d)" % [int(target.hp), int(target.max_hp)]
	elif target.is_in_group("breakable_rock"):
		_prompt_label.text = "[ЛКМ] Добыть камень (%d/%d)" % [int(target.hp), int(target.max_hp)]
	elif target.is_in_group("workbench"):
		_prompt_label.text = "[E] Открыть верстак (Уровень %d)" % int(target.level)
	elif target.is_in_group("campfire"):
		var label: String = target.get_level_label()
		if int(target.fire_level) < int(target.MAX_LEVEL):
			if _inventory.get_item_count("log") > 0:
				_prompt_label.text = "[E] Подбросить бревно (Костёр: %s)" % label
			else:
				_prompt_label.text = "Костёр: %s (нужно бревно, чтобы усилить)" % label
		else:
			_prompt_label.text = "Костёр: %s (максимум)" % label
	elif target.is_in_group("planted_sapling") and target.has_method("get_remaining_seconds"):
		_prompt_label.text = "Саженец — вырастет через %s" % _format_seconds(int(target.get_remaining_seconds()))
	elif target.is_in_group("dropped_item"):
		_prompt_label.text = "[E] Подобрать: %s ×%d" % [ItemDB.get_item_name(String(target.item_id)), int(target.amount)]
	elif target.is_in_group("terrain") and _inventory.get_selected_item_id() == "sapling":
		_prompt_label.text = "[ПКМ] Посадить саженец"
	else:
		_prompt_label.text = ""


func _on_selection_changed(_slot_index: int) -> void:
	_refresh_hotbar_ui()
	_refresh_held_item()


func _refresh_held_item() -> void:
	for child in _held_anchor.get_children():
		child.queue_free()

	var item_id := _inventory.get_selected_item_id()
	if item_id.is_empty():
		return

	var visual := ItemDB.create_item_visual(item_id)
	visual.scale = Vector3.ONE * 0.72
	_held_anchor.add_child(visual)


func _play_hand_swing() -> void:
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	_held_anchor.rotation = Vector3.ZERO
	_swing_tween = create_tween()
	_swing_tween.tween_property(_held_anchor, "rotation:x", deg_to_rad(-55.0), 0.08)
	_swing_tween.tween_property(_held_anchor, "rotation:x", 0.0, 0.16)


func _build_hotbar_ui() -> void:
	for i in range(Inventory.SLOT_COUNT):
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(56, 56)

		var root_ctrl := Control.new()
		root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.add_child(root_ctrl)

		var badge := ColorRect.new()
		badge.set_anchors_preset(Control.PRESET_CENTER)
		badge.offset_left = -16
		badge.offset_top = -16
		badge.offset_right = 16
		badge.offset_bottom = 16
		badge.visible = false
		root_ctrl.add_child(badge)

		var short_lbl := Label.new()
		short_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		short_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		short_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		short_lbl.add_theme_font_size_override("font_size", 13)
		short_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		short_lbl.add_theme_constant_override("shadow_offset_x", 1)
		short_lbl.add_theme_constant_override("shadow_offset_y", 1)
		root_ctrl.add_child(short_lbl)

		var key_lbl := Label.new()
		key_lbl.offset_left = 4
		key_lbl.offset_top = 1
		key_lbl.text = str(i + 1)
		key_lbl.add_theme_font_size_override("font_size", 11)
		key_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82))
		root_ctrl.add_child(key_lbl)

		var count_lbl := Label.new()
		count_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		count_lbl.offset_left = -30
		count_lbl.offset_top = -18
		count_lbl.offset_right = -4
		count_lbl.offset_bottom = -2
		count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count_lbl.add_theme_font_size_override("font_size", 12)
		count_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
		count_lbl.add_theme_constant_override("shadow_offset_x", 1)
		count_lbl.add_theme_constant_override("shadow_offset_y", 1)
		root_ctrl.add_child(count_lbl)

		_hotbar_container.add_child(panel)
		_slot_panels.append(panel)
		_slot_badges.append(badge)
		_slot_shorts.append(short_lbl)
		_slot_counts.append(count_lbl)


func _refresh_hotbar_ui() -> void:
	for i in range(Inventory.SLOT_COUNT):
		var slot: Dictionary = _inventory.slots[i]
		var item_id: String = String(slot["id"])
		var count: int = int(slot["count"])
		var is_selected := i == _inventory.selected_slot

		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.10, 0.12, 0.15, 0.85) if not is_selected else Color(0.22, 0.25, 0.30, 0.94)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = Color(0.95, 0.82, 0.36) if is_selected else Color(0.32, 0.36, 0.42)
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_right = 6
		style.corner_radius_bottom_left = 6
		_slot_panels[i].add_theme_stylebox_override("panel", style)

		if item_id.is_empty() or count <= 0:
			_slot_badges[i].visible = false
			_slot_shorts[i].text = ""
			_slot_counts[i].text = ""
		else:
			_slot_badges[i].visible = true
			_slot_badges[i].color = ItemDB.get_item_color(item_id)
			_slot_shorts[i].text = ItemDB.get_short_label(item_id)
			_slot_counts[i].text = str(count) if count > 1 else ""

	var sel_id := _inventory.get_selected_item_id()
	_selected_name_label.text = ItemDB.get_item_name(sel_id) if not sel_id.is_empty() else "Пустая рука"
	_refresh_held_item()


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_timer = 2.4


func _format_seconds(total_sec: int) -> String:
	var mins := total_sec / 60
	var secs := total_sec % 60
	return "%02d:%02d" % [mins, secs]
