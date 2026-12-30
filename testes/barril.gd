extends SceneTree
## Sorteia centenas de barris e confere, com a física do jogo, se quem dispara
## chega à plataforma seguinte. Uso: ... -s testes/barril.gd -- 1 60 (semente e
## dificuldade).

const QUANTOS := 300


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[0]) if args.size() > 0 else 1)
	var jogo: Node = load("res://cenas/jogo.tscn").instantiate()
	root.add_child(jogo)
	jogo.salvar_recorde = false
	await process_frame
	jogo.mundo_inicial = 1
	jogo.dificuldade_fixa = float(args[1]) if args.size() > 1 else 60.0
	jogo.comecar(false)
	jogo.jogador.ativo = false
	jogo.set_physics_process(false)
	var criados := 0
	var fora := 0
	var sozinho := 0 ## Pousa sem corrigir nada (no azul, só com o dash do fim).
	var acima := 0
	var com_dash := 0
	var exigem := 0
	var errados := 0 ## Pediam dash e deu sem, ou o contrário.
	var pior_ms := 0.0
	var soma := 0.0
	var faixas := {}
	var menor_a_mais := 99.0
	var maior_a_mais := 0.0
	for i in QUANTOS:
		if is_instance_valid(jogo._proxima):
			jogo._proxima.free()
		jogo._atual.position = jogo._sortear(jogo.AREA)
		jogo._atual.durar(randf_range(0.6, 1.5))
		jogo._atual.folga = randf_range(0.05, 0.4)
		var antes := Time.get_ticks_usec()
		var ok: bool = jogo._criar_barril()
		pior_ms = maxf(pior_ms, (Time.get_ticks_usec() - antes) / 1000.0)
		if not ok:
			continue
		criados += 1
		var b: Barril = jogo._proxima
		var normal: float = b.restante() - b.sobrevida
		menor_a_mais = minf(menor_a_mais, b.restante() / normal)
		maior_a_mais = maxf(maior_a_mais, b.restante() / normal)
		var alvo: Plataforma = jogo._adicionar(b.destino, 5.0, true)
		var sem := false
		var com := false
		for v: Bot.Plano in jogo.bot._variantes_ar:
			var plano := v.copiar()
			plano.alvo = alvo
			if jogo.bot._simular(Barril.lancamento(b.position, b.angulo), plano, null) > 0.0:
				com = true
				sem = sem or v.tempo_dash < 0.0
		fora += int(not com)
		com_dash += int(com and not sem)
		exigem += int(b.exige_dash)
		errados += int(b.exige_dash == sem)
		sozinho += int(_sem_mexer(b))
		if b.exige_dash:
			acima += int(b.destino.y < b.position.y)
		var dx := absf(b.destino.x - b.position.x)
		soma += dx
		var tercos: float = (absf(wrapf(b.angulo, -PI, PI) + PI / 2.0)) / (PI / 3.0)
		var tipo := "para cima" if tercos < _terco(jogo, 1) else "no meio" if tercos < _terco(jogo, 2) else "deitado"
		if not faixas.has(tipo):
			faixas[tipo] = []
		faixas[tipo].append(dx)
		alvo.free()
		if i % 20 == 0:
			await process_frame
	print("Barris: %d de %d sorteios, fora de alcance %d, precisam de dash %d (sorteados %d, trocados %d), sem corrigir pousam nela %d, dos com dash %d são mais altos que o barril, vida %.2f a %.2f vezes a normal, sorteio mais lento %.1f ms, do barril à plataforma %.0f px em média" % [criados, QUANTOS, fora, com_dash, exigem, errados, sozinho, acima, menor_a_mais, maior_a_mais, pior_ms, soma / maxf(1.0, criados)])
	for tipo: String in faixas:
		var d: Array = faixas[tipo]
		d.sort()
		print("  %s: %d barris, plataforma a %.0f px (de %.0f a %.0f)" % [tipo, d.size(), d[d.size() / 2], d[d.size() / 10], d[d.size() * 9 / 10]])
	quit(int(fora + errados + criados - sozinho > 0))


## Divide a faixa de ângulos em três partes, medidas a partir da vertical.
func _terco(jogo: Node, n: int) -> float:
	var f: Vector2 = jogo.ANGULO_BARRIL
	return deg_to_rad(90.0 - f.y + (f.y - f.x) * n / 3.0) / (PI / 3.0)


## Cairia na plataforma sem apertar nada?
func _sem_mexer(b: Barril) -> bool:
	var e := Barril.lancamento(b.position, b.angulo)
	for i in 150:
		var antes := e.pos.y
		var c := Movimento.Entrada.new()
		if b.exige_dash and e.dash_disponivel and e.forca_barril <= 0.0:
			c.dash = true
			c.eixo = b.dash
		Movimento.passo(e, c, 1.0 / 60.0)
		e.pos += e.vel / 60.0
		Movimento.limitar_lateral(e)
		var pes := b.destino.y - Plataforma.ALTURA / 2.0 - Movimento.MEIO_CORPO
		if e.vel.y > 0.0 and antes <= pes and e.pos.y >= pes:
			return absf(e.pos.x - b.destino.x) < Plataforma.LARGURA / 2.0 + 6.0
	return false
