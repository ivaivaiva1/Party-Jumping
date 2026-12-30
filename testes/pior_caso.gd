extends SceneTree
## Confere a regra "a próxima é sempre alcançável" no pior caso: quem saiu de
## cada plataforma no último instante e pousou na ponta errada da seguinte.
## Ninguém joga; só o relógio cria as plataformas. Para sozinho em LIMITE_MS.
## Uso: ... -s testes/pior_caso.gd -- 1 1 (semente e mundo inicial;
## um terceiro número prende a dificuldade nesse valor, de 0 a 100).

const LIMITE_MS := 30000

var _jogo: Node
var _vista: Node2D = null
var _maximo := 0 ## Plataformas e entidades ao mesmo tempo.
var _faixas := {} ## Por tipo e trecho do mundo: conferidas, falhas e menor sobra.
var _mundos := 0
var _barris := 0
var _barris_sem_dash := 0
var _maximo_com_barril := 0
var _ritmos_dash: Array[float] = []
var _perto := 0 ## O pulo sozinho alcança.
var _so_pulando := 0 ## Pediam dash, mas deu para chegar sem ele saindo no fim.
var _ritmos: Array[float] = [] ## Só das plataformas simples.
var _tema_errado := 0
var _ordens := {} ## Por tipo de entidade, a ordem da última.
var _quantas := {}
var _total := 0
var _menor_espera := 999 ## Entre duas entidades iguais.
var _ordem_da_ultima := -9
var _seguidas := 0 ## Com só a plataforma de destino entre as duas.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) if args.size() > 0 else 1)
	_jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(_jogo)
	_jogo.salvar_recorde = false
	_jogo.quantos_bots = 4
	_jogo.bolha_ligada = true
	await process_frame
	_jogo.mundo_inicial = int(args[1]) if args.size() > 1 else 1
	_jogo.dificuldade_fixa = float(args[2]) if args.size() > 2 else -1.0
	_jogo.mundo_completo.connect(func() -> void: _mundos += 1)
	_jogo.comecar(false)
	_jogo.jogador.ativo = false
	physics_frame.connect(_conferir)


func _conferir() -> void:
	if Time.get_ticks_msec() > LIMITE_MS:
		for nome: String in _faixas:
			print("%s: %d conferidas, %d fora de alcance, menor sobra %.2f s" % ([nome] + _faixas[nome]))
		print("Mundos: %d  última com tema errado: %d  máximo na tela: %d, com barril: %d, barris que dispensam dash: %d de %d" % [_mundos, _tema_errado, _maximo, _maximo_com_barril, _barris_sem_dash, _barris])
		print("Entidades: %s em %d  menor espera entre iguais: %d  em sequência: %d" % [_quantas, _total, _menor_espera, _seguidas])
		var m := 0.0
		for r: float in _ritmos:
			m += r
		print("Ritmo médio entre plataformas simples: %.2f s em %d" % [m / maxf(1.0, _ritmos.size()), _ritmos.size()])
		m = 0.0
		for r: float in _ritmos_dash:
			m += r
		print("Com tempo de dash: %d de %d, ritmo médio %.2f s, alcançadas sem dash: %d, perto: %d" % [_ritmos_dash.size(), _ritmos.size(), m / maxf(1.0, _ritmos_dash.size()), _so_pulando, _perto])
		quit()
		return
	var na_tela: int = (_jogo.plataformas.get_children() + _jogo._objetos.get_children()).filter(
		func(q: Node2D) -> bool: return not q.saindo and not q.is_queued_for_deletion()).size()
	if _jogo._objetos.get_children().any(func(q: Node2D) -> bool: return q is Barril and not q.saindo):
		_maximo_com_barril = maxi(_maximo_com_barril, na_tela)
	else:
		_maximo = maxi(_maximo, na_tela)
	var p: Node2D = _jogo._proxima
	if p == _vista or p == _jogo._atual:
		return
	_vista = p
	if p is Entidade:
		var nome := _nome(p)
		if _ordens.has(nome):
			_menor_espera = mini(_menor_espera, p.ordem - _ordens[nome] - 1)
		_ordens[nome] = p.ordem
		_quantas[nome] = _quantas.get(nome, 0) + 1
		_seguidas += int(p.ordem == _ordem_da_ultima + 2)
		_ordem_da_ultima = p.ordem
	_total += 1
	if p.ultima:
		var seguinte: Dictionary = Mundos.LISTA[(_jogo.mundo + 1) % Mundos.LISTA.size()]
		_tema_errado += int(p._desenho.color != seguinte.plataforma or p._topo.color != seguinte.topo)
	var faixa := "na dificuldade %d a %d" % [int(_jogo._dificuldade() / 20.0) * 20, int(_jogo._dificuldade() / 20.0) * 20 + 19]
	if p is Plataforma and _jogo._atual is Plataforma and not p.ultima:
		_ritmos.append(p.restante() - _jogo._atual.restante())
		_perto += int(Alcance.esforco(_jogo._atual.position, p.position) <= 0.5)
		if p.exige_dash:
			_ritmos_dash.append(_ritmos[-1])
			_so_pulando += int(_chegar_de(_jogo._atual, p, 1.0, true) > 0.0)
	if _jogo._atual is Entidade and p is Entidade:
		return # Evento logo depois de evento: o lugar é o da plataforma, já conferido.
	if _jogo._atual is Entidade:
		var de: Entidade = _jogo._atual
		_anotar("do %s para a plataforma %s" % [_nome(de), faixa], _sair(de, p), de, p)
	else:
		_anotar("%s %s" % [("com tempo de dash" if p.exige_dash else "simples") if p is Plataforma else "até o " + _nome(p), faixa], _chegar(_jogo._atual, p), _jogo._atual, p)


