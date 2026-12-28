extends SceneTree

func _initialize() -> void:
	for lado in [1, -1]:
		change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
		await scene_changed
		var b := current_scene.get_node("bandido")
		var mary := current_scene.get_node("Mary")
		b.position.x = -630 if lado == 1 else 278
		mary.position.x = b.position.x + lado * 70
		var vuelo := 0
		for paso in 100:
			await physics_frame
			if b.estado == b.Estado.SALTO:
				vuelo += 1
				if b.sprite.animation != &"Salto":
					return fallo("Animación de salto")
			if b.estado == b.Estado.ATERRIZAJE:
				break
		if vuelo < 40 or not b.is_on_floor() or b.estado != b.Estado.ATERRIZAJE:
			return fallo("Salto incompleto")
		if (b.position.x - mary.position.x) * lado <= 0 or b.sentido != -lado or b.espera_salto <= 0:
			return fallo("Posición o giro al aterrizar")
	change_scene_to_file("res://Escenas/Esenario_combate/Bosque.tscn")
	await scene_changed
	var enemigo := current_scene.get_node("bandido")
	var jugadora := current_scene.get_node("Mary")
	enemigo.position.x = -630
	jugadora.position.x = -555
	jugadora.sprite.flip_h = true
	for paso in 50:
		await physics_frame
		if enemigo.estado == enemigo.Estado.SALTO:
			break
	Input.action_press("saltar")
	await physics_frame
	Input.action_release("saltar")
	Input.action_press("atacar")
	await physics_frame
	Input.action_release("atacar")
	for paso in 20:
		await physics_frame
		if enemigo.vida < enemigo.vida_maxima:
			break
	if enemigo.vida != enemigo.vida_maxima - 1 or enemigo.is_on_floor():
		return fallo("Intercepción aérea")
	print("Salto desde ambas esquinas e intercepción aérea correctos")
	quit()

func fallo(motivo: String) -> void:
	push_error(motivo)
	quit(1)
