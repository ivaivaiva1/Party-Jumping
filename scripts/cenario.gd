extends Node2D
## Fundo dos mundos. Na floresta desenha pinheiros, troncos, mato e vagalumes.

const CHAO := 720.0
const VAGALUMES := 16
## true troca os pinheiros pelo "Autumn Forest" do pack Seasonal Tilesets de
## GrafxKid (CC0, em assets/seasonal-tilesets).
const FUNDO_DO_PACK := false
const PASTA := "res://assets/seasonal-tilesets/2 - Autumn Forest/Background parts/"
const ESCALA := 4.0 ## Cada ponto da arte vira um quadrado de 4x4 na tela de 1280x720.
const BASE := -112.0 ## A arte tem 208 de altura: assim o pé dela encosta no pé da tela.
## Do fundo para a frente. "y" é onde fica o alto da camada; "cor" escurece a
## arte, que no original é clara demais para ver o jogador e as plataformas.
const CAMADAS := [
	{"arte": preload(PASTA + "6 - Distant_trees.png"), "y": BASE, "cor": Color(0.28, 0.26, 0.4)},
	{"arte": preload(PASTA + "5 - Tree_row_BG_2.png"), "y": BASE, "cor": Color(0.29, 0.25, 0.37)},
	{"arte": preload(PASTA + "4 - Tree_row_BG_1.png"), "y": BASE, "cor": Color(0.31, 0.26, 0.36)},
	{"arte": preload(PASTA + "3 - Bottom_leaf_piles.png"), "y": BASE, "cor": Color(0.4, 0.34, 0.42)},
	{"arte": preload(PASTA + "2 - Trees.png"), "y": 40.0, "cor": Color(0.46, 0.4, 0.48)},
	{"arte": preload(PASTA + "1 - Leaf_top.png"), "y": 0.0, "cor": Color(0.55, 0.48, 0.55)},
]

var _cor_fundo := Color.BLACK
var _floresta := false
var _circo := false
var _praia := false
var _estrelas := false
var _tempo := 0.0


func mostrar(mundo: Dictionary) -> void:
	_cor_fundo = mundo.fundo
	_floresta = mundo.floresta
	_circo = mundo.get("circo", false)
	_praia = mundo.get("praia", false)
	_estrelas = mundo.get("estrelas", false)
	queue_redraw()
	# Surge aos poucos a partir do preto.
	modulate = Color.BLACK
	create_tween().tween_property(self, "modulate", Color.WHITE, 1.2)


func _process(delta: float) -> void:
	if _floresta or _circo or _praia or _estrelas:
		_tempo += delta
		$Vagalumes.queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Pixel art sem borrar.
	$Vagalumes.draw.connect(_desenhar_vagalumes)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), _cor_fundo)
	$Vagalumes.visible = _floresta or _circo or _praia or _estrelas
	if _estrelas:
		_desenhar_ceu()
	if _praia:
		_desenhar_praia()
	if _circo:
		_desenhar_lona()
	if not _floresta:
		return
	if FUNDO_DO_PACK:
		_desenhar_pack()
		return
	# Semente fixa: a floresta é sempre a mesma.
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	for i in 17:
		_pinheiro(i * 82.0 + sorte.randf_range(-20, 20), sorte.randf_range(330, 470), 120.0, Color(0.045, 0.135, 0.1))
	for i in 11:
		_pinheiro(i * 128.0 + sorte.randf_range(-30, 30), sorte.randf_range(210, 320), 140.0, Color(0.055, 0.175, 0.12))
	# Troncos grandes nas laterais, com copa no alto.
	for x: float in [-10.0, 1230.0]:
		draw_rect(Rect2(x, 0, 60, CHAO), Color(0.1, 0.085, 0.06))
	for i in 15:
		var x := i * 92.0
		var r := sorte.randf_range(45, 80)
		var borda := absf(x - 640.0) / 640.0
		_folhagem(Vector2(x, -30.0 + borda * 35.0), r, Color(0.06, 0.2, 0.12))
	for i in 65:
		var x := i * 20.0
		var h := sorte.randf_range(12, 34)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - 12, CHAO), Vector2(x + sorte.randf_range(-6, 6), CHAO - h), Vector2(x + 12, CHAO)]), Color(0.08, 0.26, 0.14))


