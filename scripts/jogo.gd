extends Node2D
## Partida: passa pelos mundos, cria plataformas, conta pontos e reinicia ao cair.

signal partida_acabou(pontos: int)
signal mundo_completo

const CENA_PLATAFORMA := preload("res://cenas/plataforma.tscn")
const CENA_BARRIL := preload("res://cenas/barril.tscn")
const CENA_CIPO := preload("res://cenas/cipo.tscn")
const CENA_CACHOEIRA := preload("res://cenas/cachoeira.tscn")
const CachoeiraAlt := preload("res://scripts/cachoeira_alt.gd")
const CACHOEIRA_ALT := true ## Em teste, no lugar da original. false volta à original.
const CENA_BOLHA := preload("res://cenas/bolha.tscn")
const Floco := preload("res://scripts/floco.gd")
## Segundos entre um floco de neve e outro: x na dificuldade 0, y na 100.
const INTERVALO_DOS_FLOCOS := Vector2(3.5, 1.5)
const INTERVALO_DOS_FLOCOS_NO_TESTE := 0.8
const FLOCOS_LIGADOS := false ## Desligados a pedido; o código fica.
const CANTOS_DO_TRAMPOLIM: Array[float] = [70.0, 1210.0]
const AREA_BOLHA := Rect2(160, 400, 960, 180) ## Baixa o bastante para ter o que subir.
## Tipos de plataforma que entram no sorteio como um evento.
const PLATAFORMAS_ESPECIAIS: Array[String] = ["areia", "gelo_fino", "escorrega"]
const ARQUIVO_RECORDE := "user://recorde.cfg"
## Modo de teste de objeto (tecla T): todo objeto especial é o escolhido, um
## sim, um não com a plataforma de destino, e o mundo não acaba. "" = desligado.
const OBJETOS_DE_TESTE: Array[String] = ["", "cipo", "barril", "cachoeira", "areia", "aranha", "gelo_fino", "escorrega", "trampolim", "bolha", "anel"]
const NOMES_DE_TESTE := {"cipo": "cipó", "barril": "barril", "cachoeira": "cachoeira", "areia": "areia movediça", "aranha": "aranha", "gelo_fino": "gelo fino", "escorrega": "gelo que escorrega", "floco": "flocos de neve", "trampolim": "trampolim", "bolha": "bolha que sobe", "anel": "anel de dash"}
const CENTRO := Vector2(640, 400)
const AREA := Rect2(110, 270, 1060, 360) ## Onde o centro das plataformas pode ficar.

# A dificuldade, de 0 a 100, está em scripts/dificuldade.gd.
const DURACAO_MUNDO := 120.0 ## Segundos até a última plataforma poder surgir.
const VIDA_INICIAL := 2.0
const RESPIRO := 5.0 ## Na troca de mundo, só a plataforma do centro e nada some.

# Barril: ele fica ao alcance do pulo e dispara sempre com a mesma força. A
# próxima plataforma nasce perto de onde esse disparo cai; o jogador corrige.
const AREA_BARRIL := Rect2(90, 190, 1100, 400)
const AREA_ALVO_BARRIL := Rect2(110, 190, 1060, 440)
const ANGULO_BARRIL := Vector2(30, 60) ## Graus. Nesta faixa as distâncias ficam parecidas.
const DASH_NO_FIM_DA_FORCA: Array[float] = [0.05, 0.15] ## Precisa dar certo em todos.
const ACIMA_DO_VOO := Vector2(5, 85) ## Quanto a plataforma do azul passa do topo do voo.
const MAXIMO_DE_VOOS := 40 ## Simulados por sorteio.
const SOBREVIDA_BARRIL := 0.3 ## Ele dura 30% a mais que as outras coisas.

# Cipó: preso no alto, balança entre a plataforma atual e a próxima.
const ALTURA_ANCORA := -20.0
const MEIO_BALANCO := Vector2(120, 200) ## Quanto a ponta anda para cada lado.
const CIPO_FORA_DA_TELA := 60.0 ## Quanto a ponta do balanço pode passar da borda.
## Quanto o balanço pode fugir do ritmo natural: nas primeiras tentativas e no fim.
const RITMO_DO_CIPO := Vector2(0.08, 0.25)
const DASH_AO_CIPO: Array[float] = [-1.0, 0.2, 0.4] ## Pulos simulados; -1 = sem dash.
const MAXIMO_DE_PULOS_AO_CIPO := 8 ## Cipós testados com pulos por sorteio.
const ESFORCO_MAXIMO_CIPO := 0.85 ## Ele se mexe: precisa de mais folga.
## Quanto do embalo a plataforma seguinte cobra (x = começo, y = alcance máximo).
const APROVEITA_EMBALO := Vector2(0.45, 0.8)
const SOLTURAS_MINIMAS := 3 ## Momentos (de 0,05 s) do balanço em que o salto dá certo.

# Cachoeira: passa entre as plataformas, e os troncos dela levam de uma até a
# outra. Descem mais rápido conforme a dificuldade.
const DESCIDA_GARANTIDA := 0.95 ## Segundos descendo em que a próxima segue ao alcance.
const FUNDO_DO_TRONCO := 690.0 ## Mais baixo, ele já está saindo da tela.
const TEMPO_NO_TRONCO := 0.5 ## Atravessar o tronco antes de pular.

# O cipó e o tronco passam na hora certa para quem sai da atual no fim dela,
# então sempre dá para pegar.
const MOMENTO_FINAL := Vector2(0.1, 0.3)


## Com uma aranha na tela, a chance de o próximo passo ser outra aranha.
## Verticalidade: o mínimo de diferença de altura que o sorteio procura, e a
## partir de onde (y na tela) o próximo passo tem que subir.
const DEGRAU := 70.0
const ALTURA_BAIXA := 470.0
const CHANCE_DE_OUTRA_ARANHA := 0.7
## Os eventos que podem vir logo depois de um cipó ou de uma cachoeira: os que
## cabem no lugar onde a plataforma nasceria, já conferido como alcançável.
const SEGUEM_OUTRO_EVENTO: Array[String] = ["barril", "aranha"]
## A aranha age como plataforma: da cabeça dela saem também cipó e cachoeira.
const SEGUEM_A_ARANHA: Array[String] = ["barril", "cipo", "cachoeira"]
## Distância mínima entre os centros: ou tanto para o lado, ou tanto na altura.
const ESPACO_LIVRE := Vector2(200, 100)
const ESPERA_DO_OBJETIVO_DA_ARANHA := 1.0 ## Segundos depois da aranha.

# Plataformas que exigem dash (a chance delas está em dificuldade.gd).
const DASH_ECONOMIZA := 0.1 ## Dão pelo menos isto a menos que o tempo do pulo.
const FOLGA_COM_DASH := Vector2(0.05, 0.3) ## Mínima e máxima para quem usa o dash.

const PAUSA_MORTE := 0.9
const PASSOS_POR_SEGUNDO := 60

# Modo de teste: vários bots jogam juntos, cada um com a sua cor.
const CENA_JOGADOR := preload("res://cenas/jogador.tscn")
const NOMES := ["Vermelho", "Azul", "Amarelo", "Roxo"]
const CORES: Array[Color] = [Color(1, 0.36, 0.26), Color(0.3, 0.55, 1), Color(1, 0.85, 0.25), Color(0.8, 0.45, 1)]
const DISTANCIA_ENTRE_BOTS := 22.0

# Duas pessoas no mesmo teclado. As teclas estão no Mapa de Entrada do projeto:
# as da segunda são as ações com final "_2".
const PESSOAS := 2
const NOMES_DE_PESSOA := ["Player 1", "Player 2"]

# Modos do menu. Aventura: as pessoas e um bot tentam passar os mundos juntos,
# quem cai volta na troca de mundo. Versus: quem cair primeiro perde.
const PONTOS_POR_SEGUNDO := 10.0 ## Aventura, por segundo vivo, antes do multiplicador.
const PAUSA_FIM := 3.0 ## Para ler o resultado da aventura ou do versus.
## Final das ações de cada pessoa, na ordem das vagas.
const TECLAS: Array[String] = ["", "_2", "_3", "_4"]
const Selecao := preload("res://scripts/selecao.gd")

var pontos := 0 ## Com vários bots, os do melhor deles.
var dificuldade_fixa := -1.0 ## Os testes prendem a dificuldade em um valor.
var _placar_dificuldade := Label.new()
var rapido := false ## Tecla 2: os bots jogam em 2x.
var quantos_bots := 2 ## Dois por enquanto. Os testes dos quatro pedem 4.
var bolha_ligada := true
var jogadores: Array[Jogador] = [] ## Os primeiros são também os das pessoas.
var em_campo: Array[Jogador] = [] ## Os que jogam esta partida.
var _placares: Array[Label] = []
var tempo_mundo := 0.0
var mundo := 0 ## Posição em Mundos.LISTA.
var mundo_inicial := 0
var mundos_completos := 0
var modo := "" ## "" é o normal (ou os bots), "aventura" ou "versus".
var _soma_aventura: Array[float] = [] ## Os pontos de cada um, com as frações.
var selecao := Selecao.new() ## Quem joga em cada modo.
var objeto_teste := ""
var _flocos := Node2D.new()
var _ate_o_floco := 0.0
var _aviso_teste := Label.new()
var _previsor := Bot.new() ## Só simula pulos para o sorteio; não é de ninguém.
var _pulos_ao_cipo: Array[Bot.Plano] = []
var recorde := 0
var salvar_recorde := true ## Os testes desligam.
var bot_ligado := false
var bot_partidas := 0
var bot_melhor := 0
var bot_soma := 0
var _em_jogo := false
var _atual: Node2D = null ## Plataforma ou Entidade. São só duas por vez.
var _proxima: Node2D = null
var _apresentados: Array[String] = [] ## Objetos que já apareceram neste mundo.
var _ultimo_evento := "" ## O último que saiu: não vem de novo em seguida.
var _numero_partida := 0
var _tempo_total := 0.0 ## Da partida inteira, com os respiros.
var _respiro := 0.0 ## Quanto falta do respiro entre mundos.
var _tween_aviso: Tween
var _sorteio := RandomNumberGenerator.new() ## Só das plataformas: ninguém mais usa.

