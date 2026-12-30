class_name Bot
extends Node
## Joga sozinho: simula pulos e dashes com as mesmas regras do jogador
## (Movimento.passo) e executa o primeiro que chega bem em uma plataforma.
## Ele só aperta os mesmos comandos que uma pessoa apertaria.

enum Saida { PULAR_JA, PULAR_DA_BORDA, CAIR_DA_BORDA, TOMAR_IMPULSO }

const REACAO_MIN := 0.12
const REACAO_MAX := 0.4
const SOBRA_MINIMA := 0.1 ## Vida que a plataforma precisa ter quando ele pousa.
const VARIANTES_RAPIDAS := 20 ## Sem dash e com o dash mais cedo.
const PASSO := 1.0 / 60.0
const PASSOS_MAXIMOS := 130
const PASSOS_POR_QUADRO := 500 ## Limite de cálculo por quadro, sozinho.
const SOBRA_CONFORTAVEL := 0.5 ## Com menos que isto, procura um caminho mais rápido.
# Na cachoeira ele sobe sem parar: fica alto para esperar a plataforma.
const REACAO_NO_TRONCO := 0.05
const PASSOS_NO_TRONCO := 900 ## Precisa decidir antes de o tronco descer muito.
const TOPO_MAIS_ALTO := 90.0 ## Troncos acima disto ainda estão saindo do alto da tela.
const POUSO_NO_TRONCO := 640.0 ## Mais baixo que isto ele já está saindo da tela.
const SUBIDA_POR_PULO := 480.0 ## Acima disto nem com dash: não perde tempo testando.
const TEMPOS_DASH: Array[float] = [0.1, 0.2, 0.3, 0.4, 0.45, 0.55]


class Plano:
	var alvo: Node2D ## Plataforma, Barril, Cipo ou Tronco.
	var saida := Saida.PULAR_JA
	var tempo_dash := -1.0 ## Contado desde que saiu do chão; negativo = sem dash.
	var dash_para_cima := false
	var saiu := false
	var recuou := false ## Só para TOMAR_IMPULSO.
	var tempo_ar := 0.0
	var usou_dash := false
	var sobra := 0.0

	func copiar() -> Plano:
		var c := Plano.new()
		c.alvo = alvo
		c.saida = saida
		c.tempo_dash = tempo_dash
		c.dash_para_cima = dash_para_cima
		c.saiu = saiu
		c.recuou = recuou
		c.tempo_ar = tempo_ar
		c.usou_dash = usou_dash
		c.sobra = sobra
		return c


var plataformas: Node2D
var objetos: Node2D ## Onde ficam as entidades.
var jogador: Jogador
var companheiros := 0 ## Quantos outros bots jogam junto: dividem o cálculo.
var vez := 0
var desvio := 0.0 ## Onde pousa em relação ao centro, para os bots não se cobrirem.
var objeto_usado: Node2D = null ## Entidade que já serviu.
var pisada: int:
	get: return jogador.pisada
var travado := false ## Jogado pelo barril: não corrige nada até pousar.
var _dash_do_barril := Vector2.ZERO ## O único comando do voo, se o barril pede.
var _voo_anel: Anel = null ## Indo pelo anel: repete o salto para o qual ele foi feito.
var _recuou := false
var _tempo_anel := -1.0 ## Desde o pulo; negativo = ainda correndo na plataforma.
var _plano: Plano = null
var _espera := 0.0
var _estava_no_chao := false
var _sem_alcance := false ## Procurou e não achou como chegar: anda até o mais perto.
var _ultimo_chao: Node2D = null ## Onde pisou por último; não serve de "mais perto".
var _fila: Array[Node2D] = []
var _melhor: Plano = null
var _revisar := 0.0
var _variante := 0
var _passos_simulados := 0
var _variantes_chao := _montar_variantes(true)
var _variantes_ar := _montar_variantes(false)
# No tronco há pouco tempo para pensar: só pular, com ou sem dash para cima.
var _variantes_tronco: Array[Plano] = _variantes_chao.filter(func(p: Plano) -> bool: return p.saida <= Saida.PULAR_DA_BORDA and (p.tempo_dash < 0.0 or p.dash_para_cima))
var _variantes_cipo: Array[Plano] = _variantes_chao.filter(func(p: Plano) -> bool: return p.saida == Saida.PULAR_JA)


