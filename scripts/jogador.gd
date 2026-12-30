class_name Jogador
extends CharacterBody2D

signal pousou(passo: Node2D) ## Plataforma ou Entidade.

const Skins := preload("res://scripts/skins.gd")
const Sobreposicao := preload("res://shaders/sobreposicao.gdshader")
const ESPERA_CIPO := 0.6 ## Quem acabou de soltar o cipó não gruda de novo na hora.

var estado := Movimento.Estado.new()
var bot: Bot = null ## Quando não é nulo, o bot decide os comandos.
var ativo := false
var cor := Color(1, 0.36, 0.26)
var cerebro: Bot ## O bot deste jogador; só joga quando está em "bot".
var bolha: Bolha
var skin_vestida := "" ## A que está no corpo agora; a bolha segue ela.
var pontos := 0
var pisada := 0 ## Ordem da plataforma mais avançada em que já pisou.
var sem_cipo := 0.0 ## Tempo até poder segurar um cipó de novo.
var sem_barril := 0.0 ## O mesmo, para não voltar ao barril de onde saiu.
var fim := "" ## Quando e onde morreu, para o placar dos bots.
var apoio: Plataforma = null
const TEMPO_CONGELADO := 1.0 ## Segundos parado depois de um floco de neve.
const IMUNE_AO_GELO := 1.5 ## Depois de descongelar, os flocos não pegam.
const COR_CONGELADO := Color(0.5, 0.8, 1.6)
var congelado := 0.0
var _elevador: BolhaElevador = null ## A bolha que sobe, se está dentro.
var _imune := 0.0
var _barril: Barril = null
var _tempo_barril := 0.0 ## Há quanto tempo está dentro.
var _cipo: Cipo = null
var _inicio_cipo := Vector2.ZERO
var _tempo_cipo := 0.0
var altura_cipo := 1.0 ## Em que lugar do cipó está segurando (1 = a ponta).
var objetos: Node2D ## Onde ficam as cachoeiras: dá para pousar nos troncos.
var tronco: Tronco = null ## Em qual ele está em pé.
var _turbinado := false ## No dash que passou pelo anel: rastro dourado.

@onready var _corpo: Polygon2D = $Corpo
var _sprite := AnimatedSprite2D.new()
var _com_skin := false
var _desloca := Vector2.ZERO ## O "offset" da skin, virada para o lado padrão.
var skin_de_teste := "" ## A que o bot veste no teste de skins.
var usa_skin_fixa := false ## Nos modos, a skin vem da vaga, pessoa ou bot.
var skin_fixa := ""
var teclas := "" ## Final das ações desta pessoa: "" é o WASD, "_2" são as setinhas.
var _material := ShaderMaterial.new() ## Transparência onde um player cobre outro.
static var _imagens := {} ## Quadro da skin -> imagem só dele, para o shader.
static var _cheio: ImageTexture ## O quadrado é todo preenchido.


func _ready() -> void:
	collision_layer = 0 # Um atravessa o outro; só as plataformas seguram.
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.hide()
	_corpo.add_child(_sprite)
	add_to_group(&"jogadores")
	_material.shader = Sobreposicao
	for desenho: CanvasItem in [_corpo, $Corpo/Olho, _sprite]:
		desenho.material = _material


## Passa para o shader o desenho atual dos outros players.
func _process(_delta: float) -> void:
	var quantos := 0
	if ativo and not escondido():
		for outro: Jogador in get_tree().get_nodes_in_group(&"jogadores"):
			if outro == self or not outro.ativo or outro.escondido() or quantos == 3 or outro.position.distance_to(position) > 128.0:
				continue
			var s := outro.silhueta()
			_material.set_shader_parameter("desenho_%d" % quantos, s[0])
			var conta: Transform2D = s[1]
			_material.set_shader_parameter("eixos_%d" % quantos, Vector4(conta.x.x, conta.x.y, conta.y.x, conta.y.y))
			_material.set_shader_parameter("origem_%d" % quantos, conta.origin)
			quantos += 1
	_material.set_shader_parameter("quantos", quantos)


