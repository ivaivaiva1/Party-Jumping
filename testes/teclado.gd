extends SceneTree
## Confere os comandos do teclado: andar, pular, dash, Tab, R, Esc e a morte.
## Uso: Godot --headless --fixed-fps 60 --path . -s testes/teclado.gd

var _jogo: Node
var _falhas := 0


func _initialize() -> void:
	_jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(_jogo)
	_jogo.salvar_recorde = false
	_jogo.quantos_bots = 4
	_jogo.bolha_ligada = true
	await _quadros(2)
	var j: Jogador = _jogo.jogador
	_jogo.comecar(false)
	await _quadros(10)
	_ver("nasce no centro, no chão", j.estado.no_chao and absf(j.position.x - 640) < 12)
	_tecla(KEY_D, true)
	await _quadros(8)
	_ver("D anda para a direita", j.position.x > 650)
	_tecla(KEY_D, false)
	await _quadros(10)
	var y := j.position.y
	_tecla(KEY_SPACE, true)
	var topo := y
	for i in 30:
		await _quadros(1)
		topo = minf(topo, j.position.y)
	_ver("pulo cheio sobe uns 144 (subiu %.0f)" % (y - topo), absf(y - topo - 144) < 12)
	_tecla(KEY_SPACE, false)
	await _quadros(30)
	_tecla(KEY_SPACE, true)
	await _quadros(12)
	_tecla(KEY_SPACE, false)
	var x := j.position.x
	var quadros_dash := 0
	_tecla(KEY_A, true)
	_tecla(KEY_SHIFT, true)
	for i in 12:
		await _quadros(1)
		quadros_dash += int(j.velocity.length() > 1000.0)
	_ver("dash dura 4 quadros; eram 9 (durou %d)" % quadros_dash, quadros_dash == 4)
	_ver("dash para a esquerda (andou %.0f)" % (x - j.position.x), x - j.position.x > 130)
	_ver("dash gasto no ar", not j.estado.dash_disponivel)
	_tecla(KEY_SHIFT, false)
	_tecla(KEY_A, false)
	_tecla(KEY_TAB, true)
	await _quadros(2)
	_ver("Tab liga o bot", _jogo.bot_ligado and j.bot != null)
	_tecla(KEY_TAB, false)
	await _quadros(2)
	_tecla(KEY_2, true)
	await _quadros(4)
	_ver("2 liga o 2x, com passos do mesmo tamanho",
		_jogo.rapido and Engine.physics_ticks_per_second == 120 and is_equal_approx(_jogo.get_physics_process_delta_time(), 1.0 / 60.0))
	_tecla(KEY_2, false)
	_tecla(KEY_2, true)
	await _quadros(4)
	_ver("2 de novo volta ao normal", not _jogo.rapido and Engine.physics_ticks_per_second == 60 and Engine.time_scale == 1.0)
	_tecla(KEY_2, false)
	_tecla(KEY_2, true)
	await _quadros(4)
	_tecla(KEY_2, false)
	_tecla(KEY_TAB, true)
	await _quadros(2)
	_ver("Tab desliga o bot", not _jogo.bot_ligado and j.bot == null)
	_ver("quem joga nunca fica em 2x", not _jogo.rapido and Engine.time_scale == 1.0)
	_tecla(KEY_2, true)
	await _quadros(3)
	_ver("sem bots, a tecla 2 não faz nada", not _jogo.rapido)
	_tecla(KEY_2, false)
	_tecla(KEY_TAB, false)
	_tecla(KEY_R, true)
	await _quadros(4)
	_ver("R reinicia do zero", _jogo.pontos == 0 and _jogo.tempo_mundo < 0.2)
	_tecla(KEY_R, false)
	var mortes := [0]
	_jogo.partida_acabou.connect(func(_p: int) -> void: mortes[0] += 1)
	# Ao cair ele pode parar em outra plataforma abaixo, então espera mais.
	var inicial: Plataforma = j.apoio if is_instance_valid(j.apoio) else _jogo._atual
	var pousos := [0]
	j.pousou.connect(func(_p: Node2D) -> void: pousos[0] += 1)
	await _quadros(400)
	_ver("a plataforma inicial some", not is_instance_valid(inicial))
	for i in 60:
		if mortes[0] == 0:
			await _quadros(60)
	_ver("parado, ele acaba morrendo (pousos na queda: %d)" % pousos[0], mortes[0] >= 1)
	await _testar_duas_pessoas()
	await _testar_ritmo()
	await _testar_independencia()
	await _testar_bolha(j)
	await _testar_respiro()
	_testar_teto()
	await _testar_quatro_bots()
	await _testar_floresta(j)
	await _testar_modo_de_teste()
	_tecla(KEY_ESCAPE, true)
	await _quadros(2)
	_ver("Esc abre o menu", _jogo._menu.visible)
	print("TECLADO: %d falhas" % _falhas)
	quit(_falhas)