@onready var jogador: Jogador = $Jogador
@onready var bot: Bot = $Bot
@onready var plataformas: Node2D = $Plataformas
@onready var _objetos: Node2D = $Objetos
@onready var _menu: Control = $Interface/Menu


func _ready() -> void:
	_sorteio.seed = randi()
	_mostrar_teclas()
	add_child(_previsor)
	_flocos.z_index = 7
	add_child(_flocos)
	# Poucos pulos, os que mais pegam: testar todos travaria o jogo.
	_pulos_ao_cipo = _previsor._variantes_chao.filter(func(p: Bot.Plano) -> bool:
		return p.saida in [Bot.Saida.PULAR_JA, Bot.Saida.PULAR_DA_BORDA] and p.tempo_dash in DASH_AO_CIPO)
	for i in NOMES.size():
		_preparar_jogador(i)
	$Interface/Menu/Assistir.pressed.connect(comecar.bind(true))
	$Interface/Menu/Assistir.text = "Assistir aos %d bots" % quantos_bots
	var teste_skins := preload("res://scripts/teste_skins.gd").new()
	teste_skins.jogo = self
	add_child(teste_skins)
	_placar_dificuldade.position = Vector2(290, 6)
	_placar_dificuldade.size.x = 400.0
	_placar_dificuldade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placar_dificuldade.add_theme_font_size_override("font_size", 24)
	$Interface.add_child(_placar_dificuldade)
	$Interface.move_child(_placar_dificuldade, 0) # Atrás do menu.
	_mostrar_mundo_inicial()
	_montar_menu()
	_aviso_teste.position = Vector2(440, 684) # Embaixo: o alto já tem o tempo e o nome do mundo.
	_aviso_teste.size.x = 400.0
	_aviso_teste.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_teste.add_theme_font_size_override("font_size", 20)
	_aviso_teste.add_theme_color_override("font_color", Color(1, 0.85, 0.25))
	$Interface.add_child(_aviso_teste) # Na frente do menu, para aparecer nele.
	_mostrar_teste()
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO_RECORDE) == OK:
		recorde = arquivo.get_value("world_1", "recorde", 0)
	_abrir_menu()


## Aventura e Versus abrem a tela de quem joga; o mundo inicial se escolhe com
## as setas.
func _montar_menu() -> void:
	for dados: Array in [["Aventura", "aventura", 340.0], ["Versus", "versus", 406.0]]:
		var botao := Button.new()
		botao.name = dados[0]
		botao.text = dados[0]
		botao.position = Vector2(480, dados[2])
		botao.size = Vector2(320, 54)
		botao.add_theme_font_size_override("font_size", 26)
		_menu.add_child(botao)
		botao.pressed.connect(selecao.abrir.bind(dados[1]))
	var assistir: Button = $Interface/Menu/Assistir
	assistir.position = Vector2(480, 472)
	assistir.size = Vector2(320, 54)
	var nome: Button = $Interface/Menu/MundoInicial
	nome.position = Vector2(480, 542)
	nome.size = Vector2(320, 40)
	nome.disabled = true # Só mostra o nome.
	nome.focus_mode = Control.FOCUS_NONE
	nome.add_theme_color_override("font_disabled_color", Color.WHITE)
	for dados: Array in [["MundoAnterior", "<", 428.0, -1], ["MundoSeguinte", ">", 808.0, 1]]:
		var seta := Button.new()
		seta.name = dados[0]
		seta.text = dados[1]
		seta.position = Vector2(dados[2], 542)
		seta.size = Vector2(44, 40)
		seta.add_theme_font_size_override("font_size", 24)
		_menu.add_child(seta)
		seta.pressed.connect(_trocar_mundo_inicial.bind(dados[3]))
	$Interface/Menu/Teclas.position.y = 592.0
	selecao.jogo = self
	_menu.add_child(selecao) # Por cima do resto do menu.


func _trocar_mundo_inicial(passo: int) -> void:
	mundo_inicial = posmod(mundo_inicial + passo, Mundos.LISTA.size())
	_mostrar_mundo_inicial()


func comecar(com_bot: bool, novo_modo := "") -> void:
	modo = novo_modo
	_ultimo_evento = ""
	selecao.fechar()
	_menu.hide()
	_mostrar_teste()
	_usar_bot(com_bot)
	_nova_partida()


## Passa para o próximo objeto de teste (ou desliga) e recomeça a partida.
func _trocar_teste() -> void:
	objeto_teste = OBJETOS_DE_TESTE[(OBJETOS_DE_TESTE.find(objeto_teste) + 1) % OBJETOS_DE_TESTE.size()]
	_mostrar_teste()
	if not _menu.visible:
		_ultimo_evento = ""
		_nova_partida()


func _mostrar_teste() -> void:
	if objeto_teste != "":
		_aviso_teste.text = "TESTE: só %s (T troca)" % NOMES_DE_TESTE[objeto_teste]
	else:
		_aviso_teste.text = "T: modo de teste" if _menu.visible else ""


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_T:
		_trocar_teste()
		return
	if _menu.visible:
		return
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode in [KEY_2, KEY_KP_2]:
		_acelerar(bot_ligado and not rapido)
	elif evento.is_action_pressed("alternar_bot") and modo == "":
		comecar(not bot_ligado)
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("reiniciar"):
		_nova_partida()
	elif evento.is_action_pressed("menu"):
		_abrir_menu()


func _physics_process(delta: float) -> void:
	if not _em_jogo:
		return
	_tempo_total += delta
	if _respiro > 0.0:
		_respiro -= delta
		if _respiro <= 0.0:
			_criar_proxima()
	else:
		tempo_mundo += delta
		if modo == "aventura":
			_somar_pontos(delta)
	$Interface/Progresso.size.x = 1280.0 * minf(1.0, tempo_mundo / DURACAO_MUNDO)
	_atualizar_textos()
	_chao_da_bolha()
	# Quem dita o ritmo é o relógio: sumiu uma, já aparece outra.
	if not is_instance_valid(_atual) or _atual.saindo or _vez(_atual) <= 0.0:
		_avancar()
	# Toda aranha precisa ter para onde ir: o objetivo dela nasce logo depois
	# que ela desce, sem esperar a plataforma antiga sumir (que segue o tempo dela).
	var aranha := _proxima as Aranha if is_instance_valid(_proxima) else null
	if _respiro <= 0.0 and aranha and aranha.idade >= ESPERA_DO_OBJETIVO_DA_ARANHA and _unica_aranha():
		# A aranha não conta como passo: o objetivo toma o lugar dela no relógio,
		# e o próximo nasce, como sempre, quando a plataforma antiga sumir.
		_criar_destino(aranha)
	_adiantar_o_chao()
	_chao_da_cachoeira()
	_sumir_com_aneis_usados()
	_nevar(delta)
	for j in em_campo:
		if j.ativo:
			_usar_objetos(j)
			if j.position.y > 760.0:
				_morrer(j)

## Com outra aranha ainda na tela, o objetivo da nova espera a vez normal.
func _unica_aranha() -> bool:
	var quantas := 0
	for o in _objetos.get_children():
		if o is Aranha and not o.morta and not o.saindo:
			quantas += 1
	return quantas == 1


## O texto do menu sai do Mapa de Entrada, então acompanha quem trocar as teclas.
func _mostrar_teclas() -> void:
	var linhas: Array[String] = []
	for i in PESSOAS:
		var f := "_2" if i == 1 else ""
		var andar := ["cima", "esquerda", "baixo", "direita"].map(func(a: String) -> String: return _teclas_de(a + f))
		linhas.append("%s: %s anda, %s pula, %s dá dash" % [NOMES_DE_PESSOA[i], " ".join(andar), _teclas_de("pular" + f), _teclas_de("dash" + f)])
	linhas.append("Segure uma direção (inclusive para cima ou baixo) para mirar o dash")
	$Interface/Menu/Teclas.text = "\n".join(linhas)


func _teclas_de(acao: String, so_teclado := false) -> String:
	var nomes: Array[String] = []
	for evento in InputMap.action_get_events(acao):
		if evento is InputEventKey:
			var codigo: Key = evento.physical_keycode if evento.physical_keycode else evento.keycode
			nomes.append(OS.get_keycode_string(codigo))
		elif not so_teclado:
			nomes.append(evento.as_text())
	return " ou ".join(nomes)


## Cada jogador tem o próprio bot e a própria bolha.
func _preparar_jogador(i: int) -> void:
	var j: Jogador = jogador if i == 0 else CENA_JOGADOR.instantiate()
	var cerebro: Bot = bot if i == 0 else Bot.new()
	if i > 0:
		add_child(j)
		add_child(cerebro)
	j.hide()
	j.cor = CORES[i]
	j.teclas = "_2" if i == 1 else ""
	j.objetos = _objetos
	j.cerebro = cerebro
	j.pousou.connect(_ao_pousar.bind(j))
	cerebro.jogador = j
	cerebro.plataformas = plataformas
	cerebro.objetos = _objetos
	j.bolha = CENA_BOLHA.instantiate()
	j.bolha.jogador = j
	add_child(j.bolha)
	jogadores.append(j)
	var placar := Label.new()
	placar.position = Vector2(20, 96 + i * 24)
	placar.add_theme_font_size_override("font_size", 17)
	placar.add_theme_color_override("font_color", CORES[i])
	$Interface.add_child(placar)
	$Interface.move_child(placar, 0) # Atrás do menu.
	_placares.append(placar)


## O dobro de passos por segundo, cada um do mesmo tamanho de sempre: os bots
## jogam igual, só que mais rápido. Quando a pessoa joga, volta ao normal.
func _acelerar(ligar: bool) -> void:
	rapido = ligar
	var vezes := 2 if ligar else 1
	Engine.physics_ticks_per_second = PASSOS_POR_SEGUNDO * vezes
	Engine.time_scale = vezes
	_atualizar_textos()