## O que está desenhado agora: a imagem e a conta que leva um ponto do mundo ao UV dela.
func silhueta() -> Array:
	var imagem: Texture2D
	var no: Node2D = _corpo
	var area := Rect2(-16, -32, 32, 32) # O quadrado, como no polígono do Corpo.
	var espelhado := false
	if _com_skin:
		var quadro := _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
		if not _imagens.has(quadro):
			_imagens[quadro] = ImageTexture.create_from_image(quadro.get_image())
		imagem = _imagens[quadro]
		no = _sprite
		area = Rect2(_sprite.offset - quadro.get_size() / 2.0, quadro.get_size())
		espelhado = _sprite.flip_h
	else:
		if _cheio == null:
			var branco := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
			branco.fill(Color.WHITE)
			_cheio = ImageTexture.create_from_image(branco)
		imagem = _cheio
	var largura := -area.size.x if espelhado else area.size.x
	var canto := area.position + Vector2(area.size.x if espelhado else 0.0, 0.0)
	var uv := Transform2D(Vector2(largura, 0), Vector2(0, area.size.y), canto)
	return [imagem, (no.get_global_transform() * uv).affine_inverse()]


## A pessoa usa a que escolheu no menu. Bot é quadrado, a não ser no teste.
func vestir(nome: String) -> void:
	skin_de_teste = nome
	_aplicar_skin()


func _aplicar_skin() -> void:
	var nome := skin_fixa if usa_skin_fixa else (skin_de_teste if bot else Skins.escolhida(0 if teclas == "" else 1))
	skin_vestida = nome
	_com_skin = nome != ""
	_sprite.visible = _com_skin
	_corpo.self_modulate.a = 0.0 if _com_skin else 1.0 # Esconde só o quadrado.
	$Corpo/Olho.visible = not _com_skin
	if _com_skin:
		_sprite.sprite_frames = Skins.quadros(nome)
		# O tamanho é o do nó dela no mostruário da cena jogo. Só o desenho muda.
		_sprite.scale = Skins.escala(nome)
		_sprite.position = Vector2.ZERO # Nos pés, como no mostruário.
		_desloca = Skins.deslocamento(nome)
		_sprite.modulate = Color.WHITE
		_sprite.offset = _desloca
		_sprite.play("parado")


func renascer(posicao: Vector2) -> void:
	pontos = 0
	pisada = 0
	sem_cipo = 0.0
	sem_barril = 0.0
	fim = ""
	estado = Movimento.Estado.new()
	estado.pos = posicao
	position = posicao
	velocity = Vector2.ZERO
	apoio = null
	_barril = null
	_elevador = null
	_cipo = null
	tronco = null
	_corpo.rotation = 0.0
	_corpo.show()
	ativo = true
	visible = true
	_corpo.scale = Vector2.ONE
	_descongelar()
	_imune = 0.0
	_aplicar_skin()


func _physics_process(delta: float) -> void:
	if not ativo:
		return
	sem_cipo = maxf(0.0, sem_cipo - delta)
	sem_barril = maxf(0.0, sem_barril - delta)
	_imune = maxf(0.0, _imune - delta)
	if congelado > 0.0:
		congelado -= delta
		if congelado <= 0.0:
			_descongelar()
			if bot:
				bot.replanejar()
	if _barril:
		_andar_no_barril(delta)
		return
	if _elevador:
		_subir_na_bolha()
		return
	if not is_instance_valid(tronco) or tronco.saindo:
		tronco = null # A cachoeira secou.
	if not is_instance_valid(apoio):
		apoio = null # A plataforma sumiu debaixo dele.
	var entrada: Movimento.Entrada
	if is_instance_valid(_cipo) and not _cipo.saindo:
		entrada = _balancar(delta)
		if not (entrada.pular or entrada.dash):
			return
		sem_cipo = ESPERA_CIPO # O cipó continua lá, para quem voltar.
		_cipo = null
		_corpo.rotation = 0.0
	else:
		if _cipo:
			_corpo.rotation = 0.0 # O cipó sumiu: cai com o embalo que tinha.
		_cipo = null
		entrada = bot.decidir(estado, tronco if tronco else apoio, delta) if bot else _ler_teclado()
	if congelado > 0.0: # Não anda, não pula e não dá dash; a queda continua.
		entrada = Movimento.Entrada.new()
		entrada.segurando_pulo = true
	var estava_no_chao := estado.no_chao
	if estado.no_chao: # No ar, vale o chão de onde saiu.
		estado.areia = tronco == null and apoio != null and apoio.areia
		estado.gelo = tronco == null and apoio != null and apoio.escorrega()
	Movimento.passo(estado, entrada, delta)
	if tronco:
		if tronco.levar(estado, delta):
			position = estado.pos
			_animar(delta)
			return
		tronco = null
	var pes_antes := position.y + Movimento.MEIO_CORPO
	velocity = estado.vel
	move_and_slide()
	estado.vel = velocity
	estado.pos = position
	Movimento.limitar_lateral(estado)
	position = estado.pos
	estado.no_chao = is_on_floor()

	apoio = null
	if estado.no_chao:
		for i in get_slide_collision_count():
			var c := get_slide_collision(i)
			if c.get_normal().y < -0.5 and c.get_collider() is Plataforma:
				apoio = c.get_collider()
		if apoio and not estava_no_chao:
			_corpo.scale = Vector2(1.3, 0.7)
			_animar_skin("pouso")
			pousou.emit(apoio)
	else:
		_tentar_pousar_no_tronco(pes_antes, delta)
	_animar(delta)


