extends SceneTree

func _initialize() -> void:
	for caso in ["izquierda", "derecha", "interrupcion", "pared", "victoria", "aire"]:
		change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
		await scene_changed
		var mary := current_scene.get_node("Mary")
		var rival := current_scene.get_node("bandido")
		rival.set_physics_process(false)
		rival.probabilidad_guardia = 0.0
		await pasos(8)
		mary.sprite.flip_h = caso != "derecha" and caso != "pared"
		if caso == "derecha":
			rival.position.x = mary.position.x + 150
		if caso == "victoria":
			rival.vida = 1
		if caso == "aire":
			Input.action_press("saltar")
			await pasos(2)
			Input.action_release("saltar")
		var disparos := []
		mary.magia_lanzada.connect(func(lado): disparos.append(lado))
		Input.action_press("magia")
		await pasos(2)
		Input.action_release("magia")
		if mary.sprite.animation != &"Magia" or not disparos.is_empty():
			return fallo("Invocación " + caso)
		if caso == "interrupcion":
			mary.recibir_embestida(1, rival.position.x)
		await pasos(41)
		var esperado := 0 if caso == "interrupcion" else 1
		if disparos.size() != esperado:
			return fallo("Cantidad de disparos " + caso)
		if caso == "victoria":
			if not mary.victoria or rival.vida != 0:
				return fallo(caso)
			continue
		if caso in ["pared", "aire"]:
			await pasos(65)
		var dano := 1 if caso in ["izquierda", "derecha"] else 0
		if rival.vida != rival.vida_maxima - dano or not current_scene.disparos.is_empty() or mary.atacando:
			return fallo("Impacto o fin de lanzamiento " + caso)
	print("Magia en ambos sentidos, interrupción, pared, victoria y salto correctos")
	quit()

func pasos(n: int) -> void:
	for i in n:
		await physics_frame

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
