extends SceneTree
## Um bot joga sem janela. Mostra o ritmo por trecho do mundo, como ele usou as
## entidades e onde morreu. O alcance é conferido em pior_caso.gd.
## Uso: ... -s testes/medir_bot.gd -- 200 1 1 (partidas, semente, mundo inicial).

const LIMITE_MS := 30000

var _total := 20
var _jogo: Node
var _fim := false
var _pontos: Array[int] = []
var _mundos := 0
var _salvos := 0
var _maximo := 0
var _barril_exige := false
var _sem_forca := 0.0
var _no_voo := false
var _dashes: Array[String] = []
var _ritmos := {}
var _passos := {} ## Por tipo: quantos nasceram e quantos ele usou.
var _vista: Node2D = null
var _ultimo := "" ## O último passo usado.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_total = int(args[0])
	seed(int(args[1]) if args.size() > 1 else 1)
	_jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(_jogo)
	_jogo.salvar_recorde = false
	_jogo.quantos_bots = 1
	_jogo.mundo_inicial = int(args[2]) if args.size() > 2 else 0
	_jogo.mundo_completo.connect(func() -> void: _mundos += 1)
	_jogo.partida_acabou.connect(_ao_acabar)
	await process_frame
	_jogo.jogador.bolha.salvou.connect(func() -> void:
		_salvos += 1
		print("BOLHA t=%.0f depois de %s" % [_jogo.tempo_mundo, _ultimo]))
	_jogo.jogador.pousou.connect(func(p: Node2D) -> void:
		if not p.has_meta("usado"):
			p.set_meta("usado", true)
			_ultimo = _tipo(p)
			_passos[_ultimo] = _passos.get(_ultimo, Vector2i.ZERO) + Vector2i(0, 1))
	physics_frame.connect(_conferir)
	physics_frame.connect(_ver_dash)
	_jogo.comecar(true)


## Do disparo até o dash: quanto tempo depois de a força acabar o bot dá o dash.
func _ver_dash() -> void:
	var j: Jogador = _jogo.jogador
	if j.escondido():
		_barril_exige = j._barril.exige_dash
		_sem_forca = 0.0
		_no_voo = true
	elif _no_voo:
		if j.estado.dash_restante > 0.0:
			_dashes.append("%s %.2f" % ["pedido" if _barril_exige else "livre", _sem_forca])
			_no_voo = false
		elif j.estado.no_chao:
			_dashes.append("pedido, sem dash" if _barril_exige else "livre, sem dash")
			_no_voo = false
		elif j.estado.forca_barril <= 0.0:
			_sem_forca += 1.0 / 60.0


func _tipo(p: Node2D) -> String:
	return "barril" if p is Barril else "cipó" if p is Cipo else "cachoeira" if p is Cachoeira else "plataforma"


func _conferir() -> void:
	if Time.get_ticks_msec() > LIMITE_MS and not _fim:
		_relatorio()
	if _fim or not _jogo._em_jogo:
		return
	_maximo = maxi(_maximo, (_jogo.plataformas.get_children() + _jogo._objetos.get_children()).filter(
		func(q: Node2D) -> bool: return not q.saindo and not q.is_queued_for_deletion()).size())
	var p: Node2D = _jogo._proxima
	if p == _vista or p == _jogo._atual:
		return
	_vista = p
	_passos[_tipo(p)] = _passos.get(_tipo(p), Vector2i.ZERO) + Vector2i(1, 0)
	if p.ultima:
		return
	var trecho := int(_jogo.tempo_mundo / 20.0) * 20
	if not _ritmos.has(trecho):
		_ritmos[trecho] = []
	_ritmos[trecho].append(p.restante() - _jogo._atual.restante())


func _ao_acabar(pontos: int) -> void:
	print("MORTE t=%.0f mundo=%d depois de %s" % [_jogo.tempo_mundo, _jogo.mundo + 1, _ultimo])
	_pontos.append(pontos)
	if _pontos.size() >= _total and not _fim:
		_relatorio()


func _relatorio() -> void:
	_fim = true
	print("Pontuações: %s  em andamento: %d" % [_pontos, _jogo.pontos])
	print("Mundos completos: %d  máximo na tela: %d  quedas salvas pela bolha: %d" % [_mundos, _maximo, _salvos])
	for tipo: String in _passos:
		print("Nasceram e foram usados, %s: %d e %d" % [tipo, _passos[tipo].x, _passos[tipo].y])
	print("Dash depois do barril: %s" % [_dashes])
	var trechos := _ritmos.keys()
	trechos.sort()
	for trecho: int in trechos:
		var r: Array = _ritmos[trecho]
		r.sort()
		print("Ritmo %d-%d s: menor %.2f  típico %.2f  maior %.2f" % [trecho, trecho + 20, r[0], r[r.size() / 2], r[-1]])
	quit()
