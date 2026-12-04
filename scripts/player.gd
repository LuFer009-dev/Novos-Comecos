extends CharacterBody2D
class_name Player

## Gerencia a movimentação em 8 direções e o uso ativo de ferramentas, armas e interações:
## - Machado: corta árvores e tocos, dropando Toras de Madeira, Gravetos e Mudas.
## - Enxada: ara a terra da fazenda no local clicado.
## - Picareta: minera rochas de pedra, agregado de ferro e ouro; desmancha canteiros.
## - Regador (Bulling): rega canteiros e acelera o crescimento de árvores.
## - Espadas & Lança de Madeira: ataques físicos com alcance variado.
## - Mudas e Construções: planta mudas e posiciona Baús e Mesas de Trabalho no mapa.
## - Tecla F ou clique: interage com Mesas de Trabalho e Baús próximos.

@export var velocidade: float = 160.0
@export var aceleracao: float = 1200.0
@export var friccao: float = 1000.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var stats: PlayerStats = $PlayerStats
@onready var pivot_ferramenta: Node2D = $PivotFerramenta
@onready var sprite_ferramenta: Sprite2D = $PivotFerramenta/SpriteFerramenta
@onready var raycast_acao: RayCast2D = $RayCastAcao

var direcao_olhar: Vector2 = Vector2.DOWN
var direcao_movimento: Vector2 = Vector2.ZERO
var esta_usando_ferramenta: bool = false

var cena_terra_arada = preload("res://cenas/terra_arada.tscn")
var cena_arvore = preload("res://cenas/arvore.tscn")
var cena_mesa_trabalho = preload("res://cenas/mesa_trabalho.tscn")
var cena_bau = preload("res://cenas/bau.tscn")

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if InventoryManager.tem_posicao_salva:
		global_position = InventoryManager.posicao_salva_jogador
		InventoryManager.tem_posicao_salva = false
	if sprite:
		sprite.play("idle")
	if sprite_ferramenta:
		sprite_ferramenta.visible = false
		sprite_ferramenta.z_index = 10

func _physics_process(delta: float) -> void:
	if HUD.inventario_aberto:
		velocity = Vector2.ZERO
		move_and_slide()
		if sprite:
			sprite.play("idle")
		return
	
	if esta_usando_ferramenta:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	processar_movimento(delta)
	atualizar_proximidade_mesa_trabalho()

func atualizar_proximidade_mesa_trabalho() -> void:
	var perto = false
	for mesa in get_tree().get_nodes_in_group("mesas_trabalho"):
		if is_instance_valid(mesa) and global_position.distance_to(mesa.global_position) <= 85.0:
			perto = true
			break
	if not HUD.inventario_aberto:
		InventoryManager.esta_na_mesa_trabalho = perto

func _input(event: InputEvent) -> void:
	if HUD.inventario_aberto:
		return
	
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_tela = get_viewport().get_mouse_position()
		var tela_tamanho = get_viewport_rect().size
		
		# Ignora cliques sobre a barra de ferramentas inferior
		if mouse_tela.y > tela_tamanho.y - 95 and abs(mouse_tela.x - tela_tamanho.x * 0.5) < 280:
			return
		# Ignora cliques sobre o botão de pausa no canto superior direito ou corações no topo esquerdo
		if mouse_tela.y < 85 and (mouse_tela.x > tela_tamanho.x - 100 or mouse_tela.x < 280):
			return
		
		var pos_mundo = get_global_mouse_position()
		if tentar_interagir_objeto_em(pos_mundo):
			get_viewport().set_input_as_handled()
			return
		
		usar_ferramenta_no_ponto(pos_mundo)
		get_viewport().set_input_as_handled()
	
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F:
			if tentar_interagir_objeto_proximo():
				get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_SPACE:
			usar_ferramenta_no_ponto(global_position + direcao_olhar * 32.0)
			get_viewport().set_input_as_handled()

func tentar_interagir_objeto_em(pos_mundo: Vector2) -> bool:
	for mesa in get_tree().get_nodes_in_group("mesas_trabalho"):
		if is_instance_valid(mesa) and mesa.global_position.distance_to(pos_mundo) <= 26.0 and global_position.distance_to(mesa.global_position) <= 85.0:
			mesa.interagir()
			return true
	for bau in get_tree().get_nodes_in_group("baus"):
		if is_instance_valid(bau) and bau.global_position.distance_to(pos_mundo) <= 26.0 and global_position.distance_to(bau.global_position) <= 85.0:
			bau.interagir()
			return true
	return false

