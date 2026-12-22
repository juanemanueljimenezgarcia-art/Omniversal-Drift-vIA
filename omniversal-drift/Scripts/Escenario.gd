extends Node2D

func _ready() -> void:
	var jugador := get_tree().get_first_node_in_group("jugador") as CharacterBody2D
	if Global.volver_al_encuentro:
		Global.volver_al_encuentro = false
		if jugador:
			jugador.global_position = Global.posicion_encuentro
		return
	if Global.punto_entrada.is_empty():
		return
	var punto := get_node_or_null(Global.punto_entrada) as Marker2D
	if punto == null or jugador == null:
		push_error("Falta el jugador o el marcador %s en %s" % [Global.punto_entrada, scene_file_path])
		return
	jugador.global_position = punto.global_position
