class_name Plataforma
extends StaticBody2D
## Plataforma simples: surge como sombra, fica sólida, desbota e some.
## O tempo dela corre desde que aparece, esteja alguém em cima ou não.

signal arremessou
signal lancou ## A nuvem chegou no alto: quem está nela voa.

const LARGURA := 105.0 ## Todas as plataformas têm o mesmo tamanho.
const ALTURA := 18.0
const LARGURA_DA_AREIA := LARGURA * 1.3
const ALTURA_TOPO := 6.0 ## Faixa de cor em cima, como a grama da floresta.
const TEMPO_SURGINDO := 0.2
const TEMPO_AVISO := 0.6
const TEMPO_DESBOTANDO := 6.0 ## Quem vive mais que isto só desbota no fim.
const COR_AREIA := Color(0.25, 0.14, 0.06)
const COR_AREIA_TOPO := Color(0.36, 0.21, 0.09)
const TEMPO_GELO_QUEBRAR := 0.4 ## Segundos do primeiro toque até o gelo fino quebrar.
const COR_GELO_FINO := Color(1.0, 0.86, 0.68, 0.55)
const COR_GELO_FINO_TOPO := Color(1.0, 0.94, 0.84, 0.8)
## A que cai: mais grossa, e desce quando o primeiro jogador pisa ou quando o
## tempo dela acaba. Não some: só é destruída ao sair da tela.
const ALTURA_A_MAIS_DA_QUEDA := 28.0 ## Só o desenho, para baixo. O topo é o de sempre.
const QUEDA_VELOCIDADE_INICIAL := 30.0 ## Começa devagar...
const QUEDA_ACELERACAO := 675.0 ## ...e ganha velocidade.
const QUEDA_VELOCIDADE_MAXIMA := 1050.0
const TEMPO_PARA_SAIR := 0.4 ## Saindo até este tempo depois do toque, a próxima está ao alcance.
const QUEDA_PREVISTA := 65.0 ## Quanto ela já desceu nesse tempo.
const COR_QUEDA := Color(0.8, 0.45, 0.3)
const COR_QUEDA_TOPO := Color(0.98, 0.66, 0.45)
## A nuvem: menor, e joga para cima quem está nela.
const LARGURA_DA_NUVEM := LARGURA * 0.7
const NUVEM_ESPERA := 0.65 ## Do primeiro pisão até começar a descer.
const NUVEM_DESCE := 20.0
const NUVEM_TEMPO_DESCENDO := 0.07
const NUVEM_SOBE := 40.0 ## A partir de onde desceu.
const NUVEM_TEMPO_SUBINDO := 0.05
const NUVEM_ATE_LANCAR := NUVEM_ESPERA + NUVEM_TEMPO_DESCENDO + NUVEM_TEMPO_SUBINDO
const NUVEM_IMPULSO := 1205.0 ## Sobe uns 400 pixels (o pulo normal, 144).
## A que anda: um tempo depois do primeiro pisão sai para um lado, arremessa quem
## está em cima quase no fim do caminho e para. O caminho e a força do arremesso
## são escolhidos pela distância até o alvo.
const ANDA_DISTANCIA := Vector2(150, 320) ## A menor e a maior.
const ANDA_FORCA := Vector2(750, 1000) ## De lado, no arremesso: cresce com o caminho.
const ANDA_ARREMESSO_EM := 0.85 ## Fração do caminho em que ela arremessa.
const ANDA_VAO_MINIMO := 550.0 ## Do arremesso até o alvo, de centro a centro.
const ANDA_VELOCIDADE := 1400.0 ## Bem mais que o passo (320): o pulo leva esse embalo.
const ANDA_ESPERA := 1.0 ## Do primeiro pisão até ela sair.
const ANDA_ALVO_DEPOIS := 0.2 ## Depois que ela sai, o alvo nasce.
const ANDA_ARRANQUE := 0.08 ## Segundos para pegar velocidade, e para frear.
const COR_ANDA := Color(0.1, 0.62, 0.55)
const COR_ANDA_TOPO := Color(0.45, 0.93, 0.8)
const COR_LIQUIDO := Color(0.6, 0.18, 0.92)
const COR_LIQUIDO_BRILHO := Color(0.86, 0.62, 1.0)