func _nome(e: Entidade) -> String:
	return "barril" if e is Barril else "cipó" if e is Cipo else "tronco"


func _anotar(trecho: String, sobra: float, de: Node2D, para: Node2D) -> void:
	if not _faixas.has(trecho):
		_faixas[trecho] = [0, 0, 99.0]
	_faixas[trecho][0] += 1
	_faixas[trecho][1] += int(sobra <= 0.0)
	_faixas[trecho][2] = minf(_faixas[trecho][2], sobra)
	if sobra <= 0.0:
		print("FORA %s t=%.0f de=%s para=%s folga=%.2f resta=%.2f vida=%.2f" % [trecho, _jogo.tempo_mundo, de.position, para.position, de.folga, de.restante(), para.restante()])


## Quem usou a entidade o mais tarde possível ainda chega à plataforma?
func _sair(de: Entidade, p: Plataforma) -> float:
	if de is Barril:
		var voo := -1.0
		for v: Bot.Plano in _jogo.bot._variantes_ar:
			var plano := v.copiar()
			plano.alvo = p
			voo = maxf(voo, _jogo.bot._simular(Barril.lancamento(de.position, de.angulo), plano, null, de.restante()))
			_barris_sem_dash += int(v.tempo_dash < 0.0 and voo > 0.0)
		_barris += 1
		return voo
	var melhor := -1.0
	var t: float = de.restante() - de.folga - (de.periodo if de is Cipo else _jogo.TEMPO_NO_TRONCO)
	var tronco: Tronco = null
	if de is Cachoeira:
		for outro: Tronco in de.troncos:
			if outro.topo(t) <= de.pouso_mais_baixo + 5.0 and (tronco == null or outro.topo(t) > tronco.topo(t)):
				tronco = outro
		if tronco == null:
			return -1.0
	if de is Cipo: # Vale o pior entre segurar na ponta e no limite de cima.
		return minf(_sair_do_cipo(de, p, 1.0, t), _sair_do_cipo(de, p, Cipo.ALTURA_GARANTIDA, t))
	while t < de.restante():
		var e := Movimento.Estado.new()
		if true:
			e.pos = Vector2(tronco.position.x - signf(p.position.x - tronco.position.x) * Tronco.LARGURA / 2.0, tronco.topo(t) - Movimento.MEIO_CORPO)
			e.no_chao = true
		for v: Bot.Plano in _jogo.bot._variantes_chao:
			var plano := v.copiar()
			plano.alvo = p
			melhor = maxf(melhor, _jogo.bot._simular(e, plano, tronco, t))
		if melhor > 0.0:
			break
		t += 0.05
	return melhor


