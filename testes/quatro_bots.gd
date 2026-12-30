extends SceneTree
## Quatro bots na mesma partida: confere se barril, cipó e tronco servem para
## todos e quanto tempo cada quadro leva. Uso: ... -s testes/quatro_bots.gd -- 1 1
## (semente e mundo inicial). Para sozinho depois de LIMITE_MS de relógio.

const LIMITE_MS := 30000

var _jogo: Node
var _partidas: Array[String] = []
var _juntos := {"barril": 0, "cipó": 0, "tronco": 0} ## Máximo ao mesmo tempo.
var _tempos: Array[float] = []
var _presos := 0
var _antes := 0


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
	_jogo.partida_acabou.connect(func(_p: int) -> void:
		_partidas.append("%.0f s: %s" % [_jogo._tempo_total, _jogo.em_campo.map(func(j: Jogador) -> String: return j.fim)]))
	_jogo.comecar(true)
	physics_frame.connect(_conferir)


func _conferir() -> void:
	var agora := Time.get_ticks_usec()
	if _antes > 0:
		_tempos.append((agora - _antes) / 1000.0)
	_antes = agora
	var conta := {"barril": 0, "cipó": 0, "tronco": 0}
	for j: Jogador in _jogo.em_campo:
		if j.ativo:
			conta["barril"] += int(j.escondido())
			conta["cipó"] += int(j.no_cipo())
			conta["tronco"] += int(j.tronco != null)
			_presos += int(not j.escondido() and not j._corpo.visible)
	for nome: String in conta:
		_juntos[nome] = maxi(_juntos[nome], conta[nome])
	if Time.get_ticks_msec() > LIMITE_MS:
		_tempos.sort()
		print("Partidas: ", _partidas)
		print("Agora: %.0f s, mundo %d, pontos %s, vivos %d" % [_jogo._tempo_total, _jogo.mundo + 1,
			_jogo.em_campo.map(func(j: Jogador) -> String: return "%d %s" % [j.pontos, j.fim]), _jogo.em_campo.filter(func(j: Jogador) -> bool: return j.ativo).size()])
		print("Máximo ao mesmo tempo: ", _juntos, "  invisíveis fora do barril: ", _presos)
		print("Quadro: típico %.2f ms, 99%% até %.2f ms, pior %.2f ms" % [_tempos[_tempos.size() / 2], _tempos[int(_tempos.size() * 0.99)], _tempos[-1]])
		quit()