func _pinheiro(x: float, altura: float, largura: float, cor: Color) -> void:
	draw_rect(Rect2(x - 6, CHAO - altura * 0.25, 12, altura * 0.25), cor.darkened(0.3))
	for i in 3:
		var base := CHAO - altura * (0.15 + i * 0.25)
		var meia := largura * (0.5 - i * 0.12)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x - meia, base), Vector2(x, base - altura * 0.38), Vector2(x + meia, base)]), cor)


func _folhagem(centro: Vector2, raio: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 8:
		pontos.append(centro + Vector2.from_angle(TAU * i / 8.0) * raio)
	draw_colored_polygon(pontos, cor)


func _desenhar_pack() -> void:
	for camada: Dictionary in CAMADAS:
		var arte: Texture2D = camada.arte
		var tamanho := arte.get_size() * ESCALA
		# Repete lado a lado até cobrir a tela.
		for i in ceili(1280.0 / tamanho.x):
			draw_texture_rect(arte, Rect2(Vector2(i * tamanho.x, camada.y), tamanho), false, camada.cor)


## Lona listrada do circo, aberta a partir do alto. Escura para o jogador e as
## plataformas aparecerem bem.
func _desenhar_lona() -> void:
	var pico := Vector2(640, -260)
	for i in range(-8, 9, 2):
		draw_colored_polygon(PackedVector2Array([
			pico, Vector2(640 + i * 130.0 + 65.0, CHAO), Vector2(640 + i * 130.0 - 65.0, CHAO)]), Color(0.22, 0.14, 0.13))
	# Babado no alto, como a beirada da lona.
	for i in 16:
		var cor := Color(0.36, 0.07, 0.09) if i % 2 == 0 else Color(0.4, 0.3, 0.24)
		draw_rect(Rect2(i * 80.0, 0, 80, 22), cor)
		draw_circle(Vector2(i * 80.0 + 40.0, 22), 40.0 * 0.5, cor)
	# Muro baixo do picadeiro.
	draw_rect(Rect2(0, CHAO - 34.0, 1280, 34), Color(0.3, 0.07, 0.09))
	draw_rect(Rect2(0, CHAO - 34.0, 1280, 5), Color(0.55, 0.4, 0.16))
	for i in 17:
		_estrela(Vector2(i * 80.0, CHAO - 14.0), 8.0, Color(0.55, 0.4, 0.16))


func _estrela(centro: Vector2, raio: float, cor: Color) -> void:
	var pontos := PackedVector2Array()
	for i in 10:
		var r := raio if i % 2 == 0 else raio * 0.45
		pontos.append(centro + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * r)
	draw_colored_polygon(pontos, cor)


## Sol, mar, areia e coqueiros nas laterais. Tudo apagado, para o jogador e as
## plataformas aparecerem bem.
func _desenhar_praia() -> void:
	draw_rect(Rect2(0, 330, 1280, 180), Color(0.16, 0.35, 0.48)) # Céu perto do mar.
	draw_circle(Vector2(1040, 190), 92.0, Color(1.0, 0.8, 0.45, 0.18))
	draw_circle(Vector2(1040, 190), 62.0, Color(0.95, 0.76, 0.42))
	draw_rect(Rect2(0, 510, 1280, 210), Color(0.06, 0.23, 0.34)) # Mar.
	draw_rect(Rect2(0, CHAO - 46.0, 1280, 46), Color(0.46, 0.37, 0.23)) # Areia.
	for lado: float in [1.0, -1.0]:
		var pe := Vector2(640.0 - lado * 590.0, CHAO - 30.0)
		var topo := pe + Vector2(lado * 70.0, -300.0)
		draw_polyline(PackedVector2Array([pe, pe + Vector2(lado * 14.0, -110), pe + Vector2(lado * 40.0, -215), topo]),
			Color(0.2, 0.14, 0.1), 18.0)
		for angulo: float in [-2.9, -2.3, -1.6, -0.9, -0.2, 0.45]:
			var ponta := topo + Vector2.from_angle(angulo) * 120.0 + Vector2(0, 34)
			draw_colored_polygon(PackedVector2Array([
				topo, topo + Vector2.from_angle(angulo) * 75.0 + Vector2(0, -14), ponta,
				topo + Vector2.from_angle(angulo) * 55.0 + Vector2(0, 14)]), Color(0.08, 0.27, 0.19))


## Fundo escuro, só com pontinhos de estrela.
func _desenhar_ceu() -> void:
	# Semente fixa: o céu é sempre o mesmo.
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 11
	for i in 130:
		var p := Vector2(sorte.randf_range(0, 1280), sorte.randf_range(0, CHAO))
		draw_rect(Rect2(p, Vector2(2, 2)), Color(0.85, 0.88, 1.0, sorte.randf_range(0.15, 0.45)))


func _desenhar_ondas() -> void:
	for linha in 4:
		var onda := PackedVector2Array()
		var y := 514.0 + linha * 46.0
		for i in 65:
			var x := i * 20.0
			onda.append(Vector2(x, y + sin(x * 0.03 + _tempo * (1.2 + linha * 0.25) + linha * 2.0) * 4.0))
		$Vagalumes.draw_polyline(onda, Color(0.8, 0.95, 1.0, 0.2 if linha == 3 else 0.12), 3.0)


## Só enfeite: fios de lâmpadas piscando e bandeirinhas, apagados para não
## confundir com o que se joga.
func _desenhar_luzes() -> void:
	var cores := [Color(1.0, 0.8, 0.3), Color(1.0, 0.4, 0.4), Color(0.4, 0.8, 1.0)]
	for vao in 4:
		var fio := PackedVector2Array()
		for i in 9:
			var p := i / 8.0
			fio.append(Vector2((vao + p) * 320.0, 44.0 + sin(p * PI) * 42.0))
		$Vagalumes.draw_polyline(fio, Color(1, 1, 1, 0.15), 1.5)
		for i in range(1, 8):
			var cor: Color = cores[(vao * 7 + i) % cores.size()]
			var brilho := 0.35 + 0.2 * sin(_tempo * 3.0 + vao * 2.0 + i * 2.3)
			if i % 2 == 0:
				$Vagalumes.draw_colored_polygon(PackedVector2Array([
					fio[i] + Vector2(-9, 0), fio[i] + Vector2(9, 0), fio[i] + Vector2(0, 18)]), Color(cor, 0.3))
				continue
			$Vagalumes.draw_circle(fio[i] + Vector2(0, 5), 9.0, Color(cor, brilho * 0.25))
			$Vagalumes.draw_circle(fio[i] + Vector2(0, 5), 3.5, Color(cor, brilho + 0.2))


func _desenhar_vagalumes() -> void:
	if _estrelas:
		return # Só os pontinhos parados.
	if _praia:
		_desenhar_ondas()
		return
	if _circo:
		_desenhar_luzes()
		return
	for i in VAGALUMES:
		var base := Vector2(fmod(i * 397.0, 1200.0) + 40.0, 260.0 + fmod(i * 173.0, 400.0))
		var p := base + Vector2(sin(_tempo * 0.5 + i) * 40.0, cos(_tempo * 0.7 + i * 2.0) * 25.0)
		var brilho := 0.25 + 0.25 * sin(_tempo * 2.0 + i * 1.7)
		$Vagalumes.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.85, 1.0, 0.45, brilho))
