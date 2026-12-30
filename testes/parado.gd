extends SceneTree
## Uma pessoa no teclado e os quatro bots, no mesmo barril. Ela aperta Espaço e
## larga tudo (no azul, só dá o dash quando a força acaba). Todos precisam fazer
## o mesmo caminho e pousar na plataforma.
## Uso: ... -s testes/parado.gd -- 1 60 (semente e dificuldade).

const LIMITE_MS := 30000

var _jogo: Node
var _contas := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) if args.size() > 0 else 1)
	_jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(_jogo)
	_jogo.salvar_recorde = false
	_jogo.quantos_bots = 4
	_jogo.bolha_ligada = true
	await process_frame
	_jogo.mundo_inicial = 1
	_jogo.dificuldade_fixa = float(args[1]) if args.size() > 1 else 60.0
	var falhas := 0
	while Time.get_ticks_msec() < LIMITE_MS:
		falhas += await _um_barril()
	print("Mesmo barril: %s  falhas %d" % [_contas, falhas])
	quit(int(falhas > 0))


func _um_barril() -> int:
	_jogo.comecar(true)
	await _quadros(2)
	_jogo._proxima.free()
	while not _jogo._criar_barril():
		_jogo._proxima = Node2D.new()
	var b: Barril = _jogo._proxima
	var tipo := "azul" if b.exige_dash else "normal"
	var pessoa: Jogador = _jogo.em_campo[0]
	pessoa.bot = null
	for j: Jogador in _jogo.em_campo:
		j.sem_barril = 0.0
		j.entrar_no_barril(b)
	_jogo._atual.durar(0.0)
	b.durar(6.0)
	await _quadros(4)
	var alvo: Plataforma = b.plataforma
	alvo.durar(8.0)
	var dash := b.dash
	var caminhos := {}
	var pousou := {}
	var deu_dash := false
	_tecla(KEY_SPACE, true)
	for i in 150:
		await _quadros(1)
		if i == 3:
			_tecla(KEY_SPACE, false)
		for k in 4:
			var j: Jogador = _jogo.em_campo[k]
			if j.escondido() or pousou.has(k):
				continue
			if j.estado.no_chao:
				pousou[k] = j.apoio == alvo
				continue
			if not caminhos.has(k):
				caminhos[k] = PackedVector2Array()
			caminhos[k].append(j.position)
		if dash != Vector2.ZERO and not deu_dash and not pessoa.escondido() and pessoa.estado.forca_barril <= 0.0:
			deu_dash = true
			_setas(dash, true)
			_tecla(KEY_SHIFT, true)
			await _quadros(1)
			caminhos[0].append(pessoa.position)
			_setas(dash, false)
			_tecla(KEY_SHIFT, false)
		if pousou.size() == 4:
			break
	pessoa.bot = pessoa.cerebro
	var falhas := 0
	for k in 4:
		if not pousou.get(k, false):
			falhas += 1
			print("FALHA %s: %s não pousou na plataforma" % [tipo, "a pessoa" if k == 0 else "um bot"])
	for k in range(1, 4):
		if tipo == "normal" and caminhos.get(k) != caminhos.get(0):
			falhas += 1
			print("FALHA normal: o caminho do bot não é o da pessoa")
	_contas[tipo] = _contas.get(tipo, 0) + 1
	return falhas


func _setas(para: Vector2, apertada: bool) -> void:
	_tecla(KEY_D if para.x > 0.0 else KEY_A, apertada)
	if para.y < 0.0:
		_tecla(KEY_W, apertada)


func _quadros(n: int) -> void:
	for i in n:
		await physics_frame


func _tecla(codigo: Key, apertada: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = codigo
	e.keycode = codigo
	e.pressed = apertada
	Input.parse_input_event(e)
