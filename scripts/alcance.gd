class_name Alcance
## Calcula se dá para ir de uma plataforma a outra, com ou sem dash, e o quanto
## é difícil. Usa os números de Movimento, então acompanha mudanças no pulo.

const SUBIDA_PULO := 115.0 ## O pulo sobe uns 144; isto deixa folga.
const SUBIDA_DASH := 215.0 ## Pulo com dash na diagonal, com folga.
const FOLGA_PULO := 50.0
const FOLGA_DASH := 55.0
const LARGURA_OBJETO := 50.0 ## Barril e cipó são alvos pequenos.
const MOMENTOS_DASH: Array[float] = [0.1, 0.2, 0.3, 0.4, 0.45] ## Para chegar cedo.
const DISTANCIA_MINIMA_DASH := 165.0
const FOLGA_ALTURA := 12.0
const TEMPO_DE_VIRAR := 0.1 ## Pousar e já correr para o outro lado.
## Do alto do pulo até o pouso, a partir disto a queda é grande.
const QUEDA_GRANDE := 250.0

## Ligado enquanto se cria o que vem depois de uma areia movediça.
static var da_areia := false
## O mesmo para o chão que escorrega, onde demora mais para pegar velocidade.
static var do_gelo := false
## Ligado só para medir o tempo de um salto entre plataformas: quanto da queda
## rápida conta (ver Dificuldade.aproveita_queda). O alcance não muda, ele
## continua sendo o da queda normal.
static var queda_rapida := Vector2.ZERO


## Do alto do pulo até o pouso de quem sai de "de" e cai em "para".
static func altura_da_queda(de: Vector2, para: Vector2) -> float:
	var v := _forca()
	return v * v / (2.0 * Movimento.GRAVIDADE) + para.y - de.y


## Quanto dura cair "altura" segurando para baixo, já descendo a "v0".
static func _cair_rapido(altura: float, v0 := 0.0) -> float:
	var g := Movimento.GRAVIDADE_QUEDA_RAPIDA
	var maxima := Movimento.QUEDA_RAPIDA_MAXIMA
	var acelera := (maxima - v0) / g
	var ate_o_maximo := v0 * acelera + g * acelera * acelera / 2.0
	if altura <= ate_o_maximo:
		return (-v0 + sqrt(v0 * v0 + 2.0 * g * maxf(0.0, altura))) / g
	return acelera + (altura - ate_o_maximo) / maxima


## Tira do tempo normal a parte da queda rápida que conta. Nunca fica abaixo do
## que leva para andar "vao" de lado.
static func _apressado(normal: float, vertical: float, vao: float, altura_da_queda: float) -> float:
	var rapido := minf(normal, maxf(vertical, maxf(0.0, vao) / Movimento.VELOCIDADE + TEMPO_DE_VIRAR))
	return lerpf(normal, rapido, queda_rapida.y if altura_da_queda >= QUEDA_GRANDE else queda_rapida.x)


static func _forca() -> float:
	return Movimento.FORCA_PULO_NA_AREIA if da_areia else Movimento.FORCA_PULO


static func _subida_pulo() -> float:
	return 65.0 if da_areia else SUBIDA_PULO


static func _subida_dash() -> float:
	return 150.0 if da_areia else SUBIDA_DASH


## Distância horizontal de um pulo que termina "descida" abaixo da saída.
static func _voo_pulo(descida: float) -> float:
	var v := _forca()
	var raiz := v * v + 2.0 * Movimento.GRAVIDADE * descida
	return -1.0 if raiz < 0.0 else Movimento.VELOCIDADE * (v + sqrt(raiz)) / Movimento.GRAVIDADE


## Melhor distância com um dash no meio do pulo, reto ou na diagonal.
static func _voo_dash(descida: float) -> float:
	var melhor := -1.0
	for voo in _voos_dash(descida):
		melhor = maxf(melhor, voo.x)
	return melhor