var vida := 4.0 ## Segundos sólida.
var idade := 0.0
var saindo := false
var ordem := 0 ## 0 é a inicial; cada nova tem um número a mais.
var folga := 0.0 ## Quanto resta dela para quem saiu da anterior no último instante.
var sobrevida := 0.0 ## Some assim que a vez dela acaba (ver Entidade).
var exige_dash := false ## Perto, mas com tempo só para quem usa o dash.
var ultima := false ## A do centro, que encerra o mundo.
var cometa := false ## Um cometa vem destruí-la antes da hora.
var planeta := false ## Planetinha: a posição é a do topo dele (ver Planeta).
var areia := false ## Areia movediça: quem está nela anda bem devagar.
var largura := LARGURA
## O bloco das estrelas: sólido por todos os lados, e o dash atravessa. O topo
## fica onde ficaria o de uma plataforma comum; o resto desce a partir dele.
var bloco := false
var no_ceu := false ## É do mundo das estrelas, onde todas têm a cara do bloco.
var travessia := "" ## Na do outro lado de um bloco: "lado", "cima" ou "portal".
var portal_entrada := Vector2.ZERO ## Na "portal": o bloco em que se entra...
var portal_rumo := Vector2.ZERO ## ...e para que lado é o dash.
var altura := ALTURA
var gelo_fino := false ## Quebra pouco depois de alguém encostar.
var rachado := false
var escorregadia := false ## O tipo "gelo que escorrega", o azul.
var no_gelo := false ## É do mundo de gelo, onde todas escorregam.
var cai := false ## Do tipo que cai quando pisam.
var caindo := false ## Já pisaram: está descendo.
var _velocidade := 0.0
var nuvem := false
var gasta := false ## Já lançou: sumiu.
var fase := 0 ## 0 parada, 1 esperando, 2 descendo, 3 subindo.
var _tempo_fase := 0.0
var _origem := Vector2.ZERO
var lado_da_andada := 0.0 ## -1 ou 1 na que anda; 0 nas outras.
var andando := false
var distancia_da_andada := 0.0
var forca_do_arremesso := 0.0
var arremessada := false
var ja_andou := false
var vel_x := 0.0 ## A velocidade dela agora: o que o pulo leva.
var deslocamento := 0.0 ## Quanto andou de lado neste quadro.
var alvo_da_que_anda := false ## É o alvo de uma que anda.
var alvo_pendente := false ## A que anda ou a nuvem, enquanto a seguinte não nasceu.
var lugar_do_alvo := Vector2.ZERO
var _espera_andar := 0.0
var _destino_x := 0.0
var _rachaduras: Node2D = null
var _liquido: Liquido = null

@onready var _colisao: CollisionShape2D = $Colisao
@onready var _desenho: Polygon2D = $Desenho
@onready var _topo: Polygon2D = $Desenho/Topo


func configurar(posicao: Vector2, nova_vida: float, ja_solida := false) -> void:
	position = posicao
	vida = nova_vida
	idade = TEMPO_SURGINDO if ja_solida else 0.0


func _ready() -> void:
	_colisao.disabled = idade < TEMPO_SURGINDO
	_montar()
	_atualizar_visual()


## Vira areia movediça, que é mais larga.
func virar_areia() -> void:
	areia = true
	largura = LARGURA_DA_AREIA
	_montar()


## Vira a que cai.
func virar_queda() -> void:
	cai = true
	_montar()


## Alguém pisou na que cai.
func derrubar() -> void:
	caindo = true
	_velocidade = QUEDA_VELOCIDADE_INICIAL


## Vira a nuvem.
func virar_nuvem() -> void:
	nuvem = true
	# Anda antes dos jogadores, para quem está em cima não ficar um quadro atrás.
	process_physics_priority = -1
	largura = LARGURA_DA_NUVEM
	_montar()


## Alguém pisou na nuvem parada.
func disparar() -> void:
	if fase != 0 or gasta:
		return
	_origem = position
	_mudar_fase(1)