func _usar_bot(ligar: bool) -> void:
	bot_ligado = ligar
	var vagas: Array = selecao.vagas[modo] if modo != "" else []
	em_campo = jogadores.slice(0, quantos_bots if ligar else (vagas.size() if modo != "" else PESSOAS))
	if not ligar:
		_acelerar(false)
	$Interface/Ajuda.text = ("2: velocidade 2x   " if ligar else "") \
		+ ("Tab: trocar entre vocês e os bots   " if modo == "" else "") + "T: testar objeto   R: reiniciar   Esc: menu"
	var pessoas := 0
	for i in jogadores.size():
		var j := jogadores[i]
		var vaga: Dictionary = vagas[i] if i < vagas.size() else {}
		var e_bot: bool = ligar or vaga.get("bot", false)
		j.bot = j.cerebro if e_bot else null
		if not e_bot:
			j.teclas = TECLAS[pessoas]
			pessoas += 1
		j.usa_skin_fixa = not vaga.is_empty()
		j.skin_fixa = vaga.get("skin", "")
		# Cada cor é só para acompanhar os bots. Os players são iguais.
		j.cor = CORES[i] if ligar else cor_da_vaga(i, e_bot)
		_placares[i].add_theme_color_override("font_color", j.cor)


## Pessoas são todas iguais; cada bot tem uma cor que não é a delas.
func cor_da_vaga(i: int, e_bot: bool) -> Color:
	return CORES[maxi(i, 1)] if e_bot else CORES[0]


## As teclas da pessoa de número "ordem", como estão no Mapa de Entrada.
func controles(ordem: int) -> String:
	var f := TECLAS[ordem]
	var andar := ["cima", "esquerda", "baixo", "direita"].map(func(a: String) -> String: return _teclas_de(a + f, true))
	var texto := "Anda: %s\nPula: %s\nDash: %s" % [" ".join(andar), _teclas_de("pular" + f, true), _teclas_de("dash" + f, true)]
	if ordem >= 2:
		texto += "\nou o controle %d" % (ordem - 1)
	return texto


func _abrir_menu() -> void:
	_numero_partida += 1
	_em_jogo = false
	for j in jogadores:
		j.ativo = false
		j.hide()
	_menu.show()
	_mostrar_teste()
	selecao.fechar()
	$Interface/Menu/Aventura.grab_focus()


func _nova_partida() -> void:
	_numero_partida += 1
	for p in plataformas.get_children():
		plataformas.remove_child(p)
		p.queue_free()
	for o in _objetos.get_children():
		_objetos.remove_child(o)
		o.queue_free()
	_limpar_flocos()
	pontos = 0
	_soma_aventura.resize(jogadores.size())
	_soma_aventura.fill(0.0)
	tempo_mundo = 0.0
	mundos_completos = 0
	_tempo_total = 0.0
	_respiro = 0.0
	mundo = _mundo_do_teste() if objeto_teste != "" else mundo_inicial
	_atual = _adicionar(CENTRO, VIDA_INICIAL, true)
	_atual.folga = VIDA_INICIAL
	_entrar_no_mundo()
	_criar_proxima()
	for j in jogadores:
		j.ativo = false
		j.hide()
	for i in em_campo.size():
		_nascer(i)
	_em_jogo = true
	_atualizar_textos()


## Põe o jogador de número i na plataforma do centro.
func _nascer(i: int) -> void:
	var j := em_campo[i]
	# Lado a lado na plataforma inicial; sozinho, fica no centro.
	j.cerebro.desvio = (i - (em_campo.size() - 1) / 2.0) * DISTANCIA_ENTRE_BOTS
	j.renascer(CENTRO + Vector2(j.cerebro.desvio, -Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO - 0.5))
	j.bolha.reiniciar()
	j.bolha.ligada = bolha_ligada
	var bots := em_campo.filter(func(outro: Jogador) -> bool: return outro.bot != null)
	j.cerebro.companheiros = maxi(0, bots.size() - 1)
	j.cerebro.vez = maxi(0, bots.find(j))
	j.cerebro.reiniciar()


## Aventura, na troca de mundo: quem caiu volta, com os pontos que já tinha.
func _reviver_mortos() -> void:
	for i in em_campo.size():
		var j := em_campo[i]
		if j.ativo:
			continue
		var guardados := j.pontos
		_nascer(i)
		j.pontos = guardados
		j.pisada = _atual.ordem


## Quanto a dificuldade atual multiplica: x1 no começo do mundo (20), x4 no teto (80).
func _multiplicador() -> float:
	return maxf(1.0, _dificuldade() / 20.0)


func _somar_pontos(delta: float) -> void:
	for i in em_campo.size():
		if em_campo[i].ativo:
			_soma_aventura[i] += PONTOS_POR_SEGUNDO * _multiplicador() * delta
			em_campo[i].pontos = int(_soma_aventura[i])
			pontos = maxi(pontos, em_campo[i].pontos)


func _nome_de(i: int) -> String:
	if bot_ligado:
		return NOMES[i]
	var e_bot := jogadores[i].bot != null
	var iguais := em_campo.filter(func(j: Jogador) -> bool: return (j.bot != null) == e_bot)
	var numero := iguais.find(jogadores[i]) + 1
	if e_bot:
		return "Bot" if iguais.size() == 1 else "Bot %d" % numero
	return "Player %d" % numero


## Versus: quem cai sai; o último de pé vence. Os últimos juntos é empate.
func _acabar_versus(caiu: Jogador) -> void:
	var de_pe := em_campo.filter(func(j: Jogador) -> bool: return j != caiu and j.ativo and j.position.y <= 760.0)
	if de_pe.size() > 1:
		_atualizar_textos()
		return
	_em_jogo = false
	var vencedor := "" if de_pe.is_empty() else _nome_de(em_campo.find(de_pe[0]))
	for outro in em_campo:
		if outro.position.y > 760.0:
			outro.hide()
		outro.ativo = false # O vencedor fica parado na tela.
	_atualizar_textos()
	_mostrar_aviso("%s venceu!" % vencedor if vencedor != "" else "Empate!", PAUSA_FIM - 0.5)
	partida_acabou.emit(pontos)
	_recomecar_em(PAUSA_FIM)


func _recomecar_em(segundos: float) -> void:
	var desta := _numero_partida
	await get_tree().create_timer(segundos).timeout
	# Se a pessoa já reiniciou ou voltou ao menu, não faz nada.
	if desta == _numero_partida:
		_nova_partida()


## A partida só acaba quando não sobra ninguém (no versus, na primeira queda).
func _morrer(j: Jogador) -> void:
	j.ativo = false
	j.hide()
	j.fim = "caiu aos %d s do %s" % [int(tempo_mundo), _dados().nome.get_slice(" -", 0)]
	_explodir(Vector2(j.position.x, 715), j.cor)
	if modo == "versus":
		_acabar_versus(j)
		return
	if em_campo.any(func(outro: Jogador) -> bool: return outro.ativo):
		return
	_em_jogo = false
	if bot_ligado:
		bot_partidas += 1
		bot_soma += pontos
		bot_melhor = maxi(bot_melhor, pontos)
	elif modo == "" and pontos > recorde and mundo_inicial == 0 and objeto_teste == "":
		recorde = pontos
		if salvar_recorde:
			var arquivo := ConfigFile.new()
			arquivo.set_value("world_1", "recorde", recorde)
			arquivo.save(ARQUIVO_RECORDE)
	_atualizar_textos()
	partida_acabou.emit(pontos)
	if modo == "aventura":
		var placar: Array[String] = []
		for i in em_campo.size():
			placar.append("%s: %d" % [_nome_de(i), em_campo[i].pontos])
		_mostrar_aviso("Fim!  " + "   ".join(placar), PAUSA_FIM - 0.5)
		_recomecar_em(PAUSA_FIM)
	else:
		_recomecar_em(PAUSA_MORTE)


## Nada aqui depende do jogador: só do relógio e das plataformas.
## Só existem duas, contando as entidades. Quando a mais velha some, a outra passa a ser
## a atual e nasce uma nova próxima, tenha o jogador pisado nela ou não.
func _avancar() -> void:
	_atual = _proxima
	if _atual is BolhaElevador and not is_instance_valid(_atual.plataforma):
		return # O chão depois da bolha só nasce com ela quase lá em cima.
	if _atual is Cachoeira and not is_instance_valid(_atual.plataforma):
		return # Quem está nela tem que se segurar nos troncos até quase o fim.
	if _atual.ultima:
		_concluir_mundo() # A próxima só nasce depois do respiro.
	else:
		_criar_proxima()


func _ao_pousar(p: Node2D, j: Jogador) -> void:
	if p is Plataforma and p.gelo_fino and not p.rachado:
		_rachar(p)
	if p.ordem <= j.pisada:
		return
	if modo != "aventura": # Lá os pontos vêm do tempo vivo.
		j.pontos += 1
	j.pisada = p.ordem
	pontos = maxi(pontos, j.pontos)
	_atualizar_textos()


## O gelo fino conta a partir do primeiro toque. Se ele ainda era a próxima, a
## seguinte nasce agora: precisa existir quando ele quebrar.
func _rachar(p: Plataforma) -> void:
	p.rachar()
	if p == _proxima and _respiro <= 0.0:
		p.folga = p.restante()
		_avancar()


func _mundo_do_teste() -> int:
	for i in Mundos.LISTA.size():
		var dados: Dictionary = Mundos.LISTA[i]
		if dados.objetos.has(objeto_teste) or (objeto_teste == "areia" and dados.has("areia")) or (objeto_teste == "floco" and dados.get("gelo", false)):
			return i
	return 0


## No mundo de gelo caem flocos entre a plataforma atual e a próxima.
func _nevar(delta: float) -> void:
	if not FLOCOS_LIGADOS or not _dados().get("gelo", false) or _respiro > 0.0:
		return
	_ate_o_floco -= delta
	if _ate_o_floco <= 0.0:
		_ate_o_floco = INTERVALO_DOS_FLOCOS_NO_TESTE if objeto_teste == "floco" \
			else lerpf(INTERVALO_DOS_FLOCOS.x, INTERVALO_DOS_FLOCOS.y, _dificuldade() / 100.0)
		var de := _atual.position.x
		var ate := _proxima.position.x if is_instance_valid(_proxima) else de
		var floco := Floco.new()
		floco.position = Vector2(clampf(_sorteio.randf_range(minf(de, ate) - 60.0, maxf(de, ate) + 60.0), 30.0, 1250.0), -20.0)
		_flocos.add_child(floco)
	for floco in _flocos.get_children():
		for j in em_campo:
			if j.ativo and floco.toca(j.position) and j.congelar():
				floco.queue_free()
				break


