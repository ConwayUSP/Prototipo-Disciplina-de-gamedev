class_name ResourceHUD
extends CanvasLayer

@export var inventory: InventoryComponent

@export_group("Resource Data")
@export var seiva_item: ResourceItem
@export var raiz_item: ResourceItem
@export var musgo_item: ResourceItem

@onready var _seiva_icon: TextureRect = $MarginContainer/PanelContainer/VBoxContainer/SeivaCounter/Icon
@onready var _seiva_label: Label = $MarginContainer/PanelContainer/VBoxContainer/SeivaCounter/CountLabel

@onready var _raiz_icon: TextureRect = $MarginContainer/PanelContainer/VBoxContainer/RaizCounter/Icon
@onready var _raiz_label: Label = $MarginContainer/PanelContainer/VBoxContainer/RaizCounter/CountLabel

@onready var _musgo_icon: TextureRect = $MarginContainer/PanelContainer/VBoxContainer/MusgoCounter/Icon
@onready var _musgo_label: Label = $MarginContainer/PanelContainer/VBoxContainer/MusgoCounter/CountLabel

var _labels_by_type: Dictionary = {}


func _ready() -> void:
	_labels_by_type = {
		ResourceItem.Type.SEIVA: _seiva_label,
		ResourceItem.Type.RAIZ: _raiz_label,
		ResourceItem.Type.MUSGO: _musgo_label,
	}

	_apply_icon(_seiva_icon, seiva_item)
	_apply_icon(_raiz_icon, raiz_item)
	_apply_icon(_musgo_icon, musgo_item)

	if inventory != null:
		inventory.inventory_changed.connect(_on_inventory_changed)
		_refresh_all()


func _apply_icon(target_rect: TextureRect, item: ResourceItem) -> void:
	if item != null:
		target_rect.texture = item.get_icon()


func _refresh_all() -> void:
	for type: ResourceItem.Type in _labels_by_type:
		_labels_by_type[type].text = str(inventory.get_amount(type))


func _on_inventory_changed(type: ResourceItem.Type, new_amount: int) -> void:
	if _labels_by_type.has(type):
		_labels_by_type[type].text = str(new_amount)