func _tentar_pousar_no_tronco(pes_antes: float, delta: float) -> void:
	for o in objetos.get_children():
		if not o is Cachoeira or o.saindo:
			continue
		for t: Tronco in o.troncos:
			if t.recebe(estado, pes_antes, 0.0, delta):
				tronco = t
				cerebro.objeto_usado = o
				estado.no_chao = true
				estado.vel.y = 0.0
				estado.pos.y = t.topo() - Movimento.MEIO_CORPO
				position = estado.pos
				_corpo.scale = Vector2(1.3, 0.7)
				pousou.emit(o)
				return


func no_cipo() -> bool:
	return is_instance_valid(_cipo) and not _cipo.saindo


## A força do barril não deixa o cipó nem outro barril puxarem o personagem no
## caminho. O bot, que voa travado, só para na plataforma.
func jogado_pelo_barril() -> bool:
	return estado.forca_barril > 0.0 or (bot != null and bot.travado)


func segurar_cipo(cipo: Cipo) -> void:
	_cipo = cipo
	altura_cipo = maxf(0.0, cipo.onde_toca(position))
	_inicio_cipo = position
	_tempo_cipo = 0.0
	apoio = null
	var olhando := estado.olhando
	estado = Movimento.Estado.new() # Recupera o dash.
	estado.olhando = olhando # Fica virado assim até soltar.
	cerebro.objeto_usado = cipo
	pousou.emit(cipo)


## Acompanha o lugar do cipó em que se segurou e devolve os comandos, para saber se soltou.
func _balancar(delta: float) -> Movimento.Entrada:
	_tempo_cipo += delta
	var entrada: Movimento.Entrada = bot.decidir_no_cipo(estado, _tempo_cipo, delta) if bot else _ler_teclado()
	_escalar(entrada.eixo.y, delta)
	position = _inicio_cipo.lerp(_cipo.ponto(altura_cipo), minf(1.0, _tempo_cipo / 0.1))
	estado.pos = position
	estado.vel = _cipo.impulso(0.0, altura_cipo)
	estado.embalo = estado.vel.x # O que ele leva se soltar agora.
	estado.impulso_vertical = estado.vel.y
	estado.coiote = Movimento.COIOTE # É o que permite pular sem estar no chão.
	_corpo.rotation = (_cipo.position - position).angle() + PI / 2.0
	_corpo.scale = Vector2.ONE # Sem esticar no cipó.
	$Corpo/Olho.position.x = 7.0 * estado.olhando
	_animar_skin("escalando" if _tem("escalando") else "subindo")
	return entrada


## Cima sobe e baixo desce pelo cipó, até a ponta.
func _escalar(sentido: float, delta: float) -> void:
	# Quem segurou acima do limite não é puxado para baixo.
	var topo := minf(altura_cipo, Cipo.ALTURA_MAXIMA_DE_SUBIDA)
	var velocidade := Movimento.DESCIDA_NO_CIPO if sentido > 0.0 else Movimento.SUBIDA_NO_CIPO
	altura_cipo = clampf(altura_cipo + sentido * velocidade * delta / _cipo.comprimento, topo, 1.0)


## Os pés passaram desta altura, sem nada que o segure?
func caindo_em(altura: float) -> bool:
	return not no_barril() and not no_cipo() and not na_bolha() and estado.vel.y >= 0.0 \
		and position.y + Movimento.MEIO_CORPO >= altura


