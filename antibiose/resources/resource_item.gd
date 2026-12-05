class_name ResourceItem
extends Resource

enum Type {
	SEIVA,
	RAIZ,
	MUSGO,
}

@export var type: Type = Type.SEIVA
@export var display_name: String = "Seiva"
@export var textures: Array[Texture2D] = []
@export var placeholder_color: Color = Color.GOLD


func get_random_texture() -> Texture2D:
	var valid_textures := textures.filter(func(tex: Texture2D) -> bool: return tex != null)
	if valid_textures.is_empty():
		return null
	return valid_textures.pick_random()
