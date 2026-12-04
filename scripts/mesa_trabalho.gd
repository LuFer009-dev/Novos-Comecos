extends StaticBody2D
class_name MesaTrabalho

## Bancada de Trabalho onde o Luan pode confeccionar ferramentas, armas e armaduras.

@onready var sprite: Sprite2D = $Sprite2D
@onready var area_clique: Area2D = $AreaClique
@onready var label_dica: Label = $LabelDica

var jogador_proximo: bool = false

func _ready() -> void:
	if area_clique:
		area_clique.input_event.connect(_on_area_input_event)
		area_clique.body_entered.connect(_on_body_entered)
		area_clique.body_exited.connect(_on_body_exited)
	if label_dica:
		label_dica.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		jogador_proximo = true
		if label_dica:
			label_dica.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		jogador_proximo = false
		if label_dica:
			label_dica.visible = false

func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		interagir()

func interagir() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if global_position.distance_to(player.global_position) > 85.0:
		print("[Mesa de Trabalho] Aproxime-se mais para usar a bancada.")
		return
	
	# Efeito visual de destaque
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(0.95, 0.8), 0.08)
	tween.tween_property(sprite, "scale", Vector2(0.85, 0.85), 0.1)
	
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("abrir_mesa_trabalho"):
		hud.abrir_mesa_trabalho()
