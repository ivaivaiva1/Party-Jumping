class_name Cachoeira
extends Entidade
## Cachoeira que vem do alto da tela e traz troncos. A água é só visual; os
## troncos servem de plataforma (ver Tronco).

const LARGURA := 182.0
const LARGURA_DA_AGUA := LARGURA * 1.1 * 1.15 ## Só o desenho; os troncos não mudam.
const COLUNA := 49.0 ## Distância do meio da água até cada uma das duas colunas de troncos.
## Altura entre um tronco e o seguinte, que sai na outra coluna: fazem uma escada.
const DEGRAU := 110.0
## Segundos que ela dura depois que a plataforma anterior some (x = mínimo,
## y = máximo), por faixa de dificuldade: abaixo de 30, de 30 a 70 e de 70 em diante.
const DURACOES: Array[Vector2] = [Vector2(3, 5), Vector2(5, 8), Vector2(8, 15)]
const PRESSA := 1.3 * 1.3 ## Os troncos descem isto mais rápido que o valor da dificuldade.
const NASCE_O_CHAO := 1.0 ## A plataforma seguinte só nasce quando falta isto.
const ABAIXO := 4 ## Troncos que já descem abaixo do primeiro quando ela surge.
const AGUA := Color(0.32, 0.62, 0.78, 0.38)
const ESPUMA := Color(0.8, 0.94, 1.0, 0.5)

var x := 0.0
var velocidade := 150.0
var pouso_mais_baixo := 590.0 ## Mais baixo que isto não dá tempo de sair do tronco.
var troncos: Array[Tronco] = []
var duracao := 10.0 ## Segundos na tela; definir antes de configurar.
var _espumas: Array[Polygon2D] = [] ## A espuma do pé: só muda de tamanho.


## O primeiro tronco (troncos[0]) passa em "altura" daqui a "tempo", na coluna do
## lado "entrada" (-1 ou 1). Os outros saem alternando as colunas, um degrau acima
## ou abaixo do vizinho, o bastante para durar o tempo todo.
func configurar(novo_x: float, nova_velocidade: float, altura: float, tempo: float, para: Vector2, entrada: float) -> void:
	x = novo_x
	velocidade = nova_velocidade
	destino = para
	_criar_espuma() # Antes dos troncos, para ficar atrás deles.
	var acima := ceili(velocidade * duracao / DEGRAU) + 3
	var ordem_dos_troncos := range(0, acima + 1)
	ordem_dos_troncos.append_array(range(-1, -ABAIXO - 1, -1))
	for i: int in ordem_dos_troncos:
		var t := Tronco.new()
		var coluna := x + COLUNA * entrada * (1.0 if i % 2 == 0 else -1.0)
		t.configurar(self, coluna, altura + 80.0 - velocidade * tempo - DEGRAU * i)
		troncos.append(t)
		add_child(t)


## A cachoeira avisa um segundo antes das outras.
func _tempo_de_aviso() -> float:
	return Plataforma.TEMPO_AVISO + 1.0


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	for t in troncos:
		t.atualizar()
	for i in _espumas.size():
		_espumas[i].scale = Vector2.ONE * (14.0 + 8.0 * sin(idade * 9.0 + i * 1.9))
	queue_redraw()


static func sortear_duracao(dificuldade: float, sorteio: RandomNumberGenerator) -> float:
	var faixa := DURACOES[0 if dificuldade < 30.0 else 1 if dificuldade < 70.0 else 2]
	return sorteio.randf_range(faixa.x, faixa.y)


## Círculos feitos uma vez só (de raio 1, aumentados depois).
func _criar_espuma() -> void:
	var circulo := PackedVector2Array()
	for k in 20:
		circulo.append(Vector2.from_angle(TAU * k / 20.0))
	for i in 14:
		var bola := Polygon2D.new()
		bola.polygon = circulo
		bola.color = ESPUMA
		bola.position = Vector2(x - LARGURA_DA_AGUA / 2.0 - 8 + i * 19.0, 716)
		_espumas.append(bola)
		add_child(bola)


func _draw() -> void:
	var esquerda := x - LARGURA_DA_AGUA / 2.0
	draw_rect(Rect2(esquerda, 0, LARGURA_DA_AGUA, 720), AGUA)
	for i in 28:
		var rx := esquerda + 6.0 + fmod(i * 47.0, LARGURA_DA_AGUA - 12.0)
		var ry := fmod(i * 211.0 + idade * (velocidade + 180.0) * (0.9 + 0.05 * (i % 4)), 860.0) - 140.0
		draw_rect(Rect2(rx, ry, 4, 60 + (i % 3) * 25), Color(ESPUMA, 0.28))
