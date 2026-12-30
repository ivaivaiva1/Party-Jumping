@tool
extends AnimatedSprite2D
## Uma skin do mostruário da cena jogo. A "scale" deste nó é o tamanho dela no
## jogo, e o "offset" é onde o desenho fica em relação aos pés (a origem):
## clique nele, ajuste e salve a cena. O retângulo verde é a colisão (32x32),
## que não muda com o tamanho.

const Skins := preload("res://scripts/skins.gd")
const AmostraBolha := preload("res://scripts/amostra_bolha.gd")
const HITBOX := Vector2(32, 32) ## A mesma de cenas/jogador.tscn.
const COR_HITBOX := Color(0.2, 1.0, 0.3)

@export var skin := "" ## Nome da pasta em res://skins.

var _referencia: Node2D


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_montar()
	if Engine.is_editor_hint():
		_referencia = Node2D.new() # Sem dono: não é salvo na cena.
		_referencia.draw.connect(_desenhar_referencia)
		add_child(_referencia)
		# Adiado: um nó recém-criado ainda não tem dono neste momento.
		_criar_bolha.call_deferred()


## Começa igual à bolha do jogo, qualquer que seja o tamanho da skin.
func _criar_bolha() -> void:
	var cena := get_tree().edited_scene_root
	if cena == null or owner != cena or has_node("Bolha"):
		return
	if is_zero_approx(scale.x) or is_zero_approx(scale.y):
		return
	var bolha: Sprite2D = AmostraBolha.new()
	bolha.name = "Bolha"
	bolha.position = Skins.CENTRO_BOLHA / scale
	bolha.scale = Vector2.ONE / scale
	bolha.show_behind_parent = true # Clicar no desenho seleciona a skin.
	add_child(bolha)
	bolha.owner = cena


func _montar() -> void:
	sprite_frames = Skins.quadros(skin)
	# O "offset" é de quem ajusta no editor; só um nó novo recebe o padrão.
	if offset == Vector2.ZERO:
		offset = Skins.deslocamento_padrao(sprite_frames)
	flip_h = sprite_frames.get_meta("ao_contrario", false) # Todos olhando para a direita.
	play("parado")


## A hitbox desfaz a escala do nó, para ficar sempre do tamanho real.
func _process(_delta: float) -> void:
	if _referencia and not is_zero_approx(scale.x) and not is_zero_approx(scale.y):
		_referencia.scale = Vector2.ONE / scale


func _desenhar_referencia() -> void:
	var area := Rect2(Vector2(-HITBOX.x / 2.0, -HITBOX.y), HITBOX)
	_referencia.draw_rect(area, Color(COR_HITBOX, 0.2))
	_referencia.draw_rect(area, COR_HITBOX, false, 1.0)
	_referencia.draw_string(ThemeDB.fallback_font, Vector2(-60, 16),
		Skins.nome_visivel(skin), HORIZONTAL_ALIGNMENT_CENTER, 120, 12)


## Os quadros são montados na hora: nada deles vai para dentro do jogo.tscn.
## (Uma animação gravada lá é lida antes dos quadros e dá erro ao abrir.)
func _validate_property(propriedade: Dictionary) -> void:
	if propriedade.name in ["sprite_frames", "animation", "autoplay", "frame", "frame_progress", "flip_h"]:
		propriedade.usage &= ~PROPERTY_USAGE_STORAGE
