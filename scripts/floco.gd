extends Node2D
## Floco de neve do mundo de gelo: cai balançando e congela quem encostar.

const QUEDA := 150.0 ## Pixels por segundo.
const BALANCO := 25.0
const RAIO := 14.0

var _idade := 0.0
var _x := 0.0


func _ready() -> void:
	_x = position.x


func _physics_process(delta: float) -> void:
	_idade += delta
	position = Vector2(_x + sin(_idade * 2.0) * BALANCO, position.y + QUEDA * delta)
	rotation += delta
	if position.y > 760.0:
		queue_free()


func toca(corpo: Vector2) -> bool:
	return not is_queued_for_deletion() and position.distance_to(corpo) < RAIO + Movimento.MEIO_CORPO


func _draw() -> void:
	for i in 3:
		var ponta := Vector2.from_angle(PI * i / 3.0) * RAIO
		draw_line(-ponta, ponta, Color(0.85, 0.96, 1.0), 3.0)
