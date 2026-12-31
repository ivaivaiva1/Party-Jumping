class_name BolhaElevador
extends Entidade
## Bolha que leva para cima. Quem encosta entra; o primeiro a entrar faz ela
## subir, e no alto da tela ela estoura e solta todos.

const RAIO := 42.0
const SUBIDA := 220.0 ## Pixels por segundo na dificuldade mínima (20)...
const SUBIDA_NO_TETO := 440.0 ## ...e na máxima (80).
const ALTO := 80.0 ## O mais alto que ela vai: o topo da tela.
const SUBIDA_MINIMA := 50.0 ## O menor caminho que ela sobe, em pixels.
## Quanto da subida já passou quando o chão seguinte nasce (0 = embaixo, 1 = no alto).
const NASCE_O_CHAO := 0.7

var subindo := false
var velocidade := SUBIDA
var alto := ALTO ## Onde esta estoura, sorteado ao nascer.
var _de_onde := 0.0 ## Altura em que começou a subir.
var dentro: Array[Node] = []


## Quanto leva para estourar, saindo desta altura.
func tempo_de_subida(y: float) -> float:
	return maxf(0.0, y - alto) / velocidade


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
	return clampf(inverse_lerp(_de_onde, alto, position.y), 0.0, 1.0)


func _physics_process(delta: float) -> void:
	if subindo and not saindo:
		position.y = maxf(alto, position.y - velocidade * delta)
	_envelhecer(delta)
	queue_redraw()


func _draw() -> void:
	var borda := PackedVector2Array()
	for i in 48:
		borda.append(_na_borda(TAU * i / 48.0, 0.0))
	draw_colored_polygon(borda, Color(0.75, 0.45, 1.0, 0.3))
	borda.append(borda[0]) # Fecha o contorno.
	draw_polyline(borda, Color(0.85, 0.65, 1.0, 0.95), 3.0, true)
	var brilho := PackedVector2Array()
	for i in 11:
		brilho.append(_na_borda(lerpf(PI * 1.08, PI * 1.45, i / 10.0), 8.0))
	draw_polyline(brilho, Color(1, 1, 1, 0.85), 4.0, true)


## Ponto do contorno neste ângulo, "para_dentro" pixels antes da borda. A forma
## ondula como a de uma bolha de sabão; é só o desenho, o toque usa RAIO.
func _na_borda(angulo: float, para_dentro: float) -> Vector2:
	var onda := sin(angulo * 3.0 + idade * 5.0) * 1.2 + sin(angulo * 5.0 - idade * 7.0) * 0.6
	var achata := sin(idade * 3.5) * 0.035 # Alterna entre mais larga e mais alta.
	return Vector2.from_angle(angulo) * (RAIO + onda - para_dentro) * Vector2(1.0 + achata, 1.0 - achata)


func topo() -> float:
	return position.y - RAIO
