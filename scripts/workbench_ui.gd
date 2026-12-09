extends Control
## Workbench crafting and upgrade menu UI.

signal closed

var _workbench: Node
var _inventory: Inventory

@onready var _title_label: Label = $Panel/VBox/Header/TitleLabel
@onready var _resources_label: Label = $Panel/VBox/ResourcesLabel
@onready var _upgrade_info: Label = $Panel/VBox/UpgradeBox/UpgradeInfo
@onready var _upgrade_button: Button = $Panel/VBox/UpgradeBox/UpgradeButton
@onready var _recipes_list: VBoxContainer = $Panel/VBox/Scroll/RecipesList
@onready var _status_label: Label = $Panel/VBox/StatusLabel


func _ready() -> void:
	visible = false
	$Panel/VBox/Header/CloseButton.pressed.connect(close_menu)
	_upgrade_button.pressed.connect(_on_upgrade_pressed)


func open_for(workbench: Node, inventory: Inventory) -> void:
	_workbench = workbench
	_inventory = inventory
	_status_label.text = ""
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	refresh()


func close_menu() -> void:
	if not visible:
		return
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()


func refresh() -> void:
	if _workbench == null or _inventory == null:
		return

	var wb_level: int = int(_workbench.level)
	_title_label.text = "Верстак — Уровень %d / %d" % [wb_level, _workbench.MAX_LEVEL]

	var logs := _inventory.get_item_count("log")
	var stones := _inventory.get_item_count("stone")
	var saplings := _inventory.get_item_count("sapling")
	_resources_label.text = "Ваши ресурсы:  Брёвна: %d   |   Камни: %d   |   Саженцы: %d" % [logs, stones, saplings]

	if _workbench.can_upgrade():
		var upg_cost: Dictionary = _workbench.get_upgrade_cost()
		_upgrade_info.text = "Улучшение до ур. %d:  %s" % [wb_level + 1, ItemDB.format_costs(upg_cost)]
		_upgrade_button.text = "Улучшить верстак"
		_upgrade_button.disabled = not _inventory.has_items(upg_cost)
	else:
		_upgrade_info.text = "Верстак улучшен до максимального уровня!"
		_upgrade_button.text = "Максимум"
		_upgrade_button.disabled = true

	for child in _recipes_list.get_children():
		child.queue_free()

	for recipe in ItemDB.RECIPES:
		_add_recipe_row(recipe, wb_level)


func _add_recipe_row(recipe: Dictionary, wb_level: int) -> void:
	var item_id: String = recipe["result"]
	var count: int = int(recipe["count"])
	var min_level: int = int(recipe["min_level"])
	var costs: Dictionary = recipe["costs"]
	var desc: String = recipe["desc"]

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var badge := ColorRect.new()
	badge.custom_minimum_size = Vector2(36, 36)
	badge.color = ItemDB.get_item_color(item_id)
	row.add_child(badge)

	var info_box := VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var name_lbl := Label.new()
	name_lbl.text = "%s — %s" % [ItemDB.get_item_name(item_id), desc]
	name_lbl.add_theme_font_size_override("font_size", 15)
	info_box.add_child(name_lbl)

	var cost_lbl := Label.new()
	var req_text := "Нужно: %s" % ItemDB.format_costs(costs)
	if wb_level < min_level:
		req_text += "   [Требуется верстак ур. %d]" % min_level
		cost_lbl.add_theme_color_override("font_color", Color(0.95, 0.55, 0.45))
	else:
		cost_lbl.add_theme_color_override("font_color", Color(0.82, 0.85, 0.88))
	cost_lbl.text = req_text
	cost_lbl.add_theme_font_size_override("font_size", 13)
	info_box.add_child(cost_lbl)

	row.add_child(info_box)

	var craft_btn := Button.new()
	craft_btn.custom_minimum_size = Vector2(120, 36)
	if wb_level < min_level:
		craft_btn.text = "Ур. %d" % min_level
		craft_btn.disabled = true
	else:
		craft_btn.text = "Создать"
		var can_craft := _inventory.has_items(costs) and _inventory.can_accept_item(item_id, count)
		craft_btn.disabled = not can_craft
		craft_btn.pressed.connect(_on_craft_pressed.bind(recipe))
	row.add_child(craft_btn)

	_recipes_list.add_child(row)


func _on_craft_pressed(recipe: Dictionary) -> void:
	if _workbench == null or _inventory == null:
		return
	var item_id: String = recipe["result"]
	var count: int = int(recipe["count"])
	var costs: Dictionary = recipe["costs"]
	var min_level: int = int(recipe["min_level"])

	if int(_workbench.level) < min_level:
		_status_label.text = "Нужен верстак уровня %d!" % min_level
		return
	if not _inventory.can_accept_item(item_id, count):
		_status_label.text = "Инвентарь заполнен!"
		return
	if not _inventory.consume_costs(costs):
		_status_label.text = "Не хватает ресурсов!"
		return

	_inventory.add_item(item_id, count)
	_status_label.text = "Создано: %s!" % ItemDB.get_item_name(item_id)
	refresh()


func _on_upgrade_pressed() -> void:
	if _workbench == null or _inventory == null or not _workbench.can_upgrade():
		return
	var cost: Dictionary = _workbench.get_upgrade_cost()
	if not _inventory.consume_costs(cost):
		_status_label.text = "Не хватает ресурсов для улучшения!"
		return
	if _workbench.upgrade_level():
		_status_label.text = "Верстак улучшен до уровня %d!" % int(_workbench.level)
	refresh()