func _mudar_fase(nova: int) -> void:
	fase = nova
	_tempo_fase = 0.0


## Depois de lançar some na hora, mas continua contando o tempo dela.
func gastar() -> void:
	gasta = true
	_colisao.set_deferred("disabled", true)
	hide()


## Está se mexendo e leva junto quem está em cima?
func carrega() -> bool:
	return caindo or fase >= 2 or andando


func _mover_nuvem(delta: float) -> void:
	_tempo_fase += delta
	var baixo := _origem.y + NUVEM_DESCE
	match fase:
		1:
			if _tempo_fase >= NUVEM_ESPERA:
				_mudar_fase(2)
		2:
			var t := minf(1.0, _tempo_fase / NUVEM_TEMPO_DESCENDO)
			position.y = lerpf(_origem.y, baixo, ease(t, 0.5))
			if t >= 1.0:
				_mudar_fase(3)
		3:
			var t := minf(1.0, _tempo_fase / NUVEM_TEMPO_SUBINDO)
			position.y = lerpf(baixo, baixo - NUVEM_SOBE, ease(t, 1.8))
			if t >= 1.0:
				_mudar_fase(0)
				lancou.emit()
				gastar()


## Vira a que anda, para o lado dado.
func virar_movel(lado: float, distancia: float) -> void:
	lado_da_andada = lado
	distancia_da_andada = distancia
	forca_do_arremesso = forca_da_andada(distancia)
	_destino_x = position.x + lado * distancia
	# Anda antes dos jogadores, para quem está em cima não ficar um quadro atrás.
	process_physics_priority = -1


static func forca_da_andada(distancia: float) -> float:
	return remap(distancia, ANDA_DISTANCIA.x, ANDA_DISTANCIA.y, ANDA_FORCA.x, ANDA_FORCA.y)


## Tempo no ar do arremesso até pousar "descida" abaixo (negativa = mais alto).
static func tempo_de_arremesso(descida: float) -> float:
	var g := Movimento.GRAVIDADE
	var v := Movimento.FORCA_PULO - g / 120.0 # O passo por quadros sobe um pouco menos.
	var queda := maxf(0.0, v * v / (2.0 * g) + descida)
	var ate_o_maximo := Movimento.QUEDA_MAXIMA * Movimento.QUEDA_MAXIMA / (2.0 * g)
	if queda <= ate_o_maximo:
		return v / g + sqrt(2.0 * queda / g)
	return v / g + Movimento.QUEDA_MAXIMA / g + (queda - ate_o_maximo) / Movimento.QUEDA_MAXIMA


func _tempo_andando() -> float:
	return distancia_da_andada / ANDA_VELOCIDADE + ANDA_ARRANQUE


## Primeiro pisão na que anda.
func andar() -> void:
	if ja_andou:
		return
	ja_andou = true
	_origem = position
	_espera_andar = ANDA_ESPERA


## Já saiu há tempo para o alvo aparecer?
func hora_do_alvo() -> bool:
	return ja_andou and _espera_andar <= 0.0 \
			and (arremessada or not andando or _tempo_fase >= ANDA_ALVO_DEPOIS)


## Quanto falta para ela parar.
func falta_parar() -> float:
	if not ja_andou:
		return ANDA_ESPERA + _tempo_andando()
	var tempo := _tempo_andando()
	return _espera_andar + (tempo - _tempo_fase if andando else (tempo if _espera_andar > 0.0 else 0.0))


func _esperar_para_andar(delta: float) -> void:
	_espera_andar -= delta
	if _espera_andar <= 0.0:
		andando = true
		_tempo_fase = 0.0


func _mover_de_lado(delta: float) -> void:
	_tempo_fase += delta
	var antes := position.x
	var quanto := minf(1.0, minf(_tempo_fase / ANDA_ARRANQUE, (_tempo_andando() - _tempo_fase) / ANDA_ARRANQUE))
	vel_x = lado_da_andada * ANDA_VELOCIDADE * maxf(0.0, quanto)
	position.x += vel_x * delta
	if _tempo_fase >= _tempo_andando():
		position.x = _destino_x
		andando = false
		vel_x = 0.0
	deslocamento = position.x - antes
	if not arremessada and absf(position.x - _origem.x) >= distancia_da_andada * ANDA_ARREMESSO_EM:
		arremessada = true
		arremessou.emit()


