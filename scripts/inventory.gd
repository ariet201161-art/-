class_name Inventory
extends Node
## 9-slot hotbar inventory supporting stacking, selection, and crafting cost checks.

signal inventory_changed
signal selection_changed(slot_index: int)

const SLOT_COUNT: int = 9

var slots: Array[Dictionary] = []
var selected_slot: int = 0


func _init() -> void:
	for i in range(SLOT_COUNT):
		slots.append({"id": "", "count": 0})


func select_slot(index: int) -> void:
	var clamped := clampi(index, 0, SLOT_COUNT - 1)
	if clamped == selected_slot:
		return
	selected_slot = clamped
	selection_changed.emit(selected_slot)


func cycle_slot(delta: int) -> void:
	var next_slot := posmod(selected_slot + delta, SLOT_COUNT)
	select_slot(next_slot)


func get_selected_slot() -> Dictionary:
	return slots[selected_slot]


func get_selected_item_id() -> String:
	return String(slots[selected_slot].get("id", ""))


func add_item(item_id: String, amount: int = 1) -> int:
	if item_id.is_empty() or amount <= 0:
		return amount

	var max_stack := ItemDB.get_max_stack(item_id)
	var remaining := amount

	# First fill existing stacks of the same item.
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i]["id"] == item_id and slots[i]["count"] < max_stack:
			var space := max_stack - int(slots[i]["count"])
			var to_add := mini(space, remaining)
			slots[i]["count"] += to_add
			remaining -= to_add

	# Then place into empty slots.
	for i in range(SLOT_COUNT):
		if remaining <= 0:
			break
		if slots[i]["id"] == "":
			var to_add := mini(max_stack, remaining)
			slots[i]["id"] = item_id
			slots[i]["count"] = to_add
			remaining -= to_add

	if remaining != amount:
		inventory_changed.emit()

	return remaining


func consume_selected(amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var slot := slots[selected_slot]
	if slot["id"] == "" or int(slot["count"]) < amount:
		return false
	slot["count"] -= amount
	if int(slot["count"]) <= 0:
		slot["id"] = ""
		slot["count"] = 0
	inventory_changed.emit()
	return true


func get_item_count(item_id: String) -> int:
	var total := 0
	for slot in slots:
		if slot["id"] == item_id:
			total += int(slot["count"])
	return total


func remove_item(item_id: String, amount: int = 1) -> bool:
	if get_item_count(item_id) < amount:
		return false
	var remaining := amount
	for i in range(SLOT_COUNT - 1, -1, -1):
		if remaining <= 0:
			break
		if slots[i]["id"] == item_id:
			var take := mini(int(slots[i]["count"]), remaining)
			slots[i]["count"] -= take
			remaining -= take
			if int(slots[i]["count"]) <= 0:
				slots[i]["id"] = ""
				slots[i]["count"] = 0
	inventory_changed.emit()
	return true


func has_items(costs: Dictionary) -> bool:
	for item_id in costs:
		if get_item_count(String(item_id)) < int(costs[item_id]):
			return false
	return true


func consume_costs(costs: Dictionary) -> bool:
	if not has_items(costs):
		return false
	for item_id in costs:
		remove_item(String(item_id), int(costs[item_id]))
	return true


func can_accept_item(item_id: String, amount: int = 1) -> bool:
	var max_stack := ItemDB.get_max_stack(item_id)
	var capacity := 0
	for slot in slots:
		if slot["id"] == "":
			capacity += max_stack
		elif slot["id"] == item_id:
			capacity += max_stack - int(slot["count"])
	return capacity >= amount
