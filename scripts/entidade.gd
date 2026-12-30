class_name Entidade
extends Node2D
## Barril, Cipo ou Cachoeira. Ocupa o lugar de uma plataforma no caminho: tem
## ordem e tempo de vida como ela, e a plataforma seguinte só nasce quando a
## anterior a esta some.

var vida := 4.0
var idade := 0.0
var saindo := false
var ordem := 0
var ultima := false ## Nunca é: o mundo sempre acaba em uma plataforma.
var folga := 0.0 ## Quanto resta para quem saiu da anterior no último instante e já a usou.
var destino := Vector2.ZERO ## Onde a plataforma seguinte vai nascer.
var esforco_destino := 0.0
var voo_destino := 0.0 ## Quanto dura o salto (ou o lançamento) até lá.
var sobrevida := 0.0 ## Quanto ela fica na tela depois da vez dela (só o barril).
var plataforma: Plataforma = null ## A seguinte, depois que nasce.


## Muda quanto falta para ela sumir.
func durar(tempo: float) -> void:
	vida = tempo + idade


func restante() -> float:
	return vida - idade


func falta_surgir() -> float:
	return 0.0


## Chamar a cada passo. Quando o tempo acaba, ela solta quem estiver nela.
func _envelhecer(delta: float) -> void:
	idade += delta
	if saindo:
		return
	if restante() <= 0.0:
		saindo = true
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.15)
		t.tween_callback(queue_free)
		return
	modulate.a = minf(1.0, idade / Plataforma.TEMPO_SURGINDO)
	# O barril pisca durante todo o último suspiro, já fora da vez dele.
	if restante() < (sobrevida if sobrevida > 0.0 else _tempo_de_aviso()):
		modulate.a = 1.0 if fmod(restante(), 0.2) > 0.1 else 0.4


## Quanto antes de sumir ela começa a piscar.
func _tempo_de_aviso() -> float:
	return Plataforma.TEMPO_AVISO
