class_name Cometa
extends Node2D
## O cometa do mundo das estrelas. Acompanha uma plataforma marcada e chega nela
## no instante em que o tempo dela acaba. Só desenho: quem manda no relógio é ela.

const VOO := 1.0 ## Segundos cruzando a tela antes de bater: é o aviso.
const DE_ONDE := Vector2(560.0, -420.0) ## De onde ele parte, em relação ao alvo.
const PIXEL := 6.0

var alvo: Plataforma

var _onde := Vector2.ZERO ## Último lugar do alvo.
var _resto := 1.0e6
var _lado := 1.0
var _bateu := -1.0


func _ready() -> void:
	z_index = 7
	_onde = _mira()
	_lado = 1.0 if _onde.x < 640.0 else -1.0 # Vem do lado com mais tela.


func _physics_process(delta: float) -> void:
	if _bateu >= 0.0:
		_bateu += delta
		if _bateu > 0.45:
			queue_free()
	elif is_instance_valid(alvo) and not alvo.is_queued_for_deletion() and alvo.restante() > 0.0:
		_onde = _mira()
		_resto = alvo.restante()
	elif _resto <= 0.1:
		_bateu = 0.0
	else:
		queue_free() # Ela sumiu por outro motivo (recomeço, troca de mundo).
	queue_redraw()


## No planetinha, acerta o meio dele.
func _mira() -> Vector2:
	return alvo.centro_do_planeta() if alvo.planeta else alvo.position


func _px(p: Vector2, cor: Color, lado := 1.0) -> void:
	draw_rect(Rect2((p / PIXEL).round() * PIXEL, Vector2.ONE * PIXEL * lado), cor)


func _draw() -> void:
	var centro := _onde - position
	var quadro := int(Time.get_ticks_msec() / 60) % 2
	if _bateu >= 0.0:
		var forca := 1.0 - _bateu / 0.45
		if _bateu < 0.08:
			draw_circle(centro, 48.0, Color.WHITE)
		for i in 14: # Pedaços da plataforma e do cometa.
			var v := Vector2.from_angle(TAU * i / 14.0 + 0.2) * (130.0 + 50.0 * (i % 3))
			var cor := Color(1.0, 0.4, 0.75) if i % 2 == 0 else Color(1.0, 0.62, 0.2)
			_px(centro + v * _bateu + Vector2(0, 420.0 * _bateu * _bateu), Color(cor, forca), 2.0)
		return
	if _resto > VOO:
		return
	var rumo := Vector2(DE_ONDE.x * _lado, DE_ONDE.y)
	var cabeca := centro + rumo * clampf(_resto / VOO, 0.0, 1.0)
	var atras := rumo.normalized()
	for i in range(14, 0, -1): # Cauda.
		var p := cabeca + atras * (14.0 * i) + atras.orthogonal() * (3.0 * ((i + quadro) % 2))
		var cor := Color(1.0, 0.85, 0.3) if i < 5 else Color(1.0, 0.45, 0.2) if i < 10 else Color(0.7, 0.3, 0.8)
		_px(p, Color(cor, 1.0 - i / 16.0), 3.0 if i < 5 else 2.0 if i < 10 else 1.0)
	for y in range(-3, 4):
		for x in range(-3, 4):
			var d := x * x + y * y
			if d <= 10:
				var cor := Color.WHITE if d <= 2 else Color(1.0, 0.87, 0.3) if d <= 5 else Color(1.0, 0.5, 0.2)
				_px(cabeca + Vector2(x, y) * PIXEL, cor)