## WASD mexe só o vermelho, setinhas só o azul.
func _testar_duas_pessoas() -> void:
	_jogo.mundo_inicial = 0
	_jogo.comecar(false)
	await _quadros(10)
	var a: Jogador = _jogo.em_campo[0]
	var b: Jogador = _jogo.em_campo[1]
	_ver("nascem os dois no chão", a.ativo and b.ativo and a.estado.no_chao and b.estado.no_chao)
	for caso: Array in [[KEY_D, KEY_SPACE, a, b], [KEY_RIGHT, KEY_K, b, a]]:
		var x: float = caso[2].position.x
		var outro: Vector2 = caso[3].position
		_tecla(caso[0], true)
		await _quadros(8)
		_tecla(caso[0], false)
		_tecla(caso[1], true)
		await _quadros(4)
		_ver("anda e pula sozinho", caso[2].position.x > x + 10.0 and caso[2].estado.vel.y < 0.0 and caso[3].position.is_equal_approx(outro))
		_tecla(caso[1], false)
		await _quadros(40)


## O tempo corre desde que cada uma aparece, sem depender do jogador.
func _testar_ritmo() -> void:
	_jogo.mundo_inicial = 0
	_jogo.comecar(false)
	await _quadros(3)
	var a: Plataforma = _jogo._atual
	var b: Plataforma = _jogo._proxima
	var antes := b.restante()
	await _quadros(30)
	_ver("a próxima já perde tempo antes de alguém pisar", absf(antes - b.restante() - 0.5) < 0.02)
	_ver("o número grande mostra o tempo do mundo (%s)" % _jogo.get_node("Placar").text,
		_jogo.get_node("Placar").text == str(int(_jogo.tempo_mundo)))
	_ver("a atual some antes da próxima", a.restante() < b.restante())
	var resta := b.restante()
	_jogo._ao_pousar(b, _jogo.jogador)
	_ver("pisar não muda o tempo dela", is_equal_approx(b.restante(), resta) and _jogo._proxima == b)
	while is_instance_valid(a):
		await _quadros(1)
	await _quadros(2)
	_ver("sumiu uma, apareceu outra", _jogo._atual == b and _jogo._proxima != b and _jogo._proxima.ordem == 2)