func _limpar_flocos() -> void:
	_ate_o_floco = INTERVALO_DOS_FLOCOS.x
	for f in _flocos.get_children():
		f.queue_free()


func _atualizar_textos() -> void:
	_placar_dificuldade.text = "Dificuldade: %d" % roundi(_dificuldade())
	$Placar.text = str(int(tempo_mundo)) # É o tempo que controla a dificuldade.
	var texto := "Pontos: %d   Recorde: %d" % [pontos, recorde]
	if bot_ligado:
		texto = "BOTS JOGANDO" + (" EM 2x" if rapido else "")
		if bot_partidas > 0:
			texto += "\nPartidas: %d   Média: %.1f   Melhor: %d" % [bot_partidas, float(bot_soma) / bot_partidas, bot_melhor]
	for i in _placares.size():
		_placares[i].visible = i < em_campo.size()
		if _placares[i].visible:
			_placares[i].text = "%s: %d pontos" % [_nome_de(i), jogadores[i].pontos]
			if jogadores[i].fim != "":
				_placares[i].text += ", " + jogadores[i].fim
				if modo == "aventura":
					_placares[i].text += " (volta no próximo mundo)"
				_placares[i].modulate.a = 0.6
			else:
				_placares[i].modulate.a = 1.0
	if modo == "aventura":
		texto = "AVENTURA   Multiplicador: x%.1f" % _multiplicador()
	elif modo == "versus":
		texto = "VERSUS"
	var segundos := int(_tempo_total)
	$Interface/Info.text = "Tempo total: %d:%02d\n%s" % [segundos / 60, segundos % 60, texto]


# --- Dificuldade e fim do mundo ---

## De 0 a 100, só pelo tempo dentro do mundo.
func _dificuldade() -> float:
	return dificuldade_fixa if dificuldade_fixa >= 0.0 else Dificuldade.no_tempo(tempo_mundo)


func _valor(nome: String) -> Variant:
	return Dificuldade.valor(nome, _dificuldade())


func _concluir_mundo() -> void:
	mundos_completos += 1
	# Depois do último mundo pronto, volta ao primeiro e mantém os pontos.
	mundo = (mundo + 1) % Mundos.LISTA.size()
	_respiro = RESPIRO
	_entrar_no_mundo()
	if modo == "aventura":
		_reviver_mortos()
	mundo_completo.emit()


func _dados() -> Dictionary:
	return Mundos.LISTA[mundo]


func _entrar_no_mundo() -> void:
	tempo_mundo = 0.0
	_apresentados.clear()
	_limpar_flocos()
	$Cenario.mostrar(_dados())
	$Placar.add_theme_color_override("font_color", _dados().placar)
	_atual.pintar(_dados().plataforma, _dados().topo)
	_atual.no_gelo = _dados().get("gelo", false)
	_mostrar_aviso(_dados().nome, maxf(1.2, _respiro - 0.5))


func _mostrar_mundo_inicial() -> void:
	$Interface/Menu/MundoInicial.text = "%s" % Mundos.LISTA[mundo_inicial].nome


# --- Plataformas ---

func _adicionar(pos: Vector2, vida: float, ja_solida := false) -> Plataforma:
	var nova: Plataforma = CENA_PLATAFORMA.instantiate()
	nova.configurar(pos, vida, ja_solida)
	plataformas.add_child(nova)
	nova.no_gelo = _dados().get("gelo", false)
	nova.pintar(_dados().plataforma, _dados().topo)
	return nova


func _criar_proxima() -> void:
	Alcance.da_areia = false
	Alcance.do_gelo = false
	if _atual is Entidade:
		_criar_destino(_atual)
		return
	# Saindo da areia o pulo é baixo, e as contas de alcance precisam saber.
	Alcance.da_areia = (_atual as Plataforma).areia
	Alcance.do_gelo = (_atual as Plataforma).escorrega()
	var objeto := "" if _mundo_no_fim() else _sortear_objeto()
	if objeto_teste == "areia" and Alcance.da_areia:
		objeto = "" # No teste, uma sim e uma não, como os outros eventos.
	var criou := _criar_evento(objeto)
	# O evento sorteado nem sempre cabe (a cachoeira pede altura): tenta outro,
	# para a chance de vir um evento continuar a mesma.
	if not criou and objeto != "" and objeto_teste == "" and _dados().has("evento"):
		var outros: Array = _dados().objetos.keys()
		var inicio := _sorteio.randi() % outros.size()
		for i in outros.size():
			var outro: String = outros[(inicio + i) % outros.size()]
			if outro != objeto and _pode_repetir(outro) and _criar_evento(outro):
				objeto = outro
				criou = true
				break
	if criou and objeto not in _apresentados:
		_apresentados.append(objeto)
	if criou:
		_ultimo_evento = objeto
		return
	if objeto in PLATAFORMAS_ESPECIAIS and objeto not in _apresentados: # Montadas abaixo.
		_apresentados.append(objeto)
	var pos := _escolher_posicao(_atual.position)
	var ultima := _mundo_no_fim() and pos == CENTRO
	Alcance.queda_rapida = Dificuldade.aproveita_queda(_dificuldade())
	var aperto := 1.0
	if not ultima and _dificuldade() > Dificuldade.QUEDA_GRANDE_A_PARTIR_DE \
			and Alcance.altura_da_queda(_atual.position, pos) >= Alcance.QUEDA_GRANDE:
		aperto = Dificuldade.FOLGA_NA_QUEDA_GRANDE
	var tempos := _tempos(Alcance.tempo_de_salto(_saida_atrasada(pos), pos), Alcance.esforco(_atual.position, pos), ultima, aperto)
	if ultima:
		tempos += Vector2(RESPIRO, RESPIRO)
	var com_dash := Vector2.ZERO if ultima else _tempos_com_dash(pos)
	Alcance.queda_rapida = Vector2.ZERO
	var exige := com_dash != Vector2.ZERO and _sorteio.randf() < Dificuldade.chance_dash(_dificuldade())
	if exige:
		tempos = com_dash
	_proxima = _encadear(_adicionar(pos, 1.0), tempos.x, tempos.y)
	_proxima.exige_dash = exige
	_proxima.ultima = ultima
	if objeto in PLATAFORMAS_ESPECIAIS and not ultima: # Entra no sorteio como uma entidade.
		match objeto:
			"areia": _proxima.virar_areia()
			"gelo_fino": _proxima.gelo_fino = true
			"escorrega": _proxima.escorregadia = true
		_proxima.pintar(_dados().plataforma, _dados().topo)
		_ultimo_evento = objeto
	elif not ultima:
		_talvez_areia()
	if ultima: # Já com a cara do mundo que vem.
		var seguinte := Mundos.LISTA[(mundo + 1) % Mundos.LISTA.size()]
		_proxima.pintar(seguinte.plataforma, seguinte.topo)


## Monta o evento com este nome. Falso se não há o que montar ou se não coube.
func _criar_evento(nome: String) -> bool:
	match nome:
		"barril": return _criar_barril()
		"cipo": return _criar_cipo()
		"cachoeira": return _criar_cachoeira()
		"aranha": return _criar_aranha()
		"trampolim": return _criar_trampolim()
		"bolha": return _criar_bolha()
		"anel": return _criar_anel()
	return false


## A plataforma para onde a entidade leva. O lugar foi escolhido junto com a
## entidade, mas ela só nasce agora, quando a anterior some.
func _criar_destino(e: Entidade) -> void:
	if e is Aranha and not _mundo_no_fim() and _sorteio.randf() < CHANCE_DE_OUTRA_ARANHA and _criar_aranha(e):
		_ultimo_evento = "aranha"
		return
	# Quem sair só quando ela sumir também precisa chegar.
	if e is Aranha:
		_destino_da_aranha(e)
	if (e is Cipo or e is Cachoeira or e is Aranha) and _evento_depois(e):
		return
	var chegando := e.sobrevida + e.voo_destino
	if e is Aranha and e != _atual:
		chegando += e.chegada # Ainda na plataforma: são dois saltos.
	if (e is Trampolim or e is Anel) and e != _atual:
		chegando += e.chegada
	var tempos := _tempos(chegando, e.esforco_destino)
	_proxima = _encadear(_adicionar(e.destino, 1.0), tempos.x, tempos.y)
	_proxima.ordem = e.ordem + 1
	e.plataforma = _proxima
	_talvez_areia()


## Depois de um cipó, de uma cachoeira ou de uma aranha (que não repetiu) também
## pode vir outro evento, com a mesma chance. Depois do barril vem sempre plataforma.
func _evento_depois(e: Entidade) -> bool:
	if objeto_teste != "" or _mundo_no_fim():
		return false
	var servem := SEGUEM_A_ARANHA if e is Aranha else SEGUEM_OUTRO_EVENTO
	var nome := _sortear_objeto(servem)
	if nome == "":
		return false
	# Como na plataforma: se o sorteado não cabe, tenta outro.
	if not _criar_depois(nome, e):
		var achou := false
		for outro in servem:
			if outro != nome and _pode_repetir(outro) and _criar_depois(outro, e):
				nome = outro
				achou = true
				break
		if not achou:
			return false
	_proxima.ordem = e.ordem + 1
	_ultimo_evento = nome
	if nome not in _apresentados:
		_apresentados.append(nome)
	return true


func _criar_depois(nome: String, e: Entidade) -> bool:
	# Se a atual ainda não é a entidade, até ela falta um salto.
	var ate_ela: float = e.chegada if e is Aranha and e != _atual else 0.0
	# Onde a plataforma nasceria.
	var chegando := e.sobrevida + e.voo_destino + ate_ela
	match nome:
		"barril": return _criar_barril(e, chegando)
		"cipo": return _criar_cipo(e as Aranha, ate_ela)
		"cachoeira": return _criar_cachoeira(e as Aranha, ate_ela)
	var aranha := Aranha.new()
	aranha.z_index = 6
	# A cabeça fica onde seria o topo da plataforma.
	aranha.configurar(e.destino + Vector2(0, Aranha.RAIO - Plataforma.ALTURA / 2.0), Vector2.ZERO)
	aranha.chegada = chegando
	_colocar_entidade(aranha, chegando, e.esforco_destino, 0.0, 0.0, 0.5)
	return true


