extends StaticBody2D
class_name BauFazenda

## Baú interativo com sprites fechado (bau-0001) e aberto (bauAberto-0001).
## Abre o armazenamento compartilhado do Baú da Fazenda na interface.

@onready var sprite: Sprite2D = $Sprite2D
@onready var area_clique: Area2D = $AreaClique
@onready var label_dica: Label = $LabelDica

var tex_fechado = preload("res://assets/sprites/objetos/bau-0001.png")
var tex_aberto = preload("res://assets/sprites/objetos/bauAberto-0001.png")
var esta_aberto: bool = false

func _ready() -> void:
	if sprite:
		sprite.texture = tex_fechado
	if area_clique:
		area_clique.input_event.connect(_on_area_input_event)
		area_clique.body_entered.connect(_on_body_entered)
		area_clique.body_exited.connect(_on_body_exited)
	if label_dica:
		label_dica.visible = false

func _on_body_entered(body: Node2D) -> void:
	if body is Player and label_dica:
		label_dica.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body is Player and label_dica:
		label_dica.visible = false

func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		interagir()

func interagir() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if global_position.distance_to(player.global_position) > 85.0:
		print("[Baú] Aproxime-se mais para abrir o baú.")
		return
	
	esta_aberto = true
	if sprite:
		sprite.texture = tex_aberto
		var tween = create_tween()
		tween.tween_property(sprite, "scale", Vector2(0.95, 0.8), 0.08)
		tween.tween_property(sprite, "scale", Vector2(0.85, 0.85), 0.08)
	
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("abrir_bau"):
		hud.abrir_bau(self)

func fechar() -> void:
	esta_aberto = false
	if sprite:
		sprite.texture = tex_fechado
