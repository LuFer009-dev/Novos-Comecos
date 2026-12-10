extends CharacterBody2D
class_name Player

## Gerencia a movimentação em 8 direções e o uso ativo de ferramentas, armas, colocação de objetos e interações:
## - Machado: corta árvores e tocos, dropando Toras de Madeira, Gravetos e Mudas.
## - Enxada: ara a terra na camada ChaoArado usando o tileset arado-0001.
## - Picareta: minera rochas de pedra, agregado de ferro e ouro; desmancha terra arada.
## - Regador (Bulling): hidrata a terra arada (versão mais escura) e acelera o crescimento de árvores.
## - Espadas & Lança de Madeira: ataques físicos.
## - Construções (Baú, Mesa de Trabalho, Cerca) e Mudas: exibe o indicador visual por-0001 no chão antes de posicionar.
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
var cena_cerca = preload("res://cenas/cerca.tscn")
var tex_indicador_por = preload("res://assets/sprites/ui/indicadores/por-0001.png")

var indicador_no: Node2D
var indicador_reticulo: Sprite2D
var indicador_fantasma: Sprite2D
var tempo_indicador: float = 0.0

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if InventoryManager.tem_posicao_salva:
		global_position = InventoryManager.posicao_salva_jogador
		InventoryManager.tem_posicao_salva = false
	
	# Restaura células aradas/hidratadas se carregou um save
	if InventoryManager.tem_arado_salvo:
		var chao_arado = get_tree().get_first_node_in_group("chao_arado")
		if chao_arado and chao_arado.has_method("importar_celulas"):
			chao_arado.importar_celulas(InventoryManager.arado_salvo)
		InventoryManager.tem_arado_salvo = false
	
	if sprite:
		sprite.play("idle")
	if sprite_ferramenta:
		sprite_ferramenta.visible = false
		sprite_ferramenta.z_index = 10
	
	criar_indicador_colocacao()

func criar_indicador_colocacao() -> void:
	indicador_no = Node2D.new()
	indicador_no.name = "IndicadorColocacao"
	indicador_no.top_level = true
	indicador_no.z_index = 15
	indicador_no.visible = false
	
	indicador_fantasma = Sprite2D.new()
	indicador_fantasma.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	indicador_fantasma.modulate = Color(1, 1, 1, 0.55)
	indicador_no.add_child(indicador_fantasma)
	
	indicador_reticulo = Sprite2D.new()
	indicador_reticulo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	indicador_reticulo.texture = tex_indicador_por
	indicador_no.add_child(indicador_reticulo)
	
	add_child(indicador_no)

func _process(delta: float) -> void:
	atualizar_indicador_colocacao(delta)

func atualizar_indicador_colocacao(delta: float) -> void:
	if indicador_no == null:
		return
	if HUD.inventario_aberto:
		indicador_no.visible = false
		return
	
	var item_ativo = InventoryManager.obter_item_ativo()
	if item_ativo.is_empty():
		indicador_no.visible = false
		return
	
	var tipo = item_ativo.get("tipo", "")
	var id = item_ativo.get("id", "")
	var pode_mostrar = (tipo == "construcao" and id in ["bau_madeira", "mesa_trabalho", "cerca_madeira"]) or (tipo == "semente" and id == "muda_carvalho")
	
	if not pode_mostrar:
		indicador_no.visible = false
		return
	
	var alvo = calcular_alvo_colocacao(get_global_mouse_position())
	var valido = verificar_espaco_livre_para_objeto(alvo, id)
	
	indicador_no.visible = true
	indicador_no.global_position = alvo
	
	tempo_indicador += delta
	var pulso = 1.0 + sin(tempo_indicador * 6.0) * 0.06
	indicador_reticulo.scale = (Vector2(0.7, 0.7) if id == "muda_carvalho" else Vector2(1.0, 1.0)) * pulso
	
	indicador_fantasma.texture = item_ativo.get("icone", null)
	if id in ["bau_madeira", "mesa_trabalho"]:
		indicador_fantasma.scale = Vector2(0.85, 0.85)
		indicador_fantasma.position = Vector2(0, -4)
	else:
		indicador_fantasma.scale = Vector2(1.0, 1.0)
		indicador_fantasma.position = Vector2(0, -4)
	
	if valido:
		indicador_reticulo.modulate = Color(1.0, 1.0, 1.0, 0.95)
		indicador_fantasma.modulate = Color(1.0, 1.0, 1.0, 0.55)
	else:
		indicador_reticulo.modulate = Color(1.0, 0.3, 0.3, 0.95)
		indicador_fantasma.modulate = Color(1.0, 0.35, 0.35, 0.45)

