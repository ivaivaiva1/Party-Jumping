class_name Trampolim
extends Entidade
## Trampolim no canto de baixo. Joga bem alto quem cai nele, uma vez por
## jogador, e some depois que todos os que estão vivos pisaram.

const IMPULSO := 1400.0 ## Sobe uns 540 pixels.
const MEIA_LARGURA := 60.0
const ALTURA_DO_TOPO := 678.0 ## Acima da altura em que a bolha de proteção estoura.
const ESPERA_DO_CHAO := 1.5 ## Segundos depois dele para o próximo chão nascer.

var chegada := 0.0 ## Segundos de voo, desde a plataforma, para chegar até ele.
var pisaram: Array[Node] = []
var gasto := false
var _pisao := 0.0


func topo() -> float:
	return position.y


func pisada_por(corpo: Vector2, velocidade: Vector2) -> bool:
	if velocidade.y <= 0.0 or absf(corpo.x - position.x) > MEIA_LARGURA + Movimento.MEIO_CORPO - 6.0:
		return false
	var pes := corpo.y + Movimento.MEIO_CORPO - position.y
	return pes >= -8.0 and pes <= 22.0


func amassar() -> void:
	_pisao = 0.2


func gastar() -> void:
	gasto = true
	create_tween().tween_property(self, "scale", Vector2.ZERO, 0.25)


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	_pisao = maxf(0.0, _pisao - delta)
	queue_redraw()


func _draw() -> void:
	var baixo := _pisao * 40.0
	for x: float in [-40.0, 40.0]:
		draw_polyline(PackedVector2Array([Vector2(x - 8, 40), Vector2(x + 8, 30), Vector2(x - 8, 20), Vector2(x, 10 + baixo)]), Color(0.75, 0.78, 0.85), 4.0)
	draw_rect(Rect2(-MEIA_LARGURA, baixo, MEIA_LARGURA * 2.0, 10), Color(1, 0.45, 0.6))
	draw_rect(Rect2(-MEIA_LARGURA, baixo, MEIA_LARGURA * 2.0, 4), Color(1, 0.8, 0.85))
