# godot --headless --script res://Pruebas/transiciones.gd
extends SceneTree

func _initialize() -> void:
	probar.call_deferred()

func probar() -> void:
	change_scene_to_file("res://Escenas/Escenarios/orfanato.tscn")
	await scene_changed
	for mapa in ["bosque_1", "bosque_2", "bosque_3", "entrada_pueblo", "bosque_3",
			"bosque_2", "bosque_3_2", "bosque_2", "bosque_1", "orfanato"]:
		var destino := "res://Escenas/Escenarios/%s.tscn" % mapa
		var jugador := get_first_node_in_group("jugador") as CharacterBody2D
		jugador.name = "Prueba"
		var entrada := ""
		for nodo in current_scene.get_children():
			if nodo is Area2D and nodo.destino == destino:
				entrada = nodo.entrada
				jugador.global_position = nodo.get_child(0).global_position - jugador.get_node("CollisionMary").position
				break
		for paso in 30:
			await physics_frame
			if current_scene and current_scene.scene_file_path == destino:
				break
		for paso in 5:
			await physics_frame
		if not current_scene or current_scene.scene_file_path != destino:
			push_error("No se llegó a " + mapa)
			quit(1)
			return
		jugador = get_first_node_in_group("jugador")
		print(mapa, " ", entrada, " ", jugador.global_position)
		if entrada and jugador.global_position.distance_to(current_scene.get_node(entrada).global_position) > 0.1:
			push_error("Aparición incorrecta en " + mapa)
			quit(1)
			return
	quit()
