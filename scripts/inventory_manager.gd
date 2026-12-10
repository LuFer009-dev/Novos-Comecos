extends Node

## Gerenciador Central de Inventário, Armaduras, Baú e Crafting.
## Slots 0 a 5: Barra de ferramentas rápida (Hotbar).
## Slots 6 a 26: Mochila expandida (totalizando 27 slots de inventário, RF012).
## Slots 27 a 30: Equipamentos de Armadura (Capacete, Peitoral, Calças, Botas).
## Slots 31 a 42: Baú da Fazenda (12 slots extras).

signal inventario_atualizado()
signal slot_ativo_alterado(novo_indice: int)
signal defesa_alterada(total_defesa: int)
signal mesa_trabalho_estado_alterado(ativa: bool)

const SLOTS_HOTBAR: int = 6
const SLOTS_INVENTARIO: int = 27 # 0 a 26
const SLOT_CAPACETE: int = 27
const SLOT_PEITORAL: int = 28
const SLOT_CALCA: int = 29
const SLOT_BOTAS: int = 30
const BAU_INICIO: int = 31
const SLOTS_BAU: int = 12        # 31 a 42
const TOTAL_SLOTS: int = 43

const SAVE_FILE_PATH: String = "user://save_game.json"

var slots: Array = []
var slot_ativo: int = 0:
	set(valor):
		slot_ativo = clampi(valor, 0, SLOTS_HOTBAR - 1)
		slot_ativo_alterado.emit(slot_ativo)

var esta_na_mesa_trabalho: bool = false:
	set(valor):
		if esta_na_mesa_trabalho != valor:
			esta_na_mesa_trabalho = valor
			mesa_trabalho_estado_alterado.emit(esta_na_mesa_trabalho)

var posicao_salva_jogador: Vector2 = Vector2.ZERO
var tem_posicao_salva: bool = false
var arado_salvo: Array = []
var tem_arado_salvo: bool = false