func tentar_interagir_objeto_proximo() -> bool:
	var melhor_dist = 85.0
	var alvo = null
	for obj in get_tree().get_nodes_in_group("mesas_trabalho") + get_tree().get_nodes_in_group("baus"):
		if not is_instance_valid(obj):
			continue
		var d = global_position.distance_to(obj.global_position)
		if d <= melhor_dist:
			melhor_dist = d
			alvo = obj
	if alvo and alvo.has_method("interagir"):
		alvo.interagir()
		return true
	return false

func processar_movimento(delta: float) -> void:
	var input := Vector2.ZERO
	
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		input.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		input.y += 1.0
	
	direcao_movimento = input.normalized()
	
	if direcao_movimento != Vector2.ZERO:
		direcao_olhar = direcao_movimento
		velocity = velocity.move_toward(direcao_movimento * velocidade, aceleracao * delta)
		
		if raycast_acao:
			raycast_acao.target_position = direcao_olhar * 32.0
		
		if sprite:
			sprite.play("walk")
			atualizar_orientacao_visual(direcao_movimento.x)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friccao * delta)
		if sprite:
			sprite.play("idle")
	
	move_and_slide()

func atualizar_orientacao_visual(dir_x: float) -> void:
	if sprite == null:
		return
	if dir_x > 0.05:
		sprite.flip_h = true
	elif dir_x < -0.05:
		sprite.flip_h = false

func usar_ferramenta_no_ponto(pos_alvo: Vector2) -> void:
	if esta_usando_ferramenta:
		return
	
	var item_ativo = InventoryManager.obter_item_ativo()
	if item_ativo.is_empty():
		return
	
	var tipo = item_ativo.get("tipo", "")
	var id = item_ativo.get("id", "")
	var icone = item_ativo.get("icone", null)
	
	var vetor_clique = pos_alvo - global_position
	if vetor_clique.length() > 6.0:
		direcao_olhar = vetor_clique.normalized()
		atualizar_orientacao_visual(direcao_olhar.x)
	
	animar_balanco_ferramenta(icone)
	
	var dist = global_position.distance_to(pos_alvo)
	var pos_acao = pos_alvo if dist <= 110.0 else (global_position + direcao_olhar * 32.0)
	
	match tipo:
		"machado":
			acao_machado(pos_acao)
		"picareta":
			acao_picareta(pos_acao)
		"ferramenta":
			if id == "enxada_madeira":
				acao_enxada(pos_acao)
			elif id == "bulling":
				acao_regador(pos_acao)
		"arma":
			print("[%s] Luan desferiu golpe (Dano: %d, Alcance: %d)!" % [item_ativo.get("nome", "Arma"), item_ativo.get("dano", 10), int(item_ativo.get("alcance", 50))])
		"semente":
			if id == "muda_carvalho":
				acao_plantar_muda(pos_acao)
		"construcao":
			if id == "mesa_trabalho":
				acao_posicionar_estrutura(pos_acao, cena_mesa_trabalho, "mesas_trabalho")
			elif id == "bau_madeira":
				acao_posicionar_estrutura(pos_acao, cena_bau, "baus")
		"comida":
			comer_alimento()

