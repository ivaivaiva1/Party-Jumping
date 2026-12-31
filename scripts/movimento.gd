class_name Movimento
## Regras de movimento do personagem. O jogador e as previsões do bot usam
## esta mesma função, então mudar um número aqui vale para os dois.

const VELOCIDADE := 320.0
const ACELERACAO_CHAO := 3200.0
const VELOCIDADE_NA_AREIA := 60.0 ## Andando na areia movediça.
const ACELERACAO_NO_GELO := 700.0 ## Na plataforma que escorrega; menor = desliza mais.
const ACELERACAO_AR := 2200.0
const GRAVIDADE := 1800.0
const QUEDA_MAXIMA := 900.0
## Segurando para baixo enquanto cai.
const GRAVIDADE_QUEDA_RAPIDA := 3600.0
const QUEDA_RAPIDA_MAXIMA := 1400.0
const FORCA_PULO := 720.0
const FORCA_PULO_NA_AREIA := 540.0 ## Sobe pouco mais da metade do pulo normal.
const CORTE_PULO := 0.45 ## Soltar o botão cedo deixa o pulo mais baixo.
const COIOTE := 0.09 ## Tempo em que ainda dá para pular depois de sair da borda.
const BUFFER_PULO := 0.12 ## Pulo apertado pouco antes de pousar ainda vale.
const MARGEM_DO_CHAO := 20.0 ## Caindo a esta distância do chão, o aperto é pulo, não dash.
const BUFFER_NO_CHAO := 0.2 ## Dá tempo de cair a margem toda mesmo devagar.
const TEMPO_FORCA_BARRIL := 0.4 ## Segundos em que a força do disparo manda.
const CONTROLE_NA_FORCA := 0.1 ## Quanto as setas valem nesse tempo (1 = normal).
const SUBIDA_NO_CIPO := 80.0 ## Em pixels por segundo. Subir é mais lento que descer.
const DESCIDA_NO_CIPO := 130.0
const GANHO_A_FAVOR := 0.1 ## Quanto a seta a favor aumenta o embalo do cipó.
const ARRASTO_DO_EMBALO := 2000.0 ## Perda por segundo: 1000 de embalo duram meio segundo.
const DASH_DISTANCIA := 135.0
const DASH_DURACAO := 0.08 ## O último quadro já é de saída: são 4 em velocidade de dash.
const DASH_VELOCIDADE := DASH_DISTANCIA / (4.0 / 60.0)
const DASH_RECARGA := 0.35
const DASH_EXTRA_DO_ANEL := DASH_DISTANCIA / DASH_VELOCIDADE ## O tempo de mais uma distância inteira.

const MEIO_CORPO := 16.0
const LARGURA_TELA := 1280.0
const ALTURA_TELA := 720.0


class Estado:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var no_chao := false
	var areia := false ## O chão em que está é areia movediça.
	var gelo := false ## O chão em que está escorrega.
	var coiote := 0.0
	var buffer := 0.0
	var subindo_do_pulo := false
	var pulo_extra := false ## Um pulo no ar, dado pelo estouro da bolha.
	var dash_restante := 0.0
	var dash_recarga := 0.0
	var dash_disponivel := true
	var dash_direcao := Vector2.RIGHT
	var atravessando := false ## Dentro de um bloco, indo reto até sair.
	var dash_pedido := false ## Apertou lá dentro: o dash sai assim que sair.
	var dash_pedido_eixo := Vector2.ZERO
	var olhando := 1.0
	var forca_barril := 0.0 ## Quanto falta para a força do disparo acabar.
	var lancado := false ## Ainda com o embalo do barril: até pousar, frear ou dar dash.
	## O que resta do impulso do cipó: vai se perdendo sozinho em pouco tempo.
	var embalo := 0.0
	var impulso_vertical := 0.0 ## A do cipó para cima ou para baixo: entra no pulo.
	var luas: Array[Vector2] = [] ## Centros das luas na tela, que puxam para si.
	var buracos: Array[Vector2] = [] ## E os dos buracos negros abertos.

	func copiar() -> Estado:
		var c := Estado.new()
		c.pos = pos
		c.vel = vel
		c.no_chao = no_chao
		c.areia = areia
		c.gelo = gelo
		c.coiote = coiote
		c.buffer = buffer
		c.subindo_do_pulo = subindo_do_pulo
		c.pulo_extra = pulo_extra
		c.dash_restante = dash_restante
		c.dash_recarga = dash_recarga
		c.dash_disponivel = dash_disponivel
		c.dash_direcao = dash_direcao
		c.atravessando = atravessando
		c.dash_pedido = dash_pedido
		c.dash_pedido_eixo = dash_pedido_eixo
		c.olhando = olhando
		c.lancado = lancado
		c.forca_barril = forca_barril
		c.embalo = embalo
		c.impulso_vertical = impulso_vertical
		c.luas = luas.duplicate()
		c.buracos = buracos.duplicate()
		return c


