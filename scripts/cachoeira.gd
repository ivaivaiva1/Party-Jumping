class_name Cachoeira
extends Entidade
## Cachoeira que vem do alto da tela e traz troncos. A água é só visual; os
## troncos servem de plataforma (ver Tronco).

const LARGURA := 91.0
const QUANTIDADE := 4
const ESPACO := 320.0 ## Distância entre um tronco e o seguinte.
const AGUA := Color(0.32, 0.62, 0.78, 0.38)
const ESPUMA := Color(0.8, 0.94, 1.0, 0.5)

var x := 0.0
var velocidade := 150.0
var pouso_mais_baixo := 590.0 ## Mais baixo que isto não dá tempo de sair do tronco.
var troncos: Array[Tronco] = []


## O primeiro tronco passa em "altura" daqui a "tempo". Os outros vêm depois.
## Nenhum vem antes: quem subisse nele chegaria ao fundo cedo demais.
func configurar(novo_x: float, nova_velocidade: float, altura: float, tempo: float, para: Vector2) -> void:
	x = novo_x
	velocidade = nova_velocidade
	destino = para
	for i in QUANTIDADE:
		var t := Tronco.new()
		t.configurar(self, altura + 80.0 - velocidade * tempo - ESPACO * i)
		troncos.append(t)
		add_child(t)


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	for t in troncos:
		t.atualizar()
	queue_redraw()


func _draw() -> void:
	var esquerda := x - LARGURA / 2.0
	draw_rect(Rect2(esquerda, 0, LARGURA, 720), AGUA)
	for i in 14:
		var rx := esquerda + 6.0 + fmod(i * 47.0, LARGURA - 12.0)
		var ry := fmod(i * 211.0 + idade * (velocidade + 180.0) * (0.9 + 0.05 * (i % 4)), 860.0) - 140.0
		draw_rect(Rect2(rx, ry, 4, 60 + (i % 3) * 25), Color(ESPUMA, 0.28))
	for i in 9:
		var raio := 14.0 + 8.0 * sin(idade * 9.0 + i * 1.9)
		draw_circle(Vector2(esquerda - 8 + i * 18.0, 716), raio, ESPUMA)