## Leva junto quem está em pé nela enquanto cai ou se mexe, como o tronco. Devolve false se
## a pessoa saiu. Chamar depois de Movimento.passo.
func levar(e: Movimento.Estado, dt: float) -> bool:
	if e.vel.y < 0.0 or e.dash_restante > 0.0:
		e.no_chao = false
		return false
	e.pos.x += e.vel.x * dt + deslocamento
	Movimento.limitar_lateral(e)
	e.vel.y = 0.0
	if absf(e.pos.x - position.x) >= largura / 2.0 + Movimento.MEIO_CORPO:
		e.pos.x -= e.vel.x * dt # Quem chama ainda vai mover o corpo.
		e.no_chao = false
		return false
	e.pos.y = topo() - Movimento.MEIO_CORPO
	e.no_chao = true
	return true


## Vira o bloco, do tamanho dado.
func virar_bloco(tamanho: Vector2) -> void:
	bloco = true
	largura = tamanho.x
	altura = tamanho.y
	add_to_group(&"blocos")
	_colisao.one_way_collision = false
	_montar()


## Vira um planetinha: não é sólida, quem chega perto é puxado.
func virar_planeta() -> void:
	planeta = true
	largura = Planeta.RAIO * 2.0
	altura = Planeta.RAIO * 2.0
	add_to_group(&"planetas")
	_colisao.set_deferred("disabled", true)
	_desenho.self_modulate.a = 0.0
	for filho in _desenho.get_children():
		filho.hide()
	var desenho := Planeta.new()
	desenho.position = Vector2(0, Planeta.RAIO - ALTURA / 2.0)
	_desenho.add_child(desenho)


func centro_do_planeta() -> Vector2:
	return position + Vector2(0, Planeta.RAIO - ALTURA / 2.0)


## O espaço que ocupa na tela.
func area() -> Rect2:
	return Rect2(position.x - largura / 2.0, topo(), largura, altura)


## Fundo claro com estrelas amarelas e azuis, para saltar do céu escuro.
func _desenhar_bloco() -> void:
	var ceu: CeuDoBloco = _desenho.get_node_or_null("Bloco")
	if ceu == null:
		ceu = CeuDoBloco.new()
		ceu.name = "Bloco"
		_desenho.add_child(ceu)
	# O tamanho pode ter mudado desde a primeira pintura (virar_bloco).
	ceu.area = Rect2(-largura / 2.0, -ALTURA / 2.0, largura, altura)
	ceu.rosa = not bloco

## Alguém encostou no gelo fino: começa a contar para quebrar.
func rachar() -> void:
	rachado = true
	if restante() > TEMPO_GELO_QUEBRAR:
		durar(TEMPO_GELO_QUEBRAR)


func escorrega() -> bool:
	return escorregadia or no_gelo


## O gelo fino já nasce rachado, para todos saberem que ele quebra.
func _desenhar_rachaduras() -> void:
	if _rachaduras:
		return
	_rachaduras = Node2D.new()
	_desenho.add_child(_rachaduras)
	for pontos: PackedVector2Array in [
			PackedVector2Array([Vector2(-31, -9), Vector2(-24, -2), Vector2(-29, 3), Vector2(-22, 9)]),
			PackedVector2Array([Vector2(-24, -2), Vector2(-11, 1), Vector2(-7, 6)]),
			PackedVector2Array([Vector2(4, -9), Vector2(-1, -3), Vector2(8, 1), Vector2(3, 9)]),
			PackedVector2Array([Vector2(8, 1), Vector2(19, -3), Vector2(24, 2)]),
			PackedVector2Array([Vector2(37, -9), Vector2(31, -1), Vector2(38, 3), Vector2(33, 9)])]:
		var risco := Line2D.new()
		risco.width = 2.0
		risco.default_color = Color(0.3, 0.12, 0.05)
		risco.points = pontos
		_rachaduras.add_child(risco)


