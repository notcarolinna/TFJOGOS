
extends Node


func _input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode != KEY_F9:
		return

	if DialogueManager.is_active:
		return

	var lines: Array[Dictionary] = [
		{
			"speaker": "Oliver",
			"text": "Estou testando o sistema de diálogos."
		},
		{
			"speaker": "Oliver",
			"text": "Qual opção devo escolher?",
			"choices": [
				{
					"id": "option_one",
					"text": "Escolher a primeira opção."
				},
				{
					"id": "option_two",
					"text": "Escolher a segunda opção."
				}
			]
		},
		{
			"speaker": "Anna",
			"text": "Você já pode voltar a caminhar."
		}
	]

	DialogueManager.start_dialogue(
		&"movement_lock_test",
		lines
	)

	get_viewport().set_input_as_handled()
