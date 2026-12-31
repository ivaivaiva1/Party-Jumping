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
const PLATAFORMAS_ESPECIAIS: Array[String] = ["areia", "gelo_fino", "escorrega", "cai", "nuvem"]
const ARQUIVO_RECORDE := "user://recorde.cfg"
## Modo de teste de objeto (tecla T): todo objeto especial é o escolhido, um
## sim, um não com a plataforma de destino, e o mundo não acaba. "" = desligado.
const OBJETOS_DE_TESTE: Array[String] = ["", "cipo", "barril", "cachoeira", "areia", "aranha", "gelo_fino", "escorrega", "trampolim", "bolha", "anel", "cai", "nuvem", "anda", "bloco", "portal", "buraco", "cometa", "planeta"]
const NOMES_DE_TESTE := {"cipo": "cipó", "barril": "barril", "cachoeira": "cachoeira", "areia": "areia movediça", "aranha": "aranha", "gelo_fino": "plataforma que quebra", "escorrega": "líquido que escorrega", "floco": "flocos de neve", "trampolim": "trampolim", "bolha": "bolha que sobe", "anel": "anel de dash", "cai": "plataforma que cai", "nuvem": "nuvem que lança", "anda": "plataforma que anda", "bloco": "bloco atravessável", "portal": "portal na borda", "buraco": "buraco negro", "cometa": "cometa", "planeta": "planetinha"}
const ANDA_DO_CANTO := 100.0 ## Quão longe da beirada a que anda pode nascer.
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
## O bloco das estrelas é a travessia entre a plataforma atual e a próxima: longe
## ou alto demais para o pulo, só se chega atravessando no dash.
const BLOCO_SOMA_MINIMA := 560.0 ## Largura + altura.
const BLOCO_LADO_MINIMO := 180.0
const BLOCO_LONGE := Vector2(540, 800) ## De lado: distância até a próxima.
const BLOCO_ALTO := Vector2(280, 380) ## Para cima: quanto a próxima fica acima.
const BLOCO_TOPO_DA_TELA := 200.0 ## A próxima pode ficar um pouco acima da área normal.
const BLOCO_LONGE_DOS_PLAYERS := 30.0
const BONUS_DA_LUA := 1.3 ## Quanto a mais duram a lua e a plataforma seguinte.
const BLOCO_REACAO := 0.5 ## Para olhar o caminho antes de ir.
## O portal é comprido e fica quase todo para fora da tela.
const PORTAL_COMPRIMENTO := 215.0
const PORTAL_FUNDO := 64.0
const PORTAL_VISIVEL := 17.0
const BLOCO_ESPACO := 70.0 ## Entre um bloco e as plataformas que vêm depois.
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
var _segurada: Plataforma = null ## Ainda sem a seguinte: depois de bloco ou portal.
var _falta_para_nascer := -1.0 ## Da seguinte a ela; negativo é ninguém ter atravessado.
var _veio_buraco := false ## Para não virem dois seguidos.
var _sorteado := "" ## A mecânica das estrelas que está sendo montada.
const AREA_DA_VOLTA := Rect2(100, 130, 1080, 440) ## Onde o buraco negro pode reaparecer.
const BURACO_LONGE_DO_ANTIGO := 900.0 ## Horizontal mais vertical.
const BURACO_LONGE := 380.0 ## Distância mínima até a plataforma de quem sai do buraco.
const BURACO_LONGE_ACIMA := 240.0 ## Para cima os dois dashes rendem menos.
var _falta_comum := false ## Veio um planeta: outro só depois de uma comum.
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
	_previsor.plataformas = plataformas # _simular olha as plataformas, por causa dos blocos.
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
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_G:
		Planeta.mostrar_gravidade = not Planeta.mostrar_gravidade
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
	_cuidar_do_buraco()
	_alvo_da_movel()
	_esperar_a_travessia(delta)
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
		linhas.append("%s: %s anda, %s pula e dá dash" % [NOMES_DE_PESSOA[i], " ".join(andar), _teclas_de("pular" + f)])
	linhas.append("Aperte pulo de novo no ar para o dash; segure uma direção para mirar")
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
	j.atravessou.connect(_contar_da_travessia)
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
		j.dash_no_pulo = vaga.get("dash_no_pulo", true)
		# Cada cor é só para acompanhar os bots. Os players são iguais.
		j.cor = CORES[i] if ligar else cor_da_vaga(i, e_bot)
		_placares[i].add_theme_color_override("font_color", j.cor)


## Pessoas são todas iguais; cada bot tem uma cor que não é a delas.
func cor_da_vaga(i: int, e_bot: bool) -> Color:
	return CORES[maxi(i, 1)] if e_bot else CORES[0]


## As teclas da pessoa de número "ordem", como estão no Mapa de Entrada.
func controles(ordem: int, dash_no_pulo := true) -> String:
	var f := TECLAS[ordem]
	var andar := ["cima", "esquerda", "baixo", "direita"].map(func(a: String) -> String: return _teclas_de(a + f, true))
	var texto := "Anda: %s\n" % " ".join(andar)
	if dash_no_pulo:
		texto += "Pula e dash: %s" % _teclas_de("pular" + f, true)
	else:
		texto += "Pula: %s   Dash: %s" % [_teclas_de("pular" + f, true), _teclas_de("dash" + f, true)]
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
	_segurada = null
	_veio_buraco = false
	_falta_comum = false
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
	if _atual == _segurada:
		return # A seguinte só conta o tempo de nascer depois da travessia.
	if _atual is Plataforma and _atual.alvo_pendente:
		return # O alvo da que anda só nasce depois que ela sai.
	if _atual is BolhaElevador and not is_instance_valid(_atual.plataforma):
		return # O chão depois da bolha só nasce com ela quase lá em cima.
	if _atual is BuracoNegro and not is_instance_valid(_atual.plataforma):
		return # Ele espera todos entrarem.
	if _atual is Cachoeira and not is_instance_valid(_atual.plataforma):
		return # Quem está nela tem que se segurar nos troncos até quase o fim.
	if _atual.ultima:
		_concluir_mundo() # A próxima só nasce depois do respiro.
	else:
		_criar_proxima()


func _ao_pousar(p: Node2D, j: Jogador) -> void:
	if p is Plataforma and p.gelo_fino and not p.rachado:
		_rachar(p)
	if p is Plataforma and p.cai and not p.caindo:
		_derrubar(p)
	if p is Plataforma and p.nuvem and p.fase == 0:
		_disparar_nuvem(p)
	if p is Plataforma and p.lado_da_andada != 0.0 and not p.ja_andou:
		_fazer_andar(p)
	if p == _segurada: # Chegou nela sem passar pela parede.
		_contar_da_travessia()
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


## A que cai começa a descer no primeiro toque. Como no gelo fino, se ela ainda
## era a próxima, a seguinte nasce agora.
func _derrubar(p: Plataforma) -> void:
	p.derrubar()
	# Ela só dura até sair da tela: a seguinte conta a partir daí.
	var a := Plataforma.QUEDA_ACELERACAO
	var v := Plataforma.QUEDA_VELOCIDADE_INICIAL
	var ate_sumir := (-v + sqrt(v * v + 2.0 * a * maxf(0.0, 760.0 - p.position.y))) / a
	p.durar(minf(p.restante(), ate_sumir))
	var da_vez := p == _atual or p == _proxima
	if p == _proxima and _respiro <= 0.0:
		p.folga = minf(p.restante(), Plataforma.TEMPO_PARA_SAIR)
		_avancar()
	if da_vez:
		_acertar_o_relogio(p, _valor("ritmo").y)