class Entrada:
	var eixo := Vector2.ZERO
	var pular := false ## Só no instante em que aperta.
	var segurando_pulo := false
	var dash := false ## Só no instante em que aperta.
	var pessoa := false ## Teclado ou controle: sem espera entre dashes.
	var um_botao := false ## Quem escolheu: apertar pulo sem ter pulo dá o dash.
	var perto_do_chao := false ## Vai pousar já: o aperto espera o pouso, sem dash.


## Atualiza a velocidade. Quem chama aplica a posição e resolve o pouso.
static func passo(e: Estado, entrada: Entrada, dt: float) -> void:
	e.dash_recarga = maxf(0.0, e.dash_recarga - dt)
	e.buffer = BUFFER_PULO if entrada.pular else maxf(0.0, e.buffer - dt)
	if e.atravessando: # Nada muda o rumo nem a velocidade (ver no_bloco).
		e.vel = e.dash_direcao * DASH_VELOCIDADE
		if entrada.pessoa and (entrada.dash or (entrada.um_botao and entrada.pular)):
			e.dash_pedido = true
			e.dash_pedido_eixo = entrada.eixo
		return
	var pedido := e.dash_pedido
	e.dash_pedido = false
	if e.no_chao:
		e.coiote = COIOTE
		e.subindo_do_pulo = false
		e.pulo_extra = false
		if e.lancado: # O pouso segura o embalo do barril.
			e.lancado = false
			e.forca_barril = 0.0
			e.vel.x = clampf(e.vel.x, -VELOCIDADE, VELOCIDADE)
		if e.embalo != 0.0: # E o do cipó.
			e.embalo = 0.0
			e.vel.x = clampf(e.vel.x, -VELOCIDADE, VELOCIDADE)
		if e.dash_restante <= 0.0:
			e.dash_disponivel = true
	else:
		e.coiote = maxf(0.0, e.coiote - dt)

	# Perto de uma lua, a gravidade dela toma o lugar de parte da do jogo.
	var lua := 0.0
	var para_a_lua := Vector2.ZERO
	for centro in e.luas:
		var w := Planeta.peso(e.pos, centro)
		if w > lua:
			lua = w
			para_a_lua = (centro - e.pos).normalized()
	for centro in e.buracos: # O buraco negro puxa do mesmo jeito.
		var w := BuracoNegro.peso(e.pos, centro)
		if w > lua:
			lua = w
			para_a_lua = (centro - e.pos).normalized()

	if entrada.eixo.x != 0.0:
		e.olhando = signf(entrada.eixo.x)

	var sem_pulo := not e.no_chao and e.coiote <= 0.0 and not e.pulo_extra
	var quer_dash := entrada.dash or (pedido and not entrada.um_botao) \
			or (entrada.um_botao and (entrada.pular or pedido) and sem_pulo and not entrada.perto_do_chao)
	if entrada.perto_do_chao and entrada.pular:
		e.buffer = BUFFER_NO_CHAO
	# Para as pessoas não há espera: um dash novo corta o que estiver em curso.
	if quer_dash and e.dash_disponivel and (e.dash_recarga <= 0.0 or entrada.pessoa):
		e.buffer = 0.0 # O aperto virou dash: não vale de novo como pulo no pouso.
		e.dash_disponivel = false
		e.lancado = false # O dash quebra a força do barril.
		e.forca_barril = 0.0
		e.embalo = 0.0 # E o embalo do cipó.
		e.dash_recarga = DASH_RECARGA
		e.dash_restante = DASH_DURACAO
		e.subindo_do_pulo = false
		var eixo := entrada.eixo
		if eixo == Vector2.ZERO and pedido:
			eixo = e.dash_pedido_eixo
		e.dash_direcao = eixo.normalized() if eixo != Vector2.ZERO else Vector2(e.olhando, 0.0)

	if e.dash_restante > 0.0:
		e.dash_restante -= dt
		e.vel = e.dash_direcao * DASH_VELOCIDADE
		if e.dash_restante <= 0.0:
			e.vel = Vector2(e.dash_direcao.x * VELOCIDADE, e.dash_direcao.y * VELOCIDADE)
		return

	if e.forca_barril > 0.0:
		e.forca_barril = maxf(0.0, e.forca_barril - dt)
		e.vel.x += entrada.eixo.x * ACELERACAO_AR * CONTROLE_NA_FORCA * dt
	elif e.lancado and entrada.eixo.x * e.vel.x >= 0.0 and absf(e.vel.x) > VELOCIDADE:
		pass # Sem frear, o embalo continua.
	else:
		e.lancado = false
		var aceleracao := ACELERACAO_CHAO if e.no_chao else ACELERACAO_AR
		if e.no_chao and e.gelo:
			aceleracao = ACELERACAO_NO_GELO
		if entrada.eixo.x == 0.0:
			aceleracao *= 1.0 - lua # Sem seta, o ar não segura o puxão de lado.
		if e.embalo != 0.0:
			e.embalo = move_toward(e.embalo, 0.0, ARRASTO_DO_EMBALO * dt)
		if e.embalo == 0.0:
			e.vel.x = move_toward(e.vel.x, entrada.eixo.x * VELOCIDADE, aceleracao * dt)
		elif entrada.eixo.x * e.embalo > 0.0:
			# A favor muda pouco. Com pouco impulso, vale a velocidade de andar.
			var teto := maxf(VELOCIDADE, absf(e.embalo) * (1.0 + GANHO_A_FAVOR))
			e.vel.x = move_toward(e.vel.x, entrada.eixo.x * teto, aceleracao * dt)
		elif entrada.eixo.x != 0.0:
			# Contra, freia como no ar. Parou de ir para lá, o impulso acabou.
			e.vel.x = move_toward(e.vel.x, entrada.eixo.x * VELOCIDADE, aceleracao * dt)
			if e.vel.x * e.embalo <= 0.0:
				e.embalo = 0.0
		elif absf(e.vel.x) < absf(e.embalo):
			e.embalo = e.vel.x # Soltou a freada: não volta a acelerar.
		else:
			e.vel.x = move_toward(e.vel.x, e.embalo, aceleracao * dt)
	if e.no_chao and e.areia: # Trava na hora: sem embalo nem deslizar.
		e.vel.x = entrada.eixo.x * VELOCIDADE_NA_AREIA
	if not e.no_chao and e.vel.y >= 0.0 and entrada.eixo.y > 0.0 and e.forca_barril <= 0.0:
		e.vel.y = minf(e.vel.y + GRAVIDADE_QUEDA_RAPIDA * dt, QUEDA_RAPIDA_MAXIMA)
	else:
		e.vel.y = minf(e.vel.y + GRAVIDADE * dt, QUEDA_MAXIMA)
	if lua > 0.0: # Tira a fatia da gravidade do jogo e põe a da lua.
		e.vel.y -= GRAVIDADE * lua * dt
		e.vel += para_a_lua * GRAVIDADE * lua * dt

	if e.buffer > 0.0 and (e.coiote > 0.0 or e.pulo_extra):
		# O pulo no ar, da bolha, não sai do chão: é normal mesmo depois da areia.
		var forca := FORCA_PULO_NA_AREIA if e.areia and e.coiote > 0.0 else FORCA_PULO
		if e.coiote <= 0.0:
			e.pulo_extra = false
		e.vel.y = -forca + e.impulso_vertical
		e.impulso_vertical = 0.0
		e.buffer = 0.0
		e.coiote = 0.0
		e.subindo_do_pulo = true
	elif e.subindo_do_pulo and not entrada.segurando_pulo and e.vel.y < 0.0:
		e.vel.y *= CORTE_PULO
		e.subindo_do_pulo = false
	# Dentro do 100% do buraco negro só se vai para ele: nada de cair, embalo ou
	# seta desviando. Só o dash (que retorna antes daqui) passa por cima.
	for centro in e.buracos:
		if e.pos.distance_to(centro) <= BuracoNegro.TODA:
			e.vel = (centro - e.pos).normalized() * BuracoNegro.PUXAO
			e.lancado = false
			e.embalo = 0.0
			e.subindo_do_pulo = false


