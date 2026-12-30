class_name Anel
extends Entidade
## Anel no ar. Passar por dentro dele com o dash, em qualquer direção, faz aquele
## dash durar o dobro.

const RAIO := 32.0
const ESPERA_DO_CHAO := 0.4 ## Segundos depois dele para o próximo chão nascer.

var chegada := 0.0
var usaram: Array[Node] = []
## O salto que passa por ele: para que lado, e quando dar o dash depois de pular.
var lado := 1.0
var tempo_dash := 0.3


func _ready() -> void:
	material = _luz()


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	queue_redraw()


## Some a cor em cima do fundo, para brilhar.
static func _luz() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _draw() -> void:
	var pulso := 0.5 + 0.5 * sin(idade * 7.0)
	# Halo: arcos largos e fracos, um por cima do outro.
	for camada in 4:
		draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 48, Color(1.0, 0.65, 0.1, 0.08 + 0.05 * pulso), 30.0 - camada * 6.0, true)
	draw_circle(Vector2.ZERO, RAIO, Color(1.0, 0.8, 0.2, 0.08 + 0.08 * pulso))
	draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 48, Color(1.0, 0.85, 0.25), 6.0 + pulso, true)
	draw_arc(Vector2.ZERO, RAIO, 0.0, TAU, 48, Color(1.0, 1.0, 0.85), 2.5, true)
	# Faíscas girando em volta.
	for i in 3:
		var p := Vector2.from_angle(idade * 4.0 + TAU * i / 3.0) * RAIO
		draw_circle(p, 6.0, Color(1.0, 0.8, 0.3, 0.5))
		draw_circle(p, 3.0, Color.WHITE)


## O estouro de quem pegou o boost. Vive sozinho, porque o anel pode sumir no
## mesmo instante.
func estourar(quem: Node2D, direcao: Vector2) -> void:
	var efeito := Estouro.new()
	efeito.material = _luz()
	efeito.z_index = 8
	efeito.position = position
	efeito.quem = quem
	efeito.direcao = direcao.normalized()
	quem.get_parent().add_child(efeito)


class Estouro extends Node2D:
	const DURACAO := 0.45

	var quem: Node2D
	var direcao := Vector2.RIGHT
	var _tempo := 0.0
	var _faiscas: Array[Vector2] = [] ## Velocidade de cada uma.

	func _ready() -> void:
		for i in 18:
			# Metade espalha, metade sai para trás de quem passou.
			var angulo := randf_range(-PI, PI) if i % 2 == 0 else (-direcao).angle() + randf_range(-0.6, 0.6)
			_faiscas.append(Vector2.from_angle(angulo) * randf_range(140.0, 340.0))

	func _process(delta: float) -> void:
		_tempo += delta
		if _tempo >= DURACAO:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := _tempo / DURACAO
		var resta := 1.0 - t
		var abre := 1.0 - resta * resta * resta
		# Clarão no anel e no personagem.
		var clarao := maxf(0.0, 1.0 - t * 3.0)
		draw_circle(Vector2.ZERO, RAIO * (1.0 + t), Color(1.0, 0.95, 0.7, 0.8 * clarao))
		if is_instance_valid(quem):
			draw_circle(quem.position - position, 34.0, Color(1.0, 0.85, 0.35, 0.7 * clarao))
		# Duas ondas de choque.
		draw_arc(Vector2.ZERO, RAIO + 75.0 * abre, 0.0, TAU, 64, Color(1.0, 0.85, 0.3, resta), 10.0 * resta + 1.0, true)
		draw_arc(Vector2.ZERO, RAIO + 40.0 * abre, 0.0, TAU, 48, Color(1.0, 1.0, 0.9, resta), 5.0 * resta + 1.0, true)
		for v in _faiscas:
			var p := v * abre * DURACAO
			draw_line(p - v * 0.07 * resta, p, Color(1.0, 0.9, 0.45, resta), 4.0 * resta + 1.0, true)
