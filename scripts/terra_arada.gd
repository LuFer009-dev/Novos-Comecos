extends Node2D
class_name TerraArada

## Canteiro individual compatível com o novo spritesheet arado-0001.png (seca e hidratada).

@onready var sprite: Sprite2D = $Sprite2D
@onready var area_clique: Area2D = $AreaClique

var esta_molhada: bool = false
var planta_plantada: String = ""

var tex_arado_sheet = preload("res://assets/sprites/Tileset/arado-0001.png")

func _ready() -> void:
	z_index = -7
	atualizar_textura()
	if area_clique:
		area_clique.input_event.connect(_on_area_input_event)

func atualizar_textura() -> void:
	if sprite == null:
		return
	var atlas = AtlasTexture.new()
	atlas.atlas = tex_arado_sheet
	atlas.region = Rect2(16, 48 if esta_molhada else 0, 48, 48)
	sprite.texture = atlas
	sprite.scale = Vector2(0.667, 0.667)

func _on_area_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		interagir()

func interagir() -> void:
	var player = get_tree().get_first_node_in_group("player")
	if player == null or global_position.distance_to(player.global_position) > 65.0:
		return
	
	var item_ativo = InventoryManager.obter_item_ativo()
	if item_ativo.is_empty():
		return
	
	var tipo = item_ativo.get("tipo", "")
	var id = item_ativo.get("id", "")
	
	if tipo == "picareta":
		desfazer_canteiro()
	elif id == "bulling" or tipo == "regador":
		regar()

func regar() -> void:
	esta_molhada = true
	atualizar_textura()

func desfazer_canteiro() -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2.ZERO, 0.12)
	await tween.finished
	queue_free()