## O corpo, naquele lugar, está dentro de algum destes blocos? Só encostar não conta.
static func dentro_de_bloco(pos: Vector2, blocos: Array[Rect2]) -> bool:
	var corpo := Rect2(pos - Vector2(MEIO_CORPO, MEIO_CORPO), Vector2(MEIO_CORPO, MEIO_CORPO) * 2.0).grow(-0.5)
	for b in blocos:
		if corpo.intersects(b):
			return true
	return false


## Quanto além do fim do dash um bloco ainda puxa o jogador para dentro: cobre
## um vão de até 16 px.
const FOLGA_DO_BLOCO := 17.0


## O dash na direção de um bloco entra nele e segue reto, na velocidade do dash,
## até sair do outro lado, onde o dash volta (o pulo não). Chamar depois de "passo".
## Devolve true enquanto está dentro: ela mesma move "pos", sem colisão nenhuma.
static func no_bloco(e: Estado, blocos: Array[Rect2], dt: float) -> bool:
	if not e.atravessando:
		if e.dash_restante <= 0.0:
			return false
		if not dentro_de_bloco(e.pos + e.vel * dt, blocos):
			# O dash vai acabar quase encostando num bloco: estica até entrar nele.
			var falta := e.dash_direcao * FOLGA_DO_BLOCO
			if e.dash_restante > dt or not dentro_de_bloco(e.pos + e.vel * dt + falta, blocos):
				return false
			e.pos += falta
		e.atravessando = true
	e.vel = e.dash_direcao * DASH_VELOCIDADE
	e.dash_restante = dt * 2.0 # Continua em dash enquanto está dentro.
	e.no_chao = false
	e.subindo_do_pulo = false
	var novo := e.pos + e.vel * dt
	# Um bloco colado na borda da tela é um portal: quem passa da borda por dentro
	# dele reaparece do outro lado, no mesmo lugar, dentro do par.
	var portal := _em_portal(e.pos, blocos) or _em_portal(novo, blocos)
	if portal:
		novo.x = fposmod(novo.x, LARGURA_TELA)
		novo.y = fposmod(novo.y, ALTURA_TELA)
	var na_parede := not portal and (novo.x < MEIO_CORPO or novo.x > LARGURA_TELA - MEIO_CORPO)
	if na_parede or not dentro_de_bloco(novo, blocos): # Saiu.
		e.atravessando = false
		e.dash_restante = 0.0
		e.coiote = 0.0
		e.dash_disponivel = true
		e.dash_recarga = 0.0
		e.vel = e.dash_direcao * VELOCIDADE
		# Saindo para cima do portal de baixo, leva o embalo de um pulo.
		if e.dash_direcao.y < -0.5 and _em_portal(e.pos, blocos) and e.pos.y > ALTURA_TELA - 160.0:
			e.vel.y = -FORCA_PULO
	e.pos = novo
	return true


