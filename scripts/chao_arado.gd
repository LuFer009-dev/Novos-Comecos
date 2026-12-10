extends TileMapLayer
class_name ChaoArado

## Gerencia a camada de TileSet da terra arada (arado-0001.png) com duas versões:
## - Versão 1 (linhas 0..2): Terra Arada Seca
## - Versão 2 (linhas 3..5): Terra Arada Hidratada (mais escura)
## Trabalha em blocos de 2x2 tiles de 16px (32x32 px por golpe de enxada) com autotile automático.

# Mapa de células aradas: Vector2i -> bool (false = seca, true = hidratada)
var celulas_aradas: Dictionary = {}

func _ready() -> void:
	# Se já existirem tiles pré-pintados na cena, indexa no dicionário
	for cell in get_used_cells():
		var atlas = get_cell_atlas_coords(cell)
		celulas_aradas[cell] = atlas.y >= 3
	
	# Se começar um novo mundo sem arado salvo, cria 2 canteiros demonstrativos (seco e hidratado)
	if celulas_aradas.is_empty() and not InventoryManager.tem_arado_salvo:
		arar_em(Vector2(48, -48))
		arar_em(Vector2(48, -16))
		regar_em(Vector2(48, -16))

func mundo_para_bloco_base(pos_mundo: Vector2) -> Vector2i:
	var local_pos = to_local(pos_mundo)
	var bx = int(floor(local_pos.x / 32.0)) * 2
	var by = int(floor(local_pos.y / 32.0)) * 2
	return Vector2i(bx, by)

func centro_bloco_mundo(base: Vector2i) -> Vector2:
	return to_global(Vector2((base.x + 1) * 16.0, (base.y + 1) * 16.0))

func esta_arado_em(pos_mundo: Vector2) -> bool:
	var base = mundo_para_bloco_base(pos_mundo)
	for dx in range(2):
		for dy in range(2):
			if celulas_aradas.has(base + Vector2i(dx, dy)):
				return true
	return false

func arar_em(pos_mundo: Vector2) -> bool:
	var base = mundo_para_bloco_base(pos_mundo)
	var alguma_nova = false
	for dx in range(2):
		for dy in range(2):
			var c = base + Vector2i(dx, dy)
			if not celulas_aradas.has(c):
				celulas_aradas[c] = false
				alguma_nova = true
	
	if not alguma_nova:
		return false
	
	atualizar_autotile_ao_redor(base)
	return true

func regar_em(pos_mundo: Vector2) -> bool:
	var base = mundo_para_bloco_base(pos_mundo)
	var achou = false
	for dx in range(2):
		for dy in range(2):
			var c = base + Vector2i(dx, dy)
			if celulas_aradas.has(c):
				celulas_aradas[c] = true
				achou = true
	
	if not achou:
		return false
	
	atualizar_autotile_ao_redor(base)
	return true

func desfazer_em(pos_mundo: Vector2) -> bool:
	var base = mundo_para_bloco_base(pos_mundo)
	var removeu = false
	for dx in range(2):
		for dy in range(2):
			var c = base + Vector2i(dx, dy)
			if celulas_aradas.has(c):
				celulas_aradas.erase(c)
				erase_cell(c)
				removeu = true
	
	if not removeu:
		return false
	
	atualizar_autotile_ao_redor(base)
	return true

func atualizar_autotile_ao_redor(base: Vector2i) -> void:
	for x in range(base.x - 1, base.x + 3):
		for y in range(base.y - 1, base.y + 3):
			var c = Vector2i(x, y)
			if celulas_aradas.has(c):
				atualizar_celula(c)

func atualizar_celula(c: Vector2i) -> void:
	var hidratada: bool = celulas_aradas.get(c, false)
	var y_offset: int = 3 if hidratada else 0
	
	var cima = celulas_aradas.has(c + Vector2i(0, -1))
	var baixo = celulas_aradas.has(c + Vector2i(0, 1))
	var esq = celulas_aradas.has(c + Vector2i(-1, 0))
	var dir = celulas_aradas.has(c + Vector2i(1, 0))
	
	var col = 2
	var row = 1
	
	if not cima and not esq:
		col = 1; row = 0
	elif not cima and not dir:
		col = 3; row = 0
	elif not baixo and not esq:
		col = 1; row = 2
	elif not baixo and not dir:
		col = 3; row = 2
	elif not cima:
		col = 2; row = 0
	elif not baixo:
		col = 2; row = 2
	elif not esq:
		col = 1; row = 1
	elif not dir:
		col = 3; row = 1
	elif not celulas_aradas.has(c + Vector2i(1, 1)):
		col = 4; row = 0
	elif not celulas_aradas.has(c + Vector2i(-1, 1)):
		col = 5; row = 0
	elif not celulas_aradas.has(c + Vector2i(1, -1)):
		col = 4; row = 1
	elif not celulas_aradas.has(c + Vector2i(-1, -1)):
		col = 5; row = 1
	else:
		col = 2; row = 1
	
	set_cell(c, 0, Vector2i(col, row + y_offset))

func exportar_celulas() -> Array:
	var lista: Array = []
	for c in celulas_aradas.keys():
		lista.append({"x": c.x, "y": c.y, "h": celulas_aradas[c]})
	return lista

func importar_celulas(lista: Array) -> void:
	clear()
	celulas_aradas.clear()
	for item in lista:
		if item is Dictionary:
			var c = Vector2i(int(item.get("x", 0)), int(item.get("y", 0)))
			celulas_aradas[c] = bool(item.get("h", false))
	for c in celulas_aradas.keys():
		atualizar_celula(c)
