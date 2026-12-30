class_name Dificuldade
## Dificuldade do jogo, de 0 a 100. Para balancear, mexa só na CURVA: ela diz
## qual é a dificuldade em cada segundo do mundo. A curva zera a cada mundo.

## Cada ponto é (segundo do mundo, dificuldade). Entre dois pontos ela sobe por
## igual; depois do último, fica parada: ele é o teto.
const CURVA: Array[Vector2] = [
	Vector2(0, 20),
	Vector2(20, 30),
	Vector2(70, 80),
]

## Plataformas que dão o tempo do dash, e não o do pulo: perto o bastante para
## só pular, mas quem sair da atual no fim dela só chega se usar o dash.
## Acima de DASH_A_PARTIR_DE, a chance começa em CHANCE_DASH e ganha
## CHANCE_DASH_POR_PONTO a cada ponto de dificuldade: 20% no 40, 40% no 60.
const DASH_A_PARTIR_DE := 40.0
const CHANCE_DASH := 0.2
const CHANCE_DASH_POR_PONTO := 0.01
## Numa queda grande, o tempo da plataforma desconta uma parte do que se ganha
## segurando para baixo. Cada ponto é (dificuldade, parte descontada): 30% no 40,
## 70% no 80, e segue subindo no mesmo passo. Abaixo do primeiro, nada. Em queda
## de pulo comum o jogo não espera a setinha.
const CORTE_DA_QUEDA_COMECO := Vector2(40, 0.3)
const CORTE_DA_QUEDA_80 := Vector2(80, 0.7)
## Acima disto, a queda grande também perde folga: sobra só esta parte dela.
const QUEDA_GRANDE_A_PARTIR_DE := 70.0
const FOLGA_NA_QUEDA_GRANDE := 0.0
## Barril azul (o disparo pede um dash quando a força acaba): a chance começa em
## x no início do mundo e chega a y na dificuldade BARRIL_AZUL_CHEIO.
const CHANCE_BARRIL_AZUL := Vector2(0.5, 1.0)
const BARRIL_AZUL_CHEIO := 60.0

## O que cada dificuldade significa. Entre dois níveis, vale o meio-termo.
## ritmo: segundos entre uma plataforma sumir e a seguinte sumir também
##   (x = salto fácil, y = salto difícil). O jogo nunca dá menos que o tempo do
##   próprio salto mais a folga.
## folga: quanto sobra para quem sai no último instante (x = fácil, y = difícil).
## alcance: até onde a próxima pode nascer (ver Alcance.esforco): 0.5 = limite
##   do pulo, 1 = limite do pulo com dash. Nunca pode passar de 1.
## tronco: velocidade da descida na cachoeira.
const NIVEIS := {
	0: {"ritmo": Vector2(1.5, 2.4), "folga": Vector2(0.4, 0.4), "alcance": 0.75, "tronco": 130.0},
	20: {"ritmo": Vector2(1.35, 2.1), "folga": Vector2(0.4, 0.4), "alcance": 0.83, "tronco": 130.0},
	40: {"ritmo": Vector2(0.9, 1.4), "folga": Vector2(0.4, 0.4), "alcance": 1.0, "tronco": 210.0},
	60: {"ritmo": Vector2(0.55, 0.9), "folga": Vector2(0.05, 0.3), "alcance": 1.0, "tronco": 250.0},
	100: {"ritmo": Vector2(0.3, 0.5), "folga": Vector2(0.0, 0.1), "alcance": 1.0, "tronco": 290.0},
}


## Dificuldade em um segundo do mundo.
static func no_tempo(segundo: float) -> float:
	for i in range(1, CURVA.size()):
		if segundo < CURVA[i].x:
			var p := inverse_lerp(CURVA[i - 1].x, CURVA[i].x, segundo)
			return clampf(lerpf(CURVA[i - 1].y, CURVA[i].y, p), 0.0, 100.0)
	return clampf(CURVA[-1].y, 0.0, 100.0)


static func chance_dash(dificuldade: float) -> float:
	if dificuldade <= DASH_A_PARTIR_DE:
		return 0.0
	return minf(1.0, CHANCE_DASH + CHANCE_DASH_POR_PONTO * (dificuldade - DASH_A_PARTIR_DE))


## x = quanto da queda rápida conta numa queda comum; y = numa queda grande.
static func aproveita_queda(dificuldade: float) -> Vector2:
	var de := CORTE_DA_QUEDA_COMECO
	var ate := CORTE_DA_QUEDA_80
	if dificuldade < de.x:
		return Vector2.ZERO
	return Vector2(0.0, clampf(remap(dificuldade, de.x, ate.x, de.y, ate.y), 0.0, 1.0))


static func chance_dash_barril(dificuldade: float) -> float:
	var p := clampf(inverse_lerp(CURVA[0].y, BARRIL_AZUL_CHEIO, dificuldade), 0.0, 1.0)
	return lerpf(CHANCE_BARRIL_AZUL.x, CHANCE_BARRIL_AZUL.y, p)


## Valor de "ritmo", "folga", "alcance" ou "tronco" em uma dificuldade.
static func valor(nome: String, dificuldade: float) -> Variant:
	var antes := 0
	for nivel: int in NIVEIS:
		if dificuldade <= nivel:
			if nivel == antes:
				return NIVEIS[nivel][nome]
			return lerp(NIVEIS[antes][nome], NIVEIS[nivel][nome], inverse_lerp(antes, nivel, dificuldade))
		antes = nivel
	return NIVEIS[antes][nome]