func _testar_bolha(j: Jogador) -> void:
	var t: Bolha = _jogo.jogador.bolha
	_jogo.mundo_inicial = 0
	_jogo.comecar(false)
	await _quadros(5)
	var vidas := [_jogo._atual.restante(), _jogo._proxima.restante()]
	_tecla(KEY_A, true)
	var igual := true
	for i in 20:
		await _quadros(1)
		igual = igual and t.position.is_equal_approx(j.position)
	_tecla(KEY_A, false)
	_ver("a bolha fica em volta do jogador", igual)
	await _soltar_no_canto(j)
	_ver("a primeira queda estoura a bolha e joga para cima", j.ativo and j.estado.vel.y < -1000.0 and j.estado.dash_disponivel)
	_ver("depois disso recarrega por 1 minuto", not t.pronta() and absf(t._falta - 60.0) < 0.2)
	await _quadros(20)
	_tecla(KEY_SPACE, true)
	await _quadros(2)
	_ver("o estouro devolve o pulo: dá para pular no ar", j.estado.vel.y > -730.0 and j.estado.vel.y < -600.0)
	_tecla(KEY_SPACE, false)
	await _quadros(3)
	var antes_do_segundo := j.estado.vel.y
	_tecla(KEY_SPACE, true)
	await _quadros(2)
	_ver("só um pulo no ar", j.estado.vel.y > antes_do_segundo)
	_tecla(KEY_SPACE, false)
	_ver("e não muda o tempo das plataformas", is_equal_approx(vidas[1] - vidas[0], _jogo._proxima.restante() - _jogo._atual.restante()))
	t._falta = 0.05
	await _quadros(5)
	_ver("recarregado, salva de novo", t.pronta())
	await _soltar_no_canto(j)
	_ver("segunda queda salva", j.ativo and j.estado.vel.y < -1000.0)
	await _soltar_no_canto(j)
	await _quadros(20)
	_ver("sem recarga, a queda mata", not j.ativo)


## Põe o jogador caindo no canto da tela, longe das plataformas.
func _soltar_no_canto(j: Jogador) -> void:
	j.estado = Movimento.Estado.new()
	j.estado.pos = Vector2(20, 660)
	j.estado.vel.y = 300.0
	j.position = j.estado.pos
	await _quadros(6)


## Quatro bots, cada um com a sua cor, e a partida só acaba no último.
func _testar_quatro_bots() -> void:
	_jogo.mundo_inicial = 1
	_jogo.comecar(true)
	await _quadros(5)
	var times: Array = _jogo.em_campo
	var cores := {}
	for j: Jogador in times:
		cores[j.cor] = true
	_ver("quatro bots em campo, com quatro cores", times.size() == 4 and cores.size() == 4)
	_ver("os quatro começam na plataforma", times.all(func(j: Jogador) -> bool: return j.ativo and j.estado.no_chao))
	var acabou := [0]
	var ao_acabar := func(_p: int) -> void: acabou[0] += 1
	_jogo.partida_acabou.connect(ao_acabar)
	for i in 4:
		times[i].bolha._falta = 60.0
		times[i]._cipo = null
		times[i]._barril = null
		times[i].estado.vel.y = 0.0
		times[i].position = Vector2(20, 800)
		times[i].estado.pos = times[i].position
		await _quadros(2)
		_ver("morto o bot %d, a partida %s" % [i + 1, "acaba" if i == 3 else "continua"],
			not times[i].ativo and acabou[0] == int(i == 3) and _jogo._em_jogo == (i < 3))
	_jogo.partida_acabou.disconnect(ao_acabar)
	_jogo.comecar(false)
	await _quadros(3)
	_ver("sem bots, jogam as duas pessoas", _jogo.em_campo.size() == 2 and times[1].ativo and not _jogo.jogadores[2].ativo and not _jogo.jogadores[2].visible)


## A curva pedida por Leandro: 10 no começo, 25 aos 20 s e o teto, 60, aos 70 s.
func _testar_teto() -> void:
	var antes: float = _jogo.tempo_mundo
	var valores := []
	for t: float in [0.0, 10.0, 20.0, 45.0, 70.0, 120.0, 1000.0]:
		_jogo.tempo_mundo = t
		valores.append(_jogo._dificuldade())
	_ver("dificuldade por segundo %s" % [valores], valores == [10.0, 17.5, 25.0, 42.5, 60.0, 60.0, 60.0])
	_jogo.tempo_mundo = 20.0
	_jogo._atualizar_textos()
	_ver("a dificuldade aparece na tela", _jogo._placar_dificuldade.text == "Dificuldade: 25")
	_jogo.tempo_mundo = antes
	_ver("60 vale o que valia no teto", Dificuldade.valor("ritmo", 60.0) == Vector2(0.55, 0.9) and Dificuldade.valor("tronco", 60.0) == 250.0)
	_ver("chance de exigir dash: nada até 40, depois 20% subindo até 40% no 60",
		Dificuldade.chance_dash(40.0) == 0.0 and is_equal_approx(Dificuldade.chance_dash(41.0), 0.21) and is_equal_approx(Dificuldade.chance_dash(60.0), 0.4))
	_ver("barril só exige dash a partir de 60, com 40%", Dificuldade.chance_dash_barril(59.9) == 0.0 and is_equal_approx(Dificuldade.chance_dash_barril(60.0), 0.4))
	_ver("entre dois níveis vale o meio-termo", is_equal_approx(Dificuldade.valor("tronco", 30.0), 170.0) and Dificuldade.valor("alcance", 100.0) == 1.0)