static func _em_portal(pos: Vector2, blocos: Array[Rect2]) -> bool:
	for b in blocos:
		if (b.position.x <= 0.0 or b.position.y <= 0.0 or b.end.x >= LARGURA_TELA or b.end.y >= ALTURA_TELA) \
				and dentro_de_bloco(pos, [b]):
			return true
	return false


## Para que lado corrigir o voo do barril: olha onde ele cairia sem mexer em nada.
static func corrigir_voo(e: Estado, alvo: Vector2) -> float:
	var descida := alvo.y - Plataforma.ALTURA / 2.0 - MEIO_CORPO - e.pos.y
	var raiz := maxf(0.0, e.vel.y * e.vel.y + 2.0 * GRAVIDADE * descida)
	var tempo := (sqrt(raiz) - e.vel.y) / GRAVIDADE
	var anda := e.vel.x * tempo
	if e.embalo != 0.0: # O impulso do cipó acaba no caminho.
		var dura := minf(tempo, absf(e.vel.x) / ARRASTO_DO_EMBALO)
		anda = signf(e.vel.x) * (absf(e.vel.x) * dura - ARRASTO_DO_EMBALO * dura * dura / 2.0)
	var erro := alvo.x - (e.pos.x + anda)
	return signf(erro) if absf(erro) > 8.0 else 0.0


## Mantém o personagem dentro das laterais da tela.
static func limitar_lateral(e: Estado) -> void:
	var x := clampf(e.pos.x, MEIO_CORPO, LARGURA_TELA - MEIO_CORPO)
	if x != e.pos.x:
		e.pos.x = x
		e.vel.x = 0.0
		e.embalo = 0.0