# Banco de dados de itens
var itens_db: Dictionary = {
	"enxada_madeira": {
		"nome": "Enxada de Madeira",
		"tipo": "ferramenta",
		"icone": "res://assets/sprites/itens/Ferramentas/Aplicaveis/EnxadaMadeira-0001.png",
		"descricao": "Ferramenta essencial para arar a terra da fazenda.",
		"acumulavel": false
	},
	"machado_madeira": {
		"nome": "Machado de Madeira",
		"tipo": "machado",
		"icone": "res://assets/sprites/itens/Ferramentas/machadoMadeira-0001.png",
		"descricao": "Usado para cortar árvores e obter toras de madeira.",
		"acumulavel": false
	},
	"picareta_madeira": {
		"nome": "Picareta de Madeira",
		"tipo": "picareta",
		"icone": "res://assets/sprites/itens/Ferramentas/picaretaMadeira-0001.png",
		"descricao": "Usada para minerar pedras, agregados de ferro e ouro.",
		"acumulavel": false
	},
	"espada_madeira": {
		"nome": "Espada de Madeira",
		"tipo": "arma",
		"dano": 12,
		"alcance": 48.0,
		"icone": "res://assets/sprites/itens/Ferramentas/espadaMadeira-0001.png",
		"descricao": "Espada leve de treinamento feita à mão na Mesa de Trabalho.",
		"acumulavel": false
	},
	"lanca_madeira": {
		"nome": "Lança de Madeira",
		"tipo": "arma",
		"dano": 15,
		"alcance": 74.0,
		"icone": "res://assets/sprites/itens/Ferramentas/lancaMadeira-0001.png",
		"descricao": "Arma de haste longa com maior alcance de ataque.",
		"acumulavel": false
	},
	"espada_prata": {
		"nome": "Espada de Prata",
		"tipo": "arma",
		"dano": 25,
		"alcance": 52.0,
		"icone": "res://assets/sprites/itens/Armas/Espadas/EspadaPrataSimples-0001.png",
		"descricao": "Arma branca afiada forjada com lingotes de ferro.",
		"acumulavel": false
	},
	"pao": {
		"nome": "Pão Careca",
		"tipo": "comida",
		"icone": "res://assets/sprites/itens/Comidas/Pratos/pao-careca-0001.png",
		"descricao": "Pão tradicional, macio e nutritivo. Restaura 20 de vida.",
		"acumulavel": true
	},
	"bulling": {
		"nome": "Regador (Bulling)",
		"tipo": "ferramenta",
		"icone": "res://assets/sprites/itens/Ferramentas/Aplicaveis/bulling-0001.png",
		"descricao": "Usado para regar plantações e acelerar mudas de árvore.",
		"acumulavel": false
	},
	"tora_madeira": {
		"nome": "Tora de Madeira",
		"tipo": "material",
		"icone": "res://assets/sprites/cenario/arvores/tora-0001.png",
		"descricao": "Tora maciça de carvalho obtida ao derrubar árvores.",
		"acumulavel": true
	},
	"graveto": {
		"nome": "Graveto",
		"tipo": "material",
		"icone": "res://assets/sprites/itens/Itens/graveto-0001.png",
		"descricao": "Galho resistente usado para cabos de ferramentas.",
		"acumulavel": true
	},
	"pedra": {
		"nome": "Pedra",
		"tipo": "material",
		"icone": "res://assets/sprites/cenario/rochas/rocha-0001.png",
		"descricao": "Rocha bruta coletada com a picareta.",
		"acumulavel": true
	},
	"ferro": {
		"nome": "Agregado de Ferro",
		"tipo": "material",
		"icone": "res://assets/sprites/cenario/rochas/rochaFerro-0001.png",
		"descricao": "Minério bruto com veios de ferro. Funda para obter Lingotes de Ferro.",
		"acumulavel": true
	},
	"lingote_ferro": {
		"nome": "Lingote de Ferro",
		"tipo": "material",
		"icone": "res://assets/sprites/itens/Material/Minerios/LingoteFerro-0001.png",
		"descricao": "Barra refinada de ferro usada para forjar armaduras e espadas.",
		"acumulavel": true
	},
	"ouro": {
		"nome": "Agregado de Ouro",
		"tipo": "material",
		"icone": "res://assets/sprites/cenario/rochas/rochaOuro-0001.png",
		"descricao": "Minério dourado raro encontrado em rochas brilhantes.",
		"acumulavel": true
	},
	"lingote_ouro": {
		"nome": "Lingote de Ouro",
		"tipo": "material",
		"icone": "res://assets/sprites/itens/Material/Minerios/LingoteOuro-0001.png",
		"descricao": "Barra preciosa de ouro puro refinado.",
		"acumulavel": true
	},
	"tomate": {
		"nome": "Tomate",
		"tipo": "comida",
		"icone": "res://assets/sprites/itens/Comidas/Ingredientes/tomate-0001.png",
		"descricao": "Fruto vermelho fresco da horta.",
		"acumulavel": true
	},
	"cenoura": {
		"nome": "Cenoura",
		"tipo": "comida",
		"icone": "res://assets/sprites/itens/Comidas/Ingredientes/cenoura-000.png",
		"descricao": "Cenoura crocante e doce recém-colhida.",
		"acumulavel": true
	},
	"muda_carvalho": {
		"nome": "Muda de Carvalho",
		"tipo": "semente",
		"icone": "res://assets/sprites/cenario/arvores/muda1Carvalho-0001.png",
		"descricao": "Uma jovem muda de carvalho. Clique no chão para plantar uma nova árvore!",
		"acumulavel": true
	},
	# Peças de Armadura
	"capacete_ferro": {
		"nome": "Capacete de Ferro",
		"tipo": "capacete",
		"defesa": 5,
		"icone": "res://assets/sprites/itens/Armadura/Capacete-Molde-0001.png",
		"descricao": "Capacete de ferro resistente (+5 Defesa).",
		"acumulavel": false
	},
	"peitoral_ferro": {
		"nome": "Peitoral de Ferro",
		"tipo": "peitoral",
		"defesa": 12,
		"icone": "res://assets/sprites/itens/Armadura/Peitoralt-Molde-0001.png",
		"descricao": "Armadura pesada para o peito (+12 Defesa).",
		"acumulavel": false
	},
	"calca_ferro": {
		"nome": "Calças de Ferro",
		"tipo": "calca",
		"defesa": 8,
		"icone": "res://assets/sprites/itens/Armadura/Calca-Molde-0001.png",
		"descricao": "Proteção articulada para as pernas (+8 Defesa).",
		"acumulavel": false
	},
	"botas_ferro": {
		"nome": "Botas de Ferro",
		"tipo": "botas",
		"defesa": 4,
		"icone": "res://assets/sprites/itens/Armadura/Botas-Molde-0001.png",
		"descricao": "Botas reforçadas para os pés (+4 Defesa).",
		"acumulavel": false
	},
	# Itens Criáveis / Construções
	"tabua_madeira": {
		"nome": "Tábua de Madeira",
		"tipo": "material",
		"icone": "res://assets/sprites/itens/Criados/tabua_madeira.png",
		"descricao": "Madeira serrada essencial para bancadas, ferramentas e móveis.",
		"acumulavel": true
	},
	"mesa_trabalho": {
		"nome": "Mesa de Trabalho",
		"tipo": "construcao",
		"icone": "res://assets/sprites/objetos/mesa_trabalho-0001.png",
		"descricao": "Bancada de carpintaria para fabricar ferramentas e equipamentos. Clique no chão para posicionar!",
		"acumulavel": true
	},
	"bau_madeira": {
		"nome": "Baú de Madeira",
		"tipo": "construcao",
		"icone": "res://assets/sprites/objetos/bau-0001.png",
		"descricao": "Baú resistente para guardar seus recursos da fazenda.",
		"acumulavel": true
	},
	"tocha": {
		"nome": "Tocha",
		"tipo": "utilitario",
		"icone": "res://assets/sprites/itens/Criados/tocha.png",
		"descricao": "Tocha que ilumina os arredores no escuro.",
		"acumulavel": true
	},
	"cerca_madeira": {
		"nome": "Cerca de Madeira",
		"tipo": "construcao",
		"icone": "res://assets/sprites/itens/Criados/cerca_madeira.png",
		"descricao": "Cerca rústica de madeira para proteger as plantações.",
		"acumulavel": true
	}
}