## Cada dash possível: x = distância, y = tempo no ar.
static func _voos_dash(descida: float, momentos: Array[float] = [0.3, 0.4, 0.45], vao := 0.0) -> Array[Vector2]:
	var g := Movimento.GRAVIDADE
	var voos: Array[Vector2] = []
	for t in momentos:
		var altura := _forca() * t - g * t * t / 2.0
		for diagonal: bool in [false, true]:
			var eixo := sqrt(0.5) if diagonal else 1.0
			var avanco := Movimento.DASH_DISTANCIA * eixo
			var topo := altura + (avanco if diagonal else 0.0)
			var v := Movimento.VELOCIDADE * eixo if diagonal else 0.0
			var raiz := v * v + 2.0 * g * (topo + descida)
			if raiz < 0.0:
				continue
			var queda := (v + sqrt(raiz)) / g
			var tempo := _apressado(t + queda, t + _cair_rapido(topo + descida, v), vao - avanco, topo + descida)
			voos.append(Vector2(Movimento.VELOCIDADE * (t + queda) + avanco, tempo + Movimento.DASH_DURACAO))
	return voos


## 0 = do lado, 0.5 = limite confortável do pulo, 1 = limite do pulo com dash.
## Acima de 1 não dá para alcançar.
static func esforco(de: Vector2, para: Vector2, largura_alvo := Plataforma.LARGURA) -> float:
	var descida := para.y - de.y
	var vao := maxf(0.0, absf(para.x - de.x) - (Plataforma.LARGURA + largura_alvo) / 2.0)
	var subida := maxf(0.0, -descida)
	var limite_pulo := maxf(0.0, _voo_pulo(descida) - FOLGA_PULO)
	var limite_dash := _voo_dash(descida) - FOLGA_DASH
	if subida <= _subida_pulo() and vao <= limite_pulo:
		return 0.5 * maxf(vao / maxf(1.0, limite_pulo), subida / _subida_pulo())
	if subida > _subida_dash() or limite_dash <= limite_pulo:
		return INF
	return 0.5 + 0.5 * maxf(
		(vao - limite_pulo) / (limite_dash - limite_pulo),
		(subida - _subida_pulo()) / (_subida_dash() - _subida_pulo()))


## O barril é um alvo pequeno que se acerta no ar, com o centro do corpo.
static func esforco_barril(de: Vector2, barril: Vector2) -> float:
	return esforco(de, barril + Vector2(0, Movimento.MEIO_CORPO + Plataforma.ALTURA / 2.0), LARGURA_OBJETO)


## Pulo de quem solta o cipó segurando nesta altura dele, sem usar o dash,
## levando o embalo. "aproveita" é quanto do embalo para a frente a conta usa.
## x = em quantos momentos do balanço (de 0,05 s) o salto chega; y = quanto dura
## o mais longo deles.
static func voo_do_cipo(cipo: Cipo, altura: float, para: Vector2, aproveita: float) -> Vector2:
	var g := Movimento.GRAVIDADE
	var certos := 0
	var voo := 0.0
	for i in int(cipo.periodo / 0.05):
		var t := cipo.primeira_ida() + i * 0.05 # Depois da primeira ida.
		var de := cipo.ponto(altura, t)
		var v := cipo.impulso(t, altura)
		var vy := -Movimento.FORCA_PULO + v.y
		var descida := para.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO - de.y
		# Precisa passar um pouco acima antes de cair nela.
		if descida < -vy * vy / (2.0 * g) + FOLGA_ALTURA * 2.0:
			continue
		var tempo := (-vy + sqrt(vy * vy + 2.0 * g * descida)) / g
		var lado := signf(para.x - de.x)
		var embalo := v.x * lado
		var andando := Movimento.VELOCIDADE * tempo
		var maximo := andando - FOLGA_PULO
		if embalo > 0.0: # Segurando a favor enquanto o impulso dura.
			maximo += maxf(0.0, _com_impulso(embalo, tempo) - andando) * aproveita
		else: # Impulso para trás atrapalha até a seta vencer.
			maximo += embalo * minf(tempo, -embalo / Movimento.ARRASTO_DO_EMBALO)
		# Segurando a seta contra, ainda precisa conseguir não passar direto.
		var minimo := _freando(embalo, tempo) + FOLGA_PULO
		var distancia := absf(para.x - de.x)
		if distancia <= maximo and distancia >= minimo:
			certos += 1
			voo = maxf(voo, tempo)
	return Vector2(certos, voo)


