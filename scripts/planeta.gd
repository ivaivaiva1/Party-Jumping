class_name Planeta
extends Node2D
## A lua do mundo das estrelas: chegando perto, a gravidade dela toma aos poucos
## o lugar da do jogo; encostado, a pessoa anda em volta e pula de qualquer ponto. Aqui ficam o desenho e a conta de como sair
## dele e pousar numa plataforma (usada para escolher o lugar dela e pelos bots).

const RAIO := 67.5
const CAMPO := 150.0 ## Espaço livre em volta, ao escolher onde as coisas nascem.
const ALCANCE := 182.0 ## Aqui é 75% e sobe por igual até TODA. Fora disto ela não puxa nada.
const TODA := 84.5 ## Daqui para dentro é 100% da lua.
const GIRO := 4.745 ## Volta em radianos por segundo, andando nele.
const PULO := Movimento.FORCA_PULO * 1.2 ## Mais forte, para a sensação de sair de órbita.
const PUXAO := 500.0 ## Pixels por segundo até encostar.
const ANGULOS := 16
const PASSO := 1.0 / 60.0


class Rota:
	var angulo := 0.0 ## De onde pular.
	var dash_em := -1.0 ## Segundos depois do pulo; negativo = sem dash.
	var dash_rumo := Vector2.ZERO
	var tempo := 0.0 ## Do pulo até o pouso.
	var saida := Vector2.ZERO ## Do buraco negro: a direção do dash de saída.


## Quanto vale a gravidade da lua ali: 0 fora do alcance, 1 encostado. O resto
## até 1 é o que sobra da gravidade do jogo.
static func peso(pos: Vector2, centro: Vector2) -> float:
	var d := pos.distance_to(centro)
	if d > ALCANCE + 0.01:
		return 0.0
	return clampf(remap(d, TODA, ALCANCE, 1.0, 0.75), 0.75, 1.0)


## Encostou na lua indo para dentro dela?
static func tocou(pos: Vector2, vel: Vector2, centro: Vector2) -> bool:
	return pos.distance_to(centro) <= RAIO + Movimento.MEIO_CORPO and vel.dot(pos - centro) <= 0.0


## Debug: os círculos com a % da gravidade da lua. A tecla G liga e desliga.
static var mostrar_gravidade := false


func _process(_delta: float) -> void:
	queue_redraw()


## Em cada círculo, quanto vale a gravidade da lua para quem tem o meio do
## corpo naquela linha. Usa a mesma conta do jogo (peso).
func _desenhar_gravidade() -> void:
	for raio: float in [TODA, lerpf(TODA, ALCANCE, 1.0 / 3.0), lerpf(TODA, ALCANCE, 2.0 / 3.0), ALCANCE]:
		var parte := peso(Vector2(0, -raio), Vector2.ZERO)
		var cor := Color(0.4, 0.75, 1.0).lerp(Color(1.0, 0.85, 0.2), parte)
		draw_arc(Vector2.ZERO, raio, 0.0, TAU, 96, cor, 1.5, true)
		var texto := "%d%%" % roundi(parte * 100.0)
		var canto := Vector2(-24, -raio - 3.0)
		draw_string_outline(ThemeDB.fallback_font, canto, texto, HORIZONTAL_ALIGNMENT_CENTER, 48, 16, 6, Color(0, 0, 0, 0.8))
		draw_string(ThemeDB.fallback_font, canto, texto, HORIZONTAL_ALIGNMENT_CENTER, 48, 16, cor)


func _draw() -> void:
	if mostrar_gravidade:
		_desenhar_gravidade()
	draw_circle(Vector2.ZERO, RAIO, Color(0.8, 0.8, 0.84))
	# Lado na sombra, como uma lua iluminada de cima à esquerda.
	var sombra := PackedVector2Array()
	for i in 25:
		sombra.append(Vector2.from_angle(-PI / 4.0 + PI * i / 24.0) * RAIO)
	for i in range(23, 0, -1):
		var p := Vector2(cos(PI * i / 24.0) * RAIO, sin(PI * i / 24.0) * RAIO * 0.6)
		sombra.append(p.rotated(-PI / 4.0))
	draw_colored_polygon(sombra, Color(0.56, 0.56, 0.66))
	for c: Vector3 in [Vector3(-22, -24, 15), Vector3(20, -6, 11), Vector3(-30, 16, 9), Vector3(4, 30, 13),
			Vector3(12, -40, 6), Vector3(40, 24, 7), Vector3(-4, 2, 5)]:
		var onde := Vector2(c.x, c.y)
		draw_circle(onde, c.z, Color(0.52, 0.52, 0.6)) # Borda de dentro, na sombra.
		draw_circle(onde + Vector2(1.5, 2.0), c.z - 2.0, Color(0.66, 0.66, 0.73))
	draw_arc(Vector2.ZERO, RAIO - 1.0, 0.0, TAU, 64, Color(0.93, 0.93, 0.96), 2.0, true)


