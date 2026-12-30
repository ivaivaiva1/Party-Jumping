extends SceneTree
## Os quatro bots jogam e cada saída do barril é comparada, quadro a quadro, com
## um disparo em que ninguém aperta nada. Diz por quanto tempo o caminho é
## idêntico e o que o bot faz depois.
## Uso: ... -s testes/bots_no_barril.gd -- 1 60 2x (semente, dificuldade, 2x).

const LIMITE_MS := 30000

var _jogo: Node
var _voos := {} ## Por jogador, o voo em andamento.
var _travados: Array[float] = []
var _depois := {}
var _escaparam := 0 ## Saíram do caminho com a força ainda agindo.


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
	if args.size() > 2:
		_jogo._acelerar(true)
	physics_frame.connect(_conferir)


func _conferir() -> void:
	for j: Jogador in _jogo.em_campo:
		if j.escondido():
			var b: Barril = j._barril
			_voos[j] = {"livre": null, "quadros": 0, "dash": b.dash, "alvo": b.plataforma}
		elif _voos.has(j):
			_seguir(j, _voos[j])
	if Time.get_ticks_msec() > LIMITE_MS:
		_travados.sort()
		print("Voos: %d  travados de %.3f a %.3f s  saíram do caminho no ar: %d  terminaram: %s" % [
			_travados.size(), _travados[0], _travados[-1], _escaparam, _depois])
		quit(int(_escaparam > 0))


func _seguir(j: Jogador, voo: Dictionary) -> void:
	var e := j.estado
	if voo.livre == null:
		if not e.lancado:
			_voos.erase(j) # O barril sumiu com ele dentro.
			return
		voo.livre = e.copiar()
		return
	var livre: Movimento.Estado = voo.livre
	var c := Movimento.Entrada.new()
	if voo.dash != Vector2.ZERO and livre.dash_disponivel and livre.forca_barril <= 0.0:
		c.dash = true
		c.eixo = voo.dash
	Movimento.passo(livre, c, 1.0 / 60.0)
	livre.pos += livre.vel / 60.0
	Movimento.limitar_lateral(livre)
	if not e.no_chao and e.vel.distance_to(livre.vel) < 0.01 and e.pos.distance_to(livre.pos) < 0.5:
		voo.quadros += 1
		return
	_voos.erase(j)
	_travados.append(voo.quadros / 60.0)
	var fez := "azul: " if voo.dash != Vector2.ZERO else "normal: "
	if e.no_chao:
		fez += "na plataforma" if is_instance_valid(voo.alvo) and j.apoio == voo.alvo else "em outra coisa"
	elif e.pulo_extra:
		fez += "caiu na bolha"
	elif not j.ativo:
		fez += "morreu"
	else:
		_escaparam += 1
		fez += "saiu do caminho"
	_depois[fez] = _depois.get(fez, 0) + 1