func reiniciar() -> void:
	_voo_anel = null
	travado = false
	objeto_usado = null
	_plano = null
	_melhor = null
	_fila.clear()
	_espera = 0.5
	_estava_no_chao = false
	_sem_alcance = false
	_ultimo_chao = null


## Esquece o plano atual, por exemplo depois de sair de um barril.
func replanejar() -> void:
	travado = false
	_plano = null
	_melhor = null
	_fila.clear()
	_estava_no_chao = false
	_sem_alcance = false


## Saiu do barril: fica sem apertar nada até chegar na plataforma. Se o barril
## pede dash, só dá esse, quando a força do disparo acaba.
func travar(dash: Vector2) -> void:
	replanejar()
	travado = true
	_dash_do_barril = dash


## "apoio" é a Plataforma ou o Tronco em que ele está em pé.
func decidir(e: Movimento.Estado, apoio: Node2D, dt: float) -> Movimento.Entrada:
	if travado and not e.no_chao:
		var solto := Movimento.Entrada.new()
		if e.forca_barril <= 0.0 and _dash_do_barril != Vector2.ZERO:
			solto.dash = true
			solto.eixo = _dash_do_barril
			_dash_do_barril = Vector2.ZERO
		return solto
	travado = false
	var pelo_anel := _ir_pelo_anel(e, apoio, dt)
	if pelo_anel:
		return pelo_anel
	if e.no_chao and not _estava_no_chao:
		_plano = null
		_melhor = null
		_fila.clear()
		_espera = REACAO_NO_TRONCO if apoio is Tronco else randf_range(REACAO_MIN, REACAO_MAX)
		_sem_alcance = false
	elif _estava_no_chao and not e.no_chao:
		_fila.clear()
		_melhor = null
	_estava_no_chao = e.no_chao
	if e.no_chao:
		_ultimo_chao = apoio.cachoeira if apoio is Tronco else apoio

	if _plano and not is_instance_valid(_plano.alvo):
		_plano = null
	elif _plano and _plano.alvo.saindo:
		_plano = null
	if _plano:
		# Confere de tempos em tempos se o plano ainda funciona.
		_revisar -= dt
		if _revisar <= 0.0:
			_revisar = 0.1
			if _simular(e, _plano.copiar(), apoio) < 0.0:
				_plano = null

	if not _plano:
		if e.no_chao:
			# Sem ter para onde ir, espera a próxima surgir e reage a ela.
			if _candidatas(apoio).is_empty():
				_espera = REACAO_NO_TRONCO if apoio is Tronco else randf_range(REACAO_MIN, REACAO_MAX)
			_espera -= dt
			if _espera <= 0.0:
				_pensar_no_chao(e, apoio)
		else:
			_pensar_no_ar(e)

	if _plano:
		return _comando(_plano, e, apoio, dt)

	var parado := Movimento.Entrada.new()
	parado.segurando_pulo = true
	# Sem como alcançar o alvo: anda até o que estiver mais perto, procurando no caminho.
	if _sem_alcance:
		var perto := _mais_perto(e.pos)
		if perto != Vector2.INF and absf(perto.x - e.pos.x) > 8.0:
			parado.eixo.x = signf(perto.x - e.pos.x)
	# Enquanto espera, vai para o lugar dele na plataforma.
	elif e.no_chao and apoio is Plataforma and _candidatas(apoio).is_empty():
		var falta: float = apoio.position.x + desvio - e.pos.x
		var atrito := Movimento.ACELERACAO_NO_GELO if e.gelo else Movimento.ACELERACAO_CHAO
		if absf(falta) > 6.0 + e.vel.x * e.vel.x / (2.0 * atrito):
			parado.eixo.x = signf(falta)
	# No gelo que escorrega, segura o embalo para não sair pela borda.
	if e.no_chao and e.gelo and parado.eixo.x == 0.0 and absf(e.vel.x) > 30.0:
		parado.eixo.x = -signf(e.vel.x)
	# Sem saída e o chão vai sumir: pula para ganhar tempo.
	if e.no_chao and apoio and apoio.restante() < 0.1:
		parado.pular = true
	return parado