# Banco de dados de receitas de Crafting
var receitas_db: Array = [
	{
		"id": "tabua_madeira",
		"nome": "Tábua de Madeira",
		"requer_mesa": false,
		"resultado": {"id": "tabua_madeira", "quantidade": 4},
		"ingredientes": [
			{"id": "tora_madeira", "quantidade": 1}
		],
		"descricao": "Corta 1 Tora de Madeira em 4 tábuas lisas."
	},
	{
		"id": "graveto",
		"nome": "Graveto",
		"requer_mesa": false,
		"resultado": {"id": "graveto", "quantidade": 2},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 1}
		],
		"descricao": "Modela tábuas em 2 gravetos para cabos de ferramentas."
	},
	{
		"id": "mesa_trabalho",
		"nome": "Mesa de Trabalho",
		"requer_mesa": false,
		"resultado": {"id": "mesa_trabalho", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 4},
			{"id": "tora_madeira", "quantidade": 2}
		],
		"descricao": "Bancada essencial para confeccionar ferramentas e armas."
	},
	{
		"id": "machado_madeira",
		"nome": "Machado de Madeira",
		"requer_mesa": true,
		"resultado": {"id": "machado_madeira", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 3},
			{"id": "graveto", "quantidade": 2}
		],
		"descricao": "Fabricado na Mesa de Trabalho para cortar árvores e obter toras."
	},
	{
		"id": "picareta_madeira",
		"nome": "Picareta de Madeira",
		"requer_mesa": true,
		"resultado": {"id": "picareta_madeira", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 3},
			{"id": "graveto", "quantidade": 2}
		],
		"descricao": "Fabricada na Mesa de Trabalho para extrair pedras e minérios."
	},
	{
		"id": "enxada_madeira",
		"nome": "Enxada de Madeira",
		"requer_mesa": true,
		"resultado": {"id": "enxada_madeira", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 2},
			{"id": "graveto", "quantidade": 2}
		],
		"descricao": "Fabricada na Mesa de Trabalho para arar a terra."
	},
	{
		"id": "espada_madeira",
		"nome": "Espada de Madeira",
		"requer_mesa": true,
		"resultado": {"id": "espada_madeira", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 2},
			{"id": "graveto", "quantidade": 1}
		],
		"descricao": "Espada leve criada na Mesa de Trabalho para defesa."
	},
	{
		"id": "lanca_madeira",
		"nome": "Lança de Madeira",
		"requer_mesa": true,
		"resultado": {"id": "lanca_madeira", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 1},
			{"id": "graveto", "quantidade": 3}
		],
		"descricao": "Lança longa de madeira criada na Mesa de Trabalho."
	},
	{
		"id": "lingote_ferro",
		"nome": "Lingote de Ferro",
		"requer_mesa": false,
		"resultado": {"id": "lingote_ferro", "quantidade": 1},
		"ingredientes": [
			{"id": "ferro", "quantidade": 2},
			{"id": "tora_madeira", "quantidade": 1}
		],
		"descricao": "Refina 2 Agregados de Ferro usando madeira como combustível."
	},
	{
		"id": "lingote_ouro",
		"nome": "Lingote de Ouro",
		"requer_mesa": false,
		"resultado": {"id": "lingote_ouro", "quantidade": 1},
		"ingredientes": [
			{"id": "ouro", "quantidade": 2},
			{"id": "tora_madeira", "quantidade": 1}
		],
		"descricao": "Refina 2 Agregados de Ouro em um lingote brilhante."
	},
	{
		"id": "bau_madeira",
		"nome": "Baú de Madeira",
		"requer_mesa": false,
		"resultado": {"id": "bau_madeira", "quantidade": 1},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 4},
			{"id": "pedra", "quantidade": 1}
		],
		"descricao": "Baú resistente para guardar itens e ferramentas."
	},
	{
		"id": "cerca_madeira",
		"nome": "Cerca de Madeira",
		"requer_mesa": false,
		"resultado": {"id": "cerca_madeira", "quantidade": 2},
		"ingredientes": [
			{"id": "tabua_madeira", "quantidade": 2}
		],
		"descricao": "Cria 2 cercas protetoras para sua horta e animais."
	},
	{
		"id": "tocha",
		"nome": "Tocha",
		"requer_mesa": false,
		"resultado": {"id": "tocha", "quantidade": 2},
		"ingredientes": [
			{"id": "graveto", "quantidade": 1},
			{"id": "pedra", "quantidade": 1}
		],
		"descricao": "Produz 2 tochas duráveis com faíscas de pedra."
	},
	{
		"id": "espada_prata",
		"nome": "Espada de Prata",
		"requer_mesa": true,
		"resultado": {"id": "espada_prata", "quantidade": 1},
		"ingredientes": [
			{"id": "graveto", "quantidade": 2},
			{"id": "lingote_ferro", "quantidade": 2}
		],
		"descricao": "Forja uma espada afiada de ferro na Mesa de Trabalho."
	},
	{
		"id": "capacete_ferro",
		"nome": "Capacete de Ferro",
		"requer_mesa": true,
		"resultado": {"id": "capacete_ferro", "quantidade": 1},
		"ingredientes": [
			{"id": "lingote_ferro", "quantidade": 3}
		],
		"descricao": "Elmo de ferro forjado na Mesa de Trabalho (+5 Defesa)."
	},
	{
		"id": "peitoral_ferro",
		"nome": "Peitoral de Ferro",
		"requer_mesa": true,
		"resultado": {"id": "peitoral_ferro", "quantidade": 1},
		"ingredientes": [
			{"id": "lingote_ferro", "quantidade": 5}
		],
		"descricao": "Armadura pesada forjada na Mesa de Trabalho (+12 Defesa)."
	},
	{
		"id": "calca_ferro",
		"nome": "Calças de Ferro",
		"requer_mesa": true,
		"resultado": {"id": "calca_ferro", "quantidade": 1},
		"ingredientes": [
			{"id": "lingote_ferro", "quantidade": 4}
		],
		"descricao": "Grevas de ferro forjadas na Mesa de Trabalho (+8 Defesa)."
	},
	{
		"id": "botas_ferro",
		"nome": "Botas de Ferro",
		"requer_mesa": true,
		"resultado": {"id": "botas_ferro", "quantidade": 1},
		"ingredientes": [
			{"id": "lingote_ferro", "quantidade": 2}
		],
		"descricao": "Calçado reforçado forjado na Mesa de Trabalho (+4 Defesa)."
	},
	{
		"id": "muda_carvalho",
		"nome": "Muda de Carvalho",
		"requer_mesa": false,
		"resultado": {"id": "muda_carvalho", "quantidade": 1},
		"ingredientes": [
			{"id": "graveto", "quantidade": 2}
		],
		"descricao": "Prepara uma nova muda de carvalho para plantio."
	},
	{
		"id": "pao",
		"nome": "Pão Careca",
		"requer_mesa": false,
		"resultado": {"id": "pao", "quantidade": 1},
		"ingredientes": [
			{"id": "tomate", "quantidade": 2}
		],
		"descricao": "Alimento nutritivo que recupera 20 HP."
	}
]