## Na troca de mundo só fica a do centro, por 5 segundos.
func _testar_respiro() -> void:
	_jogo.mundo_inicial = 0
	_jogo.comecar(false)
	_jogo.jogadores[1].ativo = false
	_jogo.jogador.ativo = false # Só o relógio das plataformas importa aqui.
	_jogo.jogador.position = Vector2(-500, 0)
	_jogo.tempo_mundo = _jogo.DURACAO_MUNDO
	for i in 1800:
		if _jogo.mundo == 1:
			break
		await _quadros(1)
	var centro: Plataforma = _jogo._atual
	_ver("o mundo troca com a do centro na tela", _jogo.mundo == 1 and centro.position == Vector2(640, 400))
	_ver("o nome do mundo aparece no alto", _jogo.get_node("Interface/Aviso").text == "World 2 - Forest")
	var quadros := 0
	while _jogo._proxima == centro and quadros < 1200:
		await _quadros(1)
		quadros += 1
	_ver("respiro de 5 segundos (%.1f)" % (quadros / 60.0), absf(quadros / 60.0 - 5.0) < 0.1)
	_ver("depois a do centro ainda dura (%.1f s) e a dificuldade recomeça" % centro.restante(),
		centro.restante() > 1.2 and _jogo.tempo_mundo < 0.1)


## Com a mesma semente, um bot jogando e ninguém jogando veem as mesmas
## plataformas, nos mesmos quadros.
func _testar_independencia() -> void:
	for mundo in 2:
		var com_bot := await _sequencia(mundo, true)
		var parado := await _sequencia(mundo, false)
		_ver("World %d: o jogador não influencia as plataformas (%d comparadas)" % [mundo + 1, parado.size()],
			parado.size() >= 6 and com_bot == parado)


func _sequencia(mundo: int, com_bot: bool) -> Array[String]:
	_jogo.mundo_inicial = mundo
	_jogo._sorteio.seed = 7
	_jogo.comecar(com_bot)
	var lista: Array[String] = []
	var vista: Node2D = null
	for i in 1000:
		if not com_bot: # Parado no alto: não joga e também não morre.
			_jogo.jogadores[1].ativo = false
			_jogo.jogador.ativo = false
			_jogo.jogador.position = Vector2(-500, 0)
		elif _jogo.jogador.position.y > 700.0:
			_jogo.jogador.position.y = 0.0
			_jogo.jogador.estado.pos.y = 0.0
		await physics_frame
		if _jogo._proxima != vista:
			vista = _jogo._proxima
			lista.append("%d %s %.3f" % [i, vista.position, vista.vida])
	return lista


func _congelar() -> void:
	_jogo._atual.durar(5.0)
	_jogo._proxima.durar(6.0)


func _existem() -> int:
	return (_jogo.plataformas.get_children() + _jogo._objetos.get_children()).filter(
		func(p: Node2D) -> bool: return not p.saindo and not p.is_queued_for_deletion()).size()


## Começa uma partida na floresta com esta entidade como próxima.
func _com_entidade(criar: String) -> Entidade:
	_jogo.mundo_inicial = 1
	_jogo.comecar(false)
	await _quadros(5)
	while true:
		_jogo._proxima.free()
		if _jogo.call(criar):
			break
		_jogo._proxima = Node2D.new()
	_congelar()
	return _jogo._proxima


