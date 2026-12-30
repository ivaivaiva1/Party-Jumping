class_name Tronco
extends Node2D
## Tronco que desce rolando na cachoeira. É uma plataforma: dá para subir
## nele, descer junto e pular para a próxima.

const ALTURA := 22.0
const LARGURA := Plataforma.LARGURA * 0.8
const FUNDO := 700.0 ## Abaixo disto ele já saiu da tela.

var cachoeira: Cachoeira = null
var surge := 0.0 ## Idade da cachoeira em que ele aparece; antes disso não existe.
var saindo: bool:
	get: return cachoeira.saindo
var _inicio := 0.0
var _casca := Node2D.new() ## Os riscos que rolam: a única parte redesenhada.


## "inicio" é a altura dele quando a cachoeira surge.
func configurar(dona: Cachoeira, coluna: float, inicio: float) -> void:
	cachoeira = dona
	_inicio = inicio
	position = Vector2(coluna, altura())
	_casca.draw.connect(_desenhar_casca)
	add_child(_casca)


func altura(daqui_a := 0.0) -> float:
	return _inicio + cachoeira.velocidade * (cachoeira.idade + daqui_a) - 80.0


func topo(daqui_a := 0.0) -> float:
	return altura(daqui_a) - ALTURA / 2.0


## Quanto falta para ele sair da tela ou sumir com a cachoeira.
func restante() -> float:
	return minf((FUNDO - altura()) / cachoeira.velocidade, cachoeira.restante())


## O corpo cruzou o topo do tronco de cima para baixo neste passo?
func recebe(e: Movimento.Estado, pes_antes: float, daqui_a: float, dt: float) -> bool:
	return cachoeira.idade + daqui_a >= surge and e.vel.y >= 0.0 \
		and pes_antes <= topo(daqui_a) - cachoeira.velocidade * dt + 1.5 \
		and e.pos.y + Movimento.MEIO_CORPO >= topo(daqui_a) - 0.5 \
		and absf(e.pos.x - position.x) < LARGURA / 2.0 + Movimento.MEIO_CORPO - 4.0


## Leva junto quem está em pé nele. Devolve false se a pessoa saiu. Chamar
## depois de Movimento.passo; o jogador e as previsões do bot usam esta função.
func levar(e: Movimento.Estado, dt: float, daqui_a := 0.0) -> bool:
	if e.vel.y < 0.0 or e.dash_restante > 0.0:
		e.no_chao = false
		return false
	e.pos.x += e.vel.x * dt
	Movimento.limitar_lateral(e)
	e.vel.y = 0.0
	if absf(e.pos.x - position.x) >= LARGURA / 2.0 + Movimento.MEIO_CORPO:
		e.pos.x -= e.vel.x * dt # Quem chama ainda vai mover o corpo.
		e.no_chao = false
		return false
	e.pos.y = topo(daqui_a) - Movimento.MEIO_CORPO
	e.no_chao = true
	return true


func atualizar() -> void:
	position.y = altura()
	# Fora da tela não desenha nada. O corpo e as pontas são desenhados uma vez só:
	# refazer os círculos de todos os troncos a cada quadro derrubava o FPS.
	visible = cachoeira.idade >= surge and position.y > -ALTURA and position.y < 720.0 + ALTURA
	if visible:
		_casca.queue_redraw()


func _draw() -> void:
	var m := LARGURA / 2.0 - ALTURA / 2.0
	var r := ALTURA / 2.0
	draw_rect(Rect2(-m, -r, m * 2, ALTURA), Color(0.5, 0.31, 0.16))
	draw_rect(Rect2(-m, -r, m * 2, 4), Color(0.76, 0.52, 0.3))
	draw_rect(Rect2(-m, r - 4, m * 2, 4), Color(0.34, 0.2, 0.1))
	for ponta: float in [-m, m]:
		draw_circle(Vector2(ponta, 0), r, Color(0.8, 0.6, 0.38))
		draw_circle(Vector2(ponta, 0), r * 0.6, Color(0.62, 0.42, 0.24))
		draw_circle(Vector2(ponta, 0), r * 0.25, Color(0.8, 0.6, 0.38))


## Riscos da casca descem pela frente do tronco: é o que faz ele rolar.
func _desenhar_casca() -> void:
	var m := LARGURA / 2.0 - ALTURA / 2.0
	var r := ALTURA / 2.0
	for i in 5:
		var giro := fmod(cachoeira.idade * 5.0 + i * TAU / 5.0, TAU)
		if giro < PI:
			var dy := -cos(giro) * (r - 3.0)
			_casca.draw_line(Vector2(-m + 12, dy), Vector2(m - 12, dy), Color(0.28, 0.16, 0.08), 3.0)
