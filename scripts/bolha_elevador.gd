class_name BolhaElevador
extends Entidade
## Bolha que leva para cima. Quem encosta entra; o primeiro a entrar faz ela
## subir, e no alto da tela ela estoura e solta todos.

const RAIO := 42.0
const SUBIDA := 220.0 ## Pixels por segundo.
const ALTO := 80.0 ## Onde estoura.
## Quanto da subida já passou quando o chão seguinte nasce (0 = embaixo, 1 = no alto).
const NASCE_O_CHAO := 0.7

var subindo := false
var _de_onde := 0.0 ## Altura em que começou a subir.
var dentro: Array[Node] = []


## Quanto leva para estourar, saindo desta altura.
static func tempo_de_subida(y: float) -> float:
	return maxf(0.0, y - ALTO) / SUBIDA


func receber(j: Node) -> void:
	dentro.append(j)
	if not subindo:
		subindo = true
		_de_onde = position.y
		durar(tempo_de_subida(position.y))


## De 0 a 1: quanto do caminho até estourar já subiu.
func progresso() -> float:
	if not subindo:
		return 0.0
	return clampf(inverse_lerp(_de_onde, ALTO, position.y), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if subindo and not saindo:
		position.y = maxf(ALTO, position.y - SUBIDA * delta)
	_envelhecer(delta)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, RAIO, Color(0.75, 0.45, 1.0, 0.3))
	draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 40, Color(0.85, 0.65, 1.0, 0.95), 3.0, true)
	draw_arc(Vector2.ZERO, RAIO - 8.0, PI * 1.08, PI * 1.45, 10, Color(1, 1, 1, 0.85), 4.0, true)
	if not subindo: # Seta: esta leva para cima.
		draw_polyline(PackedVector2Array([Vector2(-10, 4), Vector2(0, -8), Vector2(10, 4)]), Color(1, 1, 1, 0.7), 3.0)


func topo() -> float:
	return position.y - RAIO