## A nuvem começa no primeiro pisão e só dura até lançar. A seguinte ainda não
## existe: nasce no lançamento (_lancar_da_nuvem).
func _disparar_nuvem(p: Plataforma) -> void:
	p.disparar()
	p.durar(Plataforma.NUVEM_ATE_LANCAR + 0.1)
	if p == _proxima:
		_atual = p # O relógio já conta por ela.


## Um pisão encurtou a vida de "p": a seguinte, se já nasceu, passa a contar a
## partir dela. Sem isso o tempo que sobrava se acumulava de uma em outra.
func _acertar_o_relogio(p: Plataforma, depois: float, exato := false) -> void:
	for q: Plataforma in plataformas.get_children():
		# A do centro, que encerra o mundo, tem que durar o respiro inteiro.
		if q.ordem == p.ordem + 1 and not q.ultima and not q.is_queued_for_deletion():
			q.durar(p.restante() + depois if exato else minf(q.restante(), p.restante() + depois))


## A que anda nasce perto de um canto da tela e vai para o meio. O alvo fica
## longe, onde o arremesso dela leva: o lugar já é escolhido aqui, e o caminho (curto ou longo, que dá a força) sai da distância até ele.
## Ele só nasce depois que ela sai (_alvo_da_movel). Falso se não coube.
func _criar_movel() -> bool:
	var origem := _atual.position
	var limite := maxf(_esforco_maximo(), 0.95) # Ir até o canto pode pedir o dash.
	for tentativa in 400:
		var lado := 1.0 if _sorteio.randf() < 0.5 else -1.0 # Para onde ela anda.
		var canto := AREA.position.x if lado > 0.0 else AREA.end.x
		var pos := Vector2(canto + lado * _sorteio.randf_range(0.0, ANDA_DO_CANTO), _sortear(AREA).y)
		if absf(pos.x - origem.x) >= Plataforma.LARGURA + 30.0 and _livre(pos) \
				and Alcance.esforco(origem, pos) <= limite \
				and Alcance.esforco(Alcance.saida_atrasada(origem, pos, _folga_atual()), pos) <= 1.0:
			for k in 30:
				var caminho := _sorteio.randf_range(Plataforma.ANDA_DISTANCIA.x, Plataforma.ANDA_DISTANCIA.y)
				var fim := pos + Vector2(lado * caminho, 0)
				var altura := _sorteio.randf_range(maxf(AREA.position.y, pos.y - 100.0), minf(AREA.end.y, pos.y + 200.0))
				var voo := Plataforma.forca_da_andada(caminho) * Plataforma.tempo_de_arremesso(altura - pos.y)
				var alvo := Vector2(pos.x + lado * (caminho * Plataforma.ANDA_ARREMESSO_EM + voo), altura)
				# Quem perdeu o arremesso pula dela com a mesma força (jogador.gd).
				if voo < Plataforma.ANDA_VAO_MINIMO or alvo.x < AREA.position.x or alvo.x > AREA.end.x \
						or not _livre(alvo) or _encosta(alvo, pos):
					continue
				var tempos := _tempos(Alcance.tempo_de_salto(_saida_atrasada(pos), pos), Alcance.esforco(origem, pos))
				var movel: Plataforma = _encadear(_adicionar(pos, 1.0), tempos.x, tempos.y)
				movel.virar_movel(lado, caminho)
				movel.pintar(_dados().plataforma, _dados().topo, _dados().get("circo", false))
				movel.alvo_pendente = true
				movel.lugar_do_alvo = alvo
				_proxima = movel
				return true
	return false


## No primeiro pisão, começa a contagem para ela sair.
func _fazer_andar(p: Plataforma) -> void:
	p.andar()
	p.durar(p.falta_parar() + 0.3)


## O alvo nasce pouco depois de ela sair, e o relógio passa a contar por ela. Se
## ninguém pisar, ela sai sozinha antes de sumir, para o caminho não acabar.
func _alvo_da_movel() -> void:
	for p: Plataforma in plataformas.get_children():
		if not p.alvo_pendente or p.is_queued_for_deletion():
			continue
		if p.nuvem:
			# Ninguém pisou e ela vai sumir: lança sozinha, para o caminho não acabar.
			if p.fase == 0 and p == _atual and p.restante() < 0.2:
				_disparar_nuvem(p)
			continue
		if not p.ja_andou and p == _atual and p.restante() < 0.6:
			_fazer_andar(p)
		if not p.hora_do_alvo() or _respiro > 0.0:
			continue
		p.alvo_pendente = false
		_atual = p
		var fim := p.position
		fim.x = p._origem.x + p.lado_da_andada * p.distancia_da_andada
		var salto := Plataforma.tempo_de_arremesso(p.lugar_do_alvo.y - p.position.y)
		var tempos := _tempos(p.falta_parar() + salto, 1.0) # Longe: a folga maior.
		p.folga = p.restante()
		_proxima = _encadear(_adicionar(p.lugar_do_alvo, 1.0), tempos.x, tempos.y)
		_proxima.alvo_da_que_anda = true


## A que anda, quase no fim do caminho, faz pular quem está em cima.
func _arremessar(p: Plataforma) -> void:
	for j in em_campo:
		if j.ativo and j.apoio == p:
			j.ser_arremessado(p)


## Voa quem está em cima. Quem não estava perdeu: ela some logo depois.
func _lancar_da_nuvem(p: Plataforma) -> void:
	for j in em_campo:
		if j.ativo and j.apoio == p:
			j.ser_lancado(p)
	if p.alvo_pendente: # Só agora nasce a seguinte, lá no alto.
		p.alvo_pendente = false
		_atual = p
		if _respiro <= 0.0:
			_criar_proxima()


## Um lugar alto, onde o voo da nuvem leva: bem acima do que um pulo alcança,
## quando há tela para isso.
func _posicao_da_nuvem() -> Vector2:
	var origem := _atual.position
	var sobra := origem.y - AREA.position.y
	for tentativa in 400:
		var pos := _sortear(AREA)
		var subida := origem.y - pos.y
		var vao := absf(pos.x - origem.x)
		if subida >= minf(170.0, sobra - 20.0) and subida <= 260.0 \
				and vao >= Plataforma.LARGURA + 30.0 and vao <= 340.0 and _livre(pos):
			return pos
	var para_o_meio := 1.0 if origem.x < CENTRO.x else -1.0
	return Vector2(origem.x + para_o_meio * 240.0, clampf(origem.y - 180.0, AREA.position.y, AREA.end.y))


