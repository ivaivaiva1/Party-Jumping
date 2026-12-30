extends Control
## Seletor de skin de uma vaga: botões para voltar e avançar, com a skin no meio.

signal mudou

const Skins := preload("res://scripts/skins.gd")

var vaga: Dictionary ## {"bot": bool, "skin": String}; a escolha é guardada nela.
var cor := Color(1, 0.36, 0.26) ## A do quadrado.
var anterior := Button.new()
var proxima := Button.new()
var _quadrado := ColorRect.new()
var _sprite := AnimatedSprite2D.new()
var _nome := Label.new()


func _ready() -> void:
	size = Vector2(260, 130)
	for dados: Array in [[anterior, "<", 10.0, -1], [proxima, ">", 200.0, 1]]:
		var botao: Button = dados[0]
		botao.text = dados[1]
		botao.position = Vector2(dados[2], 20)
		botao.size = Vector2(50, 60)
		botao.add_theme_font_size_override("font_size", 30)
		botao.pressed.connect(_trocar.bind(dados[3]))
		add_child(botao)
	_quadrado.color = cor
	_quadrado.position = Vector2(98, 18)
	_quadrado.size = Vector2(64, 64)
	add_child(_quadrado)
	_sprite.position = Vector2(130, 50)
	_sprite.scale = Vector2(3, 3)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_nome.position = Vector2(0, 102)
	_nome.size = Vector2(260, 28)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.add_theme_font_size_override("font_size", 18)
	add_child(_nome)
	_mostrar()


func _trocar(passo: int) -> void:
	var nomes := Skins.lista()
	vaga.skin = nomes[posmod(nomes.find(vaga.skin) + passo, nomes.size())]
	_mostrar()
	mudou.emit()


func _mostrar() -> void:
	var nome: String = vaga.skin
	_quadrado.visible = nome == ""
	_sprite.visible = nome != ""
	_nome.text = "Quadrado" if nome == "" else Skins.nome_visivel(nome)
	if nome != "":
		_sprite.sprite_frames = Skins.quadros(nome)
		_sprite.flip_h = _sprite.sprite_frames.get_meta("ao_contrario", false)
		_sprite.play("parado")