## O anel não se acha por tentativa: o bot corre, pula e dá o dash na hora para
## a qual o anel foi posto. Devolve null quando não é o caso.
func _ir_pelo_anel(e: Movimento.Estado, apoio: Node2D, dt: float) -> Movimento.Entrada:
	if not is_instance_valid(_voo_anel) or _voo_anel.saindo:
		_voo_anel = null
	if not _voo_anel and e.no_chao and apoio is Plataforma:
		for o in objetos.get_children():
			if o is Anel and not o.saindo and o.ordem >= pisada and jogador not in o.usaram and is_instance_valid(o.plataforma) and o.plataforma != apoio:
				_voo_anel = o
				_tempo_anel = -1.0
				_recuou = false
	if not _voo_anel:
		return null
	var c := Movimento.Entrada.new()
	c.segurando_pulo = true
	c.eixo.x = _voo_anel.lado
	if _tempo_anel < 0.0:
		if not e.no_chao or not apoio is Plataforma:
			_voo_anel = null
			return null
		var atras: float = (apoio.position.x - e.pos.x) * _voo_anel.lado
		var v: float = e.vel.x * _voo_anel.lado
		# No gelo ele ainda desliza para trás: conta isso para não sair pela borda.
		var desliza := v * v / (2.0 * Movimento.ACELERACAO_NO_GELO) if e.gelo and v < 0.0 else 0.0
		if not _recuou and atras + desliza < 30.0:
			c.eixo.x = -_voo_anel.lado # Volta para ter de onde correr.
			return c
		_recuou = true
		if atras <= 0.0 and (not e.gelo or v > 0.0):
			c.pular = true
			_tempo_anel = 0.0
		return c
	_tempo_anel += dt
	if _tempo_anel >= _voo_anel.tempo_dash and _tempo_anel - dt < _voo_anel.tempo_dash:
		c.dash = true
		c.eixo = Vector2(_voo_anel.lado, 0)
	elif _tempo_anel > _voo_anel.tempo_dash + 0.2:
		var falta: float = _voo_anel.destino.x + desvio * 0.5 - e.pos.x
		var freio := e.vel.x * e.vel.x / (2.0 * Movimento.ACELERACAO_AR)
		c.eixo.x = signf(falta) if absf(falta) > 8.0 and (signf(e.vel.x) != signf(falta) or absf(falta) > freio) else 0.0
		if e.no_chao:
			_voo_anel = null
	return c


## Dentro do barril: aperta o pulo depois de ver a plataforma de destino nascer.
func decidir_no_barril(barril: Barril, tempo: float) -> bool:
	if tempo <= PASSO * 1.5:
		_espera = randf_range(REACAO_MIN, REACAO_MAX)
	if not is_instance_valid(barril.plataforma):
		return false
	return minf(tempo, barril.plataforma.idade) >= _espera