func animar_balanco_ferramenta(icone_textura: Texture2D) -> void:
	if sprite_ferramenta == null or icone_textura == null:
		return
	
	esta_usando_ferramenta = true
	sprite_ferramenta.texture = icone_textura
	var tam = icone_textura.get_size()
	if tam.x >= 28.0 or tam.y >= 28.0:
		sprite_ferramenta.scale = Vector2(0.55, 0.55)
	else:
		sprite_ferramenta.scale = Vector2(0.9, 0.9)
	sprite_ferramenta.visible = true
	
	pivot_ferramenta.rotation = direcao_olhar.angle()
	
	var ang_inicio = -50.0
	var ang_fim = 50.0
	if direcao_olhar.x < -0.05:
		ang_inicio = 50.0
		ang_fim = -50.0
	
	sprite_ferramenta.rotation_degrees = ang_inicio
	
	var tween = create_tween()
	tween.tween_property(sprite_ferramenta, "rotation_degrees", ang_fim, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tween.finished
	
	sprite_ferramenta.visible = false
	esta_usando_ferramenta = false

# --- 1. AÇÃO DO MACHADO ---
func acao_machado(pos: Vector2) -> void:
	var arvore_mais_proxima: Arvore = null
	var menor_dist = 60.0
	
	for arvore in get_tree().get_nodes_in_group("arvores"):
		if not is_instance_valid(arvore):
			continue
		var dist_clique = arvore.global_position.distance_to(pos)
		var dist_jogador = global_position.distance_to(arvore.global_position)
		if dist_jogador <= 110.0 and dist_clique < menor_dist:
			menor_dist = dist_clique
			arvore_mais_proxima = arvore
	
	if arvore_mais_proxima:
		arvore_mais_proxima.golpear_arvore()
	else:
		print("[Machado] Golpe no ar.")

# --- 2. AÇÃO DA PICARETA ---
func acao_picareta(pos: Vector2) -> void:
	var rocha_mais_proxima: RochaMinerio = null
	var menor_dist = 55.0
	
	for rocha in get_tree().get_nodes_in_group("rochas"):
		if not is_instance_valid(rocha):
			continue
		var dist_clique = rocha.global_position.distance_to(pos)
		var dist_jogador = global_position.distance_to(rocha.global_position)
		if dist_jogador <= 110.0 and dist_clique < menor_dist:
			menor_dist = dist_clique
			rocha_mais_proxima = rocha
	
	if rocha_mais_proxima:
		rocha_mais_proxima.golpear_rocha()
		return
	
	for terra in get_tree().get_nodes_in_group("terras_aradas"):
		if not is_instance_valid(terra):
			continue
		if terra.global_position.distance_to(pos) < 32.0 and global_position.distance_to(terra.global_position) <= 100.0:
			terra.desfazer_canteiro()
			return
	
	print("[Picareta] Golpe no ar.")

# --- 3. AÇÃO DA ENXADA (ARAR A TERRA) ---
func acao_enxada(pos: Vector2) -> void:
	var tile_pos = Vector2(round(pos.x / 32.0) * 32.0, round(pos.y / 32.0) * 32.0)
	
	for terra in get_tree().get_nodes_in_group("terras_aradas"):
		if is_instance_valid(terra) and terra.global_position.distance_to(tile_pos) < 18.0:
			print("[Enxada] Este solo já está arado.")
			return
	
	for obstaculo in get_tree().get_nodes_in_group("arvores") + get_tree().get_nodes_in_group("rochas"):
		if is_instance_valid(obstaculo) and obstaculo.global_position.distance_to(tile_pos) < 24.0:
			print("[Enxada] Terreno bloqueado.")
			return
	
	var novo_canteiro = cena_terra_arada.instantiate() as TerraArada
	novo_canteiro.global_position = tile_pos
	novo_canteiro.add_to_group("terras_aradas")
	get_parent().add_child(novo_canteiro)
	print("[Enxada] Solo arado com sucesso em: ", tile_pos)

# --- 4. AÇÃO DO REGADOR ---
func acao_regador(pos: Vector2) -> void:
	for terra in get_tree().get_nodes_in_group("terras_aradas"):
		if is_instance_valid(terra) and terra.global_position.distance_to(pos) < 32.0 and global_position.distance_to(terra.global_position) <= 100.0:
			terra.regar()
			return
	
	for arvore in get_tree().get_nodes_in_group("arvores"):
		if is_instance_valid(arvore) and arvore.global_position.distance_to(pos) < 50.0 and global_position.distance_to(arvore.global_position) <= 100.0:
			arvore.regar_arvore()
			return
	
	print("[Regador] Água espirrada no solo.")

# --- 5. PLANTAR MUDA ---
func acao_plantar_muda(pos: Vector2) -> void:
	for obstaculo in get_tree().get_nodes_in_group("arvores") + get_tree().get_nodes_in_group("rochas"):
		if is_instance_valid(obstaculo) and obstaculo.global_position.distance_to(pos) < 26.0:
			print("[Plantio] Espaço ocupado!")
			return
	var nova_arvore = cena_arvore.instantiate() as Arvore
	nova_arvore.estagio_atual = Arvore.Estagio.BROTO
	nova_arvore.global_position = pos
	get_parent().add_child(nova_arvore)
	InventoryManager.consumir_item_ativo(1)
	print("[Plantio] Muda de Carvalho plantada em: ", pos)

# --- 6. POSICIONAR ESTRUTURAS (MESA DE TRABALHO / BAÚ) ---
func acao_posicionar_estrutura(pos: Vector2, cena_estrutura: PackedScene, grupo: String) -> void:
	var grid_pos = Vector2(round(pos.x / 16.0) * 16.0, round(pos.y / 16.0) * 16.0)
	if grid_pos.distance_to(global_position) < 22.0:
		grid_pos = global_position + direcao_olhar * 32.0
	for obj in get_tree().get_nodes_in_group(grupo):
		if is_instance_valid(obj) and obj.global_position.distance_to(grid_pos) < 24.0:
			print("[Construção] Já existe uma estrutura neste local.")
			return
	var inst = cena_estrutura.instantiate()
	inst.global_position = grid_pos
	get_parent().add_child(inst)
	InventoryManager.consumir_item_ativo(1)
	print("[Construção] Estrutura posicionada em: ", grid_pos)

# --- 7. COMIDA ---
func comer_alimento() -> void:
	if stats and stats.vida_atual < stats.vida_maxima:
		stats.curar(20.0)
		InventoryManager.consumir_item_ativo(1)
		print("[Comida] Luan comeu e recuperou 20 HP!")
