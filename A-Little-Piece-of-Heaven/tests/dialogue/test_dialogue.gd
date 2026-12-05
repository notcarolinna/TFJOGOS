
extends Node


# ==================================================
# INITIALIZATION
# ==================================================

func _ready() -> void:

	DialogueManager.choice_selected.connect(_on_choice_selected)

	var test_lines: Array[Dictionary] = [

		{
			"speaker": "Oliver",
			"text": "Anna? Você está bem? Eu estava esperando por você há horas."
		},

		{
			"speaker": "Anna",
			"text": "Estou bem... Só preciso descansar."
		},

		{
			"speaker": "Oliver",
			"text": "O que devo fazer agora?",

			"choices": [

				{
					"id": "comfort_anna",
					"text": "Ficar ao lado da Anna.",

					"lines": [

						{
							"speaker": "Oliver",
							"text": "Não se preocupe. Vou ficar aqui com você."
						},

						{
							"speaker": "Anna",
							"text": "Obrigada, Oliver. Isso significa muito para mim."
						}
					]
				},

				{
					"id": "leave_anna",
					"text": "Deixar Anna descansar sozinha.",

					"lines": [

						{
							"speaker": "Oliver",
							"text": "Tudo bem. Vou deixar você descansar."
						},

						{
							"speaker": "Anna",
							"text": "Certo... Até depois."
						}
					]
				},

				{
					"id": "question_anna",
					"text": "Perguntar o que aconteceu.",

					"lines": [

						{
							"speaker": "Oliver",
							"text": "Anna, preciso saber o que aconteceu com você."
						},

						{
							"speaker": "Anna",
							"text": "Por favor... Não quero falar sobre isso agora."
						}
					]
				}
			]
		},

		{
			"speaker": "Oliver",
			"text": "Tudo bem..."
		}
	]

	DialogueManager.start_dialogue(
		&"test_conversation",
		test_lines
	)


# ==================================================
# CHOICE EVENTS
# ==================================================

func _on_choice_selected(choice_id: StringName) -> void:
	print("[TestDialogue] Selected choice: ", choice_id)