## Pendurado no cipó: espera o ponto do balanço em que o pulo dá certo.
func decidir_no_cipo(e: Movimento.Estado, tempo: float, dt: float) -> Movimento.Entrada:
	_plano = null
	_estava_no_chao = false
	# Com vários bots, metade pensa em cada quadro.
	if tempo > 0.3 and (companheiros == 0 or (Engine.get_physics_frames() + vez) % 2 == 0):
		for alvo in _candidatas(null):
			if not (alvo is Plataforma or alvo is Aranha or alvo is Barril) or alvo.ordem <= pisada:
				continue
			for v in _variantes_cipo:
				var p := v.copiar()
				p.alvo = alvo
				if _simular(e, p.copiar(), null) >= SOBRA_MINIMA:
					_plano = p
					_revisar = 0.1
					return _comando(p, e, null, dt)
	var espera := Movimento.Entrada.new()
	if jogador.altura_cipo < Cipo.ALTURA_GARANTIDA:
		espera.eixo.y = 1.0 # Segurou alto demais: desce até ter embalo.
	return espera


## No chão procura como chegar na próxima plataforma.
func _pensar_no_chao(e: Movimento.Estado, apoio: Node2D) -> void:
	# No tronco vale a primeira que der: a lista começa pela mais alta.
	if _procurar(e, apoio, apoio is Tronco):
		_plano = _melhor if _melhor and is_instance_valid(_melhor.alvo) else null
		_melhor = null
		_revisar = 0.0
		if not _plano:
			if apoio is Tronco: # Andar sem rumo o derrubaria: espera e tenta de novo.
				_espera = REACAO_NO_TRONCO
			else:
				_sem_alcance = true


## Caindo não há tempo a perder: fica com a primeira que servir.
func _pensar_no_ar(e: Movimento.Estado) -> void:
	if _procurar(e, null, true):
		_plano = _melhor
		_melhor = null
		_revisar = 0.1
		if not _plano:
			_sem_alcance = true


## O passo seguinte do caminho: uma plataforma ou uma entidade. No ar, serve
## qualquer coisa. O último da lista é o primeiro a ser testado.
func _candidatas(apoio: Node2D) -> Array[Node2D]:
	var lista: Array[Node2D] = []
	if not is_instance_valid(objeto_usado):
		objeto_usado = null
	var em_pe: Node2D = apoio.cachoeira if apoio is Tronco else apoio
	var de_onde: int = em_pe.ordem if em_pe else pisada
	var seguinte: Node2D = null
	for p: Node2D in plataformas.get_children() + objetos.get_children():
		if p == em_pe or p.saindo or p.is_queued_for_deletion():
			continue
		if p.ordem == de_onde + 1:
			seguinte = p
		elif not em_pe and (p is Plataforma or (p.ordem >= pisada and p != objeto_usado and not p is Anel)):
			_juntar(lista, p)
	if seguinte is Anel:
		pass # O anel tem o próprio jeito (_ir_pelo_anel).
	elif seguinte:
		_juntar(lista, seguinte)
	elif em_pe is Cachoeira:
		# A plataforma ainda não nasceu: sobe a escada de troncos.
		for t: Tronco in em_pe.troncos:
			var sobe: float = apoio.topo() - t.topo()
			if sobe > 40.0 and sobe < SUBIDA_POR_PULO and t.topo() > TOPO_MAIS_ALTO:
				lista.append(t)
	elif not em_pe and objeto_usado is Cachoeira and not objeto_usado.saindo:
		_juntar(lista, objeto_usado) # No ar, entre um tronco e outro.
	elif objeto_usado is Aranha and not objeto_usado.saindo and jogador not in objeto_usado.pisaram:
		_juntar(lista, objeto_usado) # Ainda não há para onde ir: quica de novo.
	# Só troncos: o mais alto fica por último, que é o primeiro a ser testado.
	if lista.all(func(p: Node2D) -> bool: return p is Tronco):
		lista.sort_custom(func(a: Node2D, c: Node2D) -> bool: return a.position.y > c.position.y)
	return lista