## Quanto leva do pisão na nuvem até pousar em "pos".
func _tempo_pela_nuvem(de: Plataforma, pos: Vector2) -> float:
	var v := Plataforma.NUVEM_IMPULSO
	var subida := de.position.y - pos.y - (Plataforma.NUVEM_SOBE - Plataforma.NUVEM_DESCE)
	return Plataforma.NUVEM_ATE_LANCAR + (v + sqrt(maxf(0.0, v * v - 2.0 * Movimento.GRAVIDADE * subida))) / Movimento.GRAVIDADE


func _mundo_do_teste() -> int:
	for i in Mundos.LISTA.size():
		var dados: Dictionary = Mundos.LISTA[i]
		if dados.objetos.has(objeto_teste) or (objeto_teste == "areia" and dados.has("areia")) or (objeto_teste in ["cai", "nuvem", "anda", "bloco", "portal", "buraco", "cometa", "planeta"] and dados.has(objeto_teste)) or (objeto_teste == "floco" and dados.get("circo", false)):
			return i
	return 0


## No mundo de gelo caem flocos entre a plataforma atual e a próxima.
func _nevar(delta: float) -> void:
	if not FLOCOS_LIGADOS or not _dados().get("circo", false) or _respiro > 0.0:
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
	_contornar_textos(_dados().get("claro", false))
	_atual.no_ceu = _dados().get("estrelas", false)
	_atual.pintar(_dados().plataforma, _dados().topo, _dados().get("circo", false))
	_atual.no_gelo = _dados().get("circo", false)
	_mostrar_aviso(_dados().nome, maxf(1.2, _respiro - 0.5))


## Nos mundos de fundo claro os textos ganham contorno escuro, para dar para ler.
func _contornar_textos(sim: bool) -> void:
	for texto: Label in $Interface.find_children("*", "Label", true, false):
		if _menu.is_ancestor_of(texto):
			continue
		if sim:
			texto.add_theme_color_override("font_outline_color", Color(0.12, 0.09, 0.25))
			texto.add_theme_constant_override("outline_size", 6)
		else:
			texto.remove_theme_color_override("font_outline_color")
			texto.remove_theme_constant_override("outline_size")


func _mostrar_mundo_inicial() -> void:
	$Interface/Menu/MundoInicial.text = "%s" % Mundos.LISTA[mundo_inicial].nome


# --- Plataformas ---

func _adicionar(pos: Vector2, vida: float, ja_solida := false) -> Plataforma:
	var nova: Plataforma = CENA_PLATAFORMA.instantiate()
	nova.configurar(pos, vida, ja_solida)
	plataformas.add_child(nova)
	nova.lancou.connect(_lancar_da_nuvem.bind(nova))
	nova.arremessou.connect(_arremessar.bind(nova))
	nova.no_gelo = _dados().get("circo", false)
	nova.no_ceu = _dados().get("estrelas", false)
	nova.pintar(_dados().plataforma, _dados().topo, _dados().get("circo", false))
	return nova


## A lua é uma plataforma como as outras; só ela e o que nasce depois dela
## duram mais.
func _criar_proxima() -> void:
	var depois_da_lua: bool = _atual is Plataforma and _atual.planeta
	var antes := plataformas.get_children()
	_criar_o_passo()
	if depois_da_lua:
		for p: Plataforma in plataformas.get_children():
			if p not in antes and p.restante() < 1.0e5:
				p.durar(p.restante() * BONUS_DA_LUA)


func _criar_o_passo() -> void:
	# Nasceu o que vem depois: o bloco já fez o papel dele e some na hora. Com
	# alguém ainda lá dentro, fica até o tempo dele.
	var atravessando := em_campo.any(func(j: Jogador) -> bool: return j.ativo and j.estado.atravessando)
	for p: Plataforma in plataformas.get_children():
		if p.bloco and not atravessando and not p.is_queued_for_deletion():
			p.saindo = true
			p.queue_free()
	Alcance.da_areia = false
	Alcance.do_gelo = false
	if _atual is Entidade:
		_falta_comum = false
		_criar_destino(_atual)
		return
	# Saindo da areia o pulo é baixo, e as contas de alcance precisam saber.
	# Depois do planeta podem vir as mecânicas também; a plataforma comum dele
	# pode estar em qualquer lugar.
	if _criar_das_estrelas():
		return
	_falta_comum = false # Daqui para baixo é sempre uma comum.
	if _criar_depois_do_planeta():
		return
	Alcance.da_areia = (_atual as Plataforma).areia
	Alcance.do_gelo = (_atual as Plataforma).escorrega()
	var origem := _origem_atual()
	var objeto := ""
	if not _mundo_no_fim():
		objeto = _sortear_queda() if _dados().has("cai") else _sortear_objeto()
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
	if objeto == "anda":
		if _criar_movel():
			_ultimo_evento = objeto
			return
		objeto = "" # Não coube: vem uma comum.
	# Da nuvem se sai voando: a seguinte fica lá no alto.
	var da_nuvem := (_atual as Plataforma).nuvem and not _mundo_no_fim()
	var pos := _posicao_da_nuvem() if da_nuvem else _escolher_posicao(origem)
	var ultima := _mundo_no_fim() and pos == CENTRO
	Alcance.queda_rapida = Dificuldade.aproveita_queda(_dificuldade())
	var aperto := 1.0
	if not ultima and _dificuldade() > Dificuldade.QUEDA_GRANDE_A_PARTIR_DE \
			and Alcance.altura_da_queda(_atual.position, pos) >= Alcance.QUEDA_GRANDE:
		aperto = Dificuldade.FOLGA_NA_QUEDA_GRANDE
	var tempos := _tempos(Alcance.tempo_de_salto(_saida_atrasada(pos), pos), Alcance.esforco(origem, pos), ultima, aperto)
	if da_nuvem:
		# Ela já lançou: falta só o voo.
		tempos = _tempos(_tempo_pela_nuvem(_atual, pos) - Plataforma.NUVEM_ATE_LANCAR, 0.5)
	if ultima:
		tempos += Vector2(RESPIRO, RESPIRO)
	# Saindo da que cai já é apertado: não exige também o dash.
	var com_dash := Vector2.ZERO if ultima or da_nuvem or (_atual as Plataforma).cai else _tempos_com_dash(pos)
	Alcance.queda_rapida = Vector2.ZERO
	var exige := com_dash != Vector2.ZERO and _sorteio.randf() < Dificuldade.chance_dash(_dificuldade())
	if exige:
		tempos = com_dash
	_proxima = _encadear(_adicionar(pos, 1.0), tempos.x, tempos.y)
	_proxima.exige_dash = exige
	_proxima.ultima = ultima
	if da_nuvem and not ultima:
		# A nuvem (já sumida) conta o tempo do voo: a outra só nasce depois.
		var voo := _tempo_pela_nuvem(_atual, pos) - Plataforma.NUVEM_ATE_LANCAR
		(_atual as Plataforma).durar(voo)
		_proxima.durar(voo + 0.8)
	if objeto in PLATAFORMAS_ESPECIAIS and not ultima: # Entra no sorteio como uma entidade.
		match objeto:
			"areia": _proxima.virar_areia()
			"gelo_fino": _proxima.gelo_fino = true
			"escorrega": _proxima.escorregadia = true
			"cai": _proxima.virar_queda()
			"nuvem":
				_proxima.virar_nuvem()
				_proxima.alvo_pendente = true
		_proxima.pintar(_dados().plataforma, _dados().topo, _dados().get("circo", false))
		_ultimo_evento = objeto
	elif not ultima:
		_talvez_areia()
	if ultima: # Já com a cara do mundo que vem.
		var seguinte := Mundos.LISTA[(mundo + 1) % Mundos.LISTA.size()]
		_proxima.no_ceu = seguinte.get("estrelas", false)
		_proxima.pintar(seguinte.plataforma, seguinte.topo, seguinte.get("circo", false))