## Toda plataforma comum do mundo pode ser areia movediça, inclusive a que vem
## depois de uma entidade. Nos testes de um objeto só, não entra.
func _talvez_areia() -> void:
	if objeto_teste == "" and _sorteio.randf() < _dados().get("areia", 0.0):
		(_proxima as Plataforma).virar_areia()
		_proxima.pintar(_dados().plataforma, _dados().topo)


## x = ritmo: quanto a nova dura a mais que a atual. y = folga: quanto resta dela
## para quem saiu da atual no último instante e levou "chegando" até ela.
func _tempos(chegando: float, esforco: float, ultima := false, aperto := 1.0) -> Vector2:
	var faixa: Vector2 = Dificuldade.valor("ritmo", 0.0) if ultima else _valor("ritmo")
	# Os saltos longos ficam com mais folga, porque pedem corrida.
	var folga := lerpf(_valor("folga").x, _valor("folga").y, esforco) * aperto
	var ritmo := maxf(lerpf(faixa.x, faixa.y, esforco), chegando + folga)
	return Vector2(ritmo, ritmo - chegando)


## Como _tempos, mas contando com o dash para chegar mais cedo: sobra menos do
## que o pulo sozinho leva. Zero se a plataforma já pedia dash pela distância,
## ou se o dash quase não adianta.
func _tempos_com_dash(pos: Vector2) -> Vector2:
	var saida := _saida_atrasada(pos)
	if Alcance.esforco(saida, pos) > 0.5:
		return Vector2.ZERO
	var rapido := Alcance.tempo_com_dash(saida, pos)
	var limite := minf(Alcance.tempo_de_salto(saida, pos), Alcance.tempo_caindo(saida, pos)) - DASH_ECONOMIZA
	if rapido + FOLGA_COM_DASH.x > limite:
		return Vector2.ZERO
	var ritmo := minf(limite, rapido + FOLGA_COM_DASH.y)
	return Vector2(ritmo, ritmo - rapido)


## O tempo de vida da nova sai do que ainda resta da atual. Não depende da que
## virá depois, nem do jogador.
func _encadear(passo: Node2D, ritmo: float, folga: float) -> Node2D:
	var tempo := _vez(_atual) + ritmo
	# O barril fica mais, mas a vez dele acaba na hora normal: por um momento
	# podem ficar três coisas na tela.
	passo.sobrevida = tempo * SOBREVIDA_BARRIL if passo is Barril else 0.0
	passo.durar(tempo + passo.sobrevida)
	passo.folga = folga
	passo.ordem = _atual.ordem + 1
	return passo


## Quanto falta para acabar a vez dela, que é quando nasce a seguinte.
func _vez(passo: Node2D) -> float:
	return passo.restante() - passo.sobrevida


## A entidade é a próxima do caminho. "chegando" é o salto até ela, "uso" é o
## tempo que ela pede (balançar, atravessar o tronco) e
## "voo" é o salto dela até a plataforma seguinte.
func _colocar_entidade(e: Entidade, chegando: float, esforco: float, uso: float, voo: float, esforco_destino: float) -> void:
	var tempos := _tempos(chegando, esforco)
	e.voo_destino = voo
	e.esforco_destino = esforco_destino
	_objetos.add_child(e)
	_proxima = _encadear(e, tempos.x + uso, tempos.y)


## De onde sai o salto de quem chegou à atual no último instante. É o que
## garante que a próxima está ao alcance de todos. Não olha para o jogador.
func _saida_atrasada(para: Vector2) -> Vector2:
	return Alcance.saida_atrasada(_atual.position, para, _folga_atual())


## No gelo fino, quem pisa no fim tem só o tempo de ele quebrar.
func _folga_atual() -> float:
	if _atual is Plataforma and _atual.gelo_fino:
		return minf(_atual.folga, Plataforma.TEMPO_GELO_QUEBRAR)
	return _atual.folga


## Passou o tempo do mundo: falta só a plataforma do centro.
func _mundo_no_fim() -> bool:
	return objeto_teste == "" and tempo_mundo >= DURACAO_MUNDO


# --- Objetos dos mundos ---

## Um evento só repete se não foi o último que saiu. (A aranha depois de aranha
## não passa por aqui.)
func _pode_repetir(nome: String) -> bool:
	return nome != _ultimo_evento


## Nos mundos com chance de "evento": primeiro decide se vem um, e só então qual,
## fora o último que saiu (os ainda não vistos na frente). "entre"
## limita quais servem.
func _sortear_evento(entre: Array[String]) -> String:
	if _sorteio.randf() >= _dados().evento:
		return ""
	var pesos: Dictionary = _dados().objetos
	var livres: Array = pesos.keys().filter(
		func(nome: String) -> bool: return (entre.is_empty() or nome in entre) and _pode_repetir(nome))
	for nome: String in livres:
		if nome not in _apresentados:
			return nome
	var total := 0.0
	for nome: String in livres:
		total += pesos[nome]
	var sorte := _sorteio.randf() * total
	for nome: String in livres:
		sorte -= pesos[nome]
		if sorte <= 0.0:
			return nome
	return ""


## Primeiro apresenta cada objeto do mundo uma vez; depois sorteia.
func _sortear_objeto(entre: Array[String] = []) -> String:
	if objeto_teste != "":
		return objeto_teste
	if _dados().has("evento"):
		return _sortear_evento(entre)
	var chances: Dictionary = _dados().objetos
	for nome: String in chances:
		if nome not in _apresentados and _pode_repetir(nome):
			return nome
	var sorte := _sorteio.randf()
	for nome: String in chances:
		sorte -= chances[nome]
		if sorte < 0.0:
			return nome if _pode_repetir(nome) else ""
	return ""


## Sorteia um barril ao alcance e para onde ele está virado. A próxima plataforma
## vai para onde o disparo cai sozinho.
func _criar_barril(de: Entidade = null, ate_de := 0.0) -> bool:
	# O mesmo sorteio das plataformas que exigem dash.
	if _sorteio.randf() < Dificuldade.chance_dash_barril(_dificuldade()) and _tentar_barril(true, de, ate_de):
		return true
	return _tentar_barril(false, de, ate_de)


## Com "de", o barril fica onde seria a plataforma depois daquela entidade.
func _tentar_barril(exige_dash: bool, de: Entidade = null, ate_de := 0.0) -> bool:
	var origem := de.destino if de else _atual.position
	var limite := _esforco_maximo()
	var simulados := 0
	for tentativa in 400:
		var pos_barril := origem - Vector2(0, Plataforma.ALTURA / 2.0 + Movimento.MEIO_CORPO) if de else _sortear(AREA_BARRIL)
		if not de and (absf(pos_barril.x - origem.x) < 140.0 or Alcance.esforco_barril(origem, pos_barril) > limite \
				or Alcance.esforco_barril(_saida_atrasada(pos_barril), pos_barril) > 1.0):
			continue
		var angulo := -deg_to_rad(_sorteio.randf_range(ANGULO_BARRIL.x, ANGULO_BARRIL.y))
		if _sorteio.randf() < 0.5:
			angulo = -PI - angulo
		var saida := Barril.lancamento(pos_barril, angulo).vel
		var mais_alto := pos_barril.y - saida.y * saida.y / (2.0 * Movimento.GRAVIDADE)
		if mais_alto < 30.0:
			continue
		var altura := _sorteio.randf_range(AREA_ALVO_BARRIL.position.y, AREA_ALVO_BARRIL.end.y)
		var dash := Vector2.ZERO
		if exige_dash:
			# Mais alta do que o disparo sobe: só o dash na diagonal chega lá.
			dash = Vector2(signf(saida.x), -1.0)
			altura = mais_alto + Movimento.MEIO_CORPO + Plataforma.ALTURA / 2.0 - _sorteio.randf_range(ACIMA_DO_VOO.x, ACIMA_DO_VOO.y)
			if altura < AREA_ALVO_BARRIL.position.y or altura > AREA_ALVO_BARRIL.end.y:
				continue
		else:
			# Conta rápida, para só simular os que têm chance.
			var raiz := saida.y * saida.y + 2.0 * Movimento.GRAVIDADE * (altura - pos_barril.y)
			if raiz < 0.0:
				continue
			var perto := Vector2(pos_barril.x + saida.x * (sqrt(raiz) - saida.y) / Movimento.GRAVIDADE, altura)
			if not AREA_ALVO_BARRIL.grow(30.0).has_point(perto) or Alcance.esforco(origem, perto) < 0.7:
				continue
		simulados += 1
		if simulados > MAXIMO_DE_VOOS: # Para não travar o jogo.
			return false
		# A plataforma nasce onde o disparo cai sozinho, sem ninguém corrigir.
		var queda := Alcance.queda_do_barril(pos_barril, angulo, altura - Plataforma.ALTURA / 2.0, dash)
		if queda.x == INF:
			continue
		var pos := Vector2(queda.x, altura)
		if not AREA_ALVO_BARRIL.has_point(pos):
			continue
		# Precisa valer a pena: sem o barril ela fica fora de alcance. As
		# últimas tentativas aceitam as que só um salto no limite alcançaria.
		if Alcance.esforco(origem, pos) <= (1.0 if tentativa < 300 else 0.8):
			continue
		var voo := maxf(queda.y, _voo_com_dash(pos_barril, angulo, pos, dash)) if exige_dash else queda.y
		if voo == INF:
			continue
		var barril: Barril = CENA_BARRIL.instantiate()
		barril.configurar(pos_barril, angulo)
		barril.destino = pos
		barril.dash = dash
		var chegando := ate_de if de \
			else Alcance.tempo_de_salto(_saida_atrasada(pos_barril), pos_barril, Alcance.LARGURA_OBJETO)
		_colocar_entidade(barril, chegando,
			de.esforco_destino if de else Alcance.esforco_barril(origem, pos_barril), 0.0, voo, 0.0)
		return true
	return false