func calcular_alvo_colocacao(pos_mouse: Vector2) -> Vector2:
	var dir = pos_mouse - global_position
	var pos_limitada = pos_mouse if dir.length() <= 105.0 else (global_position + dir.normalized() * 105.0)
	var grid_pos = Vector2(round(pos_limitada.x / 16.0) * 16.0, round(pos_limitada.y / 16.0) * 16.0)
	if grid_pos.distance_to(global_position) < 22.0:
		var frente = global_position + direcao_olhar * 32.0
		grid_pos = Vector2(round(frente.x / 16.0) * 16.0, round(frente.y / 16.0) * 16.0)
	return grid_pos

func verificar_espaco_livre_para_objeto(grid_pos: Vector2, _id: String) -> bool:
	if grid_pos.distance_to(global_position) < 20.0:
		return false
	for grupo in ["mesas_trabalho", "baus", "cercas", "arvores", "rochas"]:
		for obj in get_tree().get_nodes_in_group(grupo):
			if is_instance_valid(obj) and obj.global_position.distance_to(grid_pos) < 22.0:
				return false
	return true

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
		
		if mouse_tela.y > tela_tamanho.y - 95 and abs(mouse_tela.x - tela_tamanho.x * 0.5) < 280:
			return
		if mouse_tela.y < 85 and (mouse_tela.x > tela_tamanho.x - 100 or mouse_tela.x < 280):
			return
		
		var pos_mundo = get_global_mouse_position()
		var item_ativo = InventoryManager.obter_item_ativo()
		var tipo_ativo = item_ativo.get("tipo", "")
		
		# Se não estiver segurando item de construção, permite clicar direto na Mesa/Baú
		if tipo_ativo != "construcao" and tentar_interagir_objeto_em(pos_mundo):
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
	
	var dist = global_position.distance_to(pos_alvo)
	var pos_acao = pos_alvo if dist <= 110.0 else (global_position + direcao_olhar * 32.0)
	
	match tipo:
		"machado":
			animar_balanco_ferramenta(icone)
			acao_machado(pos_acao)
		"picareta":
			animar_balanco_ferramenta(icone)
			acao_picareta(pos_acao)
		"ferramenta":
			animar_balanco_ferramenta(icone)
			if id == "enxada_madeira":
				acao_enxada(pos_acao)
			elif id == "bulling":
				acao_regador(pos_acao)
		"arma":
			animar_balanco_ferramenta(icone)
			print("[%s] Luan desferiu golpe (Dano: %d, Alcance: %d)!" % [item_ativo.get("nome", "Arma"), item_ativo.get("dano", 10), int(item_ativo.get("alcance", 50))])
		"semente":
			if id == "muda_carvalho":
				acao_plantar_muda(pos_acao)
		"construcao":
			if id == "mesa_trabalho":
				acao_posicionar_estrutura(pos_alvo, cena_mesa_trabalho, id)
			elif id == "bau_madeira":
				acao_posicionar_estrutura(pos_alvo, cena_bau, id)
			elif id == "cerca_madeira":
				acao_posicionar_estrutura(pos_alvo, cena_cerca, id)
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
	
	var chao_arado = get_tree().get_first_node_in_group("chao_arado")
	if chao_arado and chao_arado.has_method("desfazer_em") and chao_arado.desfazer_em(pos):
		print("[Picareta] Terra arada desfeita.")
		return
	
	for terra in get_tree().get_nodes_in_group("terras_aradas"):
		if not is_instance_valid(terra):
			continue
		if terra.global_position.distance_to(pos) < 32.0 and global_position.distance_to(terra.global_position) <= 100.0:
			terra.desfazer_canteiro()
			return
	
	print("[Picareta] Golpe no ar.")