func _testar_floresta(j: Jogador) -> void:
	var barril: Barril = await _com_entidade("_criar_barril")
	_ver("a entidade ocupa o lugar da próxima", _existem() == 2 and barril.ordem == 1)
	j.position = barril.position
	j.estado.pos = j.position
	await _quadros(90)
	_ver("sem apertar nada, continua no barril", j.escondido() and _existem() == 2)
	_ver("usar a entidade vale um ponto", _jogo.pontos == 1)
	_jogo._atual.durar(0.0)
	await _quadros(4)
	var destino: Plataforma = _jogo._proxima
	_ver("sumiu a atual, nasce a de destino", _jogo._atual == barril and barril.plataforma == destino and _existem() == 2)
	await _quadros(60)
	_ver("com a de destino na tela, ainda espera o Espaço", j.escondido())
	_tecla(KEY_SPACE, true)
	await _quadros(3)
	_tecla(KEY_SPACE, false)
	_ver("Espaço dispara, com a força de sempre", not j.escondido() and j.estado.lancado and j.estado.vel.distance_to(Barril.lancamento(Vector2.ZERO, barril.angulo).vel) < 120.0)
	var vx := j.estado.vel.x
	var vy := j.estado.vel.y
	await _quadros(10)
	_ver("no voo, a gravidade puxa e o embalo continua", is_equal_approx(j.estado.vel.x, vx) and absf(j.estado.vel.y - vy - 300.0) < 5.0)
	var contra := KEY_A if vx > 0.0 else KEY_D
	_tecla(contra, true)
	await _quadros(7)
	_tecla(contra, false)
	var tirou := (absf(vx) - absf(j.estado.vel.x)) / (Movimento.ACELERACAO_AR * 7.0 / 60.0)
	_ver("enquanto a força age, as setas valem 10%% (%.2f)" % tirou, j.estado.forca_barril > 0.0 and tirou > 0.07 and tirou < 0.13)
	while j.estado.forca_barril > 0.0 and j.ativo:
		await _quadros(1)
	vx = j.estado.vel.x
	_tecla(contra, true)
	await _quadros(4)
	_tecla(contra, false)
	_ver("acabou a força, o controle volta ao normal", absf(vx) - absf(j.estado.vel.x) > 90.0 and not j.estado.lancado)
	barril = await _com_entidade("_criar_barril")
	j.estado.dash_disponivel = false
	j.position = barril.position
	j.estado.pos = j.position
	await _quadros(5)
	_tecla(KEY_SPACE, true)
	await _quadros(6)
	_tecla(KEY_SPACE, false)
	_ver("o barril devolve o dash", j.estado.forca_barril > 0.0 and j.estado.dash_disponivel)
	_tecla(KEY_SHIFT, true)
	await _quadros(3)
	_tecla(KEY_SHIFT, false)
	_ver("o dash quebra a força do barril", j.estado.forca_barril == 0.0 and not j.estado.lancado and not j.estado.dash_disponivel)
	barril = await _com_entidade("_criar_barril")
	_ver("a vez dele acaba antes: fica 30%% a mais (%.2f)" % barril.sobrevida, barril.sobrevida > 0.2)
	barril.durar(barril.sobrevida + 0.05)
	_jogo._atual.durar(0.0)
	await _quadros(12)
	_ver("a seguinte nasce com o barril ainda na tela: três coisas", not barril.saindo and _existem() == 3)
	barril = await _com_entidade("_criar_barril")
	j.position = barril.position
	j.estado.pos = j.position
	await _quadros(5)
	barril.durar(0.0)
	var altura := j.position.y
	await _quadros(12)
	_ver("se o barril some com ele dentro, ele cai", not j.no_barril() and j._corpo.visible and j.position.y > altura + 10.0 and j.estado.dash_disponivel)
	barril = await _com_entidade("_criar_barril")
	_ver("barril comum não é azul", not barril.exige_dash and barril.get_node("Corpo").color.b < 0.5)
	_jogo.dificuldade_fixa = 60.0
	for i in 60:
		barril = await _com_entidade("_criar_barril")
		if barril.exige_dash:
			break
	_ver("barril que exige dash é azul", barril.exige_dash and barril.get_node("Corpo").color.b > 0.9)
	_jogo.dificuldade_fixa = -1.0
	await _testar_forca_do_barril()
	var cipo: Cipo = await _com_entidade("_criar_cipo")
	j.position = cipo.ponta()
	j.estado.pos = j.position
	await _quadros(20)
	_ver("encostar no cipó segura", j.no_cipo())
	_ver("fica na ponta do cipó", j.no_cipo() and j.position.distance_to(cipo.ponta()) < 25.0)
	_tecla(KEY_SPACE, true)
	await _quadros(3)
	_ver("Espaço solta com um pulo", not j.no_cipo() and j.estado.vel.y < -400.0)
	_tecla(KEY_SPACE, false)
	cipo = await _com_entidade("_criar_cipo")
	j.position = cipo.ponta()
	j.estado.pos = j.position
	await _quadros(5)
	cipo.durar(0.0)
	await _quadros(4)
	_ver("quando o cipó some, ele solta", not j.no_cipo() and j.ativo)
	await _testar_nascimento_do_cipo()
	await _testar_embalo_do_cipo(j)
	await _testar_escalada(j)
	var agua: Cachoeira = await _com_entidade("_criar_cachoeira")
	var t: Tronco = agua.troncos[0]
	while t.topo() < 150.0:
		_congelar()
		await _quadros(1)
	j.estado = Movimento.Estado.new()
	j.estado.pos = Vector2(t.position.x, t.topo() - 40.0)
	j.position = j.estado.pos
	await _quadros(20)
	_ver("pousa no tronco", j.tronco == t and j.estado.no_chao)
	var y := j.position.y
	await _quadros(30)
	_ver("o tronco leva para baixo", j.tronco == t and j.position.y > y + 40.0)
	_tecla(KEY_D, true)
	await _quadros(5)
	_tecla(KEY_D, false)
	_ver("dá para andar no tronco", j.tronco == t and j.position.x > t.position.x + 5.0)
	_tecla(KEY_SPACE, true)
	await _quadros(3)
	_ver("Espaço pula do tronco", j.tronco == null and j.estado.vel.y < -400.0)
	_tecla(KEY_SPACE, false)


