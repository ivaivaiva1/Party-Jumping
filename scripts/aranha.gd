class_name Aranha
extends Entidade
## Aranha que desce do alto pela teia e para. Quem cai na cabeça dela é jogado
## para cima, com o dash de volta. Ela continua lá: dá para quicar de novo
## enquanto a plataforma seguinte não nasce.

const IMPULSO := 394.0 ## Sobe 30% do pulo normal.
const IMPULSO_SEGURANDO := Movimento.FORCA_PULO * 1.14 ## Segurando: 30% mais alto que um pulo (raiz de 1,3).
const RAIO := 22.0 ## Do centro ao alto da cabeça.
const MEIA_CABECA := 44.0 ## Quanto para o lado os pés ainda acertam.
const DESCIDA := 0.5 ## Segundos descendo pela teia.

var lugar := Vector2.ZERO ## Onde ela para.
var _pisao := 0.0
var morta := false
## Segundos de voo, desde a plataforma, para chegar até ela.
var chegada := 0.0
var pisaram: Array[Node] = [] ## Quem já pisou pode quicar de novo enquanto ela viver.


func configurar(posicao: Vector2, para: Vector2) -> void:
	lugar = posicao
	position = Vector2(posicao.x, -40.0)
	destino = para


func topo() -> float:
	return lugar.y - RAIO


## Os pés de quem cai passaram pela cabeça dela neste passo?
func pisada_por(corpo: Vector2, velocidade: Vector2) -> bool:
	if velocidade.y <= 0.0 or absf(corpo.x - position.x) > MEIA_CABECA:
		return false
	var pes := corpo.y + Movimento.MEIO_CORPO - (position.y - RAIO)
	return pes >= 2.0 and pes <= 32.0


## Some da vista, mas continua contando o tempo dela (quem a tira é o relógio).
func morrer() -> void:
	morta = true
	create_tween().tween_property(self, "scale", Vector2.ZERO, 0.25)


func amassar() -> void:
	_pisao = 0.2


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	position.y = lerpf(-40.0, lugar.y, ease(minf(1.0, idade / DESCIDA), 0.4))
	_pisao = maxf(0.0, _pisao - delta)
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2(0, -position.y), Vector2.ZERO, Color(0.9, 0.9, 0.95, 0.7), 2.0)
	var baixo := _pisao * 40.0
	var escuro := Color(0.72, 0.74, 0.82) # Contorno e pernas, claros contra o fundo.
	for lado: float in [-1.0, 1.0]:
		for i in 4:
			var joelho := Vector2(lado * (30.0 + i * 2.0), -16.0 + i * 9.0 + baixo)
			draw_polyline(PackedVector2Array([Vector2(lado * 12.0, -4.0 + i * 4.0 + baixo), joelho,
				joelho + Vector2(lado * 9.0, 16.0)]), escuro, 4.0)
	draw_circle(Vector2(0, baixo), RAIO, escuro)
	draw_circle(Vector2(0, baixo), RAIO - 5.0, Color(1, 1, 1))
	for x: float in [-8.0, 8.0]:
		draw_circle(Vector2(x, 6.0 + baixo), 4.0, Color(1.0, 0.25, 0.2))
