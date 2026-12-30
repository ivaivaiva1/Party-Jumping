extends Node
## Teste das skins: quando um ou dois bots jogam, cada um veste uma skin
## sorteada e troca a cada TROCA segundos. Entrar de novo pelo menu sorteia na
## hora; morrer ou reiniciar não muda a skin nem o relógio.

const Skins := preload("res://scripts/skins.gd")
const TROCA := 30.0
const MAXIMO_DE_BOTS := 2 ## Com mais que isso, cada um fica com a sua cor.

var jogo: Node
var _falta := 0.0
var _saco: Array[String] = [] ## Todas saem uma vez antes de repetir.
var _aviso := Label.new()
var _sorteio := RandomNumberGenerator.new() ## Só das skins.


func _ready() -> void:
	_sorteio.randomize()
	_aviso.position = Vector2(20, 150)
	_aviso.add_theme_font_size_override("font_size", 17)
	jogo.get_node("Interface").add_child(_aviso)
	jogo.get_node("Interface").move_child(_aviso, 0) # Atrás do menu.


func _physics_process(delta: float) -> void:
	var menu: bool = jogo.get_node("Interface/Menu").visible
	var vale: bool = not menu and jogo.bot_ligado and jogo.em_campo.size() <= MAXIMO_DE_BOTS
	_aviso.visible = vale
	if not vale:
		for j: Jogador in jogo.jogadores:
			j.skin_de_teste = ""
		return
	if not jogo.em_campo.any(func(j: Jogador) -> bool: return j.ativo):
		return
	_falta -= delta
	if _falta <= 0.0 or jogo.em_campo.any(func(j: Jogador) -> bool: return j.skin_de_teste == ""):
		_falta = TROCA
		_trocar()
	var linhas: Array[String] = []
	for i in jogo.em_campo.size():
		var nome: String = jogo.em_campo[i].skin_de_teste
		linhas.append("%s: %s" % [jogo.NOMES[i], nome.get_slice(" - ", nome.get_slice_count(" - ") - 1)])
	_aviso.text = "Skins (trocam em %d s)\n%s" % [ceili(_falta), "\n".join(linhas)]


## Sorteia sem repetir a que o bot está usando nem a do outro.
func _trocar() -> void:
	var em_uso: Array[String] = []
	for j: Jogador in jogo.em_campo:
		em_uso.append(j.skin_de_teste)
	for j: Jogador in jogo.em_campo:
		var nome := _tirar(em_uso)
		if nome == "":
			return
		em_uso.append(nome)
		j.vestir(nome)


func _tirar(evitar: Array[String]) -> String:
	for tentativa in 2:
		for i in _saco.size():
			if _saco[i] not in evitar:
				return _saco.pop_at(i)
		_saco = Skins.lista().filter(func(n: String) -> bool: return n != "")
		for i in range(_saco.size() - 1, 0, -1):
			var k := _sorteio.randi_range(0, i)
			var guardada := _saco[i]
			_saco[i] = _saco[k]
			_saco[k] = guardada
	return ""
