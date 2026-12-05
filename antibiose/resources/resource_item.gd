class_name ResourceItem
extends Resource

enum Type {
	SEIVA,
	RAIZ,
	MUSGO,
}

@export var type: Type = Type.SEIVA
@export var display_name: String = "Seiva"
@export var ui_icon: Texture2D
@export var textures: Array[Texture2D] = []
@export var placeholder_color: Color = Color.GOLD


func get_icon() -> Texture2D:
	if ui_icon != null:
		return ui_icon
	return get_random_texture()

func get_random_texture() -> Texture2D:
	var valid_textures := textures.filter(func(tex: Texture2D) -> bool: return tex != null)
	if valid_textures.is_empty():
		return null
	return valid_textures.pick_random()