func _ready() -> void:
	inicializar_inventario()

func inicializar_inventario() -> void:
	slots.clear()
	for i in range(TOTAL_SLOTS):
		slots.append(null)
	
	# 1. Equipamentos iniciais da Hotbar (0 a 5)
	adicionar_item_no_slot(0, "enxada_madeira", 1)
	adicionar_item_no_slot(1, "machado_madeira", 1)
	adicionar_item_no_slot(2, "picareta_madeira", 1)
	adicionar_item_no_slot(3, "espada_madeira", 1)
	adicionar_item_no_slot(4, "pao", 3)
	adicionar_item_no_slot(5, "bulling", 1)
	
	# 2. Itens iniciais na mochila (6 a 14)
	adicionar_item_no_slot(6, "lanca_madeira", 1)
	adicionar_item_no_slot(7, "capacete_ferro", 1)
	adicionar_item_no_slot(8, "peitoral_ferro", 1)
	adicionar_item_no_slot(9, "calca_ferro", 1)
	adicionar_item_no_slot(10, "botas_ferro", 1)
	adicionar_item_no_slot(11, "tora_madeira", 4)
	adicionar_item_no_slot(12, "muda_carvalho", 2)
	adicionar_item_no_slot(13, "bau_madeira", 1)
	adicionar_item_no_slot(14, "mesa_trabalho", 1)
	
	# 3. Suprimentos iniciais guardados no Baú da Fazenda (31 a 42)
	adicionar_item_no_slot(BAU_INICIO + 0, "tora_madeira", 6)
	adicionar_item_no_slot(BAU_INICIO + 1, "pedra", 5)
	adicionar_item_no_slot(BAU_INICIO + 2, "ferro", 4)
	adicionar_item_no_slot(BAU_INICIO + 3, "lingote_ferro", 2)
	adicionar_item_no_slot(BAU_INICIO + 4, "cenoura", 4)
	
	inventario_atualizado.emit()
	atualizar_defesa()

