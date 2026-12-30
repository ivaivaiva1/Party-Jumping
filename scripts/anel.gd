class_name Anel
extends Entidade
## Anel no ar. Passar por dentro dele com o dash, em qualquer direção, faz aquele
## dash durar o dobro.

const RAIO := 44.0
const ESPERA_DO_CHAO := 0.4 ## Segundos depois dele para o próximo chão nascer.

var chegada := 0.0
var usaram: Array[Node] = []
## O salto que passa por ele: para que lado, e quando dar o dash depois de pular.
var lado := 1.0
var tempo_dash := 0.3


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 48, Color(1.0, 0.82, 0.25), 7.0, true)
	draw_arc(Vector2.ZERO, RAIO - 7.0, 0.0, TAU, 48, Color(1.0, 0.95, 0.65, 0.7), 2.0, true)
