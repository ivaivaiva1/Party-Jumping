@tool # O mostruário da cena jogo usa no editor.
extends RefCounted
## Skins do jogador. Cada pasta em res://skins é uma skin, com as tiras de
## quadros de 32x32 do Sprite Pack 8 ("Idle (32 x 32).png" etc.). "" é o quadrado.

const PASTA := "res://skins"
const ARQUIVO := "user://skin.cfg"
const LADO := 32 ## Tamanho comum do quadro; alguns personagens usam 16.
const ESCALA_PADRAO := 1.5
## Continuam na pasta, mas não aparecem no jogo nem no mostruário.
const FORA_DO_JOGO := ["8 - Chi Chi the Bird"]
## Desenhados olhando para a esquerda; os outros do pack olham para a direita.
const OLHAM_PARA_A_ESQUERDA := ["6 - Rolling Nero", "8 - Chi Chi the Bird"]
## Pastas fora do padrão do pack: tiras "idle_coco.png", sem a medida no nome.
## O valor é a largura de cada quadro (a altura é a da própria tira).
const LARGURAS := {"Coco_anim": 22}
## Parados, usam a mesma animação de quando andam.
const PARADO_COMO_ANDANDO := ["5 - Vessa"]
## Nome mostrado, quando o da pasta não serve.
const NOMES := {"Coco_anim": "Coco"}
## A bolha de proteção sem ajuste: centrada no corpo, a 16 pontos dos pés.
const RAIO_BOLHA := 31.0
const CENTRO_BOLHA := Vector2(0, -16)
const COR_BOLHA := Color(0.45, 0.88, 1.0)
const OPACIDADE_BOLHA := 0.7 ## 30% transparente.
const ALTURA_DE_VOO := 5.0 ## Quanto quem voa fica acima do chão, em pontos do desenho.
## Nome da animação: arquivos aceitos (cada personagem do pack chama de um
## jeito; vale o primeiro que existir), quadros por segundo e se repete.
const ANIMACOES := {
	"parado": [["Idle", "Idle_1", "Idle_Dance", "Floating", "Standing", "Rolling", "idle"], 8.0, true],
	"andando": [["Walking", "Running", "Cartwheeling_Movement", "Flapping_Wings", "walk-run"], 12.0, true],
	"impulso": [["Jump_Start"], 16.0, false],
	"subindo": [["Jumping", "Jump", "Flapping_Wings", "jump"], 10.0, false],
	"queda_inicio": [["Falling_Start"], 12.0, false],
	"caindo": [["Falling", "fall"], 8.0, true],
	"pouso": [["Landing", "Landed", "land"], 16.0, false],
	"escalando": [["Climbing"], 8.0, true],
}

static var escalas := {} ## Por nome, o que foi ajustado na cena jogo.
static var deslocamentos := {} ## O "offset" de cada uma, ajustado lá também.
static var bolhas := {} ## Por nome: [centro a partir dos pés, escala].
static var _textura_bolha: ImageTexture
static var _atuais: Array[String] = ["", ""] ## A escolhida por cada player.
static var _carregada := false
static var _cache := {}


static func lista() -> Array[String]:
	var nomes: Array[String] = [""]
	for item in ResourceLoader.list_directory(PASTA):
		if item.ends_with("/") and item.trim_suffix("/") not in FORA_DO_JOGO:
			nomes.append(item.trim_suffix("/"))
	return nomes


## "jogador" é 0 para o player 1 e 1 para o player 2.
static func escolhida(jogador := 0) -> String:
	if not _carregada:
		_carregada = true
		var arquivo := ConfigFile.new()
		if arquivo.load(ARQUIVO) == OK:
			for i in _atuais.size():
				var nome: String = arquivo.get_value("skin", _chave(i), "")
				_atuais[i] = nome if nome in lista() else ""
	return _atuais[jogador]


static func _chave(jogador: int) -> String:
	return "nome" if jogador == 0 else "nome_2"


## "3 - Armand" aparece só como "Armand".
static func nome_visivel(nome: String) -> String:
	if NOMES.has(nome):
		return NOMES[nome]
	return nome.get_slice(" - ", nome.get_slice_count(" - ") - 1)


static func escala(nome: String) -> Vector2:
	return escalas.get(nome, Vector2.ONE * ESCALA_PADRAO)


## Pés na origem; quem voa fica um pouco acima.
static func deslocamento_padrao(f: SpriteFrames) -> Vector2:
	return Vector2(0, -f.get_meta("lado", LADO) / 2.0 - f.get_meta("voo", 0.0))


static func bolha(nome: String) -> Array:
	return bolhas.get(nome, [CENTRO_BOLHA, Vector2.ONE])