## Nasce parado no canto do lado da atual e acelera durante a primeira ida e volta.
func _testar_nascimento_do_cipo() -> void:
	var cipo: Cipo = await _com_entidade("_criar_cipo")
	var lado_da_atual := signf(_jogo._atual.position.x - cipo.position.x)
	var x := cipo.ponta(-cipo.idade).x - cipo.position.x
	_ver("nasce no canto do lado da plataforma atual, parado", signf(x) == lado_da_atual
		and absf(absf(x) - sin(cipo.amplitude) * cipo.comprimento) < 1.0 and cipo.velocidade(-cipo.idade - 0.005).length() < 1.0)
	var ida := cipo.primeira_ida()
	_ver("a primeira ida leva %.2f s e chega ao outro lado" % ida, ida < 1.15
		and signf(cipo.ponta(ida - cipo.idade).x - cipo.position.x) == -lado_da_atual
		and cipo.velocidade(ida - cipo.idade).length() < 20.0)


## Segura onde encostar, não vira no balanço e leva a velocidade daquele ponto.
func _testar_embalo_do_cipo(j: Jogador) -> void:
	var levados := []
	for altura: float in [0.4, 0.75, 1.0]:
		var cipo: Cipo = await _com_entidade("_criar_cipo")
		cipo.idade = cipo.primeira_ida() + 0.01 # Depois da primeira ida.
		cipo.durar(20.0)
		# No meio do balanço, onde ele está mais rápido.
		while absf(cipo.velocidade().x) < absf(cipo.velocidade(0.1).x) or absf(cipo.velocidade().x) < 150.0:
			_congelar()
			cipo.durar(20.0)
			await _quadros(1)
		j.estado.olhando = -1.0
		j.position = cipo.ponto(altura)
		j.estado.pos = j.position
		await _quadros(12)
		var onde := cipo.position.distance_to(j.position) / cipo.comprimento
		_ver("segura no lugar em que encostou (%.2f, pedido %.2f)" % [onde, altura], j.no_cipo() and absf(onde - altura) < 0.06)
		var virou := false
		for i in int(cipo.periodo * 60.0):
			await _quadros(1)
			virou = virou or j.estado.olhando != -1.0
		_ver("vai e volta sem trocar o lado para que olha", j.no_cipo() and not virou)
		while cipo.velocidade().x * cipo.lado < 0.0 or absf(cipo.velocidade().x) < absf(cipo.velocidade(0.05).x):
			await _quadros(1)
		_tecla(KEY_SPACE, true)
		await _quadros(2)
		var saiu := j.estado.vel.x
		await _quadros(40)
		_ver("sem apertar setas, o impulso acaba em menos de 0,6 s (%.0f, depois %.0f)" % [saiu, j.estado.vel.x],
			absf(saiu) > 50.0 and absf(j.estado.vel.x) < 1.0)
		levados.append(absf(saiu) / (cipo.amplitude * TAU / cipo.periodo * cipo.comprimento))
		var tecla := KEY_D if saiu > 0.0 else KEY_A
		_tecla(tecla, true)
		await _quadros(12)
		_ver("a seta a favor muda pouco (%.0f)" % j.estado.vel.x, absf(j.estado.vel.x) <= maxf(Movimento.VELOCIDADE, absf(saiu) * 1.1) + 1.0 and (absf(j.estado.vel.x) >= 300.0 or j.position.x < 20.0 or j.position.x > 1260.0 or j.estado.no_chao or j.position.y > 640.0))
		_tecla(tecla, false)
		var contra := KEY_A if saiu > 0.0 else KEY_D
		_tecla(contra, true)
		await _quadros(2)
		var freando := j.estado.vel.x
		_tecla(contra, false)
		await _quadros(8)
		_ver("soltando a freada, não volta a acelerar (%.0f, depois %.0f)" % [freando, j.estado.vel.x], absf(j.estado.vel.x) <= absf(freando) + 1.0)
		_tecla(contra, true)
		await _quadros(50)
		_ver("a seta contra freia e volta (%.0f)" % j.estado.vel.x,
			j.no_cipo() or (j.estado.embalo == 0.0 and (is_equal_approx(j.estado.vel.x, -signf(saiu) * Movimento.VELOCIDADE) or j.position.x < 20.0 or j.position.x > 1260.0 or j.estado.no_chao or j.position.y > 600.0))) # Ou o cipó de novo, parede, pouso ou bolha.
		_tecla(contra, false)
		_tecla(KEY_SPACE, false)
	_ver("quanto mais perto da ponta, mais leva %s" % [levados], levados[0] < levados[1] and levados[1] < levados[2])