## Os comandos de quem segue a rota, "t" segundos depois do pulo.
static func comando(e: Movimento.Estado, destino: Vector2, rota: Rota, t: float) -> Movimento.Entrada:
	var c := Movimento.Entrada.new()
	c.segurando_pulo = true
	var falta := destino.x - e.pos.x
	var freio := e.vel.x * e.vel.x / (2.0 * Movimento.ACELERACAO_AR)
	if absf(falta) > 8.0 and (signf(e.vel.x) != signf(falta) or absf(falta) > freio):
		c.eixo.x = signf(falta)
	if rota.dash_em >= 0.0 and t >= rota.dash_em and t - PASSO < rota.dash_em:
		c.dash = true
		c.eixo = rota.dash_rumo
	return c


## Como sair o mais rápido possível: sem dash se der. Null se não há jeito.
## "setor" e "meia" limitam de que parte do planeta se pula (um ângulo e a
## folga para cada lado); sem eles vale a volta toda.
static func rota_para(centro: Vector2, destino: Vector2, largura: float, setor := 0.0, meia := TAU) -> Rota:
	var lado := 1.0 if destino.x >= centro.x else -1.0
	var rumos: Array[Vector2] = [Vector2(0, -1), Vector2(lado, -1).normalized(), Vector2(lado, 0)]
	if destino.y > centro.y + RAIO: # Lá embaixo vale também o dash para baixo.
		rumos.append_array([Vector2(0, 1), Vector2(lado, 1).normalized()])
	var melhor: Rota = null
	for dash: float in [-1.0, 0.15, 0.35]:
		for rumo: Vector2 in (rumos if dash >= 0.0 else [Vector2.ZERO]):
			for i in ANGULOS:
				var r := Rota.new()
				r.angulo = -PI / 2.0 + TAU * i / ANGULOS
				if absf(angle_difference(r.angulo, setor)) > meia + 0.01:
					continue
				r.dash_em = dash
				r.dash_rumo = rumo
				r.tempo = _voar(centro, destino, largura, r)
				if r.tempo >= 0.0 and (melhor == null or r.tempo < melhor.tempo):
					melhor = r
		if melhor:
			return melhor
	return null


static func _voar(centro: Vector2, destino: Vector2, largura: float, rota: Rota) -> float:
	var e := Movimento.Estado.new()
	var rumo := Vector2.from_angle(rota.angulo)
	e.pos = centro + rumo * (RAIO + Movimento.MEIO_CORPO)
	e.vel = rumo * PULO
	e.lancado = true
	e.luas = [centro]
	return _seguir(e, destino, largura, rota)


## Do buraco negro: sai no dash em uma das oito direções, com mais um dash
## guardado. Null se não há jeito.
static func rota_do_buraco(onde: Vector2, destino: Vector2, largura: float, com_segundo := true) -> Rota:
	var lado := 1.0 if destino.x >= onde.x else -1.0
	var rumos: Array[Vector2] = [Vector2(0, -1), Vector2(lado, -1).normalized(), Vector2(lado, 0)]
	var saidas: Array[Vector2] = rumos.duplicate()
	saidas.append_array([Vector2(lado, 1).normalized(), Vector2(0, 1), Vector2(-lado, -1).normalized(), Vector2(-lado, 0)])
	var melhor: Rota = null
	var tempos: Array[float] = [-1.0]
	if com_segundo:
		tempos.append_array([0.36, 0.6])
	for dash in tempos:
		for rumo: Vector2 in (rumos if dash >= 0.0 else [Vector2.ZERO]):
			for saida in saidas:
				var r := Rota.new()
				r.saida = saida
				r.dash_em = dash
				r.dash_rumo = rumo
				r.tempo = _seguir(saindo_do_buraco(onde, saida), destino, largura, r)
				if r.tempo >= 0.0 and (melhor == null or r.tempo < melhor.tempo):
					melhor = r
		if melhor:
			return melhor
	return null


## Quem sai do buraco: no dash, com outro guardado e sem pulo.
static func saindo_do_buraco(onde: Vector2, rumo: Vector2) -> Movimento.Estado:
	var e := Movimento.Estado.new()
	e.pos = onde
	e.dash_direcao = rumo
	e.dash_restante = Movimento.DASH_DURACAO
	e.dash_recarga = Movimento.DASH_RECARGA
	e.vel = rumo * Movimento.DASH_VELOCIDADE
	if rumo.x != 0.0:
		e.olhando = signf(rumo.x)
	return e


static func _seguir(e: Movimento.Estado, destino: Vector2, largura: float, rota: Rota) -> float:
	var topo := destino.y - Plataforma.ALTURA / 2.0
	for i in 110:
		var t := i * PASSO
		var antes := e.pos.y + Movimento.MEIO_CORPO
		Movimento.passo(e, comando(e, destino, rota, t), PASSO)
		e.pos += e.vel * PASSO
		Movimento.limitar_lateral(e)
		if i > 2 and e.luas.any(func(c: Vector2) -> bool: return tocou(e.pos, e.vel, c)):
			return -1.0 # Caiu de volta na lua.
		var pes := e.pos.y + Movimento.MEIO_CORPO
		if e.vel.y >= 0.0 and antes <= topo + 1.5 and pes >= topo - 0.5 and absf(e.pos.x - destino.x) < largura / 2.0 + 4.0:
			return t
		if pes > 760.0 or (e.vel.y > 0.0 and pes > topo + 200.0):
			return -1.0
	return -1.0