## As plataformas da praia. Depois de uma que cai é grande a chance de vir
## outra. Fora isso, um evento só volta depois de outro ter saído: plataformas
## comuns no meio não contam. No teste de um deles, só ele, e sempre que puder.
func _sortear_queda() -> String:
	var atual := _atual as Plataforma
	var chance_cai: float = _dados().cai
	var chance_nuvem: float = 0.0 if atual.nuvem else _dados().nuvem
	var chance_anda: float = 0.0 if atual.nuvem or atual.alvo_da_que_anda else _dados().anda
	if atual.cai:
		chance_cai = _dados().cai_repete
		chance_nuvem = 0.0
		chance_anda = 0.0
	else: # Depois de uma comum, o último evento que saiu não repete.
		if not _pode_repetir("cai"):
			chance_cai = 0.0
		if not _pode_repetir("nuvem"):
			chance_nuvem = 0.0
		if not _pode_repetir("anda"):
			chance_anda = 0.0
	if objeto_teste == "cai":
		chance_cai = _dados().cai_repete if atual.cai else 1.0
		chance_nuvem = 0.0
		chance_anda = 0.0
	elif objeto_teste == "nuvem":
		chance_cai = 0.0
		chance_nuvem = 0.0 if atual.nuvem else 1.0
		chance_anda = 0.0
	elif objeto_teste == "anda":
		chance_cai = 0.0
		chance_nuvem = 0.0
		chance_anda = 1.0
	var sorte := _sorteio.randf()
	if sorte < chance_cai:
		return "cai"
	if sorte < chance_cai + chance_nuvem:
		return "nuvem"
	return "anda" if sorte < chance_cai + chance_nuvem + chance_anda else ""


## De onde se calcula o salto seguinte. Na que cai, um pouco mais baixo do que
## ela está, porque quem sai dela já desceu um pouco.
func _origem_atual() -> Vector2:
	if _atual is Plataforma and _atual.cai:
		return _atual.position + Vector2(0, Plataforma.QUEDA_PREVISTA)
	return _atual.position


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
		_proxima.pintar(_dados().plataforma, _dados().topo, _dados().get("circo", false))


## Nos mundos com "bloco", às vezes a próxima nasce do outro lado de um. Os dois
## surgem juntos. Falso se não é a vez ou se não coube.
func _criar_travessia() -> bool:
	if _sorteado != "bloco" or _mundo_no_fim():
		return false
	var origem := _atual.position
	var quer_dash := _sorteio.randf() < _chance_dash_na_saida()
	# O sentido é escolhido uma vez, para as de cima não perderem para as de lado.
	var de_cima := _sorteio.randf() < 0.5 and origem.y - BLOCO_ALTO.x >= BLOCO_TOPO_DA_TELA
	for tentativa in 90:
		var para_cima := de_cima and tentativa < 60
		# Se não couber pedindo dash, vem a normal no mesmo sentido.
		var pede_dash := quer_dash and (tentativa < 30 if para_cima else tentativa < 80)
		var plano := _travessia_para_cima(origem, pede_dash) if para_cima else _travessia_de_lado(origem, pede_dash)
		if plano.is_empty():
			continue
		var pos: Vector2 = plano[0]
		var area: Rect2 = plano[1]
		if not _cabe_bloco(pos, area):
			continue
		var destino := _adicionar(pos, 100.0)
		destino.travessia = "cima" if para_cima else "lado"
		destino.exige_dash = pede_dash
		var bloco := _adicionar(Vector2(area.get_center().x, area.position.y + Plataforma.ALTURA / 2.0), 100.0)
		bloco.virar_bloco(area.size)
		bloco.pintar(_dados().plataforma, _dados().topo)
		var leva := _tempo_da_travessia(destino)
		if leva < 0.0: # Ninguém conseguiria: tenta outro.
			for p: Plataforma in [destino, bloco]:
				plataformas.remove_child(p)
				p.queue_free()
			continue
		var tempos := _tempos(leva + BLOCO_REACAO, 1.0)
		_proxima = _encadear(destino, tempos.x, tempos.y)
		_segurar(destino)
		bloco.ordem = _atual.ordem # Não é um passo do caminho.
		bloco.durar(_vez(_atual) + leva + BLOCO_REACAO)
		return true
	return false


## [onde fica a próxima, área do bloco], ou vazio. O bloco fica no meio do vão.
func _travessia_de_lado(origem: Vector2, pede_dash: bool) -> Array:
	var lado := 1.0 if _sorteio.randf() < 0.5 else -1.0
	var sobra := AREA.end.x - origem.x if lado > 0.0 else origem.x - AREA.position.x
	if sobra < BLOCO_LONGE.x:
		lado = -lado
		sobra = AREA.size.x - sobra
	var minimo := 720.0 if pede_dash else BLOCO_LONGE.x
	if sobra < minimo:
		return []
	var longe := _sorteio.randf_range(minimo, maxf(minimo, minf(880.0 if pede_dash else BLOCO_LONGE.y, sobra)))
	var desce := _sorteio.randf_range(-40.0, 20.0) if pede_dash else _sorteio.randf_range(0.0, 90.0)
	var pos := Vector2(origem.x + lado * longe, clampf(origem.y + desce, AREA.position.y, AREA.end.y))
	var antes := _sorteio.randf_range(50.0, 90.0) # Vãos entre as plataformas e o bloco.
	var depois := _sorteio.randf_range(210.0, 280.0) if pede_dash else _sorteio.randf_range(40.0, 90.0)
	var largura := longe - Plataforma.LARGURA - antes - depois
	var altura := _sorteio.randf_range(maxf(BLOCO_LADO_MINIMO, BLOCO_SOMA_MINIMA - largura), 340.0)
	var topo := origem.y - Plataforma.ALTURA / 2.0 - _sorteio.randf_range(120.0, 200.0)
	var perto := origem.x + lado * (Plataforma.LARGURA / 2.0 + antes)
	return [pos, Rect2(minf(perto, perto + lado * largura), topo, largura, altura)]


