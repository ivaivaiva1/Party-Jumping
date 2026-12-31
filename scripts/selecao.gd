extends ColorRect
## Tela de um modo (Aventura ou Versus): até 4 vagas, cada uma com uma pessoa ou
## um bot e a sua skin. A escolha de cada modo fica guardada.

const Skins := preload("res://scripts/skins.gd")
const SeletorSkin := preload("res://scripts/seletor_skin.gd")
const ARQUIVO := "user://selecao.cfg"
const VAGAS := 4
const TITULOS := {"aventura": "AVENTURA", "versus": "VERSUS"}
const MINIMO := {"aventura": 1, "versus": 2} ## Participantes para poder começar.

var jogo: Node
var modo := "aventura"
var vagas := {} ## Por modo: Array de {"bot": bool, "skin": String}.
var comecar := Button.new()
var voltar := Button.new()
var _titulo := Label.new()
var _cartoes := Control.new()


func _ready() -> void:
	name = "Selecao"
	color = Color.BLACK
	size = Vector2(1280, 720)
	hide()
	_carregar()
	_titulo.position = Vector2(0, 80)
	_titulo.size = Vector2(1280, 80)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override("font_size", 60)
	add_child(_titulo)
	add_child(_cartoes)
	for dados: Array in [[comecar, "Começar", 480.0, 560.0, 320.0], [voltar, "Voltar", 560.0, 626.0, 160.0]]:
		var botao: Button = dados[0]
		botao.name = dados[1]
		botao.text = dados[1]
		botao.position = Vector2(dados[2], dados[3])
		botao.size = Vector2(dados[4], 52)
		botao.add_theme_font_size_override("font_size", 26)
		add_child(botao)
	comecar.pressed.connect(func() -> void: jogo.comecar(false, modo))
	voltar.pressed.connect(fechar)


func abrir(novo_modo: String) -> void:
	modo = novo_modo
	_titulo.text = TITULOS[modo]
	_mostrar_resto_do_menu(false)
	show()
	_montar()
	(comecar if not comecar.disabled else voltar).grab_focus()


func fechar() -> void:
	hide()
	_mostrar_resto_do_menu(true)
	var botao: Button = get_parent().get_node(modo.capitalize())
	if botao.is_visible_in_tree():
		botao.grab_focus()


## Escondidos, os botões de trás não pegam o foco do teclado.
func _mostrar_resto_do_menu(mostrar: bool) -> void:
	for filho in get_parent().get_children():
		if filho != self:
			filho.visible = mostrar


func _unhandled_input(evento: InputEvent) -> void:
	if is_visible_in_tree() and (evento.is_action_pressed("menu") or evento.is_action_pressed("ui_cancel")):
		fechar()
		get_viewport().set_input_as_handled()


func adicionar(e_bot: bool) -> void:
	if vagas[modo].size() >= VAGAS:
		return
	var pessoas: int = vagas[modo].filter(func(v: Dictionary) -> bool: return not v.bot).size()
	var skin := "" if e_bot or pessoas > 1 else Skins.escolhida(pessoas)
	vagas[modo].append({"bot": e_bot, "skin": skin})
	_guardar()
	_montar()


func tirar(i: int) -> void:
	vagas[modo].remove_at(i)
	_guardar()
	_montar()


func _montar() -> void:
	for filho in _cartoes.get_children():
		_cartoes.remove_child(filho)
		filho.queue_free()
	var lista: Array = vagas[modo]
	for i in VAGAS:
		var cartao := ColorRect.new()
		cartao.name = "Vaga%d" % (i + 1)
		cartao.color = Color(1, 1, 1, 0.07)
		cartao.position = Vector2(60 + i * 295, 190)
		cartao.size = Vector2(275, 340)
		_cartoes.add_child(cartao)
		if i >= lista.size():
			_botao(cartao, "Jogador", "+ Jogador", 110.0, adicionar.bind(false))
			_botao(cartao, "Bot", "+ Bot", 180.0, adicionar.bind(true))
			continue
		var vaga: Dictionary = lista[i]
		var ordem: int = lista.slice(0, i).filter(func(v: Dictionary) -> bool: return v.bot == vaga.bot).size()
		_texto(cartao, "%s %d" % ["Bot" if vaga.bot else "Player", ordem + 1], 14.0, 24)
		var seletor := SeletorSkin.new()
		seletor.name = "Skin"
		seletor.vaga = vaga
		seletor.cor = jogo.cor_da_vaga(i, vaga.bot)
		seletor.position = Vector2(7, 55)
		seletor.mudou.connect(_guardar)
		cartao.add_child(seletor)
		var como := _texto(cartao, "Joga sozinho" if vaga.bot else jogo.controles(ordem, vaga.get("dash_no_pulo", true)), 190.0, 15)
		if not vaga.bot:
			_opcao_do_dash(cartao, vaga, como, ordem)
		_botao(cartao, "Tirar", "Tirar", 282.0, tirar.bind(i))
	comecar.disabled = lista.size() < MINIMO[modo]
	comecar.text = "Começar" if not comecar.disabled else "Faltam participantes"


func _botao(pai: Control, nome: String, texto: String, y: float, ao_apertar: Callable) -> void:
	var botao := Button.new()
	botao.name = nome
	botao.text = texto
	botao.position = Vector2(48, y)
	botao.size = Vector2(180, 46)
	botao.add_theme_font_size_override("font_size", 22)
	# Deixa o aperto terminar antes de refazer os cartões.
	botao.pressed.connect(ao_apertar, CONNECT_DEFERRED)
	pai.add_child(botao)


## Marcada, apertar pulo no ar dá o dash; desmarcada, o dash tem botão próprio.
func _opcao_do_dash(pai: Control, vaga: Dictionary, como: Label, ordem: int) -> void:
	var caixa := CheckButton.new()
	caixa.name = "DashNoPulo"
	caixa.text = "Dash no botão de pulo"
	caixa.button_pressed = vaga.get("dash_no_pulo", true)
	caixa.position = Vector2(25, 251)
	caixa.size = Vector2(225, 28)
	caixa.add_theme_font_size_override("font_size", 16)
	caixa.toggled.connect(func(marcada: bool) -> void:
		vaga.dash_no_pulo = marcada
		como.text = jogo.controles(ordem, marcada)
		_guardar())
	pai.add_child(caixa)


func _texto(pai: Control, texto: String, y: float, tamanho: int) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.position = Vector2(5, y)
	rotulo.size = Vector2(265, 30)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.add_theme_font_size_override("font_size", tamanho)
	pai.add_child(rotulo)
	return rotulo


func _carregar() -> void:
	vagas = {
		"aventura": [{"bot": false, "skin": Skins.escolhida(0)}, {"bot": true, "skin": ""}],
		"versus": [{"bot": false, "skin": Skins.escolhida(0)}, {"bot": false, "skin": Skins.escolhida(1)}],
	}
	var arquivo := ConfigFile.new()
	if arquivo.load(ARQUIVO) != OK:
		return
	for m: String in vagas:
		var guardadas: Array = arquivo.get_value("vagas", m, vagas[m])
		vagas[m] = guardadas.slice(0, VAGAS)
		for vaga: Dictionary in vagas[m]:
			if vaga.skin not in Skins.lista():
				vaga.skin = ""


func _guardar() -> void:
	if not jogo.salvar_recorde: # Os testes não mexem no que foi guardado.
		return
	var arquivo := ConfigFile.new()
	for m: String in vagas:
		arquivo.set_value("vagas", m, vagas[m])
	arquivo.save(ARQUIVO)
