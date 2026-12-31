class_name Planeta
extends Node2D
## O planetinha do mundo das estrelas: puxa quem chega perto, a pessoa anda em
## volta e pula de qualquer ponto. Aqui ficam o desenho e a conta de como sair
## dele e pousar numa plataforma (usada para escolher o lugar dela e pelos bots).

const RAIO := 67.5
const CAMPO := 150.0 ## Do centro até onde ele puxa.
const GIRO := 3.65 ## Volta em radianos por segundo, andando nele.
const PUXAO := 500.0 ## Pixels por segundo até encostar.
const ANGULOS := 16
const PASSO := 1.0 / 60.0


class Rota:
	var angulo := 0.0 ## De onde pular.
	var dash_em := -1.0 ## Segundos depois do pulo; negativo = sem dash.
	var dash_rumo := Vector2.ZERO
	var tempo := 0.0 ## Do pulo até o pouso.
	var saida := Vector2.ZERO ## Do buraco negro: a direção do dash de saída.


func _draw() -> void:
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
static func rota_para(centro: Vector2, destino: Vector2, largura: float) -> Rota:
	var lado := 1.0 if destino.x >= centro.x else -1.0
	var rumos: Array[Vector2] = [Vector2(0, -1), Vector2(lado, -1).normalized(), Vector2(lado, 0)]
	var melhor: Rota = null
	for dash: float in [-1.0, 0.15, 0.35]:
		for rumo: Vector2 in (rumos if dash >= 0.0 else [Vector2.ZERO]):
			for i in ANGULOS:
				var r := Rota.new()
				r.angulo = -PI / 2.0 + TAU * i / ANGULOS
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
	e.vel = rumo * Movimento.FORCA_PULO
	e.lancado = true
	return _seguir(e, destino, largura, rota)


## Do buraco negro: sai no dash em uma das oito direções, com mais um dash
## guardado. Null se não há jeito.
static func rota_do_buraco(onde: Vector2, destino: Vector2, largura: float) -> Rota:
	var lado := 1.0 if destino.x >= onde.x else -1.0
	var rumos: Array[Vector2] = [Vector2(0, -1), Vector2(lado, -1).normalized(), Vector2(lado, 0)]
	var saidas: Array[Vector2] = rumos.duplicate()
	saidas.append_array([Vector2(lado, 1).normalized(), Vector2(0, 1), Vector2(-lado, -1).normalized(), Vector2(-lado, 0)])
	var melhor: Rota = null
	for dash: float in [-1.0, 0.36, 0.6]:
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
		var pes := e.pos.y + Movimento.MEIO_CORPO
		if e.vel.y >= 0.0 and antes <= topo + 1.5 and pes >= topo - 0.5 and absf(e.pos.x - destino.x) < largura / 2.0 + 4.0:
			return t
		if pes > 760.0 or (e.vel.y > 0.0 and pes > topo + 200.0):
			return -1.0
	return -1.0