## Segurando nesta altura do cipó, ainda dá para soltar e chegar?
func _sair_do_cipo(de: Cipo, p: Plataforma, altura: float, desde: float) -> float:
	var melhor := -1.0
	var t := desde
	while t < de.restante() and melhor <= 0.0:
		var e := Movimento.Estado.new()
		e.pos = de.ponto(altura, t)
		e.vel = de.impulso(t, altura)
		e.embalo = e.vel.x
		e.impulso_vertical = e.vel.y
		e.coiote = Movimento.COIOTE
		for v: Bot.Plano in _jogo.bot._variantes_cipo:
			var plano := v.copiar()
			plano.alvo = p
			melhor = maxf(melhor, _jogo.bot._simular(e, plano, null, t))
		t += 0.05
	return melhor


## Quem pousou na atual o mais tarde possível chega à próxima? Vale o pior entre
## a ponta de longe, o meio e a ponta de perto (de onde o dash pode passar direto).
func _chegar(a: Plataforma, p: Node2D) -> float:
	var pior := 99.0
	for onde: float in [1.0, 0.0, -1.0]:
		var sobra := _chegar_de(a, p, onde)
		if sobra <= 0.0:
			print("  de onde: %d" % onde)
		pior = minf(pior, sobra)
	return pior


func _chegar_de(a: Plataforma, p: Node2D, onde: float, sem_dash := false) -> float:
	var alvos: Array = p.troncos if p is Cachoeira else [p]
	var destino: float = p.x if p is Cachoeira else p.mira().x if p is Cipo else p.position.x
	var e := Movimento.Estado.new()
	e.pos = Vector2(a.position.x - signf(destino - a.position.x) * onde * Plataforma.LARGURA / 2.0, a.topo() - Movimento.MEIO_CORPO)
	e.no_chao = true
	var melhor := -1.0
	# Chegou quando só restava a folga; se ainda sobra tempo, pode esperar.
	var desde: float = maxf(0.0, a.restante() - a.folga)
	if sem_dash:
		desde = maxf(desde, a.restante() - 0.05) # Só interessa quem sai no fim.
	for espera in 8:
		var atraso := desde + espera * 0.05
		if atraso > a.restante():
			break
		for v: Bot.Plano in _jogo.bot._variantes_chao:
			if sem_dash and v.tempo_dash >= 0.0:
				continue
			for alvo: Node2D in alvos:
				var plano := v.copiar()
				plano.alvo = alvo
				melhor = maxf(melhor, _jogo.bot._simular(e, plano, a, atraso))
		if melhor > 0.0:
			break
	# Ou corre o que der e pula antes da borda, quando ela já vai sumir.
	if melhor <= 0.0:
		var lado := signf(destino - a.position.x)
		var corrida := minf(Plataforma.LARGURA * (1.0 + onde) / 2.0, Movimento.VELOCIDADE * maxf(0.0, a.folga - Alcance.TEMPO_DE_VIRAR))
		var correndo := e.copiar()
		correndo.pos.x += lado * corrida
		correndo.vel.x = lado * Movimento.VELOCIDADE
		for v: Bot.Plano in _jogo.bot._variantes_chao:
			if sem_dash and v.tempo_dash >= 0.0:
				continue
			for alvo: Node2D in alvos:
				var plano := v.copiar()
				plano.alvo = alvo
				melhor = maxf(melhor, _jogo.bot._simular(correndo, plano, a, maxf(0.0, a.restante() - 0.03)))
	return melhor
