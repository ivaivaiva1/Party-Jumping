extends Cachoeira
## Versão alternativa da cachoeira, em teste: a água toma a tela toda, por cima do
## fundo, e cada tronco sai em um lugar sorteado, sempre ao alcance do anterior.
## Ligada por CACHOEIRA_ALT, em scripts/jogo.gd; a original continua em cachoeira.gd.

## Sobre a velocidade da original. Como a altura entre os troncos é a mesma,
## também saem 30% menos troncos por segundo.
const RITMO := 0.7
const SEM_TRONCO_NOVO := 2.0 ## Faltando isto, não entra mais tronco na tela.
const AGUA_ALT := Color(0.32, 0.62, 0.78, 0.22) ## Mais clara: cobre a tela toda.
const DEGRAU_ALT := Vector2(90, 130) ## Altura entre um tronco e o seguinte (mín., máx.).
const LADO := Vector2(100, 240) ## Quanto o seguinte sai para o lado (mín., máx.).
const MARGEM := 80.0 ## Nenhum tronco sai mais perto da borda que isto.


## O primeiro tronco (troncos[0]) passa em "altura" daqui a "tempo", em "novo_x".
## Os outros saem depois, um por vez, cada um acima do anterior. Ela começa só com ele.
func montar(novo_x: float, nova_velocidade: float, altura: float, tempo: float, sorteio: RandomNumberGenerator) -> void:
	x = novo_x
	velocidade = nova_velocidade
	_criar_espuma() # Antes dos troncos, para ficar atrás deles.
	var primeiro := altura + 80.0 - velocidade * tempo
	# Altura onde os troncos aparecem: o alto da tela, ou a do primeiro se ele
	# precisa nascer mais baixo para chegar a tempo.
	var nascente := maxf(0.0, primeiro - 80.0)
	_novo_tronco(x, primeiro, nascente)
	var onde := Vector2(x, primeiro)
	for i in ceili(velocidade * duracao / DEGRAU_ALT.x) + 3:
		onde = _seguinte(onde, -1.0, sorteio)
		_novo_tronco(onde.x, onde.y, nascente)


## Um degrau acima (sentido -1) ou abaixo (1), para um lado qualquer.
func _seguinte(de: Vector2, sentido: float, sorteio: RandomNumberGenerator) -> Vector2:
	var passo := sorteio.randf_range(LADO.x, LADO.y) * (1.0 if sorteio.randf() < 0.5 else -1.0)
	if de.x + passo < MARGEM or de.x + passo > 1280.0 - MARGEM:
		passo = -passo
	return Vector2(de.x + passo, de.y + sentido * sorteio.randf_range(DEGRAU_ALT.x, DEGRAU_ALT.y))


func _novo_tronco(coluna: float, inicio: float, nascente: float) -> void:
	# Aparece quando, descendo, passaria pela nascente.
	var surge := maxf(0.0, (nascente + 80.0 - inicio) / velocidade)
	if surge > duracao - SEM_TRONCO_NOVO and not troncos.is_empty():
		return
	var t := Tronco.new()
	t.configurar(self, coluna, inicio)
	t.surge = surge
	t.visible = surge <= 0.0
	troncos.append(t)
	add_child(t)


## No aviso de que vai acabar, só os troncos piscam; a água fica parada.
func _envelhecer(delta: float) -> void:
	super(delta)
	if saindo or restante() >= _tempo_de_aviso():
		return
	for t in troncos:
		t.modulate.a = modulate.a
	modulate.a = 1.0


func _criar_espuma() -> void:
	var circulo := PackedVector2Array()
	for k in 20:
		circulo.append(Vector2.from_angle(TAU * k / 20.0))
	for i in 68:
		var bola := Polygon2D.new()
		bola.polygon = circulo
		bola.color = ESPUMA
		bola.position = Vector2(i * 19.2, 716)
		_espumas.append(bola)
		add_child(bola)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), AGUA_ALT)
	for i in 90:
		var rx := 6.0 + fmod(i * 197.0, 1268.0)
		var ry := fmod(i * 211.0 + idade * (velocidade + 180.0) * (0.9 + 0.05 * (i % 4)), 860.0) - 140.0
		draw_rect(Rect2(rx, ry, 4, 60 + (i % 3) * 25), Color(ESPUMA, 0.18))
