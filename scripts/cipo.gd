class_name Cipo
extends Entidade
## Cipó que balança sozinho, preso no alto da tela. Quem encosta nele se segura
## no lugar em que encostou; o pulo solta levando a velocidade daquele ponto:
## toda na ponta de baixo, quase nada perto de onde está preso.

const TOQUE := 26.0 ## Distância do corpo ao cipó para se segurar.
## A plataforma seguinte é posta ao alcance de quem segurar daqui para baixo
## (0 = onde o cipó é preso, 1 = a ponta).
const ALTURA_GARANTIDA := 0.75
const ALTURA_MAXIMA_DE_SUBIDA := 0.1 ## Escalando, não passa daqui (sairia da tela).
## Ele nasce parado no canto do lado da plataforma atual. A primeira ida até o
## outro lado leva esta parte do período; depois, meio período para cada lado.
const PRIMEIRA_IDA := 0.43
const ALTURA_DE_PEGAR := 0.9 ## Onde se confere primeiro se dá para pegá-lo.
const FORCA_DO_IMPULSO := 2.0 ## Quanto da velocidade do cipó quem solta leva.
const COR := Color(0.36, 0.62, 0.24)

var comprimento := 400.0
var amplitude := 0.5 ## Em radianos, para cada lado.
var periodo := 2.0
var lado := 1.0 ## Para que lado fica a próxima plataforma.


## "perto" é a ponta quando o cipó chega mais perto de quem vai pular nele.
func configurar(ancora: Vector2, perto: Vector2, novo_periodo: float, para: Vector2) -> void:
	position = ancora
	var braco := perto - ancora
	comprimento = braco.length()
	amplitude = absf(atan2(braco.x, braco.y))
	periodo = novo_periodo
	lado = -signf(braco.x)
	destino = para


static func periodo_para(tamanho: float) -> float:
	return 2.0 * sqrt(tamanho / 450.0)


## Quanto dura a primeira ida.
func primeira_ida() -> float:
	return periodo * PRIMEIRA_IDA


## Quantas idas e voltas ele já deu "tempo" segundos depois de nascer.
func _voltas(tempo: float) -> float:
	var t := maxf(0.0, tempo)
	if t < primeira_ida():
		return 0.5 * t / primeira_ida()
	return 0.5 + (t - primeira_ida()) / periodo


func _angulo(daqui_a: float) -> float:
	return -lado * amplitude * cos(TAU * _voltas(idade + daqui_a))


func ponta(daqui_a := 0.0) -> Vector2:
	var a := _angulo(daqui_a)
	return position + Vector2(sin(a), cos(a)) * comprimento


## Um lugar do cipó: 0 = onde é preso, 1 = a ponta.
func ponto(altura: float, daqui_a := 0.0) -> Vector2:
	return position.lerp(ponta(daqui_a), altura)


## A velocidade que leva quem solta: a do ponto do cipó, vezes a força.
func impulso(daqui_a := 0.0, altura := 1.0) -> Vector2:
	return velocidade(daqui_a, altura) * FORCA_DO_IMPULSO


## Cresce por igual do alto (parado) até a ponta.
func velocidade(daqui_a := 0.0, altura := 1.0) -> Vector2:
	return (ponta(daqui_a + 0.005) - ponta(daqui_a - 0.005)) / 0.01 * altura


## Onde o cipó chega mais perto da plataforma de onde se pula.
func mira() -> Vector2:
	return position + Vector2(-lado * sin(amplitude), cos(amplitude)) * comprimento


## Em que altura do cipó o corpo encosta (0 a 1), ou -1 se não encosta.
func onde_toca(corpo: Vector2, daqui_a := 0.0, folga := 0.0) -> float:
	var perto := Geometry2D.get_closest_point_to_segment(corpo, position, ponta(daqui_a))
	if perto.distance_to(corpo) >= TOQUE - folga:
		return -1.0
	return position.distance_to(perto) / comprimento


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	queue_redraw()


func _draw() -> void:
	# A ponta atrasa um pouco em relação ao meio, para parecer mole.
	var fim := ponta() - position
	var curva := (ponta(-0.12) - ponta()) * 0.25
	var pontos := PackedVector2Array()
	for i in 13:
		var p := i / 12.0
		pontos.append(fim * p + curva * sin(p * PI))
	draw_polyline(pontos, COR.darkened(0.35), 9.0)
	draw_polyline(pontos, COR, 5.0)
	for i in range(2, 12):
		var virado := 1.0 if i % 2 == 0 else -1.0
		var q := pontos[i]
		draw_colored_polygon(PackedVector2Array([
			q, q + Vector2(9 * virado, -5), q + Vector2(19 * virado, 3), q + Vector2(9 * virado, 6)]), COR.lightened(0.12))
	# Nó na ponta: é onde o embalo é maior.
	draw_circle(fim, 10.0, COR.darkened(0.2))
	draw_circle(fim, 6.0, Color(0.72, 0.95, 0.42))


# O bot trata cipó, barril e plataforma do mesmo jeito.

func topo() -> float:
	return maxf(mira().y, position.y + comprimento) + TOQUE
