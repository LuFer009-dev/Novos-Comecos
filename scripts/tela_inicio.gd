extends Control

@onready var btn_continuar: TextureButton = $PainelEsquerdo/VBoxCentral/Botoes/BtnContinuar
@onready var btn_opcoes: TextureButton = $PainelEsquerdo/VBoxCentral/Botoes/BtnOpcoes
@onready var btn_sair: TextureButton = $PainelEsquerdo/VBoxCentral/Botoes/BtnSair
@onready var btn_conquistas: Button = $PainelEsquerdo/BtnConquistas

@onready var modal_conquistas: Panel = $ModalConquistas
@onready var modal_config: Panel = $ModalConfiguracoes
@onready var check_tela_cheia: CheckButton = $ModalConfiguracoes/VBox/CheckTelaCheia
@onready var anim_luan: AnimatedSprite2D = $PainelDireito/LuanAnim

func _ready() -> void:
	btn_continuar.pressed.connect(_on_continuar_pressed)
	btn_opcoes.pressed.connect(_on_configuracoes_pressed)
	btn_sair.pressed.connect(_on_sair_pressed)
	if btn_conquistas:
		btn_conquistas.pressed.connect(_on_conquistas_pressed)
	
	for btn in [btn_continuar, btn_opcoes, btn_sair]:
		_configurar_animacao_botao(btn)
	
	if check_tela_cheia:
		check_tela_cheia.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		check_tela_cheia.toggled.connect(_on_tela_cheia_toggled)
	
	if anim_luan:
		anim_luan.play("idle")

func _configurar_animacao_botao(btn: TextureButton) -> void:
	if btn == null:
		return
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.mouse_entered.connect(func():
		var t = create_tween()
		t.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.08)
	)
	btn.mouse_exited.connect(func():
		var t = create_tween()
		t.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	)

func _on_continuar_pressed() -> void:
	get_tree().change_scene_to_file("res://cenas/tela_historias.tscn")

func _on_conquistas_pressed() -> void:
	if modal_conquistas:
		modal_conquistas.visible = !modal_conquistas.visible
		if modal_config:
			modal_config.visible = false

func _on_configuracoes_pressed() -> void:
	if modal_config:
		modal_config.visible = !modal_config.visible
		if modal_conquistas:
			modal_conquistas.visible = false

func _on_tela_cheia_toggled(ativado: bool) -> void:
	if ativado:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _on_sair_pressed() -> void:
	get_tree().quit()

func _on_fechar_modal_conquistas_pressed() -> void:
	if modal_conquistas:
		modal_conquistas.visible = false

func _on_fechar_modal_config_pressed() -> void:
	if modal_config:
		modal_config.visible = false