## A próxima fica no alto, ao lado do bloco e um pouco abaixo do topo dele: entra
## por baixo, sai por cima e cai nela, já que na saída não há dash nem pulo.
func _travessia_para_cima(origem: Vector2, pede_dash: bool) -> Array:
	var subida := _sorteio.randf_range(BLOCO_ALTO.x, minf(BLOCO_ALTO.y + (40.0 if pede_dash else 0.0), origem.y - BLOCO_TOPO_DA_TELA))
	var lado := 1.0 if _sorteio.randf() < 0.5 else -1.0
	var alto := origem.y - subida
	# Pedindo dash, a chegada fica acima do topo do bloco: só com ele se alcança.
	var topo := alto + _sorteio.randf_range(50.0, 90.0) if pede_dash else alto - _sorteio.randf_range(60.0, 140.0)
	var altura := origem.y - _sorteio.randf_range(70.0, 100.0) - topo
	if altura < (130.0 if pede_dash else BLOCO_LADO_MINIMO):
		return []
	var largura := _sorteio.randf_range(maxf(BLOCO_LADO_MINIMO, BLOCO_SOMA_MINIMA - altura), maxf(340.0, BLOCO_SOMA_MINIMA - altura))
	var meio := origem.x + lado * _sorteio.randf_range(-30.0, 40.0)
	var pos := Vector2(meio + lado * (largura / 2.0 + Plataforma.LARGURA / 2.0 + _sorteio.randf_range(24.0, 60.0)), alto)
	return [pos, Rect2(meio - largura / 2.0, topo, largura, altura)]


## A chance de a chegada pedir um dash na saída é metade da do barril que pede
## dash: 25% no começo do mundo, 50% a partir da dificuldade 60.
func _chance_dash_na_saida() -> float:
	return Dificuldade.chance_dash_barril(_dificuldade()) * 0.5


## Nem o bloco nem a próxima encostam no que já está na tela, e o bloco nunca
## nasce em cima de um player.
func _cabe_bloco(pos: Vector2, area: Rect2) -> bool:
	if area.position.x < 40.0 or area.end.x > Movimento.LARGURA_TELA - 40.0 or area.end.y > 700.0 \
			or pos.x < AREA.position.x or pos.x > AREA.end.x:
		return false
	var meia := Vector2(Plataforma.LARGURA, Plataforma.ALTURA) / 2.0
	var destino := Rect2(pos - meia, meia * 2.0)
	if area.grow(20.0).intersects(destino):
		return false
	for p: Plataforma in plataformas.get_children():
		if p.saindo or p.is_queued_for_deletion():
			continue
		if area.grow(40.0).intersects(p.area()) or _encosta(pos, p.position) or (p.bloco and p.area().grow(70.0).intersects(destino)):
			return false
	return _sem_player(area)


## Nem onde a pessoa está, nem onde vai estar quando o bloco ficar sólido.
func _sem_player(area: Rect2) -> bool:
	var corpo := Vector2(Movimento.MEIO_CORPO, Movimento.MEIO_CORPO) + Vector2(BLOCO_LONGE_DOS_PLAYERS, BLOCO_LONGE_DOS_PLAYERS)
	for j in em_campo:
		if not j.ativo:
			continue
		for onde: Vector2 in [j.position, j.position + j.velocity * Plataforma.TEMPO_SURGINDO]:
			if area.intersects(Rect2(onde - corpo, corpo * 2.0)):
				return false
	return true


## Dois bloquinhos, um em cada ponta da tela, e a próxima ao lado da saída. O
## dash para dentro de um sai pelo outro. Os três surgem juntos.
func _criar_portal() -> bool:
	if _sorteado != "portal" or _mundo_no_fim():
		return false
	var origem := _atual.position
	var rumos: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
	var quer_dash := _sorteio.randf() < _chance_dash_na_saida()
	for tentativa in 120:
		var pede_dash := quer_dash and tentativa < 80
		var rumo: Vector2 = rumos[_sorteio.randi() % rumos.size()]
		var plano := _plano_do_portal(origem, rumo, pede_dash)
		if plano.is_empty():
			continue
		var entrada: Rect2 = plano[1]
		var saida := entrada
		if rumo.x != 0.0:
			saida.position.x = PORTAL_VISIVEL - PORTAL_FUNDO if rumo.x > 0.0 else Movimento.LARGURA_TELA - PORTAL_VISIVEL
		else:
			saida.position.y = PORTAL_VISIVEL - PORTAL_FUNDO if rumo.y > 0.0 else Movimento.ALTURA_TELA - PORTAL_VISIVEL
		var pos: Vector2 = plano[0]
		if not _cabe_portal(pos, entrada, saida):
			continue
		var destino := _adicionar(pos, 100.0)
		destino.travessia = "portal"
		destino.exige_dash = pede_dash
		destino.portal_entrada = entrada.get_center()
		destino.portal_rumo = rumo
		var novos: Array[Plataforma] = [destino]
		for area: Rect2 in [entrada, saida]:
			var bloco := _adicionar(Vector2(area.get_center().x, area.position.y + Plataforma.ALTURA / 2.0), 100.0)
			bloco.virar_bloco(area.size)
			bloco.pintar(_dados().plataforma, _dados().topo)
			novos.append(bloco)
		var leva := _tempo_da_travessia(destino)
		if leva < 0.0:
			for p in novos:
				plataformas.remove_child(p)
				p.queue_free()
			continue
		var tempos := _tempos(leva + BLOCO_REACAO, 1.0)
		_proxima = _encadear(destino, tempos.x, tempos.y)
		_segurar(destino)
		for i in [1, 2]:
			novos[i].ordem = _atual.ordem
			novos[i].durar(_vez(_atual) + leva + BLOCO_REACAO)
		return true
	return false


## [onde fica a próxima, área do bloco de entrada] para um dash em "rumo", ou
## vazio se dali não dá para entrar.
func _plano_do_portal(origem: Vector2, rumo: Vector2, pede_dash: bool) -> Array:
	var centro_x := 0.0
	var pos := Vector2.ZERO
	if rumo.x != 0.0:
		# Entra por uma lateral e sai pela outra, seguindo de lado e caindo.
		var borda := Movimento.LARGURA_TELA if rumo.x > 0.0 else 0.0
		if absf(borda - origem.x) > 420.0:
			return []
		var y := origem.y - _sorteio.randf_range(50.0, 120.0)
		var entrada := Rect2(borda - PORTAL_VISIVEL if rumo.x > 0.0 else PORTAL_VISIVEL - PORTAL_FUNDO,
			y - PORTAL_COMPRIMENTO / 2.0, PORTAL_FUNDO, PORTAL_COMPRIMENTO)
		var do_outro_lado := Movimento.LARGURA_TELA - borda
		pos = Vector2(do_outro_lado + rumo.x * _sorteio.randf_range(120.0, 220.0), y + _sorteio.randf_range(70.0, 150.0))
		if pede_dash: # Mais longe e mais alto do que a queda leva.
			pos = Vector2(do_outro_lado + rumo.x * _sorteio.randf_range(300.0, 390.0), y + _sorteio.randf_range(-10.0, 50.0))
		return [pos, entrada] if pos.y <= AREA.end.y and pos.y >= AREA.position.y else []
	var para := 1.0 if _sorteio.randf() < 0.5 else -1.0
	if rumo.y > 0.0:
		# Entra por baixo e cai de cima.
		centro_x = origem.x + para * _sorteio.randf_range(130.0, 280.0)
		pos = Vector2(centro_x + para * _sorteio.randf_range(0.0, 150.0), _sorteio.randf_range(AREA.position.y, 450.0))
		if pede_dash:
			pos = Vector2(centro_x + para * _sorteio.randf_range(300.0, 400.0), _sorteio.randf_range(AREA.position.y, 360.0))
		if Alcance.esforco(origem, pos) <= 1.0 or centro_x < 300.0 or centro_x > 980.0:
			return [] # Daria para ir sem o portal.
		return [pos, Rect2(centro_x - PORTAL_COMPRIMENTO / 2.0, Movimento.ALTURA_TELA - PORTAL_VISIVEL, PORTAL_COMPRIMENTO, PORTAL_FUNDO)]
	# Entra por cima e sai de baixo para cima.
	if origem.y > 360.0:
		return []
	centro_x = origem.x + para * _sorteio.randf_range(100.0, 220.0)
	pos = Vector2(centro_x + para * _sorteio.randf_range(130.0, 210.0), _sorteio.randf_range(590.0, 630.0))
	if pede_dash: # Acima de onde o embalo leva.
		pos.y = _sorteio.randf_range(470.0, 510.0)
	if centro_x < 300.0 or centro_x > 980.0:
		return []
	return [pos, Rect2(centro_x - PORTAL_COMPRIMENTO / 2.0, PORTAL_VISIVEL - PORTAL_FUNDO, PORTAL_COMPRIMENTO, PORTAL_FUNDO)]


