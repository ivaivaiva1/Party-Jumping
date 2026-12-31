class_name BuracoNegro
extends Entidade
## Mini buraco negro do mundo das estrelas. Quem encosta some; ele espera todos
## os vivos entrarem, desaparece, e um segundo depois reaparece em outro lugar
## e solta todo mundo. Quem tira e solta é o jogo (ver _cuidar_do_buraco).

enum Fase { ENGOLINDO, SUMIDO, SOLTANDO }

const RAIO := 32.0 ## Alcance do toque.
const ESPERA_NO_COMECO := 1.0 ## Segundos sumido na dificuldade mínima (20)...
const ESPERA_NO_TETO := 0.2 ## ...e na máxima (80).
const ABERTO_NA_SAIDA := 0.6 ## Quanto fica na tela depois de soltar.
const BATIDA := 0.22 ## O impacto toca nestes últimos segundos antes de ele nascer.
const PIXEL := 3.0 ## Tamanho do "pixel" do desenho, estilo Super Nintendo.
const CORES := [Color(0.1, 0.02, 0.2), Color(0.58, 0.32, 0.95), Color(1.0, 0.87, 0.3), Color.WHITE]

var fase := Fase.ENGOLINDO
var fechado := false ## Todos já saíram.
var saida := Vector2.ZERO ## Onde reaparece.
var espera := ESPERA_NO_COMECO
var dentro: Array[Node] = []

var _desde_o_estouro := -1.0
var _chegando := false ## Nascendo: a batida vem antes e ainda não engole.


## Começa a batida que avisa onde ele vai aparecer, `segundos` antes.
func avisar(segundos: float) -> void:
	espera = segundos
	_desde_o_estouro = -1.0


## A primeira aparição, no lugar onde está.
func nascer_com_batida(segundos: float) -> void:
	avisar(segundos)
	_chegando = true


func chegando() -> bool:
	return _chegando


func topo() -> float:
	return position.y - RAIO


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	if fase == Fase.SUMIDO or _chegando:
		espera -= delta
		if espera <= BATIDA:
			_desde_o_estouro = maxf(0.0, _desde_o_estouro) + delta
		if _chegando and espera <= 0.0:
			_chegando = false
	elif _desde_o_estouro >= 0.0:
		_desde_o_estouro += delta
	queue_redraw()


func _draw() -> void:
	if fase == Fase.SUMIDO or _chegando:
		var onde := Vector2.ZERO if _chegando else saida - position
		if _desde_o_estouro >= 0.0:
			_desenhar_estouro(onde)
		return
	var pulso := 1.0 + sin(idade * 5.0) * 0.06
	draw_circle(Vector2.ZERO, RAIO * pulso, Color(0.55, 0.3, 0.95, 0.35))
	for i in 3: # Braços girando para dentro.
		var inicio := idade * 4.0 + TAU * i / 3.0
		draw_arc(Vector2.ZERO, (RAIO - 6.0) * pulso, inicio, inicio + 1.5, 12, Color(1.0, 0.93, 0.6), 3.0, true)
	draw_circle(Vector2.ZERO, RAIO * 0.55, Color(0.02, 0.0, 0.06))
	draw_arc(Vector2.ZERO, RAIO * 0.55, 0.0, TAU, 32, Color(0.8, 0.65, 1.0), 2.0, true)
	if fase == Fase.SOLTANDO:
		_desenhar_miras()
	# Os destroços da batida ainda voam por cima dele.
	if _desde_o_estouro >= 0.0 and _desde_o_estouro < 0.25:
		_desenhar_estouro(Vector2.ZERO)


## Quem está dentro escolhe para onde sair: uma seta na cor de cada um.
func _desenhar_miras() -> void:
	for i in dentro.size():
		var j: Jogador = dentro[i]
		if not is_instance_valid(j) or not j.ativo or not j.no_buraco():
			continue
		if j.mira == Vector2.ZERO: # Ainda sem direção: um ponto girando.
			draw_circle(Vector2.from_angle(idade * 4.0 + PI * i) * (RAIO + 8.0), 5.0, j.cor)
			continue
		var rumo := j.mira.normalized()
		var ponta := rumo * (RAIO + 30.0)
		var lado := rumo.orthogonal() * 9.0
		draw_line(rumo * RAIO * 0.6, ponta - rumo * 10.0, j.cor, 6.0)
		draw_colored_polygon(PackedVector2Array([ponta + rumo * 4.0, ponta - rumo * 12.0 + lado, ponta - rumo * 12.0 - lado]), j.cor)


## Um quadrado na grade de "pixels" em volta de `centro`.
func _px(centro: Vector2, x: float, y: float, cor: Color, lado := 1.0) -> void:
	draw_rect(Rect2(centro + Vector2(roundf(x), roundf(y)) * PIXEL, Vector2.ONE * PIXEL * lado), cor)


## Clarão, estrela de pontas, fumaça e pedaços voando.
func _desenhar_estouro(onde: Vector2) -> void:
	var t := floorf(_desde_o_estouro * 60.0) / 60.0 * 2.0 # Dobro da velocidade. # Em quadros, como no console.
	var forca := 1.0 - clampf(t / 0.45, 0.0, 1.0)
	if t < 0.07:
		for y in range(-9, 10):
			var meia := int(sqrt(90.0 - y * y))
			draw_rect(Rect2(onde + Vector2(-meia, y) * PIXEL, Vector2(meia * 2, 1) * PIXEL), Color.WHITE)
	var raio := 4.0 + 26.0 * sqrt(clampf(t / 0.3, 0.0, 1.0)) # Onda de choque.
	if t < 0.3:
		for i in 40:
			var p := Vector2.from_angle(TAU * i / 40.0) * raio
			_px(onde, p.x, p.y, Color(CORES[3], 1.0 - t / 0.3))
	for i in 8: # Pontas da estrela.
		var dir := Vector2.from_angle(TAU * i / 8.0)
		var fim := (20 if i % 2 == 0 else 13) * minf(1.0, 0.4 + t * 8.0)
		for k in range(int(3 + t * 50.0), int(fim)):
			_px(onde, dir.x * k, dir.y * k, CORES[2] if k < fim - 4 else CORES[3], 2.0 if k < fim * 0.6 else 1.0)
	for i in 6: # Fumaça.
		var p := Vector2.from_angle(TAU * i / 6.0 + 0.3) * (5.0 + t * 22.0)
		for d: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_px(onde, p.x + d.x * 2, p.y + d.y * 2, Color(0.82, 0.78, 0.92, forca * 0.9), 2.0)
	for i in 12: # Pedaços, caindo.
		var v := Vector2.from_angle(TAU * i / 12.0 + 0.15) * (55.0 + 18.0 * (i % 3))
		_px(onde, v.x * t, v.y * t + 90.0 * t * t, Color(CORES[1 + i % 3], clampf(forca * 2.0, 0.0, 1.0)), 2.0)
