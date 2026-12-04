extends Control

@onready var btn_voltar: Button = $BtnVoltar
@onready var card_historia: PanelContainer = $Central/BtnHistoria
@onready var label_nome_comeco: Label = $Central/BtnHistoria/Margin/HBox/VBoxTexto/NomeComeco
@onready var label_data_comeco: Label = $Central/BtnHistoria/Margin/HBox/VBoxTexto/DataComeco
@onready var btn_editar_historia: TextureButton = $Central/BtnHistoria/Margin/HBox/BtnEditarHistoria
@onready var btn_nova_historia: TextureButton = $Central/BtnNovaHistoria

@onready var modal_novo_comeco: Panel = $ModalNovoComeco
@onready var line_edit_nome: LineEdit = $ModalNovoComeco/VBox/LineEditNome
@onready var btn_confirmar_criacao: TextureButton = $ModalNovoComeco/VBox/HBoxBotoes/BtnConfirmar
@onready var btn_cancelar_criacao: TextureButton = $ModalNovoComeco/VBox/HBoxBotoes/BtnCancelar

const SAVE_FILE_PATH: String = "user://save_game.json"

var nome_save: String = "Nome do Começo"
var data_save: String = "14/01/2026"
var criando_nova_historia: bool = false

func _ready() -> void:
	carregar_dados_save()
	
	btn_voltar.pressed.connect(_on_voltar_pressed)
	card_historia.gui_input.connect(_on_card_historia_gui_input)
	btn_editar_historia.pressed.connect(_on_editar_pressed)
	btn_nova_historia.pressed.connect(_on_nova_historia_pressed)
	btn_confirmar_criacao.pressed.connect(_on_confirmar_criacao_pressed)
	btn_cancelar_criacao.pressed.connect(_on_cancelar_criacao_pressed)

func carregar_dados_save() -> void:
	if FileAccess.file_exists(SAVE_FILE_PATH):
		var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
		var json = JSON.parse_string(file.get_as_text())
		if json is Dictionary:
			nome_save = json.get("nome", nome_save)
			data_save = json.get("data", data_save)
	
	label_nome_comeco.text = nome_save
	label_data_comeco.text = "Data de Criação\n" + data_save

func salvar_dados_comeco(novo_nome: String, reiniciar_itens: bool) -> void:
	nome_save = novo_nome if novo_nome.strip_edges() != "" else "Novo Começo"
	var datetime = Time.get_datetime_dict_from_system()
	data_save = "%02d/%02d/%d" % [datetime.day, datetime.month, datetime.year]
	
	if reiniciar_itens:
		InventoryManager.tem_posicao_salva = false
		InventoryManager.inicializar_inventario()
	
	var dados: Dictionary = {}
	if not reiniciar_itens and FileAccess.file_exists(SAVE_FILE_PATH):
		var file_r = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
		var parsed = JSON.parse_string(file_r.get_as_text())
		if parsed is Dictionary:
			dados = parsed
	
	dados["nome"] = nome_save
	dados["data"] = data_save
	
	var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(dados, "\t"))
	
	label_nome_comeco.text = nome_save
	label_data_comeco.text = "Data de Criação\n" + data_save

func _on_voltar_pressed() -> void:
	get_tree().change_scene_to_file("res://cenas/tela_inicio.tscn")

func _on_card_historia_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		InventoryManager.carregar_estado_jogo()
		iniciar_jogo()

func _on_editar_pressed() -> void:
	criando_nova_historia = false
	line_edit_nome.text = nome_save
	modal_novo_comeco.visible = true

func _on_nova_historia_pressed() -> void:
	criando_nova_historia = true
	line_edit_nome.text = "Fazenda Paraíso"
	modal_novo_comeco.visible = true

func _on_confirmar_criacao_pressed() -> void:
	salvar_dados_comeco(line_edit_nome.text, criando_nova_historia)
	modal_novo_comeco.visible = false
	iniciar_jogo()

func _on_cancelar_criacao_pressed() -> void:
	modal_novo_comeco.visible = false

func iniciar_jogo() -> void:
	get_tree().change_scene_to_file("res://cenas/mundo_fazenda.tscn")
