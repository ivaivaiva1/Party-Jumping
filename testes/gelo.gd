extends SceneTree
## Bots jogam o mundo de gelo em cada modo: confere que o gelo fino quebra no
## tempo certo, que a seguinte já existe e está ao alcance, e que os flocos
## congelam. Uso: ... -s testes/gelo.gd

const MODOS := ["gelo_fino", "escorrega", "trampolim", "bolha", "anel", ""]
const PASSOS_POR_MODO := 1500

var _jogo: Node
var _modo := -1
var _passo := 0
var _mortes := 0
var _rachados := {} ## Plataforma -> passos desde que rachou.
var _quebras: Array[float] = []
var _sem_seguinte := 0
var _fora_de_alcance := 0
var _congelamentos := 0
var _estava := {}
var _pontos := 0
var _aneis_visiveis := 0 ## Quadros com anel na tela depois de todos passarem.
var _nasceu_em := {} ## Bolha -> quanto tinha subido quando o chão nasceu.
var _usos := {} ## Entidades do gelo: "tipo/jogador" que passaram por ela.


func _initialize() -> void:
	seed(3)
	_jogo = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(_jogo)
	_jogo.salvar_recorde = false
	_jogo.quantos_bots = 2
	_jogo.partida_acabou.connect(func(p: int) -> void:
		_mortes += 1
		_pontos = maxi(_pontos, p))
	await process_frame
	for i in Mundos.LISTA.size():
		if Mundos.LISTA[i].get("circo", false):
			_jogo.mundo_inicial = i
	_proximo_modo()
	physics_frame.connect(_conferir)


func _proximo_modo() -> void:
	_modo += 1
	if _modo >= MODOS.size():
		quit()
		return
	_passo = 0
	_mortes = 0
	_pontos = 0
	_congelamentos = 0
	_sem_seguinte = 0
	_fora_de_alcance = 0
	_quebras.clear()
	_rachados.clear()
	_usos.clear()
	_nasceu_em.clear()
	_jogo.objeto_teste = MODOS[_modo]
	_jogo.comecar(true)


func _conferir() -> void:
	if _modo >= MODOS.size():
		return
	_passo += 1
	for p in _rachados.keys():
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			_quebras.append(_rachados[p] / 60.0)
			_rachados.erase(p)
		else:
			_rachados[p] += 1
	for p: Plataforma in _jogo.plataformas.get_children():
		if p.rachado and not p.has_meta("visto") and not p.is_queued_for_deletion():
			p.set_meta("visto", true)
			_rachados[p] = 0
			var seguinte: Plataforma = null
			for q: Plataforma in _jogo.plataformas.get_children():
				if q.ordem == p.ordem + 1 and not q.is_queued_for_deletion():
					seguinte = q
			if seguinte == null and _jogo._objetos.get_children().any(func(o: Node2D) -> bool: return o.ordem == p.ordem + 1):
				pass # A seguinte é um evento, não uma plataforma.
			elif seguinte == null:
				_sem_seguinte += 1
			elif Alcance.esforco(p.position, seguinte.position) > 1.0 or seguinte.restante() <= p.restante():
				_fora_de_alcance += 1
	for j: Jogador in _jogo.jogadores:
		var agora := j.ativo and j.congelado > 0.0
		if agora and not _estava.get(j, false):
			_congelamentos += 1
		_estava[j] = agora
	for o in _jogo._objetos.get_children():
		if o is Anel and o.visible and not o.usaram.is_empty() and _jogo.em_campo.all(func(j: Jogador) -> bool: return not j.ativo or j in o.usaram):
			_aneis_visiveis += 1
	for o in _jogo._objetos.get_children():
		var lista: Array = o.pisaram if o is Trampolim else o.usaram if o is Anel else o.dentro if o is BolhaElevador else []
		for j in lista:
			_usos["%d/%d" % [o.get_instance_id(), j.get_instance_id()]] = true
	for o in _jogo._objetos.get_children():
		if o is BolhaElevador and is_instance_valid(o.plataforma) and not _nasceu_em.has(o.get_instance_id()):
			_nasceu_em[o.get_instance_id()] = o.progresso()
	if _passo >= PASSOS_POR_MODO:
		if MODOS[_modo] == "anel":
			print("quadros com anel visível depois de todos passarem: %d" % _aneis_visiveis)
		if not _nasceu_em.is_empty():
			print("chão depois de %d bolhas: nasceu com %.2f a %.2f da subida" % [_nasceu_em.size(), _nasceu_em.values().min(), _nasceu_em.values().max()])
		var menor := 0.0 if _quebras.is_empty() else _quebras.min() as float
		var maior := 0.0 if _quebras.is_empty() else _quebras.max() as float
		print("modo '%s': partidas perdidas %d, melhor %d, em andamento %d | gelo fino quebrado %d (%.2f a %.2f s), sem seguinte %d, fora de alcance %d | congelamentos %d | usos de evento %d" % [
			MODOS[_modo], _mortes, _pontos, _jogo.pontos, _quebras.size(), menor, maior, _sem_seguinte, _fora_de_alcance, _congelamentos, _usos.size()])
		_proximo_modo()