## Pisão na cabeça da aranha: sobe com força, com o dash de volta.
func quicar(aranha: Aranha) -> void:
	estado = Movimento.Estado.new()
	estado.pos = Vector2(position.x, aranha.position.y - Aranha.RAIO - Movimento.MEIO_CORPO)
	var segurando := bot != null or Input.is_action_pressed("pular" + teclas)
	estado.vel = Vector2(velocity.x, -(Aranha.IMPULSO_SEGURANDO if segurando else Aranha.IMPULSO))
	estado.olhando = signf(velocity.x) if velocity.x != 0.0 else 1.0
	position = estado.pos
	velocity = estado.vel
	tronco = null
	apoio = null
	_corpo.scale = Vector2(0.6, 1.5)
	aranha.amassar()
	cerebro.objeto_usado = aranha
	pousou.emit(aranha)
	if bot:
		bot.replanejar()


## Pegou um floco de neve. Devolve false se ainda está protegido.
func congelar() -> bool:
	if congelado > 0.0 or _imune > 0.0 or escondido():
		return false
	congelado = TEMPO_CONGELADO
	_imune = TEMPO_CONGELADO + IMUNE_AO_GELO
	_corpo.modulate = COR_CONGELADO
	return true


func _descongelar() -> void:
	congelado = 0.0
	_corpo.modulate = Color.WHITE


func na_bolha() -> bool:
	return _elevador != null


func entrar_na_bolha(b: BolhaElevador) -> void:
	_elevador = b
	apoio = null
	tronco = null
	_corpo.rotation = 0.0
	_corpo.scale = Vector2.ONE
	cerebro.objeto_usado = b
	pousou.emit(b)


## Vai junto até ela estourar. Sai com o dash de volta, mas sem pulo.
func _subir_na_bolha() -> void:
	var estourou := not is_instance_valid(_elevador) or _elevador.saindo
	if not estourou:
		position = _elevador.position
	var olhando := estado.olhando
	estado = Movimento.Estado.new()
	estado.olhando = olhando
	estado.pos = position
	velocity = Vector2.ZERO
	if estourou:
		_elevador = null
		if bot:
			bot.replanejar()


## Dash por dentro do anel: aquele dash dura o dobro.
func dobrar_dash(anel: Anel) -> void:
	estado.dash_restante += Movimento.DASH_EXTRA_DO_ANEL
	cerebro.objeto_usado = anel
	pousou.emit(anel)
	# Só o visual: estica na direção do dash, rastro dourado e o estouro.
	_turbinado = true
	_corpo.scale = Vector2(1.9, 0.45) if absf(estado.dash_direcao.x) > 0.1 else Vector2(0.45, 1.9)
	anel.estourar(self, estado.dash_direcao)


func saltar_no_trampolim(t: Trampolim) -> void:
	estado = Movimento.Estado.new()
	estado.pos = Vector2(position.x, t.topo() - Movimento.MEIO_CORPO)
	estado.vel = Vector2(velocity.x, -Trampolim.IMPULSO)
	estado.olhando = signf(velocity.x) if velocity.x != 0.0 else 1.0
	position = estado.pos
	velocity = estado.vel
	tronco = null
	apoio = null
	_corpo.scale = Vector2(0.6, 1.5)
	t.amassar()
	cerebro.objeto_usado = t
	pousou.emit(t)
	if bot:
		bot.replanejar()


## Estouro da bolha: sobe com força, com o pulo e o dash de volta.
func lancar_para_cima(altura: float, impulso: float) -> void:
	_descongelar() # A bolha salva de verdade, mesmo quem caiu congelado.
	estado = Movimento.Estado.new()
	estado.pos = Vector2(position.x, altura - Movimento.MEIO_CORPO)
	estado.vel.y = -impulso
	estado.pulo_extra = true
	cerebro.objeto_usado = null
	position = estado.pos
	tronco = null
	apoio = null
	_corpo.scale = Vector2(0.6, 1.5)
	if bot:
		bot.replanejar()


func escondido() -> bool:
	return _barril != null


func no_barril() -> bool:
	return _barril != null


func entrar_no_barril(barril: Barril) -> void:
	_barril = barril
	_tempo_barril = 0.0
	barril.entrar()
	cerebro.objeto_usado = barril
	apoio = null
	_corpo.hide()
	pousou.emit(barril)


