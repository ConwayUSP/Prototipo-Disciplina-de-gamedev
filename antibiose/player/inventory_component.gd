class_name InventoryComponent
extends Node2D

signal inventory_changed(type: ResourceItem.Type, new_amount: int)

@onready var _pickup_area: Area2D = $PickupArea

# Guarda a quantidade de cada recurso
var _counts: Dictionary = {
	ResourceItem.Type.SEIVA: 0,
	ResourceItem.Type.RAIZ: 0,
	ResourceItem.Type.MUSGO: 0,
}


func _physics_process(_delta: float) -> void:
	for area in _pickup_area.get_overlapping_areas():
		var drop := area.get_parent() as ResourceDrop
		if drop != null and drop.can_be_collected():
			var item := drop.collect()
			add_resource(item.type, 1)


func add_resource(type: ResourceItem.Type, amount: int = 1) -> void:
	_counts[type] = _counts.get(type, 0) + amount
	inventory_changed.emit(type, _counts[type])
	print("Inventário -> Seivas: %d | Raízes: %d | Musgos: %d" % [
		_counts[ResourceItem.Type.SEIVA],
		_counts[ResourceItem.Type.RAIZ],
		_counts[ResourceItem.Type.MUSGO],
	])


func get_amount(type: ResourceItem.Type) -> int:
	return _counts.get(type, 0)