func _montar() -> void:
	var forma := RectangleShape2D.new() # A da cena é uma só para todas.
	forma.size = Vector2(largura, altura)
	_colisao.shape = forma
	_colisao.position.y = (altura - ALTURA) / 2.0
	var m := Vector2(largura, ALTURA) / 2.0
	var t := -m.y + ALTURA_TOPO
	var baixo := m.y + (ALTURA_A_MAIS_DA_QUEDA if cai else 0.0)
	_desenho.polygon = PackedVector2Array([Vector2(-m.x, t), Vector2(m.x, t), Vector2(m.x, baixo), Vector2(-m.x, baixo)])
	_topo.polygon = PackedVector2Array([-m, Vector2(m.x, -m.y), Vector2(m.x, t), Vector2(-m.x, t)])


## "melada" cobre com o líquido roxo do circo, que mostra que escorrega.
func pintar(cor: Color, cor_topo: Color, melada := false) -> void:
	_melar(melada)
	_desenho.color = COR_AREIA if areia else cor
	_topo.color = COR_AREIA_TOPO if areia else cor_topo
	if gelo_fino:
		_desenho.color = COR_GELO_FINO
		_topo.color = COR_GELO_FINO_TOPO
		_desenhar_rachaduras()
	if cai:
		_desenho.color = COR_QUEDA
		_topo.color = COR_QUEDA_TOPO
		_desenhar_setas()
	if nuvem:
		_desenho.color = Color.TRANSPARENT
		_topo.color = Color.TRANSPARENT
		_desenhar_nuvem()
	if bloco or no_ceu:
		_desenho.color = Color.TRANSPARENT
		_topo.color = Color.TRANSPARENT
		_desenhar_bloco()
	elif _desenho.has_node("Bloco"):
		_desenho.get_node("Bloco").free()
	if lado_da_andada != 0.0:
		_desenho.color = COR_ANDA
		_topo.color = COR_ANDA_TOPO
		_desenhar_rumo()


## Setas para o lado em que ela vai andar.
func _desenhar_rumo() -> void:
	if _desenho.has_node("Rumo"):
		return
	var setas := Node2D.new()
	setas.name = "Rumo"
	_desenho.add_child(setas)
	for x: float in [-28.0, 0.0, 28.0]:
		var seta := Line2D.new()
		seta.width = 3.0
		seta.default_color = Color(0.02, 0.24, 0.22)
		var l := lado_da_andada
		seta.points = PackedVector2Array([Vector2(x - 5 * l, -2), Vector2(x + 5 * l, 3), Vector2(x - 5 * l, 8)])
		setas.add_child(seta)


## Bolas brancas, com o alto reto onde se pisa.
func _desenhar_nuvem() -> void:
	if _desenho.has_node("Nuvem"):
		return
	var bolas := Node2D.new()
	bolas.name = "Nuvem"
	_desenho.add_child(bolas)
	bolas.draw.connect(func() -> void:
		var m := largura / 2.0
		for sombra: float in [3.0, 0.0]:
			var cor := Color(0.66, 0.78, 0.92) if sombra > 0.0 else Color(0.97, 0.99, 1.0)
			for bola: Vector3 in [Vector3(-0.72, 3, 11), Vector3(-0.32, 6, 15), Vector3(0.14, 5, 14), Vector3(0.62, 3, 12)]:
				bolas.draw_circle(Vector2(bola.x * m, bola.y + sombra), bola.z, cor)
			bolas.draw_rect(Rect2(-m, -ALTURA / 2.0 + sombra, largura, 11), cor))


## Setas para baixo, para avisar que ela cai.
func _desenhar_setas() -> void:
	if _desenho.has_node("Setas"):
		return
	var setas := Node2D.new()
	setas.name = "Setas"
	_desenho.add_child(setas)
	for x: float in [-30.0, 0.0, 30.0]:
		var seta := Line2D.new()
		seta.width = 4.0
		seta.default_color = Color(0.45, 0.2, 0.14)
		seta.points = PackedVector2Array([Vector2(x - 9, 7), Vector2(x, 18), Vector2(x + 9, 7)])
		setas.add_child(seta)