func adicionar_item(id: String, quantidade: int = 1) -> bool:
	if not itens_db.has(id):
		return false
	
	var info = itens_db[id]
	
	# Tenta acumular nos 27 slots do inventário
	if info.get("acumulavel", false):
		for i in range(SLOTS_INVENTARIO):
			if slots[i] != null and slots[i]["id"] == id:
				slots[i]["quantidade"] += quantidade
				inventario_atualizado.emit()
				return true
	
	# Procura slot vazio no inventário (0 a 26)
	for i in range(SLOTS_INVENTARIO):
		if slots[i] == null:
			slots[i] = criar_dados_item(id, quantidade)
			inventario_atualizado.emit()
			return true
	
	print("[Inventário] Mochila cheia!")
	return false

func adicionar_item_no_slot(index: int, id: String, quantidade: int = 1) -> void:
	if index < 0 or index >= TOTAL_SLOTS or not itens_db.has(id):
		return
	slots[index] = criar_dados_item(id, quantidade)

func criar_dados_item(id: String, quantidade: int) -> Dictionary:
	var info = itens_db[id]
	return {
		"id": id,
		"nome": info["nome"],
		"tipo": info.get("tipo", "comum"),
		"defesa": info.get("defesa", 0),
		"dano": info.get("dano", 0),
		"alcance": info.get("alcance", 50.0),
		"icone": load(info["icone"]),
		"quantidade": quantidade,
		"descricao": info.get("descricao", "")
	}

