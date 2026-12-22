extends Node2D

# Salida de prueba mientras no haya resultados de combate.
func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_ESCAPE:
		Global.cambiar_escena("res://Escenas/Escenarios/bosque_3.tscn", "EntradaBosque3_1")