## Onde está a plataforma ou o objetivo mais perto, fora o que ele acabou de
## deixar. Vector2.INF se não há nenhum.
func _mais_perto(de: Vector2) -> Vector2:
	var lista: Array[Node2D] = []
	for p: Node2D in plataformas.get_children() + objetos.get_children():
		if p == _ultimo_chao or p == objeto_usado or p is Anel or p.saindo or p.is_queued_for_deletion():
			continue
		if p is Plataforma or p is Cipo or p is Barril or p is Aranha or p is Trampolim or p is BolhaElevador or p is Cachoeira:
			_juntar(lista, p)
	var melhor := Vector2.INF
	for p in lista:
		var onde: Vector2 = p.mira() if p is Cipo else Vector2(p.x, p.pouso_mais_baixo) if p is Cachoeira else p.position
		if melhor == Vector2.INF or de.distance_squared_to(onde) < de.distance_squared_to(melhor):
			melhor = onde
	return melhor


## Da cachoeira, o que serve são os troncos: o primeiro chega na hora certa.
func _juntar(lista: Array[Node2D], passo: Node2D) -> void:
	if passo is Cachoeira:
		for i in range(passo.troncos.size() - 1, -1, -1):
			var t: Tronco = passo.troncos[i]
			if t.topo() > TOPO_MAIS_ALTO and t.topo() < Tronco.FUNDO: # Só os que estão na tela.
				lista.append(t)
	else:
		lista.append(passo)


## Prefere chegar com tempo de sobra. O dash precisa valer a pena.
func _nota(p: Plano) -> float:
	if p.alvo is Tronco: # Quanto mais alto, melhor.
		return -p.alvo.topo() - (10.0 if p.tempo_dash >= 0.0 else 0.0)
	return p.sobra - (0.1 if p.tempo_dash >= 0.0 else 0.0)


## Testa saídas e dashes para cada plataforma, um pouco por quadro para não
## travar o jogo. Devolve true quando terminou; o resultado fica em _melhor.
func _procurar(e: Movimento.Estado, apoio: Node2D, primeiro_serve: bool) -> bool:
	if _fila.is_empty():
		_fila = _candidatas(apoio)
		_variante = 0
		_melhor = null
	var opcoes := _variantes_tronco if apoio is Tronco else _variantes_chao if e.no_chao else _variantes_ar
	_passos_simulados = 0
	while not _fila.is_empty():
		var limite := PASSOS_NO_TRONCO if apoio is Tronco else PASSOS_POR_QUADRO
		if _passos_simulados > (limite if companheiros == 0 else limite / 2):
			return false
		# Sem tipo: a plataforma pode ter sumido enquanto esperava na fila.
		var alvo = _fila.back()
		if not is_instance_valid(alvo) or _variante >= opcoes.size():
			_fila.pop_back()
			_variante = 0
			continue
		var p: Plano = opcoes[_variante].copiar()
		_variante += 1
		if p.tempo_dash >= 0.0 and not e.no_chao and not e.dash_disponivel:
			continue
		p.alvo = alvo
		p.sobra = _simular(e, p.copiar(), apoio)
		if p.sobra >= SOBRA_MINIMA:
			if _melhor == null or not is_instance_valid(_melhor.alvo) or _nota(p) > _nota(_melhor):
				_melhor = p
			if not primeiro_serve and p.sobra < SOBRA_CONFORTAVEL and _variante < VARIANTES_RAPIDAS:
				continue # Vê se com o dash logo na saída ele chega antes.
			_fila.pop_back()
			_variante = 0
			if primeiro_serve:
				_fila.clear()
	return true


## Do mais simples (sem dash) ao mais elaborado.
func _montar_variantes(no_chao: bool) -> Array[Plano]:
	var lista: Array[Plano] = []
	var saidas: Array = [Saida.PULAR_JA, Saida.PULAR_DA_BORDA, Saida.CAIR_DA_BORDA, Saida.TOMAR_IMPULSO] if no_chao else [Saida.PULAR_JA]
	var tempos: Array = [-1.0] + TEMPOS_DASH
	if not no_chao:
		tempos.append(0.0)
	for tempo: float in tempos:
		for para_cima: bool in ([false] if tempo < 0.0 else [false, true]):
			for saida: Saida in saidas:
				var p := Plano.new()
				p.saida = saida
				p.tempo_dash = tempo
				p.dash_para_cima = para_cima
				p.saiu = not no_chao
				lista.append(p)
	return lista