# --- 3. AÇÃO DA ENXADA (ARAR A TERRA COM NOVO TILESET arado-0001) ---
func acao_enxada(pos: Vector2) -> void:
	var chao_arado = get_tree().get_first_node_in_group("chao_arado")
	var alvo_centro = chao_arado.centro_bloco_mundo(chao_arado.mundo_para_bloco_base(pos)) if chao_arado else Vector2(round(pos.x / 32.0) * 32.0, round(pos.y / 32.0) * 32.0)
	
	for obstaculo in get_tree().get_nodes_in_group("arvores") + get_tree().get_nodes_in_group("rochas") + get_tree().get_nodes_in_group("mesas_trabalho") + get_tree().get_nodes_in_group("baus"):
		if is_instance_valid(obstaculo) and obstaculo.global_position.distance_to(alvo_centro) < 26.0:
			print("[Enxada] Terreno bloqueado por objeto.")
			return
	
	if chao_arado and chao_arado.has_method("arar_em"):
		if chao_arado.arar_em(pos):
			print("[Enxada] Terra arada com sucesso!")
		else:
			print("[Enxada] Este solo já está arado.")
		return
	
	var novo_canteiro = cena_terra_arada.instantiate() as TerraArada
	novo_canteiro.global_position = alvo_centro
	novo_canteiro.add_to_group("terras_aradas")
	get_parent().add_child(novo_canteiro)

# --- 4. AÇÃO DO REGADOR (HIDRATAR TERRA ARADA / ÁRVORES) ---
func acao_regador(pos: Vector2) -> void:
	var chao_arado = get_tree().get_first_node_in_group("chao_arado")
	if chao_arado and chao_arado.has_method("regar_em") and chao_arado.regar_em(pos):
		print("[Regador] Solo arado hidratado (mais escuro)!")
		return
	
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
	var grid_pos = calcular_alvo_colocacao(pos)
	if not verificar_espaco_livre_para_objeto(grid_pos, "muda_carvalho"):
		print("[Plantio] Espaço ocupado!")
		return
	var nova_arvore = cena_arvore.instantiate() as Arvore
	nova_arvore.estagio_atual = Arvore.Estagio.BROTO
	nova_arvore.global_position = grid_pos
	get_parent().add_child(nova_arvore)
	InventoryManager.consumir_item_ativo(1)
	print("[Plantio] Muda de Carvalho plantada em: ", grid_pos)

# --- 6. POSICIONAR ESTRUTURAS (BAÚ / MESA DE TRABALHO / CERCA) ---
func acao_posicionar_estrutura(pos_alvo: Vector2, cena_estrutura: PackedScene, item_id: String) -> void:
	var grid_pos = calcular_alvo_colocacao(pos_alvo)
	if not verificar_espaco_livre_para_objeto(grid_pos, item_id):
		print("[Construção] Local ocupado ou próximo demais.")
		return
	var inst = cena_estrutura.instantiate()
	inst.global_position = grid_pos
	get_parent().add_child(inst)
	
	# Efeito elástico ao posicionar no chão
	inst.scale = Vector2(0.75, 1.25)
	var tween = inst.create_tween()
	tween.tween_property(inst, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	InventoryManager.consumir_item_ativo(1)
	print("[Construção] ", item_id, " posicionado em: ", grid_pos)

# --- 7. COMIDA ---
func comer_alimento() -> void:
	if stats and stats.vida_atual < stats.vida_maxima:
		stats.curar(20.0)
		InventoryManager.consumir_item_ativo(1)
		print("[Comida] Luan comeu e recuperou 20 HP!")