## Quanto ainda anda para lá quem segura a seta contra desde que solta o cipó.
static func _freando(embalo: float, tempo: float) -> float:
	var a := Movimento.ACELERACAO_AR
	var v := Movimento.VELOCIDADE
	if embalo <= 0.0:
		return -v * tempo
	var parar := minf(tempo, embalo / a)
	var voltando := tempo - parar
	var acelerando := minf(voltando, v / a)
	return embalo * parar - a * parar * parar / 2.0 \
		- a * acelerando * acelerando / 2.0 - v * (voltando - acelerando)


## Quanto anda quem segura a seta a favor desde que solta o cipó.
static func _com_impulso(embalo: float, tempo: float) -> float:
	var ganho := 1.0 + Movimento.GANHO_A_FAVOR
	var acima := clampf((embalo - Movimento.VELOCIDADE / ganho) / Movimento.ARRASTO_DO_EMBALO, 0.0, tempo)
	return ganho * (embalo * acima - Movimento.ARRASTO_DO_EMBALO * acima * acima / 2.0) \
		+ Movimento.VELOCIDADE * (tempo - acima)


## Onde e quando pousa, na altura "topo", quem sai do barril sem apertar nada (ou
## só dando este dash quando a força acaba). x = lugar, y = tempo; INF se não pousa.
static func queda_do_barril(barril: Vector2, angulo: float, topo: float, dash := Vector2.ZERO) -> Vector2:
	var e := Barril.lancamento(barril, angulo)
	var dt := 1.0 / 60.0
	for i in 150:
		var c := Movimento.Entrada.new()
		if dash != Vector2.ZERO and e.dash_disponivel and e.forca_barril <= 0.0:
			c.dash = true
			c.eixo = dash
		Movimento.passo(e, c, dt)
		var antes := e.pos.y + Movimento.MEIO_CORPO
		e.pos += e.vel * dt
		Movimento.limitar_lateral(e)
		if e.vel.y >= 0.0 and antes <= topo and e.pos.y + Movimento.MEIO_CORPO >= topo:
			return Vector2(e.pos.x, i * dt)
	return Vector2(INF, INF)


## Quanto dura o voo de quem sai do barril e corrige até pousar em "para". INF se
## não chega. "tempo_dash" conta de quando a força do
## disparo acaba; negativo = sem dash. "com_ajuda" = segurando as setas para lá
## enquanto a força age. Simula com as regras de Movimento.
static func voo_do_barril(barril: Vector2, angulo: float, para: Vector2, tempo_dash := -1.0, dash_para_cima := false, com_ajuda := false) -> float:
	var e := Barril.lancamento(barril, angulo)
	var dt := 1.0 / 60.0
	var pes_alvo := para.y - Plataforma.ALTURA / 2.0
	for i in 150:
		var c := Movimento.Entrada.new()
		var distancia := para.x - e.pos.x
		if e.forca_barril > 0.0:
			c.eixo.x = Movimento.corrigir_voo(e, para) if com_ajuda else 0.0
		elif e.lancado:
			c.eixo.x = Movimento.corrigir_voo(e, para)
		elif absf(distancia) > maxf(8.0, e.vel.x * e.vel.x / (2.0 * Movimento.ACELERACAO_AR)):
			c.eixo.x = signf(distancia)
		if tempo_dash >= 0.0 and i == int((Movimento.TEMPO_FORCA_BARRIL + tempo_dash) / dt):
			c.dash = true
			c.eixo = Vector2(signf(distancia), -1.0 if dash_para_cima else 0.0)
		Movimento.passo(e, c, dt)
		var antes := e.pos.y + Movimento.MEIO_CORPO
		e.pos += e.vel * dt
		Movimento.limitar_lateral(e)
		if e.vel.y >= 0.0 and antes <= pes_alvo and e.pos.y + Movimento.MEIO_CORPO >= pes_alvo:
			return i * dt if absf(e.pos.x - para.x) < Plataforma.LARGURA / 2.0 - 10.0 else INF
	return INF