## Dentro do barril até apertar o pulo. Depois é um voo normal, com o embalo dele.
func _andar_no_barril(delta: float) -> void:
	position = _barril.position
	_tempo_barril += delta
	if _barril.saindo:
		estado = Movimento.Estado.new() # O tempo dele acabou: cai, ainda com o dash.
		estado.pos = position
	elif bot.decidir_no_barril(_barril, _tempo_barril) if bot else _ler_teclado().pular:
		estado = Barril.lancamento(position, _barril.angulo)
		_barril.disparar()
	else:
		estado.pos = position
		return
	velocity = estado.vel
	sem_barril = ESPERA_CIPO
	_corpo.show()
	if bot:
		if estado.lancado:
			bot.travar(_barril.dash)
		else:
			bot.replanejar()
	_barril = null


func _ler_teclado() -> Movimento.Entrada:
	var e := Movimento.Entrada.new()
	e.eixo = Vector2(
		signf(Input.get_axis("esquerda" + teclas, "direita" + teclas)),
		signf(Input.get_axis("cima" + teclas, "baixo" + teclas)))
	e.pular = Input.is_action_just_pressed("pular" + teclas)
	e.segurando_pulo = Input.is_action_pressed("pular" + teclas)
	e.dash = Input.is_action_just_pressed("dash" + teclas)
	return e


func _animar(delta: float) -> void:
	var alvo := Vector2.ONE
	if estado.dash_restante <= 0.0:
		_turbinado = false
	if estado.dash_restante > 0.0:
		alvo = Vector2(1.35, 0.7) if absf(estado.dash_direcao.x) > 0.1 else Vector2(0.7, 1.35)
		_deixar_rastro()
	elif not estado.no_chao:
		alvo = Vector2(0.88, 1.12)
		if estado.lancado:
			_deixar_rastro()
	_corpo.scale = _corpo.scale.lerp(alvo, 1.0 - exp(-18.0 * delta))
	$Corpo/Olho.position.x = 7.0 * estado.olhando
	_corpo.color = cor
	_animar_skin(_animacao_da_vez())


func _animacao_da_vez() -> String:
	var atual := String(_sprite.animation)
	if not estado.no_chao:
		if estado.vel.y < 0.0:
			if not _tem("impulso") or atual == "subindo" or (atual == "impulso" and not _sprite.is_playing()):
				return "subindo"
			return "impulso"
		if not _tem("queda_inicio") or atual == "caindo" or (atual == "queda_inicio" and not _sprite.is_playing()):
			return "caindo"
		return "queda_inicio"
	if absf(estado.vel.x) > 20.0:
		return "andando"
	if atual == "pouso" and _sprite.is_playing():
		return "pouso"
	return "parado"


func _tem(animacao: String) -> bool:
	return _com_skin and _sprite.sprite_frames.has_animation(animacao)


func _animar_skin(animacao: String) -> void:
	if not _com_skin:
		return
	_sprite.flip_h = (estado.olhando < 0) != _sprite.sprite_frames.get_meta("ao_contrario", false)
	# Quem voa balança de leve. Só o desenho.
	var voo: float = _sprite.sprite_frames.get_meta("voo", 0.0)
	_sprite.offset = _desloca
	if estado.olhando < 0:
		_sprite.offset.x = -_desloca.x # Espelha junto com o desenho.
	if voo > 0.0:
		_sprite.offset.y -= sin(Time.get_ticks_msec() / 160.0)
	if not _tem(animacao):
		animacao = "parado"
	if String(_sprite.animation) != animacao and _tem(animacao):
		_sprite.play(animacao)


func _deixar_rastro() -> void:
	var r: Node2D
	if _com_skin:
		var copia := Sprite2D.new()
		copia.texture = _sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame)
		copia.flip_h = _sprite.flip_h
		copia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		copia.offset = _sprite.offset
		copia.modulate = Color(1.0, 0.8, 0.2, 0.8) if _turbinado else Color(1, 1, 1, 0.45)
		r = copia
	else:
		var poligono := Polygon2D.new()
		poligono.polygon = _corpo.polygon
		poligono.color = Color(1.0, 0.8, 0.2, 0.8) if _turbinado else Color(cor, 0.45)
		r = poligono
	r.position = position + _corpo.position
	r.scale = _corpo.scale * (_sprite.scale if _com_skin else Vector2.ONE)
	get_parent().add_child(r)
	var t := r.create_tween()
	t.tween_property(r, "modulate:a", 0.0, 0.4 if _turbinado else 0.25)
	t.tween_callback(r.queue_free)
