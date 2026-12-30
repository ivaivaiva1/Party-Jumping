extends Control
## Seletor de skin do menu: botões para voltar e avançar, com a skin no meio.

const Skins := preload("res://scripts/skins.gd")
const COR_QUADRADO := Color(1, 0.36, 0.26)

var jogador := 0 ## 0 é o player 1, 1 é o player 2.
var anterior := Button.new()
var proxima := Button.new()
var _quadrado := ColorRect.new()
var _sprite := AnimatedSprite2D.new()
var _nome := Label.new()


func _ready() -> void:
	name = "SeletorSkin" if jogador == 0 else "SeletorSkin2"
	position = Vector2(140 if jogador == 0 else 860, 340) # Um de cada lado dos botões.
	size = Vector2(280, 196)
	var titulo := Label.new()
	titulo.text = "Skin do Player %d" % (jogador + 1)
	titulo.size = Vector2(280, 30)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 22)
	add_child(titulo)
	for dados: Array in [[anterior, "<", 0.0, -1], [proxima, ">", 220.0, 1]]:
		var botao: Button = dados[0]
		botao.text = dados[1]
		botao.position = Vector2(dados[2], 60)
		botao.size = Vector2(60, 60)
		botao.add_theme_font_size_override("font_size", 30)
		botao.pressed.connect(_trocar.bind(dados[3]))
		add_child(botao)
	_quadrado.color = COR_QUADRADO
	_quadrado.position = Vector2(108, 58)
	_quadrado.size = Vector2(64, 64)
	add_child(_quadrado)
	_sprite.position = Vector2(140, 90)
	_sprite.scale = Vector2(3, 3)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_nome.position = Vector2(0, 146)
	_nome.size = Vector2(280, 30)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.add_theme_font_size_override("font_size", 18)
	add_child(_nome)
	_mostrar()


func _trocar(passo: int) -> void:
	Skins.trocar(passo, jogador)
	_mostrar()


func _mostrar() -> void:
	var nome := Skins.escolhida(jogador)
	_quadrado.visible = nome == ""
	_sprite.visible = nome != ""
	_nome.text = "Quadrado" if nome == "" else Skins.nome_visivel(nome)
	if nome != "":
		_sprite.sprite_frames = Skins.quadros(nome)
		_sprite.flip_h = _sprite.sprite_frames.get_meta("ao_contrario", false)
		_sprite.play("parado")
