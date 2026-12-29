# godot --headless --fixed-fps 60 -s res://Pruebas/combate.gd
extends SceneTree

const MAPA = "res://Escenas/Escenarios/bosque_3.tscn"
const ARENA = "res://Escenas/Esenario_combate/Bosque.tscn"

func _initialize() -> void:
	change_scene_to_file(MAPA)
	await scene_changed
	var mary := get_first_node_in_group("jugador") as CharacterBody2D
	var bandido := current_scene.get_node("Bandido")
	for paso in 35:
		await physics_frame
	if not mary or bandido.position.x <= 320:
		fallar("Grupo o patrulla")
		return
	mary.position = Vector2(260, 447)
	for paso in 6:
		await physics_frame
	if bandido.velocity.x >= -100:
		fallar("Persecución")
		return
	if not await llegar(ARENA):
		fallar("Contacto")
		return
	mary = get_first_node_in_group("jugador")
	bandido = current_scene.get_node("bandido")
	aislar_embestida(bandido)
	if mary.modo_actual != mary.Modo.COMBATE or not bandido.modo_combate:
		fallar("Modos de combate")
		return
	var inicio_x := mary.position.x
	# La primera embestida debe descontar una sola vez.
	if not await esperar_carga(bandido) or mary.vida != 4 or mary.sprite.animation != &"Daño":
		fallar("Daño de embestida")
		return
	for paso in 30:
		await physics_frame
	if mary.vida != 4 or mary.position.x <= inicio_x:
		fallar("Daño o retroceso hacia la derecha")
		return
	mary.sprite.flip_h = true
	Input.action_press("defender")
	var bloqueo := await esperar_carga(bandido)
	Input.action_release("defender")
	if not bloqueo or mary.vida != 4 or not mary.defendiendo:
		fallar("Bloqueo")
		return
	var antes: float = bandido.position.x
	var retrocedio := false
	for paso in 40:
		await physics_frame
		if bandido.sprite.animation == &"Retroceso":
			retrocedio = true
	if not retrocedio or bandido.position.x >= antes - 40:
		fallar("Retirada tras bloquear")
		return
	if not await esperar_carga(bandido, true) or mary.vida != 4 or mary.position.x >= bandido.position.x:
		fallar("Esquiva por salto")
		return
	# Tras el salto el bandido queda a la derecha, detrás del escudo.
	inicio_x = mary.position.x
	Input.action_press("defender")
	if not await esperar_carga(bandido) or mary.vida != 3 or mary.defendiendo:
		fallar("Embestida por la espalda")
		return
	Input.action_release("defender")
	for paso in 30:
		await physics_frame
	if mary.position.x >= inicio_x:
		fallar("Retroceso hacia la izquierda")
		return
	inicio_x = mary.position.x
	mary.sprite.flip_h = false
	Input.action_press("defender")
	if not await esperar_carga(bandido) or mary.vida != 3 or mary.position.x != inicio_x:
		fallar("Bloqueo desde la derecha")
		return
	Input.action_release("defender")
	mary.vida = 1
	if not await esperar_carga(bandido) or mary.vida != 0 or not current_scene.terminado:
		fallar("Derrota")
		return
	if not await llegar(MAPA) or not current_scene.has_node("Bandido"):
		fallar("Regreso tras la derrota")
		return
	get_first_node_in_group("jugador").position = Vector2(260, 447)
	if not await llegar(ARENA):
		fallar("Reintento")
		return
	mary = get_first_node_in_group("jugador")
	bandido = current_scene.get_node("bandido")
	aislar_embestida(bandido)
	if mary.vida != mary.vida_maxima:
		fallar("Vida inicial")
		return
	var origen: float = bandido.position.x
	await atacar()
	if bandido.vida != 3 or bandido.position.x != origen:
		fallar("Ataque lejano o movimiento prematuro")
		return
	mary.position.x = origen + 54
	mary.sprite.flip_h = false
	await atacar()
	if bandido.vida != 3 or bandido.position.x >= origen - 40:
		fallar("Ataque de espaldas o retirada por proximidad")
		return
	mary.sprite.flip_h = true
	Input.action_press("defender")
	if not await esperar_carga(bandido):
		fallar("Preparar contraataque")
		return
	Input.action_release("defender")
	await physics_frame
	mary.sprite.flip_h = true
	var reacciones: Array[StringName] = []
	bandido.sprite.animation_changed.connect(func(): reacciones.append(bandido.sprite.animation))
	for vida in [2, 1]:
		await preparar_golpe(mary, bandido)
		var previo: float = bandido.position.x
		reacciones.clear()
		await atacar()
		if bandido.position.x >= previo or bandido.vida != vida or &"Daño_bandido" not in reacciones:
			fallar("Daño por ataque")
			return
	await preparar_golpe(mary, bandido)
	await atacar()
	if not current_scene.terminado or bandido.vida != 0 or not bandido.visible or bandido.sprite.animation != &"Derrota":
		fallar("Victoria")
		return
	if not await llegar(MAPA):
		fallar("Regreso al bosque")
		return
	await physics_frame
	mary = get_first_node_in_group("jugador")
	if current_scene.has_node("Bandido") or mary.position.distance_to(Vector2(260,447)) > 1:
		fallar("Punto de retorno o persistencia")
		return
	reload_current_scene()
	await scene_changed
	await physics_frame
	if current_scene.has_node("Bandido"):
		fallar("Reaparición tras recargar")
		return
	# Abrir el combate directamente equivale a una prueba desde el editor.
	change_scene_to_file(ARENA)
	await scene_changed
	var arena := current_scene
	mary = get_first_node_in_group("jugador")
	bandido = arena.get_node("bandido")
	aislar_embestida(bandido)
	for paso in 3:
		await preparar_golpe(mary, bandido)
		await atacar()
	for paso in 100:
		await physics_frame
	if current_scene == arena or current_scene.scene_file_path != ARENA:
		fallar("Reinicio de práctica")
		return
	print("Daño, victoria, retorno, persistencia y práctica correctos")
	quit()

# Colocar a Mary a alcance cuando el bandido ya comprometió su ataque.
func preparar_golpe(mary: Node, bandido: Node) -> void:
	for paso in 260:
		await physics_frame
		if bandido.estado == bandido.Estado.PREPARACION:
			mary.position.x = bandido.position.x + 54
			mary.sprite.flip_h = true
			return
	fallar("El bandido no volvió a atacar")

func atacar() -> void:
	Input.action_press("atacar")
	await physics_frame
	Input.action_release("atacar")
	for paso in 36:
		await physics_frame

func llegar(ruta: String) -> bool:
	for paso in 130:
		await physics_frame
		if current_scene and current_scene.scene_file_path == ruta:
			return true
	return false

func fallar(motivo: String) -> void:
	push_error(motivo)
	quit(1)

func esperar_carga(bandido: Node, saltar := false) -> bool:
	var aviso := false
	for paso in 250:
		await physics_frame
		if bandido.estado == bandido.Estado.PREPARACION:
			aviso = true
			if saltar and bandido.restante < 0.20:
				Input.action_press("saltar")
				await physics_frame
				Input.action_release("saltar")
				saltar = false
		if aviso and bandido.estado == bandido.Estado.RECUPERACION:
			return true
	return false

# Aislar la carga para comprobar su daño, defensa y esquiva de forma reproducible.
func aislar_embestida(rival: Node) -> void:
	rival.peso_daga = 0
	rival.peso_salto = 0
	rival.azar.seed = 12
