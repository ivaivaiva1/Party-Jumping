extends SceneTree
## Joga com os quatro bots e confere cada cipó que nasce: ele precisa vir para a
## plataforma atual até chegar do lado dela.
## Uso: ... -s testes/cipo.gd -- 1 60 (semente e dificuldade).

const LIMITE_MS := 30000

var _jogo: Node
var _vistos := {}
var _contrarios := 0
var _ritmos: Array[float] = []
var _chegadas: Array[float] = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) if args.size() > 0 else 1)
	_jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(_jogo)
	_jogo.salvar_recorde = false
	await process_frame
	_jogo.mundo_inicial = 1
	_jogo.dificuldade_fixa = float(args[1]) if args.size() > 1 else -1.0
	_jogo.comecar(true)
	physics_frame.connect(_conferir)


func _conferir() -> void:
	for c in _jogo._objetos.get_children():
		if not c is Cipo or _vistos.has(c.get_instance_id()):
			continue
		_vistos[c.get_instance_id()] = true
		var para: float = signf(_jogo._atual.position.x - c.position.x)
		var chegada := 0.0
		while chegada < 3.0 and c.velocidade(chegada).x * para > 0.0:
			chegada += 1.0 / 60.0
		_contrarios += int(chegada < 0.1)
		_chegadas.append(chegada)
		_ritmos.append(c.periodo / Cipo.periodo_para(c.comprimento))
	if Time.get_ticks_msec() > LIMITE_MS:
		_ritmos.sort()
		_chegadas.sort()
		var n := _ritmos.size()
		print("Cipós: %d  nasceram indo para o lado contrário: %d  chegam à atual em %.2f s (de %.2f a %.2f)  ritmo: %.2f vezes o natural (10%% a 90%%: %.2f a %.2f, extremos %.2f e %.2f)" % [
			n, _contrarios, _chegadas[n / 2], _chegadas[0], _chegadas[-1], _ritmos[n / 2], _ritmos[n / 10], _ritmos[n * 9 / 10], _ritmos[0], _ritmos[-1]])
		quit(int(_contrarios > 0))