func _cabe_portal(pos: Vector2, entrada: Rect2, saida: Rect2) -> bool:
	if pos.x < AREA.position.x or pos.x > AREA.end.x:
		return false
	var meia := Vector2(Plataforma.LARGURA, Plataforma.ALTURA) / 2.0
	var destino := Rect2(pos - meia, meia * 2.0)
	for area: Rect2 in [entrada, saida]:
		if area.grow(30.0).intersects(destino) or not _sem_player(area):
			return false
		for p: Plataforma in plataformas.get_children():
			if not p.saindo and not p.is_queued_for_deletion() and area.grow(30.0).intersects(p.area()):
				return false
	for p: Plataforma in plataformas.get_children():
		if not p.saindo and not p.is_queued_for_deletion() \
				and (_encosta(pos, p.position) or (p.bloco and p.area().grow(70.0).intersects(destino))):
			return false
	return true


## Quanto leva da atual até "destino" pulando e atravessando, pelas mesmas contas
## dos bots. -1 se não há jeito.
func _tempo_da_travessia(destino: Plataforma) -> float:
	var parado := Movimento.Estado.new()
	parado.pos = Vector2(_atual.position.x, (_atual as Plataforma).topo() - Movimento.MEIO_CORPO)
	parado.no_chao = true
	_previsor.plataformas = plataformas
	for variante: Bot.Plano in _previsor._variantes_chao:
		# No portal o dash sai na hora certa sozinho: só varia o jeito de sair.
		if (variante.tempo_dash >= 0.0) == (destino.travessia == "portal") \
				or (destino.travessia != "portal" and variante.saida == Bot.Saida.CAIR_DA_BORDA):
			continue
		var plano := variante.copiar()
		plano.alvo = destino
		var sobra := _previsor._simular(parado, plano, _atual)
		if sobra >= 0.0:
			return destino.restante() - sobra
	return -1.0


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


func _segurar(destino: Plataforma) -> void:
	_segurada = destino
	_falta_para_nascer = -1.0


## Alguém passou: a seguinte não fica mais retida e nasce no tempo normal (na
## hora, se esse tempo já venceu). Nenhuma plataforma ganha tempo por isso.
func _contar_da_travessia() -> void:
	if is_instance_valid(_segurada) and _falta_para_nascer < 0.0:
		_falta_para_nascer = 0.0


func _esperar_a_travessia(delta: float) -> void:
	if _respiro > 0.0 or not is_instance_valid(_segurada):
		return
	if _falta_para_nascer < 0.0:
		# Ninguém passou e ela está acabando: solta assim mesmo, para o jogo não parar.
		if _atual == _segurada and _vez(_segurada) <= 0.2:
			_contar_da_travessia()
		return
	_falta_para_nascer -= delta
	if _falta_para_nascer > 0.0:
		return
	var destino := _segurada
	_segurada = null
	if _atual == destino: # Senão ainda é a vez da anterior: segue o relógio.
		_avancar()


## Começa em "cometa" (dificuldade 0) e chega ao máximo na dificuldade 70.
func _chance_de_cometa() -> float:
	return lerpf(_dados().cometa, _dados().cometa_no_maximo, clampf(_dificuldade() / 70.0, 0.0, 1.0))


## Nos mundos com "cometa", marca a plataforma e solta o cometa atrás dela.
func _sortear_cometa(p: Plataforma) -> bool:
	# Só na plataforma comum e no planetinha: as chegadas dos eventos não levam.
	if not _dados().has("cometa") or p.bloco or p.travessia != "" or _atual is BuracoNegro or _mundo_no_fim() \
			or (objeto_teste != "cometa" and (objeto_teste != "" or _sorteio.randf() >= _chance_de_cometa())):
		return false
	p.cometa = true
	var c := Cometa.new()
	c.alvo = p
	add_child(c)
	return true


## Quanto do tempo o cometa tira: metade na dificuldade mínima (20), 30% na
## máxima (80). Quanto mais difícil o jogo, mais leve ele é.
func _perda_do_cometa() -> float:
	return lerpf(0.5, 0.3, clampf(inverse_lerp(20.0, 80.0, _dificuldade()), 0.0, 1.0))


## O tempo de vida da nova sai do que ainda resta da atual. Não depende da que
## virá depois, nem do jogador.
func _encadear(passo: Node2D, ritmo: float, folga: float) -> Node2D:
	var tempo := _vez(_atual) + ritmo
	# O barril fica mais, mas a vez dele acaba na hora normal: por um momento
	# podem ficar três coisas na tela.
	if passo is Plataforma and _sortear_cometa(passo): # O planetinha também leva.
		# Perde parte do tempo dela, mas nunca antes de dar para chegar.
		tempo = _vez(_atual) + maxf(ritmo * (1.0 - _perda_do_cometa()), ritmo - folga + 0.15)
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
	return Alcance.saida_atrasada(_origem_atual(), para, _folga_atual())