## O voo de uma pessoa, que dá o dash um pouco depois de a força acabar. INF se
## não chega, ou se dá para chegar sem dash, mesmo segurando a seta na força.
func _voo_com_dash(de: Vector2, angulo: float, para: Vector2, dash: Vector2) -> float:
	if Alcance.voo_do_barril(de, angulo, para) < INF or Alcance.voo_do_barril(de, angulo, para, -1.0, false, true) < INF:
		return INF
	var voo := 0.0
	for t in DASH_NO_FIM_DA_FORCA:
		voo = maxf(voo, Alcance.voo_do_barril(de, angulo, para, t, dash.y < 0.0))
		if voo == INF:
			break
	return voo


## Daqui a quanto tempo o tronco deve estar ao alcance: dá para sair
## da atual quase no fim dela e ainda pegar.
func _momento_final() -> float:
	return _atual.restante() + _sorteio.randf_range(MOMENTO_FINAL.x, MOMENTO_FINAL.y)


func _usar_objetos(j: Jogador) -> void:
	if j.no_barril() or j.no_cipo() or j.na_bolha():
		return
	for o in _objetos.get_children():
		if o.saindo:
			continue
		if j.jogado_pelo_barril():
			break
		if o is Barril and j.sem_barril <= 0.0 and j.position.distance_to(o.position) < Barril.RAIO:
			j.entrar_no_barril(o)
			return
		if o is Aranha and not o.morta and j not in o.pisaram and o.pisada_por(j.position, j.estado.vel):
			j.quicar(o)
			o.pisaram.append(j)
			# Só morre quando todos os que ainda jogam já pisaram.
			if em_campo.all(func(outro: Jogador) -> bool: return not outro.ativo or outro in o.pisaram):
				_matar_aranha(o)
			return
		if o is Trampolim and not o.gasto and j not in o.pisaram and o.pisada_por(j.position, j.estado.vel):
			j.saltar_no_trampolim(o)
			o.pisaram.append(j)
			if em_campo.all(func(outro: Jogador) -> bool: return not outro.ativo or outro in o.pisaram):
				o.gastar()
			return
		if o is BolhaElevador and j.position.distance_to(o.position) < BolhaElevador.RAIO:
			_entrar_na_bolha(o, j)
			return
		if o is Anel and j not in o.usaram and j.estado.dash_restante > 0.0 and j.position.distance_to(o.position) < Anel.RAIO:
			o.usaram.append(j)
			j.dobrar_dash(o)
			_sumir_com_aneis_usados()
		if o is Cipo and j.sem_cipo <= 0.0 and o.onde_toca(j.position) >= 0.0:
			j.segurar_cipo(o)
			return


## A aranha nasce pela mesma regra da plataforma: escolhe só o lugar dela,
## ao alcance e sem encostar em nada, e nasce mesmo se o sorteio falhar. Para
## onde o quique leva é escolhido depois (_destino_da_aranha).
func _criar_aranha(anterior: Aranha = null) -> bool:
	# A cabeça de outra aranha vale como uma plataforma: o quique é um pulo normal.
	var meio_alto := Plataforma.ALTURA / 2.0
	var origem := Vector2(anterior.lugar.x, anterior.topo() + meio_alto) if anterior else _atual.position
	var limite := _esforco_maximo()
	# O lugar de emergência, se nenhum sorteio servir.
	var para_o_meio := 1.0 if origem.x < CENTRO.x else -1.0
	var lugar := Vector2(origem.x + para_o_meio * 260.0, _outra_altura(origem.y))
	for tentativa in 400:
		var sorteado := _sortear(AREA)
		# A cabeça vale como o centro de uma plataforma nesta altura.
		var alto := Vector2(sorteado.x, sorteado.y - Aranha.RAIO + meio_alto)
		if absf(alto.x - origem.x) < Plataforma.LARGURA + 30.0 or not _livre(sorteado) \
				or not _muda_de_altura(origem, alto, tentativa) or Alcance.esforco(origem, alto) > limite \
				or (not anterior and Alcance.esforco(_saida_atrasada(alto), alto) > 1.0):
			continue
		lugar = sorteado
		break
	var cabeca := Vector2(lugar.x, lugar.y - Aranha.RAIO + meio_alto)
	var aranha := Aranha.new()
	aranha.z_index = 6
	aranha.configurar(lugar, Vector2.ZERO)
	var chegando := Alcance.tempo_de_salto(origem if anterior else _saida_atrasada(cabeca), cabeca, Alcance.LARGURA_OBJETO)
	var esforco := minf(1.0, Alcance.esforco(origem, cabeca, Alcance.LARGURA_OBJETO))
	aranha.chegada = chegando + (anterior.chegada if anterior and anterior != _atual else 0.0)
	_colocar_entidade(aranha, aranha.chegada, esforco, 0.0, 0.0, 0.5)
	if anterior:
		_proxima.ordem = anterior.ordem + 1
	return true


## Sorteia, como o de uma plataforma, o lugar aonde o quique leva.
func _destino_da_aranha(a: Aranha) -> void:
	var meio_alto := Plataforma.ALTURA / 2.0
	var origem := Vector2(a.lugar.x, a.topo() + meio_alto)
	var para_o_meio := 1.0 if a.lugar.x < CENTRO.x else -1.0
	a.destino = Vector2(a.lugar.x + para_o_meio * 260.0, _outra_altura(origem.y))
	for tentativa in 400:
		var pos := _sortear(AREA)
		if absf(pos.x - origem.x) < Plataforma.LARGURA + 30.0 or not _livre(pos) or _encosta(pos, a.lugar) \
				or not _muda_de_altura(origem, pos, tentativa) or Alcance.esforco(origem, pos) > _esforco_maximo():
			continue
		a.destino = pos
		break
	a.voo_destino = Alcance.tempo_de_salto(origem, a.destino)
	a.esforco_destino = minf(1.0, Alcance.esforco(origem, a.destino))


## A aranha morre depois dos quiques. Só ela: as plataformas seguem o tempo
## delas, e ela só some da vista (continua marcando a vez dela no relógio).
func _matar_aranha(a: Aranha) -> void:
	a.morrer()


# --- Eventos do gelo ---

## Trampolim e anel não esperam a plataforma atual sumir: o chão depois deles
## nasce logo, e toma o lugar deles no relógio.
func _adiantar_o_chao() -> void:
	if _respiro > 0.0 or not is_instance_valid(_proxima) or not (_proxima is Trampolim or _proxima is Anel):
		return
	var e := _proxima as Entidade
	if e.idade < (Trampolim.ESPERA_DO_CHAO if e is Trampolim else Anel.ESPERA_DO_CHAO):
		return
	_criar_destino(e)
	e.durar(maxf(e.restante(), _proxima.restante())) # Fica enquanto der para ir.


## O chão depois da cachoeira só nasce quando ela está acabando. É aqui também
## que ele nasce, porque até lá não há próxima.
func _chao_da_cachoeira() -> void:
	if _respiro > 0.0 or not is_instance_valid(_proxima) or not _proxima is Cachoeira:
		return
	var c := _proxima as Cachoeira
	if _atual != c or is_instance_valid(c.plataforma) or (c.restante() > Cachoeira.NASCE_O_CHAO and not c.saindo):
		return
	_criar_destino(c)


## Passaram todos os que ainda jogam: o anel some na hora. Só da vista, porque
## ele ainda pode estar contando a vez dele no relógio.
func _sumir_com_aneis_usados() -> void:
	for o in _objetos.get_children():
		if o is Anel and o.visible and not o.usaram.is_empty() \
				and em_campo.all(func(j: Jogador) -> bool: return not j.ativo or j in o.usaram):
			o.hide()


## O primeiro a entrar faz a bolha subir.
func _entrar_na_bolha(b: BolhaElevador, j: Jogador) -> void:
	j.entrar_na_bolha(b)
	b.receber(j)


## O chão depois da bolha nasce quando ela já subiu boa parte do caminho (ou se
## ela sumir sem ninguém). A partir daí o relógio conta pela bolha.
func _chao_da_bolha() -> void:
	if _respiro > 0.0 or not is_instance_valid(_proxima) or not _proxima is BolhaElevador:
		return
	var b := _proxima as BolhaElevador
	if is_instance_valid(b.plataforma) or (b.progresso() < BolhaElevador.NASCE_O_CHAO and not b.saindo):
		return
	_atual = b
	_criar_destino(b)


## Um dos cantos de baixo, o que der para alcançar da atual. Depois dele, o chão
## fica do lado do meio, ao alcance do salto alto.
func _criar_trampolim() -> bool:
	var origem := _atual.position
	var cantos: Array[float] = CANTOS_DO_TRAMPOLIM.duplicate()
	if absf(origem.x - cantos[1]) < absf(origem.x - cantos[0]):
		cantos.reverse()
	for x in cantos:
		var lugar := Vector2(x, Trampolim.ALTURA_DO_TOPO)
		var pouso := lugar + Vector2(0, Plataforma.ALTURA / 2.0)
		var largura := Trampolim.MEIA_LARGURA * 2.0
		if absf(x - origem.x) < 120.0 or Alcance.esforco(_saida_atrasada(pouso), pouso, largura) > 0.95:
			continue
		var sobe := Trampolim.IMPULSO
		var de_cima := lugar.y - Movimento.MEIO_CORPO
		for tentativa in 200:
			var pos := Vector2(x + signf(CENTRO.x - x) * _sorteio.randf_range(170.0, 480.0), _sorteio.randf_range(AREA.position.y, 540.0))
			var subida := de_cima - (pos.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO)
			var voo := (sobe + sqrt(sobe * sobe - 2.0 * Movimento.GRAVIDADE * subida)) / Movimento.GRAVIDADE
			if absf(pos.x - x) > Movimento.VELOCIDADE * voo - 60.0 or not _livre(pos):
				continue
			var t := Trampolim.new()
			t.position = lugar
			t.z_index = 3
			t.destino = pos
			t.chegada = Alcance.tempo_de_salto(_saida_atrasada(pouso), pouso, largura)
			_colocar_entidade(t, t.chegada, minf(1.0, Alcance.esforco(origem, pouso, largura)), 0.0, voo, 0.5)
			return true
	return false


