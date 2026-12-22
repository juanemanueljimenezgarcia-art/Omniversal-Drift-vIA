extends Node

var punto_entrada := ""
var _cambiando := false

# Se reinicia al cerrar el juego, no al cambiar de escena.
var derrotados: Dictionary[String, bool] = {}
var enemigo_actual := ""
var posicion_encuentro := Vector2.ZERO
var volver_al_encuentro := false

func iniciar_encuentro(destino: String, enemigo: String, posicion: Vector2) -> void:
	if _cambiando:
		return
	enemigo_actual = enemigo
	posicion_encuentro = posicion
	cambiar_escena(destino, "")

func cambiar_escena(destino: String, entrada: String) -> void:
	if _cambiando:
		return
	_cambiando = true
	# Esperar a que termine la consulta de física del Area2D.
	_cargar.call_deferred(destino, entrada)

func _cargar(destino: String, entrada: String) -> void:
	var error := get_tree().change_scene_to_file(destino)
	if error != OK:
		push_error("No se pudo cargar %s (%s)" % [destino, error_string(error)])
	else:
		punto_entrada = entrada
		await get_tree().scene_changed
		punto_entrada = ""
	_cambiando = false