## No gelo fino, quem pisa no fim tem só o tempo de ele quebrar.
func _folga_atual() -> float:
	if _atual is Plataforma and _atual.gelo_fino:
		return minf(_atual.folga, Plataforma.TEMPO_GELO_QUEBRAR)
	if _atual is Plataforma and _atual.cai:
		return minf(_atual.folga, Plataforma.TEMPO_PARA_SAIR)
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
	if j.no_barril() or j.no_cipo() or j.na_bolha() or j.no_buraco() or j.no_planeta():
		return
	for o in _objetos.get_children():
		if o.saindo:
			continue
		if j.jogado_pelo_barril():
			break
		if o is Barril and j.sem_barril <= 0.0 and j.position.distance_to(o.position) < Barril.RAIO:
			j.entrar_no_barril(o)
			return
		if o is Aranha and not o.morta and o.pisada_por(j.position, j.estado.vel):
			j.quicar(o)
			if j not in o.pisaram:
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
		if o is BuracoNegro and o.fase == BuracoNegro.Fase.ENGOLINDO and not o.chegando() and o.encosta(j.position):
			j.entrar_no_buraco(o)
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
		var b := BolhaElevador.new()
		# Sobe uma distância sorteada, e mais rápido quanto mais difícil.
		b.alto = _sorteio.randf_range(BolhaElevador.ALTO, lugar.y - BolhaElevador.SUBIDA_MINIMA)
		b.velocidade = lerpf(BolhaElevador.SUBIDA, BolhaElevador.SUBIDA_NO_TETO,
			clampf(inverse_lerp(20.0, 80.0, _dificuldade()), 0.0, 1.0))
		# A chegada fica abaixo de onde ela estoura, ao alcance da queda.
		var pos := Vector2(0.0, _sorteio.randf_range(maxf(380.0, b.alto + 100.0), AREA.end.y))
		var queda := sqrt(2.0 * (pos.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO - b.alto) / Movimento.GRAVIDADE)
		var longe := Movimento.VELOCIDADE * queda
		pos.x = lugar.x + (1.0 if _sorteio.randf() < 0.5 else -1.0) \
			* _sorteio.randf_range(minf(170.0, longe * 0.5), minf(360.0, longe * 0.9))
		if pos.x < AREA.position.x or pos.x > AREA.end.x:
			b.free()
			continue
		b.position = lugar
		b.z_index = 6
		b.destino = pos
		_colocar_entidade(b, Alcance.tempo_de_salto(_saida_atrasada(lugar), lugar, Alcance.LARGURA_OBJETO),
			Alcance.esforco_barril(origem, lugar), b.tempo_de_subida(lugar.y), queda, 0.5)
		return true
	return false


## Nas estrelas, primeiro se sorteia se vem plataforma comum (que pode virar
## planetinha). Se não, vem um evento, pelo peso; se não couber, tenta os outros.
func _criar_das_estrelas() -> bool:
	var veio := _veio_buraco
	_veio_buraco = false
	if not _dados().has("comum") or _mundo_no_fim():
		return false
	if objeto_teste == "planeta" or (objeto_teste == "" and _sorteio.randf() < _dados().comum):
		# Veio comum: ela pode virar um planetinha.
		if _falta_comum or (objeto_teste == "" and _sorteio.randf() >= _dados().planeta):
			return false
		_sorteado = "planeta"
		return _criar_planeta()
	var pesos := {}
	for nome in ["bloco", "portal", "buraco"]:
		# O último evento só volta depois de outro (no teste só existe um).
		if (objeto_teste == "" and not _pode_repetir(nome)) or (nome == "buraco" and veio):
			continue
		if objeto_teste == "" or objeto_teste == nome:
			pesos[nome] = float(_dados()[nome])
	while not pesos.is_empty():
		var total := 0.0
		for nome in pesos:
			total += pesos[nome]
		var sorte := _sorteio.randf() * total
		for nome: String in pesos.keys():
			_sorteado = nome
			sorte -= pesos[nome]
			if sorte <= 0.0:
				break
		var criou := false
		match _sorteado:
			"bloco": criou = _criar_travessia()
			"portal": criou = _criar_portal()
			"buraco": criou = _criar_buraco()
		if criou:
			_ultimo_evento = _sorteado
			return true
		pesos.erase(_sorteado)
	return false


## O buraco negro toma o lugar da próxima plataforma e não tem hora para sumir.
func _criar_buraco() -> bool:
	if _sorteado != "buraco" or _mundo_no_fim():
		return false
	var origem := _atual.position
	var limite := minf(_esforco_maximo(), 0.9)
	for tentativa in 400:
		var lugar := _sortear(AREA_BOLHA)
		if absf(lugar.x - origem.x) < 150.0 or lugar.distance_to(origem) < BuracoNegro.ALCANCE + 70.0 or not _livre(lugar) or Alcance.esforco_barril(origem, lugar) > limite \
				or Alcance.esforco_barril(_saida_atrasada(lugar), lugar) > 1.0:
			continue
		var b := BuracoNegro.new()
		b.position = lugar
		b.z_index = 6
		_colocar_entidade(b, Alcance.tempo_de_salto(_saida_atrasada(lugar), lugar, Alcance.LARGURA_OBJETO),
			Alcance.esforco_barril(origem, lugar), 0.0, 0.0, 0.5)
		b.durar(1.0e6)
		b.nascer_com_batida(_espera_do_buraco())
		_veio_buraco = true
		return true
	return false


## Todos os vivos entraram: some, espera, reaparece em um lugar sorteado, solta
## todo mundo e a plataforma seguinte nasce embaixo.
func _cuidar_do_buraco() -> void:
	if _respiro > 0.0:
		return
	for b in _objetos.get_children():
		if not b is BuracoNegro or b.saindo:
			continue
		if b.fase == BuracoNegro.Fase.ENGOLINDO:
			var vivos := em_campo.filter(func(j: Jogador) -> bool: return j.ativo)
			if not vivos.is_empty() and vivos.all(func(j: Jogador) -> bool: return j in b.dentro):
				b.fase = BuracoNegro.Fase.SUMIDO
				# O lugar sai já no sumiço: é onde a batida avisa que ele volta.
				b.saida = _lugar_de_volta_do_buraco(b.position)
				b.avisar(_espera_do_buraco())
		elif b.fase == BuracoNegro.Fase.SUMIDO and b.espera <= 0.0:
			_soltar_do_buraco(b)
		elif b.fase == BuracoNegro.Fase.SOLTANDO and not b.fechado \
				and not b.dentro.any(func(j: Jogador) -> bool: return j.ativo and j.no_buraco()):
			_fechar_o_buraco(b)


## O planetinha toma o lugar da próxima plataforma, ao alcance como uma delas.
func _criar_planeta() -> bool:
	if _sorteado != "planeta" or _mundo_no_fim():
		return false
	var origem := _atual.position
	for tentativa in 60:
		var pos := _escolher_posicao(origem)
		var centro := pos + Vector2(0, Planeta.RAIO - Plataforma.ALTURA / 2.0)
		if pos == CENTRO or centro.y + Planeta.RAIO > 690.0 or absf(pos.x - origem.x) < 200.0 \
				or em_campo.any(func(j: Jogador) -> bool: return j.ativo and j.position.distance_to(centro) < Planeta.CAMPO + 30.0) \
				or plataformas.get_children().any(func(p: Plataforma) -> bool: return not p.saindo and p.position.distance_to(centro) < Planeta.CAMPO + 60.0):
			continue
		var tempos := _tempos(Alcance.tempo_de_salto(_saida_atrasada(pos), pos), Alcance.esforco(origem, pos))
		var planeta: Plataforma = _adicionar(pos, 1.0)
		_proxima = _encadear(planeta, tempos.x, tempos.y)
		planeta.virar_planeta()
		_falta_comum = true
		planeta.durar(planeta.restante() * BONUS_DA_LUA)
		return true
	return false


