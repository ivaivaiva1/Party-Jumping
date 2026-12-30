class_name Barril
extends Entidade
## Barril-canhão: o personagem entra e só é lançado, para onde ele aponta, quando
## aperta o pulo. Se o barril some com ele dentro, ele cai.
## A força é sempre a mesma, e no começo do voo ela manda no
## personagem; só o dash a quebra (ver Movimento). Depois o controle é o normal. Ele
## não sabe onde está a próxima plataforma: quem a põe ao alcance é o jogo.

const DEBUG_AZUL := true ## Pinta de azul os que exigem dash. Desligar depois.
const RAIO := 42.0 ## Distância em que o personagem é puxado para dentro.
## A força do disparo, a mesma para todos e em qualquer dificuldade. Só muda, de
## um barril para outro, a parte de cada uma que o ângulo usa.
const FORCA_HORIZONTAL := 770.0
const FORCA_VERTICAL := 1100.0

## Do disparo só se chega à próxima com este dash, dado quando a força acaba.
## Zero = não precisa de dash. Quem decide é o jogo.
var dash := Vector2.ZERO
var exige_dash: bool:
	get: return dash != Vector2.ZERO
var angulo := 0.0 ## Para onde está virado; não muda.
var _dentro := 0 ## Cabe mais de um; cada um sai quando quiser.
var _idade_ocupado := 0.0


func _ready() -> void:
	if DEBUG_AZUL and exige_dash:
		$Corpo.color = Color(0.2, 0.45, 0.95)
		$Tabua.color = Color(0.12, 0.3, 0.7)


func configurar(posicao: Vector2, virado_para: float) -> void:
	position = posicao
	angulo = virado_para
	rotation = _direcao()


## A seta aponta para onde o personagem sai de verdade.
func _direcao() -> float:
	return lancamento(position, angulo).vel.angle()


## Como o personagem sai dele. Não depende de quem é nem de como entrou.
static func lancamento(de: Vector2, para_onde: float) -> Movimento.Estado:
	var e := Movimento.Estado.new()
	e.pos = de
	e.vel = Vector2.from_angle(para_onde) * Vector2(FORCA_HORIZONTAL, FORCA_VERTICAL)
	e.olhando = signf(e.vel.x) if e.vel.x != 0.0 else 1.0
	e.lancado = true
	e.forca_barril = Movimento.TEMPO_FORCA_BARRIL
	return e


func entrar() -> void:
	_dentro += 1
	_idade_ocupado = 0.0


func disparar() -> void:
	_dentro -= 1
	var t := create_tween()
	t.tween_property(self, "scale", Vector2(1.35, 0.8), 0.06)
	t.tween_property(self, "scale", Vector2.ONE, 0.12)


func _physics_process(delta: float) -> void:
	_envelhecer(delta)
	rotation = _direcao()
	if _dentro > 0 and not saindo:
		# Treme enquanto tem alguém dentro.
		_idade_ocupado += delta
		rotation += sin(_idade_ocupado * 60.0) * 0.05


# O bot trata barril e plataforma do mesmo jeito.

func topo() -> float:
	return position.y + RAIO