func _melar(melada: bool) -> void:
	if _liquido:
		_liquido.visible = melada
	elif melada:
		_liquido = Liquido.new()
		_liquido.largura = largura
		_desenho.add_child(_liquido)
		_desenho.move_child(_liquido, _topo.get_index() + 1) # As rachaduras ficam por cima.


func _physics_process(delta: float) -> void:
	idade += delta
	if idade >= TEMPO_SURGINDO and _colisao.disabled and not gasta and not planeta:
		_colisao.disabled = false
	if caindo:
		_velocidade = minf(_velocidade + QUEDA_ACELERACAO * delta, QUEDA_VELOCIDADE_MAXIMA)
		position.y += _velocidade * delta
	if fase > 0:
		_mover_nuvem(delta)
	deslocamento = 0.0
	if _espera_andar > 0.0:
		_esperar_para_andar(delta)
	if andando:
		_mover_de_lado(delta)
	if cai:
		if restante() <= 0.0:
			saindo = true # Para o relógio ela já passou.
			if not caindo:
				derrubar() # Ninguém pisou: despenca.
		if position.y > 760.0:
			saindo = true
			queue_free()
			return
	elif restante() <= 0.0:
		saindo = true
		queue_free()
		return
	_atualizar_visual()


## Muda quanto falta para ela sumir.
func durar(tempo: float) -> void:
	vida = tempo + idade - TEMPO_SURGINDO


func topo() -> float:
	return position.y - ALTURA / 2.0


func restante() -> float:
	return TEMPO_SURGINDO + vida - idade


func falta_surgir() -> float:
	return maxf(0.0, TEMPO_SURGINDO - idade)


func _atualizar_visual() -> void:
	if idade < TEMPO_SURGINDO:
		var p := idade / TEMPO_SURGINDO
		_desenho.scale = Vector2(lerpf(0.3, 1.0, p), 1.0)
		_desenho.modulate.a = 1.0 if areia else 0.3
		return
	_desenho.scale = Vector2.ONE
	if fase == 1: # Juntando força: vai se achatando.
		var aperto := _tempo_fase / NUVEM_ESPERA
		_desenho.scale = Vector2(1.0 + 0.15 * aperto, 1.0 - 0.15 * aperto)
	if _espera_andar > 0.0: # Vai sair: treme cada vez mais.
		_desenho.position.x = sin(idade * 60.0) * 3.0 * (1.0 - _espera_andar / ANDA_ESPERA)
	elif andando:
		_desenho.position.x = 0.0
	if rachado: # Pisaram: treme até quebrar, sem piscar, com a rachadura à vista.
		# Só o desenho treme: a colisão fica parada.
		_desenho.position = Vector2(sin(idade * 70.0) * 5.0, cos(idade * 95.0) * 2.5)
		_desenho.modulate.a = 1.0
		return
	var r := restante()
	if cai: # Não desbota nem pisca. Perto de despencar sozinha, treme.
		_desenho.modulate.a = 1.0
		_desenho.position.x = sin(idade * 70.0) * 2.0 if not caindo and r < TEMPO_AVISO else 0.0
		return
	_desenho.modulate.a = lerpf(0.45, 1.0, clampf(r / minf(vida, TEMPO_DESBOTANDO), 0.0, 1.0))
	if areia: # Opaca: não desbota com o tempo, só pisca antes de sumir.
		_desenho.modulate.a = 1.0
	if r < TEMPO_AVISO:
		_desenho.position.x = sin(idade * 70.0) * 2.0
		_desenho.modulate.a = 0.55 if fmod(r, 0.2) > 0.1 else 0.2