## Quem pousa no último instante, na ponta errada, só corre um pouco antes de a
## plataforma sumir. Devolve de onde o salto dele sai, já descontado o que falta.
static func saida_atrasada(de: Vector2, para: Vector2, folga: float) -> Vector2:
	var tempo := maxf(0.0, folga - TEMPO_DE_VIRAR)
	var corre := Movimento.VELOCIDADE * tempo
	if do_gelo:
		var pegando := Movimento.VELOCIDADE / Movimento.ACELERACAO_NO_GELO
		corre = Movimento.ACELERACAO_NO_GELO * tempo * tempo / 2.0 if tempo < pegando \
			else Movimento.VELOCIDADE * (tempo - pegando / 2.0)
	return de - Vector2(signf(para.x - de.x) * maxf(0.0, Plataforma.LARGURA - corre), 0.0)


## Quanto dura só cair da atual até lá, sem pular nem usar o dash. INF se não chega.
static func tempo_caindo(de: Vector2, para: Vector2) -> float:
	var queda := sqrt(2.0 * maxf(0.0, para.y - de.y) / Movimento.GRAVIDADE)
	var vao := absf(para.x - de.x) - Plataforma.LARGURA
	if Movimento.VELOCIDADE * queda < vao:
		return INF
	return _apressado(queda, _cair_rapido(para.y - de.y), vao, para.y - de.y)


## O mesmo salto usando o dash para chegar antes: ele corta a subida do pulo.
## INF quando não serve.
static func tempo_com_dash(de: Vector2, para: Vector2, largura_alvo := Plataforma.LARGURA) -> float:
	var distancia := absf(para.x - de.x)
	if distancia < DISTANCIA_MINIMA_DASH:
		return INF # Perto demais: o dash passaria direto.
	var vao := distancia - (Plataforma.LARGURA + largura_alvo) / 2.0
	var curto := INF
	for voo in _voos_dash(para.y - de.y - FOLGA_ALTURA, MOMENTOS_DASH, vao):
		if voo.x - FOLGA_DASH >= vao:
			curto = minf(curto, voo.y)
	return curto


## Quanto dura, mais ou menos, o salto entre dois pontos. O dash só entra na
## conta quando o pulo sozinho não chega.
static func tempo_de_salto(de: Vector2, para: Vector2, largura_alvo := Plataforma.LARGURA) -> float:
	if esforco(de, para, largura_alvo) <= 0.5:
		var v := _forca()
		var g := Movimento.GRAVIDADE
		var queda := v * v / (2.0 * g) + para.y - de.y
		return _apressado((v + sqrt(maxf(0.0, v * v + 2.0 * g * (para.y - de.y)))) / g, v / g + _cair_rapido(queda),
			absf(para.x - de.x) - (Plataforma.LARGURA + largura_alvo) / 2.0, queda)
	# Com dash: o voo mais curto que chega lá.
	var vao := absf(para.x - de.x) - (Plataforma.LARGURA + largura_alvo) / 2.0
	var curto := INF
	var longo := 0.0
	for voo in _voos_dash(para.y - de.y, [0.3, 0.4, 0.45], vao):
		longo = maxf(longo, voo.y)
		if voo.x - FOLGA_DASH >= vao:
			curto = minf(curto, voo.y)
	return curto if curto < INF else longo