## Do planeta se pula de qualquer ponto: cada vez sorteia uma ponta (direita,
## esquerda, baixo ou topo), põe a próxima daquele lado, com a saída dali
## conferida. O tempo é o de uma plataforma comum. Os bots saem por ela.
func _criar_depois_do_planeta() -> bool:
	var atual := _atual as Plataforma
	if not atual.planeta or _mundo_no_fim():
		return false
	var centro := atual.centro_do_planeta()
	var pontas: Array[float] = [0.0, PI, PI / 2.0, -PI / 2.0]
	while not pontas.is_empty():
		var ponta: float = pontas.pop_at(_sorteio.randi() % pontas.size())
		var tentadas := 0
		for tentativa in 300:
			var pos := Vector2(_sorteio.randf_range(AREA.position.x, AREA.end.x), _sorteio.randf_range(150.0, AREA.end.y))
			if not _do_lado(pos - centro, ponta) or not _livre(pos):
				continue
			tentadas += 1
			if tentadas > 6:
				break
			var rota := Planeta.rota_para(centro, pos, Plataforma.LARGURA, ponta, PI / 4.0)
			if rota:
				return _por_depois_do_planeta(pos, rota.tempo, ponta)
	# Nenhuma ponta deu: qualquer lugar de onde a conta chegue.
	for tentativa in 80:
		var pos := Vector2(_sorteio.randf_range(AREA.position.x, AREA.end.x), _sorteio.randf_range(150.0, AREA.end.y))
		if pos.distance_to(centro) < Planeta.CAMPO + 80.0 or not _livre(pos):
			continue
		var rota := Planeta.rota_para(centro, pos, Plataforma.LARGURA)
		if rota:
			return _por_depois_do_planeta(pos, rota.tempo, rota.angulo)
	return false


## Onde vale procurar a plataforma de cada ponta.
func _do_lado(de: Vector2, ponta: float) -> bool:
	if ponta == 0.0:
		return de.x > 260.0
	if ponta == PI:
		return de.x < -260.0
	if ponta > 0.0:
		return de.y > 110.0 and absf(de.x) < 380.0
	return de.length() >= Planeta.CAMPO + 80.0 and de.y < 80.0


func _por_depois_do_planeta(pos: Vector2, voo: float, ponta: float) -> bool:
	var tempos := _tempos(voo, 0.7)
	_proxima = _encadear(_adicionar(pos, 1.0), tempos.x, tempos.y)
	_proxima.set_meta(&"ponta", ponta)
	return true


## Quanto mais difícil, mais rápido ele aparece.
func _espera_do_buraco() -> float:
	return lerpf(BuracoNegro.ESPERA_NO_COMECO, BuracoNegro.ESPERA_NO_TETO,
		clampf(inverse_lerp(20.0, 80.0, _dificuldade()), 0.0, 1.0))


func _soltar_do_buraco(b: BuracoNegro) -> void:
	var pos := _posicao_depois_do_buraco(b.saida)
	b.position = b.saida
	_falta_comum = false # A que sai do buraco é uma plataforma comum.
	b.fase = BuracoNegro.Fase.SOLTANDO
	# Fica aberto até o último sair: cada um aponta e aperta pulo, sem pressa.
	_atual = b
	_proxima = _adicionar(pos, 1.0)
	_proxima.ordem = b.ordem + 1
	_proxima.durar(1.0e6)
	b.plataforma = _proxima


## Ele volta em qualquer lugar da tela, a uns 900 px de onde estava, somando a
## horizontal e a vertical. Se estava no meio não há lugar tão longe: aí vale o
## mais longe que der.
func _lugar_de_volta_do_buraco(antes: Vector2) -> Vector2:
	var mais_longe := Vector2.ZERO
	var maior := -1.0
	for tentativa in 200:
		var lugar := _sortear(AREA_DA_VOLTA)
		var d := absf(lugar.x - antes.x) + absf(lugar.y - antes.y)
		if d >= BURACO_LONGE_DO_ANTIGO:
			return lugar
		if d > maior:
			maior = d
			mais_longe = lugar
	return mais_longe


## Quem sai do buraco tem dois dashes: a plataforma pode estar em qualquer
## lado e longe. Em metade das vezes (75% acima da dificuldade 70) só se chega
## gastando o segundo dash; nas outras o da saída basta. Primeiro sorteia se vai ser acima, na altura ou abaixo, para não cair quase sempre
## embaixo.
func _posicao_depois_do_buraco(saida: Vector2) -> Vector2:
	# -1 acima, 0 na altura, 1 abaixo; só os lados que cabem na tela.
	var lado := _sorteio.randi_range(-1 if saida.y > 220.0 else 0, 1 if saida.y < AREA.end.y - 60.0 else 0)
	var exige := _sorteio.randf() < (0.75 if _dificuldade() > 70.0 else 0.5)
	# Só com o dash da saída não se vai tão longe.
	var encurta := 1.0 if exige else 0.65
	var reserva := Vector2.ZERO
	var nota := -1.0
	for tentativa in 60:
		var pos := Vector2(_sorteio.randf_range(AREA.position.x, AREA.end.x), _sorteio.randf_range(160.0, AREA.end.y))
		var dy := pos.y - saida.y
		var no_lado := dy < -60.0 if lado < 0 else (dy > 60.0 if lado > 0 else absf(dy) <= 60.0)
		# Nas primeiras tentativas só vale o lado sorteado (pode não existir).
		# Mais de 380 px para cima não se chega: nem gasta a conta.
		if dy < -380.0 or (not no_lado and tentativa < 40) or pos.distance_to(saida) < (BURACO_LONGE_ACIMA if dy < -60.0 else BURACO_LONGE) * encurta \
				or not _livre(pos):
			continue
		var rota := Planeta.rota_do_buraco(saida, pos, Plataforma.LARGURA, exige)
		if rota == null:
			continue
		if (rota.dash_em >= 0.0) == exige:
			return pos
		if pos.distance_to(saida) > nota:
			nota = pos.distance_to(saida)
			reserva = pos
	if nota >= 0.0:
		return reserva
	# Não achou longe (praticamente impossível): embaixo dele.
	return Vector2(clampf(saida.x, AREA.position.x, AREA.end.x), clampf(saida.y + 260.0, AREA.position.y, AREA.end.y))


## Saiu o último: ele some e o relógio da plataforma começa.
func _fechar_o_buraco(b: BuracoNegro) -> void:
	b.fechado = true
	b.durar(BuracoNegro.ABERTO_NA_SAIDA)
	var destino := b.plataforma as Plataforma
	var rota := Planeta.rota_do_buraco(b.position, destino.position, destino.largura)
	var voo := rota.tempo if rota else sqrt(2.0 * maxf(0.0, destino.position.y - b.position.y) / Movimento.GRAVIDADE) + 0.4
	var tempos := _tempos(maxf(0.0, voo - BuracoNegro.ABERTO_NA_SAIDA), 0.8)
	_encadear(destino, tempos.x, tempos.y)
	destino.ordem = b.ordem + 1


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
		if p.saindo or p.is_queued_for_deletion():
			continue
		if _encosta(pos, p.position):
			return false
		if p.planeta and pos.distance_to(p.centro_do_planeta()) < Planeta.CAMPO:
			return false
		var meia := Vector2(Plataforma.LARGURA, Plataforma.ALTURA) / 2.0
		if p.bloco and p.area().grow(BLOCO_ESPACO).intersects(Rect2(pos - meia, meia * 2.0)):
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