## A mesma bolha do jogo, em imagem, para dar para clicar e redimensionar no editor.
static func textura_bolha() -> ImageTexture:
	if _textura_bolha:
		return _textura_bolha
	var lado := int(RAIO_BOLHA) * 2 + 4
	var imagem := Image.create_empty(lado, lado, false, Image.FORMAT_RGBA8)
	for y in lado:
		for x in lado:
			var p := Vector2(x + 0.5, y + 0.5) - Vector2.ONE * lado / 2.0
			var d := p.length()
			var a := fposmod(p.angle(), TAU)
			if absf(d - RAIO_BOLHA) <= 1.0:
				imagem.set_pixel(x, y, Color(COR_BOLHA, 0.9))
			elif absf(d - (RAIO_BOLHA - 6.0)) <= 1.5 and a > PI * 1.08 and a < PI * 1.42:
				imagem.set_pixel(x, y, Color(1, 1, 1, 0.85))
			elif d < RAIO_BOLHA:
				imagem.set_pixel(x, y, Color(COR_BOLHA, 0.16))
	_textura_bolha = ImageTexture.create_from_image(imagem)
	return _textura_bolha


static func deslocamento(nome: String) -> Vector2:
	return deslocamentos[nome] if deslocamentos.has(nome) else deslocamento_padrao(quadros(nome))


## Passa para a skin seguinte (1) ou anterior (-1) e guarda a escolha.
static func trocar(passo: int, jogador := 0) -> void:
	var nomes := lista()
	_atuais[jogador] = nomes[posmod(nomes.find(escolhida(jogador)) + passo, nomes.size())]
	var arquivo := ConfigFile.new()
	for i in _atuais.size():
		arquivo.set_value("skin", _chave(i), _atuais[i])
	arquivo.save(ARQUIVO)


static func quadros(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var f := SpriteFrames.new()
	f.set_meta("ao_contrario", nome in OLHAM_PARA_A_ESQUERDA)
	for animacao: String in ANIMACOES:
		var dados: Array = ANIMACOES[animacao]
		if animacao == "parado" and nome in PARADO_COMO_ANDANDO:
			dados = ANIMACOES["andando"]
		# Quem tem asas bate elas o tempo todo, e não toca o chão.
		var asas := _tira(nome, ["Flapping_Wings"])
		var tira := asas if asas else _tira(nome, dados[0])
		if asas:
			f.set_meta("voo", ALTURA_DE_VOO)
		if tira == null:
			continue
		f.add_animation(animacao)
		f.set_animation_speed(animacao, dados[1])
		# Bater de asas se repete enquanto durar, mesmo na subida.
		f.set_animation_loop(animacao, dados[2] or "Flapping" in (tira as Resource).resource_path)
		var lado := tira.get_height()
		var largura: int = LARGURAS.get(nome, lado) # No pack são quadrados.
		f.set_meta("lado", lado)
		for i in tira.get_width() / largura:
			f.add_frame(animacao, _quadro(tira, i, largura))
	_piscar(nome, f)
	_cache[nome] = f
	return f


static func _quadro(tira: Texture2D, i: int, largura: int) -> AtlasTexture:
	var quadro := AtlasTexture.new()
	quadro.atlas = tira
	quadro.region = Rect2(i * largura, 0, largura, tira.get_height())
	return quadro


## Quem tem uma tira "idle_blink" pisca de vez em quando, parado.
static func _piscar(nome: String, f: SpriteFrames) -> void:
	var piscada := _tira(nome, ["idle_blink"])
	if piscada == null or not f.has_animation("parado"):
		return
	var parado: Array[Texture2D] = []
	for i in f.get_frame_count("parado"):
		parado.append(f.get_frame_texture("parado", i))
	for vez in 3:
		for quadro in parado:
			f.add_frame("parado", quadro)
	f.add_frame("parado", _quadro(piscada, 0, LARGURAS.get(nome, piscada.get_height())))


static func _tira(nome: String, arquivos: Array) -> Texture2D:
	var pasta := "%s/%s" % [PASTA, nome]
	var tiras := {} # Nome da animação no pack -> arquivo.
	for item in ResourceLoader.list_directory(pasta):
		var curto := ""
		for medida: String in [" (32 x 32).png", " (16 x 16).png"]:
			if item.ends_with(medida):
				curto = item.trim_suffix(medida)
		if curto == "" and LARGURAS.has(nome) and item.ends_with(".png"):
			curto = item.trim_suffix(".png").rsplit("_", true, 1)[0]
		if curto == "":
			continue
		# Alguns vêm como "10 - Blankey_Floating".
		if " - " in curto:
			curto = curto.get_slice(" - ", 1)
			curto = curto.substr(curto.find("_") + 1)
		tiras[curto] = "%s/%s" % [pasta, item]
	for arquivo: String in arquivos:
		if tiras.has(arquivo):
			return load(tiras[arquivo])
	return null
