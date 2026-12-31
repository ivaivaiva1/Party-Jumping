class_name Bolha
extends Node2D
## Bolha de proteção em volta do jogador. Quando ele cai no buraco, ela
## estoura e joga ele para cima; volta a se formar em RECARGA segundos.
## Só conversa com o jogador: não mexe nas plataformas nem no ritmo delas.

const ALTURA_DO_ESTOURO := 700.0
const RECARGA := 30.0
const IMPULSO := 1350.0 ## Sobe uns 500 pixels.
const Skins := preload("res://scripts/skins.gd")
const RAIO := Skins.RAIO_BOLHA
const DURACAO_ESTOURO := 0.35
const COR := Skins.COR_BOLHA

signal salvou

var jogador: Jogador
var ligada := true
var _falta := 0.0 ## Segundos até a bolha voltar.
var _surgiu := 1.0 ## De 0 a 1 enquanto a bolha cresce.
var _estouro := 0.0 ## Tempo que falta da animação do estouro.
var _onde := Vector2.ZERO


func _ready() -> void:
	process_physics_priority = 1 # Depois do jogador, para não ficar atrás dele.
	modulate.a = Skins.OPACIDADE_BOLHA


func reiniciar() -> void:
	_falta = 0.0
	_surgiu = 1.0
	_estouro = 0.0


func pronta() -> bool:
	return _falta <= 0.0


func _physics_process(delta: float) -> void:
	visible = jogador.ativo and ligada
	if not visible:
		return
	_falta = maxf(0.0, _falta - delta)
	_estouro = maxf(0.0, _estouro - delta)
	if pronta():
		_surgiu = minf(1.0, _surgiu + delta * 4.0)
		if jogador.caindo_em(ALTURA_DO_ESTOURO):
			_estourar()
	position = jogador.position
	queue_redraw()


func _estourar() -> void:
	jogador.lancar_para_cima(ALTURA_DO_ESTOURO, IMPULSO)
	_onde = jogador.position
	_falta = RECARGA
	_surgiu = 0.0
	_estouro = DURACAO_ESTOURO
	salvou.emit()


## [centro em relação ao jogador, escala] que a skin vestida pede.
func _ajuste() -> Array:
	var ajuste := Skins.bolha(jogador.skin_vestida)
	var centro: Vector2 = ajuste[0] - Skins.CENTRO_BOLHA
	if jogador.estado.olhando < 0:
		centro.x = -centro.x # Espelha junto com o desenho.
	return [centro, ajuste[1]]


func _draw() -> void:
	if jogador.na_bolha() or jogador.no_buraco(): # Dentro da bolha que sobe, a dele não aparece.
		return
	var ajuste := _ajuste()
	var centro: Vector2 = ajuste[0]
	var tamanho: Vector2 = ajuste[1]
	if _estouro > 0.0:
		draw_set_transform(_onde - position + centro, 0.0, tamanho)
		_desenhar_estouro(Vector2.ZERO, 1.0 - _estouro / DURACAO_ESTOURO)
		draw_set_transform(Vector2.ZERO)
	if jogador.escondido():
		return
	if pronta():
		draw_set_transform(centro, 0.0, tamanho * _surgiu)
		draw_circle(Vector2.ZERO, RAIO, Color(COR, 0.16))
		draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 40, Color(COR, 0.9), 2.0, true)
		draw_arc(Vector2.ZERO, RAIO - 6.0, PI * 1.08, PI * 1.42, 10, Color(1, 1, 1, 0.85), 3.0, true)
		draw_set_transform(Vector2.ZERO)
	elif _estouro <= 0.0:
		# Um arco fraco vai se fechando até a bolha voltar.
		draw_set_transform(centro, 0.0, tamanho)
		draw_arc(Vector2.ZERO, RAIO, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - _falta / RECARGA), 40, Color(COR, 0.3), 2.0, true)
		draw_set_transform(Vector2.ZERO)


func _desenhar_estouro(centro: Vector2, p: float) -> void:
	var cor := Color(COR, 1.0 - p)
	draw_arc(centro, RAIO * (1.0 + p * 1.6), 0.0, TAU, 40, cor, 3.0 * (1.0 - p) + 0.5, true)
	for i in 10:
		var lado := Vector2.from_angle(TAU * i / 10.0)
		draw_circle(centro + lado * RAIO * (1.1 + p * 2.4), 4.5 * (1.0 - p) + 0.5, cor)
