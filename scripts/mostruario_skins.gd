@tool
extends Node2D
## À direita da tela da cena jogo: um nó por skin, para ajustar o tamanho de
## cada uma no editor (scripts/amostra_skin.gd). No jogo não aparece; só entrega
## as escalas. Uma skin nova na pasta ganha o nó dela quando a cena é aberta.

const Skins := preload("res://scripts/skins.gd")
const Amostra := preload("res://scripts/amostra_skin.gd")
const ESPACO := 110.0


func _ready() -> void:
	if Engine.is_editor_hint():
		_tirar_as_de_fora()
		_criar_as_que_faltam()
		return
	for amostra in get_children():
		if amostra.skin in Skins.FORA_DO_JOGO:
			continue
		Skins.escalas[amostra.skin] = amostra.scale
		Skins.deslocamentos[amostra.skin] = amostra.offset
		var bolha := amostra.get_node_or_null("Bolha") as Sprite2D
		if bolha:
			Skins.bolhas[amostra.skin] = [(bolha.position + bolha.offset * bolha.scale) * amostra.scale, bolha.scale * amostra.scale]
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


## O nó de uma skin tirada do jogo sai da cena na próxima vez que ela for salva.
func _tirar_as_de_fora() -> void:
	for amostra in get_children():
		if amostra.skin in Skins.FORA_DO_JOGO:
			remove_child(amostra)
			amostra.queue_free()


func _criar_as_que_faltam() -> void:
	var cena := get_tree().edited_scene_root
	if cena == null or (cena != self and owner != cena):
		return
	var feitas := get_children().map(func(n: Node) -> String: return n.skin)
	for nome in Skins.lista():
		if nome == "" or nome in feitas:
			continue
		var amostra: AnimatedSprite2D = Amostra.new()
		amostra.skin = nome
		amostra.name = nome.validate_node_name()
		amostra.position = Vector2(get_child_count() * ESPACO, 0)
		amostra.scale = Vector2.ONE * Skins.ESCALA_PADRAO
		add_child(amostra)
		amostra.owner = cena
