class_name Plataforma
extends StaticBody2D
## Plataforma simples: surge como sombra, fica sólida, desbota e some.
## O tempo dela corre desde que aparece, esteja alguém em cima ou não.

const LARGURA := 105.0 ## Todas as plataformas têm o mesmo tamanho.
const ALTURA := 18.0
const LARGURA_DA_AREIA := LARGURA * 1.3
const ALTURA_TOPO := 6.0 ## Faixa de cor em cima, como a grama da floresta.
const TEMPO_SURGINDO := 0.2
const TEMPO_AVISO := 0.6
const TEMPO_DESBOTANDO := 6.0 ## Quem vive mais que isto só desbota no fim.
const COR_AREIA := Color(0.25, 0.14, 0.06)
const COR_AREIA_TOPO := Color(0.36, 0.21, 0.09)
const TEMPO_GELO_QUEBRAR := 0.4 ## Segundos do primeiro toque até o gelo fino quebrar.
const COR_GELO_FINO := Color(0.6, 0.9, 1.0, 0.55)
const COR_GELO_FINO_TOPO := Color(0.85, 0.97, 1.0, 0.8)
const COR_ESCORREGA := Color(0.16, 0.5, 0.95)
const COR_ESCORREGA_TOPO := Color(0.45, 0.85, 1.0)

var vida := 4.0 ## Segundos sólida.
var idade := 0.0
var saindo := false
var ordem := 0 ## 0 é a inicial; cada nova tem um número a mais.
var folga := 0.0 ## Quanto resta dela para quem saiu da anterior no último instante.
var sobrevida := 0.0 ## Some assim que a vez dela acaba (ver Entidade).
var exige_dash := false ## Perto, mas com tempo só para quem usa o dash.
var ultima := false ## A do centro, que encerra o mundo.
var areia := false ## Areia movediça: quem está nela anda bem devagar.
var largura := LARGURA
var gelo_fino := false ## Quebra pouco depois de alguém encostar.
var rachado := false
var escorregadia := false ## O tipo "gelo que escorrega", o azul.
var no_gelo := false ## É do mundo de gelo, onde todas escorregam.
var _rachaduras: Node2D = null

@onready var _colisao: CollisionShape2D = $Colisao
@onready var _desenho: Polygon2D = $Desenho
@onready var _topo: Polygon2D = $Desenho/Topo


func configurar(posicao: Vector2, nova_vida: float, ja_solida := false) -> void:
	position = posicao
	vida = nova_vida
	idade = TEMPO_SURGINDO if ja_solida else 0.0


func _ready() -> void:
	_colisao.disabled = idade < TEMPO_SURGINDO
	_montar()
	_atualizar_visual()


## Vira areia movediça, que é mais larga.
func virar_areia() -> void:
	areia = true
	largura = LARGURA_DA_AREIA
	_montar()


## Alguém encostou no gelo fino: começa a contar para quebrar.
func rachar() -> void:
	rachado = true
	if restante() > TEMPO_GELO_QUEBRAR:
		durar(TEMPO_GELO_QUEBRAR)


func escorrega() -> bool:
	return escorregadia or no_gelo


## O gelo fino já nasce rachado, para todos saberem que ele quebra.
func _desenhar_rachaduras() -> void:
	if _rachaduras:
		return
	_rachaduras = Node2D.new()
	_desenho.add_child(_rachaduras)
	for pontos: PackedVector2Array in [
			PackedVector2Array([Vector2(-31, -9), Vector2(-24, -2), Vector2(-29, 3), Vector2(-22, 9)]),
			PackedVector2Array([Vector2(-24, -2), Vector2(-11, 1), Vector2(-7, 6)]),
			PackedVector2Array([Vector2(4, -9), Vector2(-1, -3), Vector2(8, 1), Vector2(3, 9)]),
			PackedVector2Array([Vector2(8, 1), Vector2(19, -3), Vector2(24, 2)]),
			PackedVector2Array([Vector2(37, -9), Vector2(31, -1), Vector2(38, 3), Vector2(33, 9)])]:
		var risco := Line2D.new()
		risco.width = 2.0
		risco.default_color = Color(0.1, 0.25, 0.45)
		risco.points = pontos
		_rachaduras.add_child(risco)


func _montar() -> void:
	var forma := RectangleShape2D.new() # A da cena é uma só para todas.
	forma.size = Vector2(largura, ALTURA)
	_colisao.shape = forma
	var m := Vector2(largura, ALTURA) / 2.0
	var t := -m.y + ALTURA_TOPO
	_desenho.polygon = PackedVector2Array([Vector2(-m.x, t), Vector2(m.x, t), m, Vector2(-m.x, m.y)])
	_topo.polygon = PackedVector2Array([-m, Vector2(m.x, -m.y), Vector2(m.x, t), Vector2(-m.x, t)])


func pintar(cor: Color, cor_topo: Color) -> void:
	_desenho.color = COR_AREIA if areia else cor
	_topo.color = COR_AREIA_TOPO if areia else cor_topo
	if gelo_fino:
		_desenho.color = COR_GELO_FINO
		_topo.color = COR_GELO_FINO_TOPO
		_desenhar_rachaduras()
	elif escorregadia:
		_desenho.color = COR_ESCORREGA
		_topo.color = COR_ESCORREGA_TOPO


func _physics_process(delta: float) -> void:
	idade += delta
	if idade >= TEMPO_SURGINDO and _colisao.disabled:
		_colisao.disabled = false
	if restante() <= 0.0:
		saindo = true
		queue_free()
		return
	_atualizar_visual()


## Muda quanto falta para ela sumir.
func durar(tempo: float) -> void:
	vida = tempo + idade - TEMPO_SURGINDO


func topo() -> float:
	return position.y - ALTURA / 2.0


func restante() -> float:
	return TEMPO_SURGINDO + vida - idade


func falta_surgir() -> float:
	return maxf(0.0, TEMPO_SURGINDO - idade)


func _atualizar_visual() -> void:
	if idade < TEMPO_SURGINDO:
		var p := idade / TEMPO_SURGINDO
		_desenho.scale = Vector2(lerpf(0.3, 1.0, p), 1.0)
		_desenho.modulate.a = 1.0 if areia else 0.3
		return
	_desenho.scale = Vector2.ONE
	if rachado: # Pisaram: treme até quebrar, sem piscar, com a rachadura à vista.
		# Só o desenho treme: a colisão fica parada.
		_desenho.position = Vector2(sin(idade * 70.0) * 5.0, cos(idade * 95.0) * 2.5)
		_desenho.modulate.a = 1.0
		return
	var r := restante()
	_desenho.modulate.a = lerpf(0.45, 1.0, clampf(r / minf(vida, TEMPO_DESBOTANDO), 0.0, 1.0))
	if areia: # Opaca: não desbota com o tempo, só pisca antes de sumir.
		_desenho.modulate.a = 1.0
	if r < TEMPO_AVISO:
		_desenho.position.x = sin(idade * 70.0) * 2.0
		_desenho.modulate.a = 0.55 if fmod(r, 0.2) > 0.1 else 0.2