## Tecla T: só o objeto escolhido nasce, e o mundo não acaba.
func _testar_modo_de_teste() -> void:
	_jogo.mundo_inicial = 0
	_jogo.comecar(false)
	await _quadros(3)
	for nome: String in ["cipo", "barril", "cachoeira"]:
		_tecla(KEY_T, true)
		await _quadros(2)
		_tecla(KEY_T, false)
		_jogo.jogadores[1].ativo = false
		_jogo.jogador.ativo = false
		_jogo.tempo_mundo = 500.0
		var vistos := {}
		for i in 1500:
			_jogo.jogador.position = Vector2(-500, 0)
			await _quadros(1)
			for o: Node in _jogo._objetos.get_children():
				vistos[o.get_instance_id()] = o
				if not (o is Cipo if nome == "cipo" else o is Barril if nome == "barril" else o is Cachoeira):
					vistos["outro"] = true
		_ver("teste de %s: %d nasceram, nenhum outro, e o mundo não acaba" % [nome, vistos.size()],
			_jogo.objeto_teste == nome and _jogo.mundo == 1 and vistos.size() >= 3 and not vistos.has("outro"))
	_tecla(KEY_T, true)
	await _quadros(2)
	_tecla(KEY_T, false)
	_ver("T de novo desliga", _jogo.objeto_teste == "" and _jogo.mundo == 0)