func trocar_slots(origem: int, destino: int) -> void:
	if origem < 0 or origem >= TOTAL_SLOTS or destino < 0 or destino >= TOTAL_SLOTS:
		return
	if origem == destino:
		return
	
	var item_origem = slots[origem]
	var item_destino = slots[destino]
	
	# Verifica restrição de equipamento no slot de destino
	if eh_slot_equipamento(destino):
		var tipo_permitido = obter_tipo_esperado_slot(destino)
		if item_origem != null and item_origem.get("tipo", "") != tipo_permitido:
			return
	
	# Verifica restrição de equipamento se estamos soltando algo no slot de origem
	if eh_slot_equipamento(origem):
		var tipo_permitido = obter_tipo_esperado_slot(origem)
		if item_destino != null and item_destino.get("tipo", "") != tipo_permitido:
			return
	
	# Acúmulo se forem iguais e acumuláveis
	if item_origem != null and item_destino != null and item_origem["id"] == item_destino["id"]:
		var info = itens_db.get(item_origem["id"], {})
		if info.get("acumulavel", false):
			slots[destino]["quantidade"] += item_origem["quantidade"]
			slots[origem] = null
			inventario_atualizado.emit()
			atualizar_defesa()
			return
	
	# Troca convencional
	slots[destino] = item_origem
	slots[origem] = item_destino
	inventario_atualizado.emit()
	atualizar_defesa()

func eh_slot_equipamento(indice: int) -> bool:
	return indice >= SLOT_CAPACETE and indice <= SLOT_BOTAS

func eh_slot_bau(indice: int) -> bool:
	return indice >= BAU_INICIO and indice < TOTAL_SLOTS

func obter_tipo_esperado_slot(indice: int) -> String:
	match indice:
		SLOT_CAPACETE: return "capacete"
		SLOT_PEITORAL: return "peitoral"
		SLOT_CALCA: return "calca"
		SLOT_BOTAS: return "botas"
		_: return ""

func obter_defesa_total() -> int:
	var total: int = 0
	for i in [SLOT_CAPACETE, SLOT_PEITORAL, SLOT_CALCA, SLOT_BOTAS]:
		if slots[i] != null:
			total += slots[i].get("defesa", 0)
	return total

func atualizar_defesa() -> void:
	var def = obter_defesa_total()
	defesa_alterada.emit(def)

func obter_item_ativo() -> Dictionary:
	if slot_ativo >= 0 and slot_ativo < SLOTS_HOTBAR:
		return slots[slot_ativo] if slots[slot_ativo] != null else {}
	return {}

func consumir_item_ativo(quantidade: int = 1) -> void:
	if slot_ativo < 0 or slot_ativo >= SLOTS_HOTBAR:
		return
	if slots[slot_ativo] == null:
		return
	slots[slot_ativo]["quantidade"] -= quantidade
	if slots[slot_ativo]["quantidade"] <= 0:
		slots[slot_ativo] = null
	inventario_atualizado.emit()

func trocar_slot_ativo(novo_slot: int) -> void:
	self.slot_ativo = novo_slot

# ==============================================================================
# SISTEMA DE CRAFTING (CRIAÇÃO DE ITENS E MESA DE TRABALHO)
# ==============================================================================

func obter_quantidade_item(id: String) -> int:
	var total: int = 0
	for i in range(SLOTS_INVENTARIO):
		if slots[i] != null and slots[i]["id"] == id:
			total += slots[i]["quantidade"]
	return total

func pode_criar_receita(receita: Dictionary) -> bool:
	if not receita.has("ingredientes") or not receita.has("resultado"):
		return false
	
	# 1. Verifica se exige Mesa de Trabalho
	if receita.get("requer_mesa", false) and not esta_na_mesa_trabalho:
		return false
	
	# 2. Verifica ingredientes necessários
	for ing in receita["ingredientes"]:
		if obter_quantidade_item(ing["id"]) < ing["quantidade"]:
			return false
	
	# 3. Verifica espaço no inventário
	var id_resultado: String = receita["resultado"]["id"]
	var info_item = itens_db.get(id_resultado, {})
	
	if info_item.get("acumulavel", false):
		for i in range(SLOTS_INVENTARIO):
			if slots[i] != null and slots[i]["id"] == id_resultado:
				return true
	
	for i in range(SLOTS_INVENTARIO):
		if slots[i] == null:
			return true
	
	return false

