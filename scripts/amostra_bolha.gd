@tool
extends Sprite2D
## A bolha de uma skin, dentro do nó dela no mostruário. A "scale" é o tamanho
## e a "position" ou o "offset" movem o centro; o jogo usa como aparece aqui.

const Skins := preload("res://scripts/skins.gd")


func _ready() -> void:
	texture = Skins.textura_bolha()
	self_modulate.a = Skins.OPACIDADE_BOLHA
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR # A skin é "nearest"; a bolha não.


## A imagem é desenhada na hora: não vai para dentro do jogo.tscn.
func _validate_property(propriedade: Dictionary) -> void:
	if propriedade.name == "texture":
		propriedade.usage &= ~PROPERTY_USAGE_STORAGE