## Cima e baixo andam pelo cipó, sem passar das pontas nem virar o personagem.
func _testar_escalada(j: Jogador) -> void:
	var cipo: Cipo = await _com_entidade("_criar_cipo")
	cipo.durar(20.0)
	j.estado.olhando = -1.0
	j.position = cipo.ponto(0.6)
	j.estado.pos = j.position
	await _quadros(8)
	var antes := j.altura_cipo
	_tecla(KEY_W, true)
	await _quadros(30)
	_tecla(KEY_W, false)
	var subiu := (antes - j.altura_cipo) * cipo.comprimento
	_ver("cima sobe no cipó (%.0f px em meio segundo)" % subiu, j.no_cipo() and absf(subiu - 40.0) < 6.0 and j.position.distance_to(cipo.ponto(j.altura_cipo)) < 12.0)
	var alto := j.altura_cipo
	_tecla(KEY_S, true)
	await _quadros(30)
	var desceu := (j.altura_cipo - alto) * cipo.comprimento
	_ver("baixo desce mais rápido que sobe (%.0f px em meio segundo)" % desceu, absf(desceu - 65.0) < 6.0)
	for i in 400:
		_congelar()
		cipo.durar(20.0)
		await _quadros(1)
	_tecla(KEY_S, false)
	_ver("baixo desce e para na ponta", j.no_cipo() and j.altura_cipo == 1.0 and j.estado.olhando == -1.0)
	_tecla(KEY_W, true)
	for i in 500:
		_congelar()
		cipo.durar(20.0)
		await _quadros(1)
	_tecla(KEY_W, false)
	_ver("subindo, para antes de sair da tela", j.no_cipo() and is_equal_approx(j.altura_cipo, Cipo.ALTURA_MAXIMA_DE_SUBIDA) and j.position.y > 0.0)


## O mesmo barril joga todos igual: cada bot entra de um jeito, em uma hora e
## com uma dificuldade diferente.
func _testar_forca_do_barril() -> void:
	var saidas := {}
	var mexeu := 0
	for rodada in 3:
		_jogo.dificuldade_fixa = [10.0, 40.0, 60.0][rodada]
		await _com_entidade("_criar_barril")
		_jogo.comecar(true)
		await _quadros(2)
		_jogo._proxima.free()
		while not _jogo._criar_barril():
			_jogo._proxima = Node2D.new()
		var b: Barril = _jogo._proxima
		b.configurar(Vector2(500, 450), -0.8)
		_jogo._atual.durar(0.0)
		b.durar(8.0)
		var vistos := {}
		for i in 90:
			await _quadros(1)
			for k in 4:
				var j: Jogador = _jogo.em_campo[k]
				if vistos.has(k):
					if j.estado.forca_barril > 0.0 and (not is_equal_approx(j.estado.vel.x, vistos[k])):
						mexeu += 1
					continue
				if i == k * 9 + rodada:
					j.sem_barril = 0.0
					j.estado.vel = Vector2(300 - 200 * k, 150 * k)
					j.entrar_no_barril(b)
				elif i > k * 9 + rodada and j.estado.lancado:
					vistos[k] = j.estado.vel.x
					saidas["%s %s" % [j.estado.pos, j.estado.vel]] = saidas.get("%s %s" % [j.estado.pos, j.estado.vel], 0) + 1
	_jogo.dificuldade_fixa = -1.0
	_ver("os bots não se mexem enquanto a força age", mexeu == 0)
	_ver("os quatro bots, em 3 dificuldades, saem do barril com a mesma força %s" % saidas, saidas.size() == 1 and saidas.values()[0] == 12)


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame


func _tecla(codigo: Key, apertada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.keycode = codigo
	e.pressed = apertada
	Input.parse_input_event(e)


func _ver(nome: String, ok: bool) -> void:
	print("ok    " if ok else "FALHA ", nome)
	if not ok:
		_falhas += 1