## Só desenho: o interior do bloco.
class CeuDoBloco extends Node2D:
	const CORES := [Color(0.95, 0.68, 0.08), Color(0.2, 0.46, 0.88)]
	var area := Rect2()
	## Bege é da mecânica (bloco e portal); as plataformas são rosas, para não confundir.
	var rosa := false
	var _tempo := 0.0

	func _process(delta: float) -> void:
		_tempo += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(area, Color(1.0, 0.25, 0.62) if rosa else Color(0.95, 0.91, 0.82))
		var fina := area.size.y < 40.0 # A plataforma: estrelas menores.
		var dentro := area.grow(-5.0 if fina else -10.0)
		for i in maxi(4, int(area.get_area() / 4000.0)):
			# Espalhadas por igual, sem sorteio: não mudam de lugar.
			var p := dentro.position + dentro.size * Vector2(fposmod(0.17 + i * 0.618034, 1.0), fposmod(0.29 + i * 0.414214, 1.0))
			var brilho := 0.6 + 0.4 * sin(_tempo * (1.0 + (i % 4) * 0.4) + i * 1.7)
			var pontos := PackedVector2Array()
			for k in 8:
				var r := (4.0 + i % 2 if fina else 6.0 + i % 3) if k % 2 == 0 else (1.5 if fina else 2.2)
				pontos.append(p + Vector2.from_angle(TAU * k / 8.0) * r)
			draw_colored_polygon(pontos, Color(Color(1.0, 0.93, 0.3) if rosa and i % 2 == 0 else CORES[i % 2], brilho))
		draw_rect(area.grow(-1.0 if fina else -1.5), Color(1.0, 0.68, 0.84) if rosa else Color(0.62, 0.52, 0.95), false, 2.0 if fina else 3.0)


## Só desenho: cobre o topo e escorre por baixo. A colisão continua a mesma.
class Liquido extends Node2D:
	## Onde cada fio escorre (de -0.5 a 0.5 da largura) e até onde desce.
	const FIOS: Array[Vector2] = [Vector2(-0.45, 13.0), Vector2(-0.24, 21.0), Vector2(0.03, 9.0),
		Vector2(0.22, 17.0), Vector2(0.44, 24.0)]

	var largura := 105.0
	var _tempo := 0.0

	func _ready() -> void:
		_tempo = randf() * 10.0 # Para não pingarem todas juntas.

	func _process(delta: float) -> void:
		_tempo += delta
		queue_redraw()

	func _draw() -> void:
		var meia := largura / 2.0
		var alto := -Plataforma.ALTURA / 2.0
		# A camada em cima, com a beirada de baixo ondulando.
		var camada := PackedVector2Array([Vector2(-meia, alto - 1.0), Vector2(meia, alto - 1.0)])
		for i in 15:
			var x := lerpf(meia, -meia, i / 14.0)
			camada.append(Vector2(x, alto + 7.0 + sin(x * 0.17 + _tempo * 2.0) * 1.8))
		draw_colored_polygon(camada, Plataforma.COR_LIQUIDO)
		for i in FIOS.size():
			var x := FIOS[i].x * largura
			var fim := alto + FIOS[i].y + sin(_tempo * 1.6 + i * 2.1) * 2.5
			draw_line(Vector2(x, alto + 4.0), Vector2(x, fim), Plataforma.COR_LIQUIDO, 6.0)
			draw_circle(Vector2(x, fim), 4.0, Plataforma.COR_LIQUIDO)
			draw_circle(Vector2(x - 1.0, fim - 1.0), 1.2, Plataforma.COR_LIQUIDO_BRILHO)
		# Uma gota que se solta de um fio por vez.
		var ciclo := fmod(_tempo, 1.4) / 1.4
		var fio := FIOS[int(_tempo / 1.4) % FIOS.size()]
		draw_circle(Vector2(fio.x * largura, alto + fio.y + ciclo * ciclo * 34.0), 2.8,
			Color(Plataforma.COR_LIQUIDO, 1.0 - ciclo))
		# Reflexos que deslizam, para parecer molhado.
		for i in 2:
			var x := fposmod(_tempo * 22.0 + i * meia, largura - 16.0) - meia
			draw_line(Vector2(x, alto + 1.5), Vector2(x + 13.0, alto + 1.5), Plataforma.COR_LIQUIDO_BRILHO, 2.0)