## A bolha fica ao alcance do pulo. O chão seguinte é pensado para quem sai dela
## lá no alto, sem pulo: só caindo e com o dash.
func _criar_bolha() -> bool:
	var origem := _atual.position
	var limite := minf(_esforco_maximo(), 0.9)
	for tentativa in 400:
		var lugar := _sortear(AREA_BOLHA)
		if absf(lugar.x - origem.x) < 150.0 or not _livre(lugar) or Alcance.esforco_barril(origem, lugar) > limite \
				or Alcance.esforco_barril(_saida_atrasada(lugar), lugar) > 1.0:
			continue
		var pos := Vector2(lugar.x + (1.0 if _sorteio.randf() < 0.5 else -1.0) * _sorteio.randf_range(170.0, 360.0),
			_sorteio.randf_range(380.0, AREA.end.y))
		var queda := sqrt(2.0 * (pos.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO - BolhaElevador.ALTO) / Movimento.GRAVIDADE)
		if pos.x < AREA.position.x or pos.x > AREA.end.x or absf(pos.x - lugar.x) > Movimento.VELOCIDADE * queda:
			continue
		var b := BolhaElevador.new()
		b.position = lugar
		b.z_index = 6
		b.destino = pos
		_colocar_entidade(b, Alcance.tempo_de_salto(_saida_atrasada(lugar), lugar, Alcance.LARGURA_OBJETO),
			Alcance.esforco_barril(origem, lugar), BolhaElevador.tempo_de_subida(lugar.y), queda, 0.5)
		return true
	return false


## Simula o salto que passa pelo anel (pular, dash para o lado) e põe o chão
## onde ele cai: longe demais para quem não passa pelo anel.
func _criar_anel() -> bool:
	var origem := _atual.position
	var dt := 1.0 / 60.0
	for tentativa in 120:
		var lado := 1.0 if _sorteio.randf() < 0.5 else -1.0
		var tempo_dash := _sorteio.randf_range(0.2, 0.4)
		var altura := clampf(origem.y + _sorteio.randf_range(-70.0, 100.0), AREA.position.y, AREA.end.y)
		var e := Movimento.Estado.new()
		e.pos = Vector2(origem.x, origem.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO)
		e.vel.x = lado * Movimento.VELOCIDADE
		e.no_chao = true
		var lugar := Vector2.ZERO
		var pouso := Vector2.ZERO
		var pes_alvo := altura - Plataforma.ALTURA / 2.0
		for i in 120:
			var c := Movimento.Entrada.new()
			c.segurando_pulo = true
			c.eixo.x = lado
			c.pular = i == 0
			c.dash = i == int(tempo_dash / dt)
			Movimento.passo(e, c, dt)
			if c.dash:
				lugar = e.pos + Vector2(lado * 40.0, 0)
				e.dash_restante += Movimento.DASH_EXTRA_DO_ANEL
			var antes := e.pos.y + Movimento.MEIO_CORPO
			e.pos += e.vel * dt
			e.no_chao = false
			if i > int(tempo_dash / dt) and e.vel.y >= 0.0 and antes <= pes_alvo and e.pos.y + Movimento.MEIO_CORPO >= pes_alvo:
				pouso = Vector2(e.pos.x - lado * 20.0, altura)
				break
		if pouso == Vector2.ZERO or not AREA.has_point(pouso) or not _livre(pouso) or Alcance.esforco(origem, pouso) <= 1.0:
			continue
		var anel := Anel.new()
		anel.position = lugar
		anel.z_index = 3
		anel.lado = lado
		anel.tempo_dash = tempo_dash
		anel.destino = pouso
		anel.chegada = tempo_dash
		var voo := e.pos.distance_to(lugar) / Movimento.VELOCIDADE
		_colocar_entidade(anel, anel.chegada, 0.5, 0.0, voo, 0.8)
		return true
	return false


## Ordem do caminho: plataforma atual, cipó no ponto mais perto dela, cipó no
## ponto mais longe e a próxima plataforma.
## Com "de", sai do quique naquela aranha, que vale como uma plataforma.
func _criar_cipo(de: Aranha = null, ate_de := 0.0) -> bool:
	var origem := _cabeca(de) if de else _atual.position
	var limite := _esforco_maximo()
	var testados := 0
	for tentativa in 400:
		var lado := 1.0 if _sorteio.randf() < 0.5 else -1.0
		var meio := _sorteio.randf_range(MEIO_BALANCO.x, MEIO_BALANCO.y)
		var perto := origem + Vector2(lado * _sorteio.randf_range(140.0, 330.0), _sorteio.randf_range(-150.0, 30.0))
		var longe := perto + Vector2(lado * meio * 2.0, 0.0)
		var pos := _sortear(AREA)
		if perto.y < 200.0 or longe.x < -CIPO_FORA_DA_TELA or longe.x > 1280.0 + CIPO_FORA_DA_TELA:
			continue
		if not de and Alcance.esforco_barril(_saida_atrasada(perto), perto) > ESFORCO_MAXIMO_CIPO:
			continue
		if Alcance.esforco_barril(origem, perto) > minf(limite, ESFORCO_MAXIMO_CIPO):
			continue
		if Alcance.esforco(origem, pos) <= (1.0 if tentativa < 300 else 0.8):
			continue
		var ancora := Vector2(perto.x + lado * meio, ALTURA_ANCORA)
		var chegando := ate_de + Alcance.tempo_de_salto(origem if de else _saida_atrasada(perto), perto, Alcance.LARGURA_OBJETO)
		var chega_em: float = _atual.restante() + chegando - _sorteio.randf_range(MOMENTO_FINAL.x, MOMENTO_FINAL.y) / 2.0
		var muda := lerpf(RITMO_DO_CIPO.x, RITMO_DO_CIPO.y, tentativa / 400.0)
		var periodo := Cipo.periodo_para(ancora.distance_to(perto)) * _sorteio.randf_range(1.0 - muda, 1.0 + muda)
		var cipo: Cipo = CENA_CIPO.instantiate()
		cipo.configurar(ancora, perto, periodo, pos)
		# A próxima pode ficar embaixo do cipó ou fora do balanço, mas ele não
		# pode passar por quem estiver em pé nela.
		if _cipo_passa_na(cipo, pos):
			cipo.free()
			continue
		# Quem pula no fim da atual precisa achar o cipó ao alcance nessa hora.
		if Alcance.esforco_barril(origem, cipo.ponto(Cipo.ALTURA_DE_PEGAR, chega_em)) > minf(limite, ESFORCO_MAXIMO_CIPO):
			cipo.free()
			continue
		var aproveita := lerpf(APROVEITA_EMBALO.x, APROVEITA_EMBALO.y, clampf(inverse_lerp(0.75, 1.0, limite), 0.0, 1.0))
		# A plataforma precisa estar ao alcance de quem segurar em qualquer
		# lugar do quarto de baixo, e não só na ponta.
		var baixo := Alcance.voo_do_cipo(cipo, Cipo.ALTURA_GARANTIDA, pos, aproveita)
		var na_ponta := Alcance.voo_do_cipo(cipo, 1.0, pos, aproveita)
		# As primeiras tentativas só aceitam as que pedem o embalo.
		if baixo.x < SOLTURAS_MINIMAS or na_ponta.x < SOLTURAS_MINIMAS \
				or (tentativa < 200 and Alcance.voo_do_cipo(cipo, 1.0, pos, 0.0).x > 0):
			cipo.free()
			continue
		if testados >= MAXIMO_DE_PULOS_AO_CIPO: # Para não travar o jogo.
			cipo.free()
			return false
		testados += 1
		cipo.durar(chega_em + cipo.periodo)
		if not (_da_pegar_do_quique(cipo, de, ate_de) if de else _da_para_pegar(cipo)):
			cipo.free()
			continue
		# Uma ida e volta: dá tempo de ele pegar velocidade com alguém nele.
		_colocar_entidade(cipo, chegando, Alcance.esforco_barril(origem, perto), cipo.periodo,
			maxf(baixo.y, na_ponta.y), Alcance.esforco(longe, pos, 0.0) if Alcance.esforco(longe, pos, 0.0) <= 1.0 else 1.0)
		return true
	return false


func _cipo_passa_na(cipo: Cipo, plataforma: Vector2) -> bool:
	var altura := plataforma.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO
	for x: float in [-0.5, 0.0, 0.5]:
		var corpo := Vector2(plataforma.x + x * Plataforma.LARGURA, altura)
		for i in 21:
			var a := lerpf(-cipo.amplitude, cipo.amplitude, i / 20.0)
			var fim := cipo.position + Vector2(sin(a), cos(a)) * cipo.comprimento
			if Geometry2D.get_closest_point_to_segment(corpo, cipo.position, fim).distance_to(corpo) < Cipo.TOQUE:
				return true
	return false


## A cabeça da aranha, contada como o centro de uma plataforma.
func _cabeca(a: Aranha) -> Vector2:
	return Vector2(a.lugar.x, a.topo() + Plataforma.ALTURA / 2.0)


## Como _da_para_pegar, para quem quica na aranha segurando o pulo.
func _da_pegar_do_quique(cipo: Cipo, a: Aranha, desde: float) -> bool:
	var e := Movimento.Estado.new()
	e.pos = Vector2(a.lugar.x, a.topo() - Movimento.MEIO_CORPO)
	e.vel = Vector2(0, -Aranha.IMPULSO_SEGURANDO)
	for espera in 3:
		for v: Bot.Plano in _pulos_ao_cipo:
			var plano := v.copiar()
			plano.alvo = cipo
			if _previsor._simular(e, plano, null, desde + espera * 0.15) > 0.0:
				return true
	return false