func consumir_item(id: String, quantidade: int) -> bool:
	if obter_quantidade_item(id) < quantidade:
		return false
	
	var restante = quantidade
	for i in range(SLOTS_INVENTARIO):
		if slots[i] != null and slots[i]["id"] == id:
			if slots[i]["quantidade"] <= restante:
				restante -= slots[i]["quantidade"]
				slots[i] = null
			else:
				slots[i]["quantidade"] -= restante
				restante = 0
				break
	
	return restante == 0

func fabricar_item(receita: Dictionary) -> bool:
	if not pode_criar_receita(receita):
		print("[Crafting] Não foi possível criar: falta material, espaço ou Mesa de Trabalho.")
		return false
	
	for ing in receita["ingredientes"]:
		consumir_item(ing["id"], ing["quantidade"])
	
	var id_res = receita["resultado"]["id"]
	var qtd_res = receita["resultado"].get("quantidade", 1)
	adicionar_item(id_res, qtd_res)
	
	inventario_atualizado.emit()
	print("[Crafting] Item criado com sucesso: ", receita["nome"])
	return true

# ==============================================================================
# PERSISTÊNCIA (SALVAR / CARREGAR JOGO)
# ==============================================================================

func salvar_estado_jogo(pos_player: Vector2 = Vector2.ZERO) -> bool:
	var dados: Dictionary = {}
	if FileAccess.file_exists(SAVE_FILE_PATH):
		var file_r = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(file_r.get_as_text())
		if parsed is Dictionary:
			dados = parsed
	
	if not dados.has("nome"):
		dados["nome"] = "Começo #1 - Fazenda Paraíso"
	if not dados.has("data"):
		var dt = Time.get_datetime_dict_from_system()
		dados["data"] = "%02d/%02d/%d" % [dt.day, dt.month, dt.year]
	
	var slots_serializados: Array = []
	for s in slots:
		if s == null:
			slots_serializados.append(null)
		else:
			slots_serializados.append({
				"id": s["id"],
				"quantidade": s["quantidade"]
			})
	
	dados["slots"] = slots_serializados
	dados["slot_ativo"] = slot_ativo
	dados["player_pos"] = {"x": pos_player.x, "y": pos_player.y}
	
	var chao_arado = get_tree().get_first_node_in_group("chao_arado")
	if chao_arado and chao_arado.has_method("exportar_celulas"):
		dados["arado"] = chao_arado.exportar_celulas()
	
	var file_w = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file_w == null:
		return false
	file_w.store_string(JSON.stringify(dados, "\t"))
	return true

func carregar_estado_jogo() -> bool:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		return false
	var file_r = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	var dados = JSON.parse_string(file_r.get_as_text())
	if not (dados is Dictionary):
		return false
	
	if dados.has("slots") and dados["slots"] is Array:
		var arr: Array = dados["slots"]
		slots.clear()
		for i in range(TOTAL_SLOTS):
			if i < arr.size() and arr[i] is Dictionary:
				var id_item = str(arr[i].get("id", ""))
				var qtd = int(arr[i].get("quantidade", 1))
				if itens_db.has(id_item):
					slots.append(criar_dados_item(id_item, qtd))
				else:
					slots.append(null)
			else:
				slots.append(null)
		slot_ativo = int(dados.get("slot_ativo", 0))
		inventario_atualizado.emit()
		atualizar_defesa()
	
	if dados.has("player_pos") and dados["player_pos"] is Dictionary:
		posicao_salva_jogador = Vector2(
			float(dados["player_pos"].get("x", 0.0)),
			float(dados["player_pos"].get("y", 0.0))
		)
		tem_posicao_salva = true
	
	if dados.has("arado") and dados["arado"] is Array:
		arado_salvo = dados["arado"]
		tem_arado_salvo = true
	return true