## Devolve quanto de vida o alvo terá no pouso, ou -1 se o plano falhar.
func _simular(inicio: Movimento.Estado, plano: Plano, apoio: Node2D, atraso := 0.0) -> float:
	var e := inicio.copiar()
	var alvo := plano.alvo
	var t := atraso ## Daqui a quanto tempo o plano começaria.
	for i in PASSOS_MAXIMOS:
		_passos_simulados += 1
		var entrada := _comando(plano, e, apoio, PASSO)
		Movimento.passo(e, entrada, PASSO)
		var pes_antes := e.pos.y + Movimento.MEIO_CORPO
		if apoio is Tronco and e.no_chao and t < apoio.cachoeira.restante() and apoio.levar(e, PASSO, t + PASSO):
			t += PASSO
			continue
		e.pos += e.vel * PASSO
		Movimento.limitar_lateral(e)
		t += PASSO
		e.no_chao = false
		var pes := e.pos.y + Movimento.MEIO_CORPO
		if alvo is Cipo and (jogador == null or t >= jogador.sem_cipo):
			var altura: float = alvo.onde_toca(e.pos, t, 12.0)
			if altura >= 0.0:
				# Segurando muito no alto o embalo não basta: não serve.
				if altura < Cipo.ALTURA_GARANTIDA:
					return -1.0
				return alvo.restante() - t - 0.3 # Precisa sobrar tempo para balançar.
		if alvo is Aranha and jogador not in alvo.pisaram and e.vel.y > 0.0 and absf(e.pos.x - alvo.lugar.x) < Aranha.MEIA_CABECA - 8.0 \
				and pes_antes <= alvo.topo() + 2.0 and e.pos.y + Movimento.MEIO_CORPO >= alvo.topo():
			return alvo.restante() - t
		if alvo is Trampolim and jogador not in alvo.pisaram and e.vel.y > 0.0 and absf(e.pos.x - alvo.position.x) < Trampolim.MEIA_LARGURA - 10.0 \
				and pes_antes <= alvo.topo() + 2.0 and e.pos.y + Movimento.MEIO_CORPO >= alvo.topo():
			return alvo.restante() - t
		if alvo is BolhaElevador and e.pos.distance_to(alvo.position) < BolhaElevador.RAIO - 10.0:
			return alvo.restante() - t
		if alvo is Barril and e.pos.distance_to(alvo.position) < Barril.RAIO - 8.0:
			return alvo.restante() - t
		var topo_do_alvo: float = alvo.topo(t) if alvo is Tronco else alvo.topo()
		if alvo is Tronco and alvo.recebe(e, pes_antes, t, PASSO):
			# Não adianta subir em um que já está quase no fim da queda.
			return alvo.cachoeira.restante() - t if topo_do_alvo < maxf(alvo.cachoeira.pouso_mais_baixo, POUSO_NO_TRONCO) else -1.0
		if apoio is Tronco:
			if apoio.recebe(e, pes_antes, t, PASSO):
				return -1.0 # Voltou para o mesmo tronco.
		if e.vel.y >= 0.0:
			if apoio is Plataforma and t < apoio.restante() and _pousa(e, apoio, pes_antes, pes):
				if plano.saiu:
					return -1.0 # Voltou para a mesma plataforma.
				e.no_chao = true
				e.pos.y = apoio.topo() - Movimento.MEIO_CORPO
				e.vel.y = 0.0
			elif alvo is Plataforma and t > alvo.falta_surgir() and _pousa(e, alvo, pes_antes, pes):
				return alvo.restante() - t
		# Já passou do alvo caindo e não tem mais dash para se salvar.
		var sem_dash := plano.tempo_dash < 0.0 or (plano.usou_dash and e.dash_restante <= 0.0)
		# Tronco rápido passa pelo corpo e só depois a queda o alcança.
		var caindo_nele: bool = e.vel.y > (alvo.cachoeira.velocidade if alvo is Tronco else 0.0)
		if pes > 760.0 or (plano.saiu and sem_dash and caindo_nele and pes > topo_do_alvo + 20.0):
			return -1.0
	return -1.0