## O cipó não fica do lado de cá esperando: simula o pulo de quem sai da atual no
## fim dela, das duas pontas, e confere se dá para pegá-lo onde ele estiver.
func _da_para_pegar(cipo: Cipo) -> bool:
	var atual := _atual as Plataforma
	var lado := signf(cipo.position.x - atual.position.x)
	var desde := maxf(0.0, atual.restante() - atual.folga)
	for onde: float in [1.0, -1.0]:
		var e := Movimento.Estado.new()
		e.areia = atual.areia
		e.pos = Vector2(atual.position.x - lado * onde * Plataforma.LARGURA / 2.0, atual.topo() - Movimento.MEIO_CORPO)
		e.no_chao = true
		if not _algum_pulo_pega(e, cipo, atual, desde):
			return false
	return true


func _algum_pulo_pega(e: Movimento.Estado, cipo: Cipo, atual: Plataforma, desde: float) -> bool:
	for espera in 2:
		var atraso := desde + espera * 0.15
		if atraso > atual.restante():
			break
		for v: Bot.Plano in _pulos_ao_cipo:
			var plano := v.copiar()
			plano.alvo = cipo
			if _previsor._simular(e, plano, atual, atraso) > 0.0:
				return true
	return false


## A cachoeira fica no meio do caminho. O tronco passa por várias alturas,
## então a próxima precisa ser alcançável de cima e de mais abaixo.
func _criar_cachoeira(de: Aranha = null, ate_de := 0.0) -> bool:
	if CACHOEIRA_ALT:
		return _criar_cachoeira_alt(de, ate_de)
	var origem := _cabeca(de) if de else _atual.position
	var limite := _esforco_maximo()
	var velocidade: float = _valor("tronco") * Cachoeira.PRESSA
	var fundo := origem.y + velocidade * DESCIDA_GARANTIDA / Cachoeira.PRESSA
	if fundo > FUNDO_DO_TRONCO:
		return false
	var espaco := (Cachoeira.LARGURA + Plataforma.LARGURA) / 2.0 + 25.0
	for tentativa in 400:
		var lado := 1.0 if _sorteio.randf() < 0.5 else -1.0
		var x := origem.x + lado * _sorteio.randf_range(espaco, 380.0)
		var pos := _sortear(AREA)
		# Entra pela coluna do lado da atual e pode sair por qualquer altura.
		var meio := Vector2(x - lado * Cachoeira.COLUNA, origem.y)
		if (pos.x - x) * lado < espaco or Alcance.esforco(origem, meio) > limite \
				or (not de and Alcance.esforco(_saida_atrasada(meio), meio) > 1.0):
			continue
		var saida := x + lado * Cachoeira.COLUNA
		if Alcance.esforco(Vector2(saida, origem.y - 60.0), pos) > limite:
			continue
		if Alcance.esforco(Vector2(saida, fundo), pos) > limite:
			continue
		if Alcance.esforco(origem, pos) <= (1.0 if tentativa < 300 else 0.8):
			continue
		var cachoeira: Cachoeira = CENA_CACHOEIRA.instantiate()
		cachoeira.pouso_mais_baixo = fundo - velocidade * TEMPO_NO_TRONCO
		# O tempo sorteado conta a partir de quando a atual some.
		cachoeira.duracao = _vez(_atual) + Cachoeira.sortear_duracao(_dificuldade(), _sorteio)
		cachoeira.configurar(x, velocidade,
			origem.y - _sorteio.randf_range(30.0, 90.0), _momento_final() + ate_de, pos, -lado)
		var de_baixo := Vector2(saida, fundo)
		_colocar_entidade(cachoeira, ate_de + Alcance.tempo_de_salto(origem if de else _saida_atrasada(meio), meio), Alcance.esforco(origem, meio),
			TEMPO_NO_TRONCO, Alcance.tempo_de_salto(de_baixo, pos), Alcance.esforco(de_baixo, pos))
		cachoeira.durar(cachoeira.duracao)
		return true
	return false


## Troncos pela tela toda. A plataforma seguinte é escolhida olhando onde eles
## vão estar quando ela nascer: precisa estar ao alcance de qualquer um.
func _criar_cachoeira_alt(de: Aranha = null, ate_de := 0.0) -> bool:
	var origem := _cabeca(de) if de else _atual.position
	var limite := _esforco_maximo()
	var velocidade: float = _valor("tronco") * Cachoeira.PRESSA
	if origem.y + velocidade * DESCIDA_GARANTIDA / Cachoeira.PRESSA > FUNDO_DO_TRONCO:
		return false
	velocidade *= CachoeiraAlt.RITMO
	for caminho in 12:
		var x := origem.x + (1.0 if _sorteio.randf() < 0.5 else -1.0) * _sorteio.randf_range(170.0, 340.0)
		var meio := Vector2(x, origem.y)
		if x < CachoeiraAlt.MARGEM or x > 1280.0 - CachoeiraAlt.MARGEM or Alcance.esforco(origem, meio) > limite \
				or (not de and Alcance.esforco(_saida_atrasada(meio), meio) > 1.0):
			continue
		var cachoeira := CachoeiraAlt.new()
		cachoeira.z_index = -2
		cachoeira.pouso_mais_baixo = 620.0
		# O tempo sorteado conta a partir de quando a atual some.
		var vez := _vez(_atual)
		cachoeira.duracao = vez + Cachoeira.sortear_duracao(_dificuldade(), _sorteio)
		cachoeira.montar(x, velocidade, origem.y - _sorteio.randf_range(30.0, 90.0), _momento_final() + ate_de, _sorteio)
		# Onde estarão os troncos quando a plataforma nascer.
		var quando := cachoeira.duracao - Cachoeira.NASCE_O_CHAO
		var apoios: Array[Vector2] = []
		for t in cachoeira.troncos:
			var topo := t.topo(quando)
			if topo > 120.0 and topo < 620.0:
				apoios.append(Vector2(t.position.x, topo + Plataforma.ALTURA / 2.0))
		for tentativa in 200:
			var pos := _sortear(AREA)
			var pior := 0.0
			var voo := 0.0
			for apoio in apoios:
				pior = maxf(pior, Alcance.esforco(apoio, pos))
				if pior > limite:
					break
				voo = maxf(voo, Alcance.tempo_de_salto(apoio, pos))
			if apoios.is_empty() or pior > limite:
				continue
			cachoeira.destino = pos
			_colocar_entidade(cachoeira, ate_de + Alcance.tempo_de_salto(origem if de else _saida_atrasada(meio), meio),
				Alcance.esforco(origem, meio), TEMPO_NO_TRONCO, voo, pior)
			cachoeira.durar(cachoeira.duracao)
			return true
		cachoeira.free()
	return false


func _sortear(area: Rect2) -> Vector2:
	return Vector2(_sorteio.randf_range(area.position.x, area.end.x), _sorteio.randf_range(area.position.y, area.end.y))


## Regra do jogo: a próxima é sempre alcançável, às vezes só com dash.
## Nas primeiras tentativas o sorteio só aceita quem muda de altura, e quem
## está embaixo sobe. Sem isso tudo vai descendo e fica na mesma linha.
func _muda_de_altura(de: Vector2, para: Vector2, tentativa: int) -> bool:
	if tentativa < 150 and de.y > ALTURA_BAIXA:
		return para.y <= de.y - DEGRAU
	return tentativa >= 300 or absf(para.y - de.y) >= DEGRAU


## Para cima ou para baixo, para os lugares de emergência.
func _outra_altura(y: float) -> float:
	return clampf(y - 90.0 if y > CENTRO.y else y + 90.0, AREA.position.y, AREA.end.y)


func _escolher_posicao(origem: Vector2) -> Vector2:
	var fim := _mundo_no_fim()
	if fim and _serve(origem, CENTRO, _folga_atual()):
		return CENTRO
	# Sorteia só a posição. Precisar ou não de dash é consequência dela.
	for tentativa in 400:
		var pos := _sortear(AREA)
		# No fim do mundo, a próxima precisa dar passagem para o centro.
		if _muda_de_altura(origem, pos, tentativa) and _livre(pos) and _serve(origem, pos, _folga_atual()) and (not fim or _serve(pos, CENTRO, _valor("folga").x)):
			return pos
	# Praticamente impossível, mas nunca deixa o jogador sem saída.
	var lado := 1.0 if origem.x < CENTRO.x else -1.0
	return Vector2(origem.x + lado * 260.0, _outra_altura(origem.y))


## Longe de tudo o que ainda está na tela: nada nasce encostado em outra coisa.
func _livre(pos: Vector2) -> bool:
	for p: Plataforma in plataformas.get_children():
		if not p.saindo and not p.is_queued_for_deletion() and _encosta(pos, p.position):
			return false
	for o in _objetos.get_children():
		if o is Aranha and not o.saindo and not o.morta and _encosta(pos, o.lugar):
			return false
	return true


func _encosta(a: Vector2, b: Vector2) -> bool:
	return absf(a.x - b.x) < ESPACO_LIVRE.x and absf(a.y - b.y) < ESPACO_LIVRE.y


func _serve(origem: Vector2, pos: Vector2, folga: float) -> bool:
	# Nunca uma em cima da outra: cair direto na de baixo não seria um salto.
	return absf(pos.x - origem.x) >= Plataforma.LARGURA + 30.0 and Alcance.esforco(origem, pos) <= _esforco_maximo() \
		and Alcance.esforco(Alcance.saida_atrasada(origem, pos, folga), pos) <= 1.0


func _esforco_maximo() -> float:
	return _valor("alcance")


func _mostrar_aviso(texto: String, duracao: float) -> void:
	var aviso: Label = $Interface/Aviso
	aviso.text = texto
	aviso.modulate.a = 1.0
	if _tween_aviso:
		_tween_aviso.kill()
	_tween_aviso = aviso.create_tween()
	_tween_aviso.tween_interval(duracao)
	_tween_aviso.tween_property(aviso, "modulate:a", 0.0, 0.5)


func _explodir(pos: Vector2, cor: Color) -> void:
	for i in 12:
		var c := Polygon2D.new()
		c.polygon = PackedVector2Array([Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6)])
		c.color = cor
		c.position = pos
		add_child(c)
		var destino := pos + Vector2.from_angle(randf_range(-PI, 0.0)) * randf_range(60.0, 200.0)
		var t := c.create_tween().set_parallel()
		t.tween_property(c, "position", destino, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(c, "modulate:a", 0.0, 0.6)
		t.chain().tween_callback(c.queue_free)