func _pousa(e: Movimento.Estado, p: Plataforma, antes: float, depois: float) -> bool:
	return antes <= p.topo() + 1.5 and depois >= p.topo() - 0.5 \
		and absf(e.pos.x - p.position.x) < p.largura / 2.0 + Movimento.MEIO_CORPO - 10.0


func _comando(p: Plano, e: Movimento.Estado, apoio: Node2D, dt: float) -> Movimento.Entrada:
	if e.forca_barril > 0.0:
		return Movimento.Entrada.new() # Jogado pelo barril: não aperta nada.
	var c := Movimento.Entrada.new()
	c.segurando_pulo = true
	var distancia: float = (p.alvo.mira().x if p.alvo is Cipo else p.alvo.position.x) - e.pos.x
	if p.alvo is Plataforma or p.alvo is Tronco:
		distancia += desvio
	var lado := signf(distancia)
	if not p.saiu:
		if (e.no_chao or e.coiote > 0.0) and p.saida == Saida.PULAR_JA:
			c.pular = true
			p.saiu = true
		elif not e.no_chao:
			p.saiu = true
		else:
			# Parado na borda falta velocidade: volta um pouco antes de correr.
			if p.saida == Saida.TOMAR_IMPULSO and not p.recuou and apoio:
				if (e.pos.x - apoio.position.x) * lado > 20.0:
					c.eixo.x = -lado
					return c
				p.recuou = true
			c.eixo.x = lado
			if p.saida != Saida.CAIR_DA_BORDA and apoio \
					and (e.pos.x - apoio.position.x) * lado > (apoio.largura if apoio is Plataforma else Tronco.LARGURA) / 2.0:
				c.pular = true
				p.saiu = true
			return c
	else:
		p.tempo_ar += dt
	# Freia perto do alvo em vez de passar direto.
	var freio := e.vel.x * e.vel.x / (2.0 * Movimento.ACELERACAO_AR)
	if absf(distancia) > 8.0 and (signf(e.vel.x) != lado or absf(distancia) > freio):
		c.eixo.x = lado
	if e.lancado or e.embalo != 0.0:
		c.eixo.x = Movimento.corrigir_voo(e, Vector2(e.pos.x + distancia, p.alvo.topo() + Plataforma.ALTURA / 2.0))
	if p.tempo_dash >= 0.0 and not p.usou_dash and p.tempo_ar >= p.tempo_dash:
		p.usou_dash = true
		c.dash = true
		c.eixo = Vector2(lado, -1.0 if p.dash_para_cima else 0.0)
	elif _da_para_cair_rapido(p, e, distancia):
		c.eixo.y = 1.0
	return c


## Segura para baixo na queda quando ainda dá tempo de chegar de lado. Só depois
## do dash, se o plano tem um: cair antes mudaria de onde ele sai.
func _da_para_cair_rapido(p: Plano, e: Movimento.Estado, distancia: float) -> bool:
	if not p.alvo is Plataforma or e.no_chao or e.vel.y < 0.0 or e.lancado or e.embalo != 0.0 \
			or (p.tempo_dash >= 0.0 and not p.usou_dash):
		return false
	var altura: float = p.alvo.topo() - Movimento.MEIO_CORPO - e.pos.y
	if altura <= 0.0:
		return false
	var tempo := sqrt(2.0 * altura / Movimento.GRAVIDADE_QUEDA_RAPIDA)
	return absf(distancia) <= Movimento.VELOCIDADE * tempo * 0.6 + 20.0
