extends CanvasLayer

class EfeitoPulsoDano extends RichTextEffect:
	var bbcode: String = "pulse"

	func _process_custom_fx(char_fx: CharFXTransform) -> bool:
		var frequencia: float = float(char_fx.env.get("freq", 6.0))
		var intensidade: float = 0.45 + 0.55 * (0.5 + 0.5 * sin(char_fx.elapsed_time * frequencia * TAU))
		char_fx.color.a *= intensidade
		return true

signal solicitar_menu_principal
signal solicitar_opcoes
signal modo_battle_alterado(expandido: bool)
signal character_popup_alterado(aberto: bool)
signal aba_character_alterada(indice_aba: int)
signal postura_combate_alterada(postura: int)
signal panic_button_solicitado
signal btn_descanso_posicao_alterada(posicao: Vector2)
signal south_item_action_requested(item_id: String, action_type: String)
signal south_tab_changed(tab_name: String)
signal south_npc_shop_mode_changed(enabled: bool)
signal backpack_full_drop_notified(item_data: Dictionary)

enum ModoBattle { MINI, FULL }
enum AbaCharacter { CHARACTER, QUESTLOG, SOCIAL }
enum EstadoLog { OCULTO, COMPULSORIO, MOLDURA }

const PASTA_ASSETS := "res://interface/assets/"
const PASTA_ASSETS_FILA := "res://interface/assets/action_queue/"
const PASTA_ASSETS_CONTROLES := "res://interface/assets/controls_cluster/"
const PASTA_ASSETS_SOUTH := "res://interface/assets/south_cluster/"
const CAMINHO_CONFIG_CONTROLES := "user://opcoes_controles.cfg"
const CATALOGO_SOUTH := preload("res://sistemas/catalogo_itens.gd")
const LARGURA_MAXIMA_FILA: float = 200.0
const DISTANCIA_MINIMA_DRAG_JOYSTICK: float = 6.0
const DISTANCIA_MINIMA_DRAG_ITEM: float = 8.0
const RAIO_MAXIMO_DRAG_JOYSTICK: float = 20.0
const TAMANHO_BASE_JOYSTICK: Vector2 = Vector2(40.0, 40.0)
const TAMANHO_KNOB_JOYSTICK: Vector2 = Vector2(16.0, 16.0)
const ALTURA_LINHA_OVERLAY_LOG: float = 12.0
const DURACAO_ANIMACAO_OVERLAY_LOG: float = 0.24
const MAX_LINHAS_LOG_HISTORICO: int = 64
const COOLDOWN_DESCANSO_FULL: float = 6.0
const TAMANHO_FONTE_ACOES_TRAY: int = 8
const FONTE_PIXEL_NOKIA: Font = preload("res://Fonts/nokiafc22.ttf")
const NOMES_ARMAS_INDICADOR := [
	"Desarmado",
	"Faca",
	"Machado",
	"Martelo",
	"Ferramenta"
]

const CORES_CONDICOES: Dictionary = {
	"fire": "#ff6a2b",
	"burning": "#ff6a2b",
	"sleep": "#8ab4ff",
	"sleepy": "#8ab4ff",
	"poison": "#6ee84a",
	"poisoned": "#6ee84a",
	"curse": "#c76bff",
	"cursed": "#c76bff",
	"buff": "#ffd84d",
	"debuff": "#ff758f",
	"haste": "#4ef2e0",
	"hasted": "#4ef2e0"
}

const ROTULOS_CONDICOES: Dictionary = {
	"fire": "Queimadura",
	"burning": "Queimadura",
	"sleep": "Sono",
	"sleepy": "Sono",
	"poison": "Veneno",
	"poisoned": "Veneno",
	"curse": "MaldiÃ§Ã£o",
	"cursed": "MaldiÃ§Ã£o",
	"buff": "Buff",
	"debuff": "Debuff",
	"haste": "Haste",
	"hasted": "Haste"
}

@export_group("ConfiguraÃ§Ãµes Battle")
@export var tamanho_battle_full: Vector2 = Vector2(288, 244)
@export var raio_lista_batalha: float = 260.0
@export var textura_painel_mini: Texture2D
@export var textura_painel_full: Texture2D

@export_group("Ãcones de Postura")
@export var icone_postura_perseguir: Texture2D
@export var icone_postura_posicao: Texture2D
@export var icone_postura_distancia: Texture2D

@export_group("Ãcones Lista de Alvos")
@export var icone_alvo_inimigo: Texture2D
@export var icone_alvo_loot: Texture2D

@export_group("Character Menu")
@export var deslizar_para_baixo_popup: bool = true
@export var distancia_deslize_px: float = 18.0
@export var altura_popup_character: float = 240.0
@export var altura_barra_abas_popup: float = 28.0
@export var margem_inferior_tela: float = 16.0
@export var multiplicador_scroll_roda: float = 28.0
@export var sensibilidade_touch_drag: float = 1.0
@export var destacar_mudanca_numeros: bool = true
@export var cor_brilho_numero: Color = Color(1.45, 1.42, 0.95, 1.0)
@export var duracao_brilho_numero: float = 0.28
@export var status_tray_max_icones: int = 12
@export var tamanho_icone_status_px: Vector2 = Vector2(12.0, 12.0)
@export var debug_clique_character: bool = false
@export var cor_brilho_padrao: Color = Color(1.45, 1.42, 0.95, 1.0)
@export var cor_brilho_dano_hp: Color = Color(1.65, 0.45, 0.45, 1.0)
@export var cor_brilho_cura_hp: Color = Color(0.55, 1.65, 0.75, 1.0)
@export_category("South Bonus Tray")
@export_range(32.0, 160.0, 1.0) var bonus_tray_height: float = 32.0
@export var bonus_tray_margins: Vector4 = Vector4(4.0, 4.0, 4.0, 4.0)
@export_range(0.0, 12.0, 1.0) var bonus_list_separation: float = 2.0
@export var bonus_scroll_vertical: bool = true
@export var bonus_scroll_horizontal: bool = false

@export_group("Log")
@export_range(1, MAX_LINHAS_LOG_HISTORICO, 1) var max_linhas_log: int = MAX_LINHAS_LOG_HISTORICO
@export_range(0.05, 2.0, 0.05) var janela_agrupamento_log: float = 0.35

@export_group("Fila, Log e Filtros")
@export var tamanho_slot_ativo: Vector2i = Vector2i(16, 16)
@export var tamanho_slot_fila: Vector2i = Vector2i(4, 6)
@export var margens_moldura_fila: Vector4i = Vector4i(8, 8, 8, 8)
@export var asset_panel_queue_frame: Texture2D
@export var asset_panel_log_inset: Texture2D
@export var asset_btn_cancel_normal: Texture2D
@export var asset_btn_cancel_pressed: Texture2D
@export var asset_btn_cancel_hover: Texture2D
@export var asset_btn_cancel_disabled: Texture2D
@export var asset_btn_placeholder_normal: Texture2D
@export var asset_btn_placeholder_pressed: Texture2D
@export var asset_btn_placeholder_pressed2: Texture2D
@export var asset_queue_main_empty: Texture2D
@export var asset_queue_main_move: Texture2D
@export var asset_queue_main_attack: Texture2D
@export var asset_queue_main_loot: Texture2D
@export var asset_queue_pip_empty: Texture2D
@export var asset_queue_pip_move: Texture2D
@export var asset_queue_pip_attack: Texture2D
@export var asset_queue_pip_loot: Texture2D
@export var asset_filter_all_normal: Texture2D
@export var asset_filter_all_pressed: Texture2D
@export var asset_filter_combat_normal: Texture2D
@export var asset_filter_combat_pressed: Texture2D
@export var asset_filter_loot_normal: Texture2D
@export var asset_filter_loot_pressed: Texture2D
@export var asset_filter_system_normal: Texture2D
@export var asset_filter_system_pressed: Texture2D

# Battle e Barra Superior
@onready var _btn_main_menu: Button = get_node_or_null("%BtnMainMenu")
@onready var _btn_opcoes: Button = get_node_or_null("%BtnOpcoes")
@onready var _lbl_arma: Label = get_node_or_null("%LblArma")

@onready var _modulo_battle: Control = get_node_or_null("%ModuloBattle")
@onready var _painel_battle: PanelContainer = get_node_or_null("%PainelBattle")
@onready var _btn_expandir_battle: Button = get_node_or_null("%BtnExpandirBattle")
@onready var _btn_postura_battle: Button = get_node_or_null("%BtnPosturaBattle")
@onready var _controls_cluster: Control = get_node_or_null("%ControlsCluster")
@onready var _combat_cluster: Control = get_node_or_null("CombatCluster")
@onready var _cluster_buttons_area: Control = get_node_or_null("ControlsCluster/ClusterButtonsArea")
@onready var _btn_postura_cluster: TextureButton = get_node_or_null("ControlsCluster/ClusterButtonsArea/BtnPosturaCombate")
@onready var _btn_follow: TextureButton = get_node_or_null("ControlsCluster/ClusterButtonsArea/BtnFollow")
@onready var _btn_marcar_pin: TextureButton = get_node_or_null("ControlsCluster/ClusterButtonsArea/BtnMarcarPin")
@onready var _btn_descanso: TextureButton = get_node_or_null("ControlsCluster/ClusterButtonsArea/BtnDescanso")
@onready var _virtual_joystick: Control = get_node_or_null("ControlsCluster/ClusterButtonsArea/VirtualJoystick")
@onready var _joystick_base: TextureRect = get_node_or_null("ControlsCluster/ClusterButtonsArea/VirtualJoystick/JoystickBase")
@onready var _joystick_knob: TextureRect = get_node_or_null("ControlsCluster/ClusterButtonsArea/VirtualJoystick/JoystickKnob")
@onready var _btn_lootear_battle: Button = get_node_or_null("%BtnLootearBattle")
@onready var _lista_alvos_battle: VBoxContainer = get_node_or_null("BattleMenu/ListaCriaturasBattle")
@onready var _painel_detalhes_battle: Control = get_node_or_null("%PainelDetalhesBattle")
@onready var _lbl_detalhe_nome: Label = get_node_or_null("%LblDetalheNome")
@onready var _lbl_detalhe_status: Label = get_node_or_null("%LblDetalheStatus")
@onready var _lbl_detalhe_loot: Label = get_node_or_null("%LblDetalheLoot")

# Character Menu (Bar + Popup + 3 Abas)
@onready var _character_bar: NinePatchRect = get_node_or_null("%CharacterBar")
@onready var _character_menu: Control = get_node_or_null("%CharacterMenu")
@onready var _btn_toggle_character: TextureButton = get_node_or_null("%BtnToggleCharacter")
@onready var _character_popup: PanelContainer = get_node_or_null("%CharacterPopup")
@onready var _popup_ninepatch: NinePatchRect = get_node_or_null("CharacterMenu/CharacterPopup/NinePatchRect")
@onready var _area_conteudo_popup: Control = get_node_or_null("CharacterMenu/CharacterPopup/NinePatchRect/VBoxContainer/AreaConteudo")
@onready var _caixa_abas_popup: Control = get_node_or_null("CharacterMenu/CharacterPopup/NinePatchRect/HBoxContainer")
@onready var _scroll_character: ScrollContainer = get_node_or_null("CharacterMenu/CharacterPopup/NinePatchRect/VBoxContainer/AreaConteudo/ScrollContainer")
@onready var _character_level_lbl: Label = get_node_or_null("%CharacterLevel")
@onready var _health_bar: Range = get_node_or_null("%HealthBar")
@onready var _mana_bar: Range = get_node_or_null("%ManaBar")
@onready var _experience_bar: Range = get_node_or_null("%ExperienceBar")
@onready var _status_tray: Control = get_node_or_null("%StatusTray")

@onready var _character_menu_tab: Control = get_node_or_null("%CharacterMenuTab")
@onready var _questlog_menu: Control = get_node_or_null("%QuestlogMenu")
@onready var _social_menu: Control = get_node_or_null("%SocialMenu")

@onready var _btn_aba_character: BaseButton = get_node_or_null("%BtnAbaCharacter")
@onready var _btn_aba_questlog: BaseButton = get_node_or_null("%BtnAbaQuestlog")
@onready var _btn_aba_social: BaseButton = get_node_or_null("%BtnAbaSocial")

@onready var _south_top_bar: Control = get_node_or_null("%TopBar")
@onready var _south_favorites_bar: HBoxContainer = get_node_or_null("%FavoritesBar")
@onready var _south_inventory_panel: PanelContainer = get_node_or_null("%PainelInventoryExpandido")
@onready var _south_inventory_columns: HBoxContainer = get_node_or_null("%ColumnsHBox")
@onready var _south_backpack_grid: GridContainer = get_node_or_null("%GridContainer")
@onready var _south_equipment_col: Control = get_node_or_null("%EquipmentCol")
@onready var _south_bonus_tray: PanelContainer = get_node_or_null("%BonusTray")
@onready var _south_bonus_items: ScrollContainer = get_node_or_null("%Bonuses")
@onready var _south_capacity_label: Label = get_node_or_null("%CapLabel")
@onready var _south_skills_page: VBoxContainer = get_node_or_null("%SkillsPage")
@onready var _south_stats_page: VBoxContainer = get_node_or_null("%StatsPage")
@onready var _south_item_info_list: VBoxContainer = get_node_or_null(
	"SouthCluster/PainelInventoryExpandido/BgFrame/ContentVBox/ColumnsHBox/RightContextVBox/ExtraLoadCol/ItemInfoTray/ItemInfoContent/ItemInfoScroll/ItemInfoList"
)
@onready var _south_item_actions: HBoxContainer = get_node_or_null("%ItemTrayActions")
@onready var _south_inventory_toggle: TextureButton = get_node_or_null("%BtnToggleInventory")
@onready var _south_tab_inventory: TextureButton = get_node_or_null("%BtnAbaInventory")
@onready var _south_tab_skills: TextureButton = get_node_or_null("%BtnAbaSkills")
@onready var _south_tab_stats: TextureButton = get_node_or_null("%BtnAbaStats")
@onready var _skill_slot_option_1: OptionButton = get_node_or_null("%Slot1AbilityOption")
@onready var _skill_slot_option_2: OptionButton = get_node_or_null("%Slot2AbilityOption")
@onready var _skill_slot_option_3: OptionButton = get_node_or_null("%Slot3AbilityOption")
@onready var _south_health_fill: TextureProgressBar = get_node_or_null("SouthCluster/DisplayHealth/LiquidFill")
@onready var _south_mana_fill: TextureProgressBar = get_node_or_null("SouthCluster/DisplayMana/LiquidFill")
@onready var _south_inspect_modal: PanelContainer = get_node_or_null("%InspectModal")
@onready var _south_inspect_action_feedback: TextureRect = get_node_or_null("%ActionFeedback")
@onready var _south_backpack_alert_badge: TextureRect = get_node_or_null("%BackpackAlertBadge")
@onready var _south_drop_feedback: TextureRect = get_node_or_null("%DropFeedback")
@onready var _south_medium_slots: HBoxContainer = get_node_or_null("%MediumSlotsContent")
@onready var _south_large_slots: HBoxContainer = get_node_or_null("%LargeSlotsContent")
@onready var _south_cap_pointer: TextureRect = get_node_or_null("%Pointer")
@onready var _south_inspect_item_icon: TextureRect = get_node_or_null("%ItemIcon")
@onready var _south_inspect_item_name: Label = get_node_or_null("%ItemName")
@onready var _south_inspect_rarity: Label = get_node_or_null("%Rarity")
@onready var _south_inspect_attributes: Label = get_node_or_null("%Attributes")
@onready var _south_inspect_requirements: Label = get_node_or_null("%Requirements")
@onready var _south_inspect_description: Label = get_node_or_null("%Description")
@onready var _south_inspect_use_button: Button = get_node_or_null("%UseEquip")
@onready var _south_inspect_discard_button: Button = get_node_or_null("%Discard")
@onready var _south_inspect_favorite_button: Button = get_node_or_null("%Favorite")

@onready var _lbl_char_identidade: RichTextLabel = get_node_or_null("%LblCharIdentidade")
@onready var _lbl_char_condicoes: Node = get_node_or_null("%LblCharCondicoes")
@onready var _lbl_char_atributos: Node = get_node_or_null("%LblCharAtributos")
@onready var _lbl_char_taxas: RichTextLabel = get_node_or_null("%LblCharTaxas")
@onready var _lbl_questlog_placeholder: Label = get_node_or_null("%LblQuestlogPlaceholder")
@onready var _lbl_social_placeholder: Label = get_node_or_null("%LblSocialPlaceholder")

@onready var _fila_acoes_menu: Control = get_node_or_null("%FilaAcoesMenu")
@onready var _texture_log: RichTextLabel = get_node_or_null("%LogHistorico")
@onready var _btn_cancelar_fila: TextureButton = get_node_or_null("%BtnCancelarAcao")
@onready var _btn_toggle_log: TextureButton = get_node_or_null("FilaAcoesMenu/FilaVisual/Placeholder2")
@onready var _moldura_historico: NinePatchRect = get_node_or_null("FilaAcoesMenu/MolduraHistorico")
@onready var _barra_filtros_log: HBoxContainer = get_node_or_null("FilaAcoesMenu/BarraFiltros")

var _modo_battle: ModoBattle = ModoBattle.MINI
var _tamanho_battle_mini_editor: Vector2 = Vector2.ZERO
var _alvo_selecionado: Node2D = null
var _timer_atualizacao_battle: float = 0.0
var _linhas_log: Array[String] = []
var _categorias_log: Array[String] = []
var _ids_linhas_log: Array[String] = []
var _ids_entradas_log: Array[int] = []
var _proximo_id_entrada_log: int = 1
var _eventos_log_pendentes: Dictionary = {}
var _filtro_log: String = "todos"
var _slots_fila: Array[TextureRect] = []
var _filtros_botoes: Array[TextureButton] = []
var _btn_placeholders: Array[TextureButton] = []
var _fallback_texturas: Dictionary = {}
var _log_expandido: bool = false
var _estado_log: EstadoLog = EstadoLog.COMPULSORIO
var _tween_log: Tween = null
var _tween_pulso_dano_log: Tween = null
var _altura_fila_compacta: float = 18.0
var _altura_fila_expandida: float = 148.0

var _popup_character_aberto: bool = false
var _aba_character_atual: AbaCharacter = AbaCharacter.CHARACTER
var _pos_popup_base: Vector2 = Vector2.ZERO
var _tamanho_popup_base: Vector2 = Vector2.ZERO
var _tween_popup: Tween = null
var _tweens_brilho: Dictionary = {}
var _tweens_campos_char: Dictionary = {}
var _intensidade_campos_char: Dictionary = {
	"nivel": 0.0,
	"xp": 0.0,
	"hp": 0.0,
	"mana": 0.0,
	"ouro": 0.0
}
var _ultimos_valores_char: Dictionary = {}
var _timer_atualizacao_char: float = 0.0
var _cooldown_descanso_cheio: float = 0.0
var _condicoes_restantes: Dictionary = {}
var _texturas_status: Dictionary = {}
var _player_conectado: Node = null
var _habilidades_combate_disponiveis: Array[Dictionary] = []
var _arrastando_touch_popup: bool = false
var _texturas_postura_cluster: Dictionary = {}
var _tipo_arraste_joystick: String = ""
var _id_touch_joystick: int = -1
var _posicao_inicio_joystick: Vector2 = Vector2.ZERO
var _posicao_inicio_viewport_joystick: Vector2 = Vector2.ZERO
var _joystick_arraste_ativo: bool = false
var _panic_button_disparado: bool = false
var _overlay_log: Control = null
var _overlay_log_labels: Array[RichTextLabel] = []
var _overlay_log_ativos: Array[RichTextLabel] = []
var _overlay_log_ids_ativos: Array[int] = []
var _overlay_log_tweens: Dictionary = {}
var _south_inventory_open: bool = false
var _south_inventory_position: Vector2 = Vector2.ZERO
var _south_inventory_tween: Tween = null
var _south_current_tab: String = "inventory"
var _south_inspect_item_id: String = ""
var _south_npc_shop_mode: bool = false
var _south_capacity_ratio: float = 0.0
var _south_drop_tween: Tween = null
var _pilha_janelas_hud: Array[String] = []
var _item_drag_pending: bool = false
var _item_drag_started: bool = false
var _item_drag_touch_index: int = -1
var _item_drag_start_position: Vector2 = Vector2.ZERO
var _item_drag_item_id: String = ""
var _item_drag_source_kind: String = ""
var _item_drag_source_index: int = -1
var _item_drag_source_equipment: String = ""
var _item_drag_preview: TextureRect = null
var _item_drag_tempo_fora_janela: float = 0.0
var _item_drag_ultima_posicao: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("interface")
	_estado_log = EstadoLog.COMPULSORIO
	var conteudo_bar: Control = get_node_or_null("CharacterMenu/CharacterBar/ConteudoBar")
	var avatar_icon: Control = get_node_or_null("CharacterMenu/CharacterBar/ConteudoBar/AvatarIcon")
	var hp_mp_xp: Control = get_node_or_null("CharacterMenu/CharacterBar/ConteudoBar/HpMpXp")
	var character_bar: Control = get_node_or_null("CharacterMenu/CharacterBar")
	var btn_toggle_character: Control = get_node_or_null("CharacterMenu/CharacterBar/ConteudoBar/BtnToggleCharacter")
	if is_instance_valid(conteudo_bar):
		conteudo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(avatar_icon):
		avatar_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(hp_mp_xp):
		hp_mp_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(character_bar):
		character_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	if is_instance_valid(btn_toggle_character):
		btn_toggle_character.mouse_filter = Control.MOUSE_FILTER_STOP
	_carregar_texturas_fallback_se_vazias()
	_carregar_texturas_status()
	_carregar_assets_fila()
	_configurar_painel_fila_log()
	_preparar_barras_status()
	_configurar_south_cluster()
	_configurar_scroll_popup()
	_configurar_cluster_controles()

	if is_instance_valid(_modulo_battle):
		_tamanho_battle_mini_editor = _modulo_battle.size
		if _tamanho_battle_mini_editor == Vector2.ZERO:
			_tamanho_battle_mini_editor = _modulo_battle.custom_minimum_size

	if is_instance_valid(_character_popup):
		_pos_popup_base = _character_popup.position
		_tamanho_popup_base = _character_popup.size
		if _tamanho_popup_base == Vector2.ZERO:
			_tamanho_popup_base = _character_popup.custom_minimum_size
		if _tamanho_popup_base == Vector2.ZERO:
			_tamanho_popup_base = Vector2(200.0, altura_popup_character)
		_character_popup.visible = false

	_conectar_botoes_ui()
	_conectar_sinais_mundo()
	var postura_inicial: int = 0
	if is_instance_valid(_player_conectado) and "postura_atual" in _player_conectado:
		postura_inicial = int(_player_conectado.get("postura_atual"))
	_atualizar_visual_postura(postura_inicial)
	_aplicar_modo_battle(_modo_battle)
	_selecionar_aba_character(AbaCharacter.CHARACTER)
	_atualizar_dados_character_menu()
	_atualizar_cardapio_alvos()
	_definir_estado_log(EstadoLog.COMPULSORIO, false)

	if debug_clique_character:
		print("[HUD DEBUG] BtnToggleCharacter:", _btn_toggle_character, " | CharacterBar:", _character_bar, " | CharacterPopup:", _character_popup)

	registrar_log("HUD conectada ao backend.")
	call_deferred("_aplicar_log_sem_moldura_inicial")
	_sincronizar_pilha_janelas_hud()


func _aplicar_log_sem_moldura_inicial() -> void:
	_definir_estado_log(EstadoLog.COMPULSORIO, false)
	_atualizar_log_filtrado()


func _configurar_scroll_popup() -> void:
	if not is_instance_valid(_scroll_character):
		return
	_scroll_character.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_character.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_character.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_character.follow_focus = false


# SouthCluster UI setup and backend hooks.
func _configurar_south_cluster() -> void:
	var cluster: Control = get_node_or_null("%SouthCluster")
	if not is_instance_valid(cluster):
		return
	cluster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_south_inventory_panel):
		_south_inventory_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		_south_inventory_panel.visible = false
		_south_inventory_position = _south_inventory_panel.position
	if is_instance_valid(_south_bonus_tray):
		_south_bonus_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bonus_frame: NinePatchRect = get_node_or_null("SouthCluster/PainelInventoryExpandido/BgFrame/ContentVBox/BonusTray/Frame") as NinePatchRect
	if is_instance_valid(bonus_frame):
		bonus_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_south_bonus_items):
		_south_bonus_items.clip_contents = true
		_south_bonus_items.mouse_filter = Control.MOUSE_FILTER_STOP
		_south_bonus_items.vertical_scroll_mode = (
			ScrollContainer.SCROLL_MODE_AUTO if bonus_scroll_vertical
			else ScrollContainer.SCROLL_MODE_DISABLED
		)
		_south_bonus_items.horizontal_scroll_mode = (
			ScrollContainer.SCROLL_MODE_AUTO if bonus_scroll_horizontal
			else ScrollContainer.SCROLL_MODE_DISABLED
		)
		var bonus_list: VBoxContainer = _south_bonus_items.get_node_or_null("BonusList") as VBoxContainer
		if not is_instance_valid(bonus_list):
			bonus_list = VBoxContainer.new()
			bonus_list.name = "BonusList"
			bonus_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bonus_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_south_bonus_items.add_child(bonus_list)
		bonus_list.add_theme_constant_override("separation", int(bonus_list_separation))
	if is_instance_valid(_south_top_bar):
		_south_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var favorites_bar: HBoxContainer = get_node_or_null("%FavoritesBar")
	var tabs_bar: HBoxContainer = get_node_or_null("%TabsBar")
	var bg_frame: Control = get_node_or_null("%BgFrame")
	for blocker: Control in [favorites_bar, tabs_bar]:
		if is_instance_valid(blocker):
			blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(bg_frame):
		bg_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	var equipment_col: Control = get_node_or_null("%EquipmentCol")
	if is_instance_valid(equipment_col):
		equipment_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for equipment_slot: Node in equipment_col.get_children():
			if equipment_slot is BaseButton:
				(equipment_slot as BaseButton).mouse_filter = Control.MOUSE_FILTER_STOP
	if is_instance_valid(_south_health_fill):
		_south_health_fill.mouse_filter = Control.MOUSE_FILTER_STOP
		_south_health_fill.value = 100.0
	if is_instance_valid(_south_mana_fill):
		_south_mana_fill.mouse_filter = Control.MOUSE_FILTER_STOP
		_south_mana_fill.value = 100.0
	for orb: Control in [
		get_node_or_null("SouthCluster/DisplayHealth"),
		get_node_or_null("SouthCluster/DisplayMana")
	]:
		if is_instance_valid(orb):
			orb.mouse_filter = Control.MOUSE_FILTER_STOP
			for child: Node in orb.get_children():
				if child is Control:
					(child as Control).mouse_filter = Control.MOUSE_FILTER_STOP

	var slot_sheet: Texture2D = load(PASTA_ASSETS_SOUTH + "Slot_base_sheet.png") as Texture2D
	if slot_sheet == null:
		push_error("SouthCluster: não foi possível carregar Slot_base_sheet.png.")
		return
	var atlas_slot := AtlasTexture.new()
	atlas_slot.atlas = slot_sheet
	atlas_slot.region = Rect2(0.0, 0.0, 36.0, 36.0)
	var backpack_grid: GridContainer = get_node_or_null("%GridContainer")
	if is_instance_valid(backpack_grid):
		for slot: Node in backpack_grid.get_children():
			if slot is TextureButton:
				var backpack_button := slot as TextureButton
				backpack_button.custom_minimum_size = Vector2(36.0, 36.0)
				backpack_button.texture_normal = atlas_slot
				backpack_button.texture_pressed = atlas_slot
				backpack_button.ignore_texture_size = true
				backpack_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
				backpack_button.mouse_filter = Control.MOUSE_FILTER_STOP

	if is_instance_valid(_south_favorites_bar):
		var favorite_index: int = 0
		for favorite_node: Node in _south_favorites_bar.get_children():
			if favorite_node is not TextureButton:
				continue
			var favorite_button := favorite_node as TextureButton
			favorite_button.mouse_filter = Control.MOUSE_FILTER_STOP
			favorite_button.set_meta("south_slot_kind", "favorite")
			favorite_button.set_meta("south_slot_index", favorite_index)
			_criar_overlays_favorito(favorite_button)
			if not favorite_button.pressed.is_connected(_on_south_favorite_pressed.bind(favorite_index)):
				favorite_button.pressed.connect(_on_south_favorite_pressed.bind(favorite_index))
			favorite_index += 1

	if is_instance_valid(_south_inventory_toggle):
		_south_inventory_toggle.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _south_inventory_toggle.toggled.is_connected(_on_south_inventory_toggled):
			_south_inventory_toggle.toggled.connect(_on_south_inventory_toggled)
	for aba: Array in [
		[_south_tab_inventory, "inventory"],
		[_south_tab_skills, "skills"],
		[_south_tab_stats, "stats"]
	]:
		var tab_button: TextureButton = aba[0] as TextureButton
		if is_instance_valid(tab_button):
			tab_button.mouse_filter = Control.MOUSE_FILTER_STOP
			if not tab_button.pressed.is_connected(_on_south_tab_pressed.bind(str(aba[1]))):
				tab_button.pressed.connect(_on_south_tab_pressed.bind(str(aba[1])))
	if is_instance_valid(_south_inspect_use_button) and not _south_inspect_use_button.pressed.is_connected(_on_south_inspect_use_pressed):
		_south_inspect_use_button.pressed.connect(_on_south_inspect_use_pressed)
	if is_instance_valid(_south_inspect_discard_button) and not _south_inspect_discard_button.pressed.is_connected(_on_south_inspect_discard_pressed):
		_south_inspect_discard_button.pressed.connect(_on_south_inspect_discard_pressed)
	if is_instance_valid(_south_inspect_favorite_button) and not _south_inspect_favorite_button.pressed.is_connected(_on_south_inspect_favorite_pressed):
		_south_inspect_favorite_button.pressed.connect(_on_south_inspect_favorite_pressed)
	for slot_option: Array in [
		[_skill_slot_option_1, &"slot_1"],
		[_skill_slot_option_2, &"slot_2"],
		[_skill_slot_option_3, &"slot_3"],
	]:
		var option: OptionButton = slot_option[0] as OptionButton
		var slot_id: StringName = slot_option[1]
		if is_instance_valid(option):
			option.mouse_filter = Control.MOUSE_FILTER_STOP
			var callback: Callable = Callable(self, "_on_skill_slot_option_selected").bind(slot_id)
			if not option.item_selected.is_connected(callback):
				option.item_selected.connect(callback)
	_selecionar_aba_south("inventory")
	set_extra_load_slots(0, 0)


func _criar_overlays_favorito(button: TextureButton) -> void:
	var icon: TextureRect = button.get_node_or_null("ItemIcon") as TextureRect
	if not is_instance_valid(icon):
		icon = TextureRect.new()
		icon.name = "ItemIcon"
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.anchor_left = 0.17
		icon.anchor_top = 0.17
		icon.anchor_right = 0.83
		icon.anchor_bottom = 0.83
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.add_child(icon)

	var cooldown: TextureProgressBar = button.get_node_or_null("CooldownMask") as TextureProgressBar
	if not is_instance_valid(cooldown):
		cooldown = TextureProgressBar.new()
		cooldown.name = "CooldownMask"
		cooldown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cooldown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cooldown.texture_progress = load(PASTA_ASSETS_SOUTH + "slot_cooldown_mask.png") as Texture2D
		cooldown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cooldown.modulate.a = 0.7
		cooldown.fill_mode = TextureProgressBar.FILL_CLOCKWISE
		cooldown.min_value = 0.0
		cooldown.max_value = 1.0
		cooldown.value = 0.0
		cooldown.visible = false
		button.add_child(cooldown)

	var hourglass: TextureRect = button.get_node_or_null("QueueHourglass") as TextureRect
	if not is_instance_valid(hourglass):
		hourglass = TextureRect.new()
		hourglass.name = "QueueHourglass"
		hourglass.anchor_left = 1.0
		hourglass.anchor_top = 1.0
		hourglass.anchor_right = 1.0
		hourglass.anchor_bottom = 1.0
		hourglass.offset_left = -14.0
		hourglass.offset_top = -14.0
		hourglass.offset_right = -2.0
		hourglass.offset_bottom = -2.0
		hourglass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hourglass.texture = load(PASTA_ASSETS_SOUTH + "icon_queue_hourglass.png") as Texture2D
		hourglass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hourglass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hourglass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hourglass.visible = false
		button.add_child(hourglass)

	var star: TextureRect = button.get_node_or_null("FavoriteStar") as TextureRect
	if not is_instance_valid(star):
		var star_atlas := AtlasTexture.new()
		star_atlas.atlas = load(PASTA_ASSETS_SOUTH + "icon_favorite_star_sheet.png") as Texture2D
		star_atlas.region = Rect2(0.0, 0.0, 12.0, 12.0)
		star = TextureRect.new()
		star.name = "FavoriteStar"
		star.anchor_left = 1.0
		star.anchor_right = 1.0
		star.offset_left = -12.0
		star.offset_right = 0.0
		star.offset_bottom = 12.0
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.texture = star_atlas
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.visible = false
		button.add_child(star)


func set_favorite_item(slot_index: int, item_id: String, icon: Texture2D = null) -> void:
	if not is_instance_valid(_south_favorites_bar) or slot_index < 0 or slot_index >= _south_favorites_bar.get_child_count():
		push_warning("SouthCluster: índice de favorito fora dos seis slots.")
		return
	var button := _south_favorites_bar.get_child(slot_index) as TextureButton
	if not is_instance_valid(button):
		push_warning("SouthCluster: slot de favorito não é TextureButton.")
		return
	button.set_meta("item_id", item_id)
	button.tooltip_text = item_id
	var item_icon := button.get_node_or_null("ItemIcon") as TextureRect
	if not is_instance_valid(item_icon):
		return
	item_icon.texture = icon
	item_icon.visible = not item_id.is_empty() and icon != null
	var star := button.get_node_or_null("FavoriteStar") as TextureRect
	if is_instance_valid(star):
		star.visible = not item_id.is_empty()


func open_south_inspect(item_data: Dictionary) -> void:
	_definir_south_inventory_aberto(true)
	_south_inspect_item_id = str(item_data.get("id", ""))
	if not is_instance_valid(_south_item_info_list) or not is_instance_valid(_south_item_actions):
		push_warning("SouthCluster: ItemInfoList ou ItemTrayActions não foi encontrado no ItemInfoTray.")
		return
	for filho: Node in _south_item_info_list.get_children():
		_south_item_info_list.remove_child(filho)
		filho.queue_free()
	for filho: Node in _south_item_actions.get_children():
		_south_item_actions.remove_child(filho)
		filho.queue_free()
	var linhas: Array[String] = [
		str(item_data.get("name", "Item")),
		str(item_data.get("rarity", "Comum")),
		str(item_data.get("attributes", "Atributos e bônus")),
		str(item_data.get("requirements", "Sem requisitos")),
		str(item_data.get("description", ""))
	]
	for indice: int in linhas.size():
		var linha := Label.new()
		linha.name = "ItemInfo" + str(indice + 1)
		linha.text = linhas[indice]
		linha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
		linha.add_theme_font_size_override("font_size", 8)
		_south_item_info_list.add_child(linha)
	var botao_usar := Button.new()
	botao_usar.name = "UsarEquipar"
	botao_usar.text = "Usar"
	botao_usar.custom_minimum_size = Vector2(48.0, 24.0)
	botao_usar.mouse_filter = Control.MOUSE_FILTER_STOP
	botao_usar.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
	botao_usar.add_theme_font_size_override("font_size", TAMANHO_FONTE_ACOES_TRAY)
	botao_usar.pressed.connect(_on_south_item_action_requested.bind(_south_inspect_item_id, "use_equip"))
	_south_item_actions.add_child(botao_usar)
	var botao_largar := Button.new()
	botao_largar.name = "LargarDropar"
	botao_largar.text = "Dropar"
	botao_largar.custom_minimum_size = Vector2(48.0, 24.0)
	botao_largar.mouse_filter = Control.MOUSE_FILTER_STOP
	botao_largar.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
	botao_largar.add_theme_font_size_override("font_size", TAMANHO_FONTE_ACOES_TRAY)
	botao_largar.pressed.connect(_on_south_item_action_requested.bind(_south_inspect_item_id, "discard"))
	_south_item_actions.add_child(botao_largar)


func _on_south_inspect_use_pressed() -> void:
	_on_south_item_action_requested(_south_inspect_item_id, "use_equip")


func _on_south_inspect_discard_pressed() -> void:
	_on_south_item_action_requested(_south_inspect_item_id, "discard")


func _on_south_inspect_favorite_pressed() -> void:
	if not is_instance_valid(_south_inspect_favorite_button) or _south_inspect_item_id.is_empty():
		return
	var inventario: Node = _obter_inventario_conectado()
	if not is_instance_valid(inventario) or not inventario.has_method("alternar_favorito"):
		push_warning("SouthCluster: inventário indisponível para favoritar o item.")
		return
	inventario.call("alternar_favorito", _south_inspect_item_id)
	_atualizar_south_inventory()


func _on_south_favorite_pressed(slot_index: int) -> void:
	if not is_instance_valid(_south_favorites_bar) or slot_index < 0 or slot_index >= _south_favorites_bar.get_child_count():
		return
	var button := _south_favorites_bar.get_child(slot_index) as TextureButton
	if not is_instance_valid(button):
		return
	var item_id: String = str(button.get_meta("item_id", ""))
	var inventario: Node = _obter_inventario_conectado()
	if item_id.is_empty() or not is_instance_valid(inventario) or not inventario.has_method("obter_quantidade") or int(inventario.call("obter_quantidade", item_id)) <= 0:
		_feedback_slot_indisponivel(button, "Slot de favorito vazio.")
		return
	_on_south_item_action_requested(item_id, "use_equip")


func _on_south_item_action_requested(item_id: String, action_type: String) -> void:
	if item_id.strip_edges().is_empty() or action_type.strip_edges().is_empty():
		push_warning("SouthCluster: item_id e action_type são obrigatórios para enfileirar uma ação.")
		return

	if get_signal_connection_list("south_item_action_requested").is_empty():
		push_warning("SouthCluster: conecte south_item_action_requested ao backend de ações para executar itens.")
	south_item_action_requested.emit(item_id, action_type)
	if is_instance_valid(_south_inspect_action_feedback) and is_instance_valid(_south_inspect_modal) and _south_inspect_modal.visible:
		_south_inspect_action_feedback.visible = true
	_atualizar_feedback_item(item_id, "active", 0.0)


func set_extra_load_slots(medium_count: int, large_count: int) -> void:
	_recriar_slots_carga(_south_medium_slots, medium_count, "Slot_extra_medium.png", "Medium")
	_recriar_slots_carga(_south_large_slots, large_count, "Slot_extra_large.png", "Large")


func _recriar_slots_carga(container: HBoxContainer, quantidade: int, asset: String, prefixo: String) -> void:
	if not is_instance_valid(container):
		return
	var texture: Texture2D = load(PASTA_ASSETS_SOUTH + asset) as Texture2D
	if texture == null:
		push_error("SouthCluster: asset de carga extra não encontrado: " + asset)
		return

	var quantidade_visivel: int = maxi(0, quantidade)
	var slots_existentes: Array[Node] = container.get_children()
	for indice: int in range(quantidade_visivel):
		var slot: TextureButton
		if indice < slots_existentes.size() and slots_existentes[indice] is TextureButton:
			slot = slots_existentes[indice] as TextureButton
		else:
			slot = TextureButton.new()
			container.add_child(slot)
		slot.name = prefixo + str(indice + 1)
		slot.custom_minimum_size = Vector2(40.0, 40.0)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.texture_normal = texture
		slot.texture_pressed = texture
		slot.ignore_texture_size = true
		slot.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot.visible = true

	for indice: int in range(quantidade_visivel, slots_existentes.size()):
		var slot_oculto: Control = slots_existentes[indice] as Control
		if is_instance_valid(slot_oculto):
			slot_oculto.visible = false


func set_capacity_ratio(ratio: float) -> void:
	_south_capacity_ratio = clampf(ratio, 0.0, 1.0)
	if not is_instance_valid(_south_cap_pointer):
		return
	var bar: Control = _south_cap_pointer.get_parent() as Control
	var bar_width: float = bar.size.x if bar.size.x > 0.0 else bar.custom_minimum_size.x
	_south_cap_pointer.position.x = _south_capacity_ratio * maxf(0.0, bar_width - _south_cap_pointer.size.x)


func notify_full_backpack_dropped(item_data: Dictionary) -> void:
	backpack_full_drop_notified.emit(item_data)
	if is_instance_valid(_south_backpack_alert_badge):
		_south_backpack_alert_badge.visible = true
	if not is_instance_valid(_south_drop_feedback):
		return
	var dropped_icon: Variant = item_data.get("icon")
	if dropped_icon is Texture2D:
		_south_drop_feedback.texture = dropped_icon
	else:
		_south_drop_feedback.texture = CATALOGO_SOUTH.criar_icone(str(item_data.get("id", "")), true)
	_south_drop_feedback.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_south_drop_feedback.visible = true
	if is_instance_valid(_south_drop_tween):
		_south_drop_tween.kill()
	_south_drop_tween = create_tween()
	_south_drop_tween.tween_interval(1.0)
	_south_drop_tween.tween_property(_south_drop_feedback, "modulate:a", 0.0, 0.2)
	_south_drop_tween.tween_callback(func() -> void:
		if is_instance_valid(_south_drop_feedback):
			_south_drop_feedback.visible = false
			_south_drop_feedback.modulate.a = 1.0
	)


func set_npc_shop_mode(enabled: bool) -> void:
	if _south_npc_shop_mode == enabled:
		return
	_south_npc_shop_mode = enabled
	south_npc_shop_mode_changed.emit(enabled)


func _obter_inventario_conectado() -> Node:
	if not is_instance_valid(_player_conectado) or not _player_conectado.is_inside_tree():
		return null
	return _player_conectado.get_node_or_null("InventarioJogador")


func _atualizar_south_inventory() -> void:
	var inventario: Node = _obter_inventario_conectado()
	if not is_instance_valid(inventario) or not inventario.has_method("obter_snapshot"):
		return
	var snapshot: Dictionary = inventario.call("obter_snapshot")
	var mochila: Array = snapshot.get("backpack", [])
	if is_instance_valid(_south_backpack_grid):
		var backpack_slots: Array[Node] = _south_backpack_grid.get_children()
		for indice: int in range(mini(backpack_slots.size(), mochila.size())):
			var backpack_slot: Control = backpack_slots[indice] as Control
			backpack_slot.set_meta("south_slot_kind", "backpack")
			backpack_slot.set_meta("south_slot_index", indice)
			_atualizar_south_slot(backpack_slot, mochila[indice])

	var equipamento: Dictionary = snapshot.get("equipment", {})
	var nomes_slots: Dictionary = {
		"head": "Head", "torso": "Torso", "feet": "Feet",
		"jewel_1": "Jewel1", "jewel_2": "Jewel2",
		"hand_1": "Hand1", "hand_2": "Hand2", "back": "Back"
	}
	if is_instance_valid(_south_equipment_col):
		for slot_id: String in nomes_slots:
			var botao: Control = _south_equipment_col.get_node_or_null(str(nomes_slots[slot_id])) as Control
			if is_instance_valid(botao):
				botao.set_meta("south_slot_kind", "equipment")
				botao.set_meta("equipment_slot", slot_id)
				var item_id: String = str(equipamento.get(slot_id, ""))
				_atualizar_south_slot(botao, {"id": item_id, "count": 1 if not item_id.is_empty() else 0})

	var favoritos: Array = snapshot.get("favorites", [])
	for indice: int in range(mini(favoritos.size(), _south_favorites_bar.get_child_count() if is_instance_valid(_south_favorites_bar) else 0)):
		var item_id: String = str(favoritos[indice])
		var dados: Dictionary = inventario.call("obter_dados_item", item_id) if not item_id.is_empty() else {}
		var icone: Texture2D = dados.get("icon") as Texture2D
		set_favorite_item(indice, item_id, icone)
		if is_instance_valid(_south_favorites_bar):
			var favorite_button: Control = _south_favorites_bar.get_child(indice) as Control
			_atualizar_contador_item(favorite_button, int(dados.get("count", 0)), bool(dados.get("stackable", false)))

	var cargas_medias: Array = snapshot.get("medium", [])
	var cargas_grandes: Array = snapshot.get("large", [])
	set_extra_load_slots(cargas_medias.size(), cargas_grandes.size())
	_atualizar_south_carga(_south_medium_slots, cargas_medias, "medium")
	_atualizar_south_carga(_south_large_slots, cargas_grandes, "large")

	var capacidade: float = maxf(1.0, float(snapshot.get("capacity", 1.0)))
	var peso: float = maxf(0.0, float(snapshot.get("weight", 0.0)))
	set_capacity_ratio(peso / capacidade)
	if is_instance_valid(_south_capacity_label):
		_south_capacity_label.text = "CAP " + str(int(round(peso))) + "/" + str(int(round(capacidade)))
	if is_instance_valid(_south_bonus_items):
		var bonus_list: VBoxContainer = _south_bonus_items.get_node_or_null("BonusList") as VBoxContainer
		if not is_instance_valid(bonus_list):
			bonus_list = VBoxContainer.new()
			bonus_list.name = "BonusList"
			bonus_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bonus_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_south_bonus_items.add_child(bonus_list)
		bonus_list.add_theme_constant_override("separation", int(bonus_list_separation))
		for filho: Node in bonus_list.get_children():
			bonus_list.remove_child(filho)
			filho.queue_free()
		var bonus_parts: Array[String] = []
		for item_id: Variant in equipamento.values():
			var bonus_item: Dictionary = CATALOGO_SOUTH.obter_item(str(item_id))
			var capacity_bonus: float = float(bonus_item.get("capacity_bonus", 0.0))
			var medium_bonus: int = int(bonus_item.get("extra_medium_slots", 0))
			var large_bonus: int = int(bonus_item.get("extra_large_slots", 0))
			if capacity_bonus > 0.0:
				bonus_parts.append("+" + str(int(round(capacity_bonus))) + " CAP")
			if medium_bonus > 0:
				bonus_parts.append("+" + str(medium_bonus) + " médios")
			if large_bonus > 0:
				bonus_parts.append("+" + str(large_bonus) + " grandes")
		if bonus_parts.is_empty():
			bonus_parts.append("nenhum")
		var titulo_bonus: Label = Label.new()
		titulo_bonus.name = "BonusTitle"
		titulo_bonus.text = "Bônus:"
		titulo_bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		titulo_bonus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		titulo_bonus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		titulo_bonus.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
		titulo_bonus.add_theme_font_size_override("font_size", 8)
		bonus_list.add_child(titulo_bonus)
		for bonus_indice: int in range(bonus_parts.size()):
			var bonus_texto: String = bonus_parts[bonus_indice]
			var bonus_label: Label = Label.new()
			bonus_label.name = "Bonus_" + str(bonus_indice)
			bonus_label.text = "• " + bonus_texto
			bonus_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bonus_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bonus_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bonus_label.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
			bonus_label.add_theme_font_size_override("font_size", 8)
			bonus_list.add_child(bonus_label)


func _atualizar_south_slot(slot: Control, dados_slot: Dictionary) -> void:
	if not is_instance_valid(slot):
		return
	var item_id: String = str(dados_slot.get("id", ""))
	var inventario: Node = _obter_inventario_conectado()
	var dados_item: Dictionary = inventario.call("obter_dados_item", item_id) if not item_id.is_empty() and is_instance_valid(inventario) else {}
	var icone: Texture2D = dados_item.get("icon") as Texture2D
	var item_icon: TextureRect = slot.get_node_or_null("ItemIcon") as TextureRect
	if not is_instance_valid(item_icon):
		item_icon = TextureRect.new()
		item_icon.name = "ItemIcon"
		item_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		item_icon.anchor_left = 0.16
		item_icon.anchor_top = 0.16
		item_icon.anchor_right = 0.84
		item_icon.anchor_bottom = 0.84
		item_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot.add_child(item_icon)
	item_icon.texture = icone
	item_icon.visible = icone != null
	slot.set_meta("item_id", item_id)
	if slot is BaseButton:
		var button := slot as BaseButton
		button.tooltip_text = str(dados_item.get("name", ""))
		if not button.pressed.is_connected(_on_south_slot_pressed.bind(button)):
			button.pressed.connect(_on_south_slot_pressed.bind(button))
		if not button.has_node("CooldownMask") and button is TextureButton:
			_criar_overlays_favorito(button as TextureButton)
		var quantidade: int = int(dados_slot.get("count", 0))
		_atualizar_contador_item(button, quantidade, bool(dados_item.get("stackable", false)))


func _atualizar_south_carga(container: HBoxContainer, slots: Array, tipo: String) -> void:
	if not is_instance_valid(container):
		return
	for indice: int in range(mini(container.get_child_count(), slots.size())):
		var slot: Control = container.get_child(indice) as Control
		slot.set_meta("south_slot_kind", tipo)
		slot.set_meta("south_slot_index", indice)
		_atualizar_south_slot(slot, slots[indice])


func _on_south_slot_pressed(button: BaseButton) -> void:
	var item_id: String = str(button.get_meta("item_id", ""))
	if item_id.is_empty():
		_feedback_slot_indisponivel(button, "Este espaço está vazio.")
		return
	var inventario: Node = _obter_inventario_conectado()
	if not is_instance_valid(inventario) or not inventario.has_method("obter_dados_item"):
		return
	var quantidade: int = int(inventario.call("obter_quantidade", item_id)) if inventario.has_method("obter_quantidade") else 0
	var equipado: bool = bool(inventario.call("esta_equipado", item_id)) if inventario.has_method("esta_equipado") else false
	if quantidade <= 0 and not equipado:
		_feedback_slot_indisponivel(button, "Não há unidades deste item.")
		return
	var dados_item: Dictionary = inventario.call("obter_dados_item", item_id)
	if equipado and not str(dados_item.get("action_type", "")).is_empty():
		dados_item["description"] = str(dados_item.get("description", "")) + " (Equipado)"
	open_south_inspect(dados_item)


func _atualizar_contador_item(slot: Control, quantidade: int, empilhavel: bool) -> void:
	if not is_instance_valid(slot):
		return
	var contador: Label = slot.get_node_or_null("StackCount") as Label
	if not is_instance_valid(contador):
		contador = Label.new()
		contador.name = "StackCount"
		contador.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		contador.offset_left = -16.0
		contador.offset_top = -12.0
		contador.offset_right = 0.0
		contador.offset_bottom = 0.0
		contador.custom_minimum_size = Vector2(16.0, 12.0)
		contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		contador.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		contador.mouse_filter = Control.MOUSE_FILTER_IGNORE
		contador.add_theme_font_size_override("font_size", 8)
		contador.add_theme_color_override("font_color", Color.WHITE)
		contador.add_theme_color_override("font_outline_color", Color.BLACK)
		contador.add_theme_constant_override("outline_size", 2)
		contador.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
		slot.add_child(contador)
	contador.text = str(quantidade) if empilhavel and quantidade > 0 else ""


func _feedback_slot_indisponivel(slot: Control, mensagem: String) -> void:
	registrar_log(mensagem, "sistema")
	if not is_instance_valid(slot):
		return
	var rotacao_original: float = slot.rotation
	slot.pivot_offset = slot.size * 0.5
	var tween_feedback: Tween = create_tween()
	tween_feedback.tween_property(slot, "rotation", rotacao_original + 0.07, 0.035)
	tween_feedback.tween_property(slot, "rotation", rotacao_original - 0.07, 0.035)
	tween_feedback.tween_property(slot, "rotation", rotacao_original, 0.035)


func _on_south_inventory_altered() -> void:
	_limpar_ampulhetas_south()
	_atualizar_south_inventory()


func _limpar_ampulhetas_south() -> void:
	var botoes: Array[Node] = []
	if is_instance_valid(_south_favorites_bar):
		botoes.append_array(_south_favorites_bar.get_children())
	if is_instance_valid(_south_backpack_grid):
		botoes.append_array(_south_backpack_grid.get_children())
	if is_instance_valid(_south_medium_slots):
		botoes.append_array(_south_medium_slots.get_children())
	if is_instance_valid(_south_large_slots):
		botoes.append_array(_south_large_slots.get_children())
	if is_instance_valid(_south_equipment_col):
		botoes.append_array(_south_equipment_col.get_children())
	for no: Node in botoes:
		if no is not BaseButton:
			continue
		var hourglass: TextureRect = (no as BaseButton).get_node_or_null("QueueHourglass") as TextureRect
		if is_instance_valid(hourglass):
			hourglass.visible = false


func _on_south_action_state_changed(item_id: String, _action_type: String, state: String, progress: float, message: String) -> void:
	if _action_type == "combat":
		return
	_atualizar_feedback_item(item_id, state, progress)
	if state == "blocked":
		if is_instance_valid(_south_inspect_action_feedback):
			_south_inspect_action_feedback.visible = true
		if is_instance_valid(_south_inspect_modal):
			_south_inspect_modal.rotation = 0.0
			var shake := create_tween()
			shake.tween_property(_south_inspect_modal, "position:x", _south_inspect_modal.position.x + 5.0, 0.04)
			shake.tween_property(_south_inspect_modal, "position:x", _south_inspect_modal.position.x - 5.0, 0.04)
			shake.tween_property(_south_inspect_modal, "position:x", _south_inspect_modal.position.x, 0.04)
		if not message.is_empty():
			registrar_log(message, "sistema")
	elif state in ["complete", "ready"]:
		if is_instance_valid(_south_inspect_action_feedback):
			_south_inspect_action_feedback.visible = false
		if state == "complete" and _action_type == "discard" and is_instance_valid(_south_inspect_modal):
			_south_inspect_modal.visible = false
			_sincronizar_pilha_janelas_hud()
		_atualizar_south_inventory()


func _atualizar_feedback_item(item_id: String, state: String, progress: float) -> void:
	var buttons: Array[Node] = []
	if is_instance_valid(_south_favorites_bar):
		buttons.append_array(_south_favorites_bar.get_children())
	if is_instance_valid(_south_backpack_grid):
		buttons.append_array(_south_backpack_grid.get_children())
	if is_instance_valid(_south_medium_slots):
		buttons.append_array(_south_medium_slots.get_children())
	if is_instance_valid(_south_large_slots):
		buttons.append_array(_south_large_slots.get_children())
	for slot: Node in buttons:
		if str(slot.get_meta("item_id", "")) != item_id:
			continue
		if state == "blocked" and slot is Control:
			var control: Control = slot as Control
			var feedback_tween := create_tween()
			feedback_tween.tween_property(control, "rotation", 0.08, 0.04)
			feedback_tween.tween_property(control, "rotation", -0.08, 0.04)
			feedback_tween.tween_property(control, "rotation", 0.0, 0.04)
		var cooldown: TextureProgressBar = slot.get_node_or_null("CooldownMask") as TextureProgressBar
		var hourglass: TextureRect = slot.get_node_or_null("QueueHourglass") as TextureRect
		if is_instance_valid(cooldown):
			cooldown.value = clampf(progress, 0.0, 1.0)
			cooldown.visible = state in ["active", "cooldown"]
		if is_instance_valid(hourglass):
			hourglass.visible = state == "active"
		if state in ["complete", "ready", "blocked"]:
			if is_instance_valid(cooldown):
				cooldown.visible = false
			if is_instance_valid(hourglass):
				hourglass.visible = false


func _carregar_assets_fila() -> void:
	var arquivos: Dictionary = {
		"asset_panel_queue_frame": "panel_queue_frame.png",
		"asset_panel_log_inset": "panel_log_inset.png",
		"asset_btn_cancel_normal": "btn_cancel_normal.png",
		"asset_btn_cancel_pressed": "btn_cancel_pressed.png",
		"asset_btn_placeholder_normal": "btn_placeholder_normal.png",
		"asset_btn_placeholder_pressed": "btn_placeholder_pressed.png",
		"asset_btn_placeholder_pressed2": "btn_placeholder_pressed2.png",
		"asset_queue_main_empty": "queue_main_empty.png",
		"asset_queue_main_move": "queue_main_move.png",
		"asset_queue_main_attack": "queue_main_attack.png",
		"asset_queue_main_loot": "queue_main_loot.png",
		"asset_queue_pip_empty": "queue_pip_empty.png",
		"asset_queue_pip_move": "queue_pip_move.png",
		"asset_queue_pip_attack": "queue_pip_attack.png",
		"asset_queue_pip_loot": "queue_pip_loot.png",
		"asset_filter_all_normal": "btn_filter_all_normal.png",
		"asset_filter_all_pressed": "btn_filter_all_pressed.png",
		"asset_filter_combat_normal": "btn_filter_combat_normal.png",
		"asset_filter_combat_pressed": "btn_filter_combat_pressed.png",
		"asset_filter_loot_normal": "btn_filter_loot_normal.png",
		"asset_filter_loot_pressed": "btn_filter_loot_pressed.png",
		"asset_filter_system_normal": "btn_filter_system_normal.png",
		"asset_filter_system_pressed": "btn_filter_system_pressed.png"
	}
	for propriedade: String in arquivos.keys():
		if get(propriedade) == null:
			var caminho: String = PASTA_ASSETS_FILA + str(arquivos[propriedade])
			if ResourceLoader.exists(caminho):
				set(propriedade, load(caminho) as Texture2D)


func ponto_sobre_popup_character(pos_tela: Vector2) -> bool:
	if not is_instance_valid(_character_popup) or not _character_popup.is_visible_in_tree():
		return false
	return _character_popup.get_global_rect().has_point(pos_tela)


func ponto_sobre_hud(pos_tela: Vector2, incluir_joystick: bool = true) -> bool:
	if _janela_south_aberta() and _ponto_em_controle(pos_tela, _south_inventory_panel):
		return true
	if _ponto_em_controle(pos_tela, _south_inspect_modal):
		return true
	for botao: Control in _controles_south_interativos():
		if _ponto_em_controle(pos_tela, botao):
			return true
	if _log_expandido and _ponto_em_controle(pos_tela, _fila_acoes_menu):
		return true
	for botao_fila: Control in _controles_fila_interativos():
		if _ponto_em_controle(pos_tela, botao_fila):
			return true
	for orb: Control in [
		get_node_or_null("SouthCluster/DisplayHealth"),
		get_node_or_null("SouthCluster/DisplayMana")
	]:
		if _ponto_em_controle(pos_tela, orb):
			return true
	for botao_controle: Control in [_btn_postura_cluster, _btn_follow, _btn_marcar_pin, _btn_descanso]:
		if _ponto_em_controle(pos_tela, botao_controle):
			return true
	if incluir_joystick and is_instance_valid(_cluster_buttons_area):
		var posicao_local: Vector2 = _cluster_buttons_area.get_global_transform_with_canvas().affine_inverse() * pos_tela
		if Rect2(Vector2.ZERO, _cluster_buttons_area.size).has_point(posicao_local):
			return true
	for painel_battle: Control in [_modulo_battle, _painel_battle]:
		if _ponto_em_controle(pos_tela, painel_battle):
			return true
	if _ponto_em_controle(pos_tela, _character_bar):
		return true
	for no_botao: Node in find_children("*", "BaseButton", true, false):
		var botao: Control = no_botao as Control
		if _ponto_em_controle(pos_tela, botao):
			return true
	return ponto_sobre_popup_character(pos_tela)


func _ponto_em_controle(posicao: Vector2, controle: Control) -> bool:
	return is_instance_valid(controle) and controle.is_visible_in_tree() and controle.get_global_rect().has_point(posicao)


func _controles_south_interativos() -> Array[Control]:
	var controles: Array[Control] = []
	for controle: Control in [
		_south_inventory_toggle,
		_south_tab_inventory,
		_south_tab_skills,
		_south_tab_stats
	]:
		if is_instance_valid(controle):
			controles.append(controle)
	if is_instance_valid(_south_favorites_bar):
		for filho: Node in _south_favorites_bar.get_children():
			if filho is Control:
				controles.append(filho as Control)
	return controles


func _controles_fila_interativos() -> Array[Control]:
	var controles: Array[Control] = []
	for controle: Control in [_btn_cancelar_fila, _btn_toggle_log]:
		if is_instance_valid(controle):
			controles.append(controle)
	for botao: TextureButton in _filtros_botoes:
		if is_instance_valid(botao):
			controles.append(botao)
	return controles


func _janela_south_aberta() -> bool:
	return is_instance_valid(_south_inventory_panel) and _south_inventory_panel.is_visible_in_tree()


func _rolar_popup_vertical(delta_px: float) -> void:
	if not is_instance_valid(_scroll_character):
		return
	var v_bar: VScrollBar = _scroll_character.get_v_scroll_bar()
	var max_scroll: float = 0.0
	if is_instance_valid(v_bar):
		max_scroll = maxf(0.0, v_bar.max_value - v_bar.page)
	else:
		var conteudo_h: float = _obter_altura_conteudo_aba_ativa()
		max_scroll = maxf(0.0, conteudo_h - _scroll_character.size.y)

	_scroll_character.scroll_vertical = int(clampf(float(_scroll_character.scroll_vertical) + delta_px, 0.0, max_scroll))


func _obter_altura_conteudo_aba_ativa() -> float:
	match _aba_character_atual:
		AbaCharacter.CHARACTER:
			if is_instance_valid(_character_menu_tab):
				return _character_menu_tab.size.y
		AbaCharacter.QUESTLOG:
			if is_instance_valid(_questlog_menu):
				return _questlog_menu.size.y
		AbaCharacter.SOCIAL:
			if is_instance_valid(_social_menu):
				return _social_menu.size.y
	return 0.0


func _preparar_barras_status() -> void:
	if is_instance_valid(_character_bar):
		_character_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if is_instance_valid(_popup_ninepatch):
		_popup_ninepatch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for barra_node: Range in [_health_bar, _mana_bar, _experience_bar]:
		if not is_instance_valid(barra_node):
			continue
		if barra_node is Control:
			var ctrl: Control = barra_node as Control
			ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if barra_node is TextureProgressBar:
			var tpb: TextureProgressBar = barra_node as TextureProgressBar
			tpb.nine_patch_stretch = true
			tpb.fill_mode = TextureProgressBar.FILL_LEFT_TO_RIGHT


func _process(delta: float) -> void:
	_processar_duracao_condicoes(delta)
	_processar_eventos_log_pendentes(delta)
	_processar_tempo_arraste_fora_janela(delta)
	if _cooldown_descanso_cheio > 0.0:
		_cooldown_descanso_cheio = maxf(0.0, _cooldown_descanso_cheio - delta)
		if _cooldown_descanso_cheio == 0.0 and is_instance_valid(_btn_descanso):
			_btn_descanso.disabled = false

	if not is_instance_valid(_player_conectado):
		_conectar_sinais_mundo()

	_timer_atualizacao_battle += delta
	if _timer_atualizacao_battle >= 0.25:
		_timer_atualizacao_battle = 0.0
		_atualizar_cardapio_alvos()
		_atualizar_detalhes_alvo()

	_timer_atualizacao_char += delta
	if _timer_atualizacao_char >= 0.2:
		_timer_atualizacao_char = 0.0
		_atualizar_dados_character_menu()


func atualizar_status_jogador(_jogador: Node = null) -> void:
	_atualizar_dados_character_menu()


func _on_player_status_alterado(_hp_atual: int, _hp_max: int, _mana_atual: int, _mana_max: int, _xp_atual: int, _xp_prox: int) -> void:
	if is_instance_valid(_south_health_fill):
		_south_health_fill.value = 100.0 * float(_hp_atual) / maxf(1.0, float(_hp_max))
	if is_instance_valid(_south_mana_fill):
		_south_mana_fill.value = 100.0 * float(_mana_atual) / maxf(1.0, float(_mana_max))
	_atualizar_dados_character_menu()


func _on_player_postura_alterada(postura: int) -> void:
	_atualizar_visual_postura(postura)


func _nome_para_log(no: Node) -> String:
	if not is_instance_valid(no):
		return "Origem desconhecida"
	if "nome_criatura" in no:
		return str(no.get("nome_criatura"))
	return no.name


func _agrupar_evento_log(tipo: String, origem: String, alvo: String, valor: int = 0, itens: Array[String] = [], habilidade: String = "") -> void:
	var chave: String = tipo + "|" + origem + "|" + alvo + "|" + habilidade
	var entrada_existente: bool = _eventos_log_pendentes.has(chave)
	var janela_evento: float = _obter_janela_evento_log(tipo)
	var entrada: Dictionary = _eventos_log_pendentes.get(chave, {
		"tipo": tipo,
		"origem": origem,
		"alvo": alvo,
		"habilidade": habilidade,
		"valores": [],
		"itens": [],
		"restante": janela_evento
	})
	if valor > 0:
		(entrada["valores"] as Array).append(valor)
	for item: String in itens:
		(entrada["itens"] as Array).append(item)
	if tipo != "dano_causado" or not entrada_existente:
		entrada["restante"] = janela_evento
	_eventos_log_pendentes[chave] = entrada


func _obter_janela_evento_log(tipo: String) -> float:
	var janela: float = janela_agrupamento_log
	if tipo == "dano_causado" and is_instance_valid(_player_conectado) and "tick_do_relogio" in _player_conectado:
		var intervalo_ataque: float = float(_player_conectado.get("tick_do_relogio"))
		if intervalo_ataque > 0.0:
			janela = maxf(janela, intervalo_ataque + 0.1)
	return janela


func _processar_eventos_log_pendentes(delta: float) -> void:
	var chaves: Array = _eventos_log_pendentes.keys()
	for chave_variant: Variant in chaves:
		var chave: String = str(chave_variant)
		var entrada: Dictionary = _eventos_log_pendentes[chave]
		entrada["restante"] = maxf(0.0, float(entrada["restante"]) - delta)
		if float(entrada["restante"]) > 0.0:
			_eventos_log_pendentes[chave] = entrada
			continue
		_finalizar_evento_log(entrada)
		_eventos_log_pendentes.erase(chave)


func _finalizar_evento_log(entrada: Dictionary) -> void:
	var tipo: String = str(entrada["tipo"])
	var origem: String = str(entrada["origem"])
	var alvo: String = str(entrada["alvo"])
	var habilidade: String = str(entrada.get("habilidade", ""))
	var valores: Array = entrada["valores"] as Array
	var total: int = 0
	for valor: Variant in valores:
		total += int(valor)
	match tipo:
		"dano_recebido":
			var total_recebido_formatado: String = _formatar_total_dano_log(total, valores.size() > 1)
			registrar_log("[color=#ff7777]" + origem + " te causou " + total_recebido_formatado + " de dano[/color]", "combate")
			if valores.size() > 1:
				_agendar_limpeza_pulso_dano()
		"dano_causado":
			var total_causado_formatado: String = _formatar_total_dano_log(total, valores.size() > 1)
			var mensagem_dano: String = "Você causou " + total_causado_formatado + " de dano em " + alvo
			if not habilidade.is_empty():
				mensagem_dano += " com " + habilidade
			registrar_log("[color=#ffd06b]" + mensagem_dano + "[/color]", "combate")
			if valores.size() > 1:
				_agendar_limpeza_pulso_dano()
		"cura":
			registrar_log("[color=#8fe8a0]Você recuperou " + str(total) + " HP[/color]", "sistema")
		"loot":
			var itens: Array = entrada["itens"] as Array
			var itens_texto: Array[String] = []
			for item: Variant in itens:
				itens_texto.append(str(item))
			if not itens_texto.is_empty():
				registrar_log("[color=#ffd84d]" + origem + " dropou " + _formatar_itens_loot_log(itens_texto) + "[/color]", "loot")


func _formatar_total_dano_log(total: int, pulso: bool) -> String:
	var valor: String = str(total)
	if not pulso:
		return valor
	return "([pulse freq=6.0]" + valor + "[/pulse])"


func _agendar_limpeza_pulso_dano() -> void:
	if is_instance_valid(_tween_pulso_dano_log) and _tween_pulso_dano_log.is_valid():
		_tween_pulso_dano_log.kill()
	_tween_pulso_dano_log = create_tween()
	_tween_pulso_dano_log.tween_interval(0.8)
	_tween_pulso_dano_log.tween_callback(_limpar_pulsos_dano_log)


func _limpar_pulsos_dano_log() -> void:
	for indice: int in _linhas_log.size():
		_linhas_log[indice] = _linhas_log[indice].replace("[pulse freq=6.0]", "").replace("[/pulse]", "")
	_atualizar_log_filtrado()


func _formatar_itens_loot_log(itens: Array[String]) -> String:
	if itens.size() <= 1:
		return itens[0] if not itens.is_empty() else ""
	if itens.size() == 2:
		return itens[0] + " e " + itens[1]
	var anteriores: Array[String] = []
	for indice: int in range(itens.size() - 1):
		anteriores.append(itens[indice])
	return ", ".join(anteriores) + " e " + itens[itens.size() - 1]


func _on_player_dano_causado(quantidade: int, alvo: Node2D, habilidade: String) -> void:
	if quantidade <= 0 or not is_instance_valid(alvo):
		return
	if habilidade == "LightBlow":
		return
	_agrupar_evento_log("dano_causado", "Você", _nome_para_log(alvo), quantidade, [], habilidade)


func _on_player_dano_recebido(quantidade: int, atacante: Node2D) -> void:
	if quantidade <= 0:
		return
	_agrupar_evento_log("dano_recebido", _nome_para_log(atacante), "Você", quantidade)


func _on_player_cura_realizada(quantidade: int, origem: String) -> void:
	if quantidade <= 0 or origem in ["Poção", "Descanso"]:
		return
	_agrupar_evento_log("cura", origem, "Você", quantidade)


func _processar_duracao_condicoes(delta: float) -> void:
	if _condicoes_restantes.is_empty():
		return
	var expiradas: Array[String] = []
	for chave: String in _condicoes_restantes.keys():
		var entry: Dictionary = _condicoes_restantes[chave]
		var restante: float = float(entry.get("restante", 0.0)) - delta
		if _eh_condicao_queimadura(chave):
			entry["duracao_passada"] = float(entry.get("duracao_passada", 0.0)) + delta
		if restante <= 0.0:
			entry["restante"] = 0.0
			_condicoes_restantes[chave] = entry
			expiradas.append(chave)
		else:
			entry["restante"] = restante
			_condicoes_restantes[chave] = entry
			var segundo_exibido: int = int(ceil(restante))
			if int(ceil(float(entry.get("restante_anterior", restante)))) != segundo_exibido:
				var texto_contagem: String = _obter_rotulo_condicao(chave) + "... " + str(segundo_exibido) + "s"
				if _eh_condicao_queimadura(chave):
					texto_contagem = "Queimando por " + str(segundo_exibido) + " segundos..."
				registrar_log_atualizavel("condicao_" + chave, "[color=" + _obter_cor_condicao(chave) + "]" + texto_contagem + "[/color]", "sistema")
			entry["restante_anterior"] = restante
			_condicoes_restantes[chave] = entry
	for chave_exp: String in expiradas:
		var entrada_expirada: Dictionary = _condicoes_restantes[chave_exp]
		var duracao_total: float = float(entrada_expirada.get("duracao", 0.0))
		_condicoes_restantes.erase(chave_exp)
		var texto_final: String = _obter_rotulo_condicao(chave_exp) + " terminou após " + _formatar_segundos_log(duracao_total) + " segundos."
		if _eh_condicao_queimadura(chave_exp):
			duracao_total = float(entrada_expirada.get("duracao_passada", duracao_total))
			var dano_total: int = int(entrada_expirada.get("dano_total", 0))
			texto_final = "Queimou por " + _formatar_segundos_log(duracao_total) + " segundos e tomou " + str(dano_total) + " de dano"
		registrar_log_atualizavel("condicao_" + chave_exp, "[color=#9aa5b4]" + texto_final + "[/color]", "sistema", true)
	_atualizar_bandeja_status()
	_atualizar_dados_character_menu()


func _eh_condicao_queimadura(chave: String) -> bool:
	return chave == "fire" or chave == "burning"


func _formatar_segundos_log(segundos: float) -> String:
	var arredondado: int = int(round(segundos))
	if is_equal_approx(segundos, float(arredondado)):
		return str(arredondado)
	return String.num(snappedf(segundos, 0.1), 1)


func registrar_dano_queimadura(quantidade: int) -> void:
	if quantidade <= 0:
		return
	var chave_ativa: String = "fire" if _condicoes_restantes.has("fire") else "burning"
	if not _condicoes_restantes.has(chave_ativa):
		return
	var entrada: Dictionary = _condicoes_restantes[chave_ativa]
	entrada["dano_total"] = int(entrada.get("dano_total", 0)) + quantidade
	_condicoes_restantes[chave_ativa] = entrada


func aplicar_condicao(condicao: String, duracao_seg: float = 5.0) -> void:
	var chave: String = condicao.strip_edges().to_lower()
	if chave.is_empty():
		return

	var duracao_valida: float = maxf(0.5, duracao_seg)
	var atual_restante: float = 0.0
	var dano_total: int = 0
	var duracao_passada: float = 0.0
	if _condicoes_restantes.has(chave):
		atual_restante = float(_condicoes_restantes[chave].get("restante", 0.0))
		dano_total = int(_condicoes_restantes[chave].get("dano_total", 0))
		duracao_passada = float(_condicoes_restantes[chave].get("duracao_passada", 0.0))

	var restante_novo: float = maxf(atual_restante, duracao_valida)
	_condicoes_restantes[chave] = {
		"chave": chave,
		"restante": restante_novo,
		"restante_anterior": restante_novo,
		"duracao": duracao_passada + restante_novo,
		"duracao_passada": duracao_passada,
		"dano_total": dano_total
	}

	var cor_hex: String = _obter_cor_condicao(chave)
	var rotulo: String = _obter_rotulo_condicao(chave)
	var texto_contagem: String = rotulo + "... " + str(int(ceil(maxf(atual_restante, duracao_valida)))) + "s"
	if _eh_condicao_queimadura(chave):
		texto_contagem = "Queimando por " + _formatar_segundos_log(maxf(atual_restante, duracao_valida)) + " segundos..."
	registrar_log_atualizavel("condicao_" + chave, "[color=" + cor_hex + "]" + texto_contagem + "[/color]", "sistema")
	_atualizar_bandeja_status()
	_atualizar_dados_character_menu()


func remover_condicao(condicao: String) -> void:
	var chave: String = condicao.strip_edges().to_lower()
	if _condicoes_restantes.has(chave):
		var entrada_removida: Dictionary = _condicoes_restantes[chave]
		var duracao_restante: float = float(entrada_removida.get("restante", 0.0))
		var duracao_total: float = float(entrada_removida.get("duracao", duracao_restante))
		_condicoes_restantes.erase(chave)
		var texto_final: String = _obter_rotulo_condicao(chave) + " removida com " + _formatar_segundos_log(duracao_restante) + "s restantes."
		if _eh_condicao_queimadura(chave):
			var duracao_queimando: float = float(entrada_removida.get("duracao_passada", maxf(0.0, duracao_total - duracao_restante)))
			var dano_total: int = int(entrada_removida.get("dano_total", 0))
			texto_final = "Queimou por " + _formatar_segundos_log(duracao_queimando) + " segundos e tomou " + str(dano_total) + " de dano"
		registrar_log_atualizavel("condicao_" + chave, "[color=#9aa5b4]" + texto_final + "[/color]", "sistema", true)
		_atualizar_bandeja_status()
		_atualizar_dados_character_menu()


func obter_condicoes_ativas_nomes() -> Array[String]:
	var lista: Array[String] = []
	for chave: String in _condicoes_restantes.keys():
		lista.append(_obter_rotulo_condicao(chave))
	return lista


func _obter_cor_condicao(chave: String) -> String:
	return str(CORES_CONDICOES.get(chave, "#ffd84d"))


func _obter_rotulo_condicao(chave: String) -> String:
	if ROTULOS_CONDICOES.has(chave):
		return str(ROTULOS_CONDICOES[chave])
	return chave.capitalize()


func _processar_arraste_item(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return false
		if mouse.pressed:
			if not _item_drag_pending:
				_iniciar_arraste_item(mouse.position, -1)
			return false
		if _item_drag_pending and _item_drag_touch_index == -1:
			if _item_drag_started:
				_concluir_arraste_item(mouse.position)
				_limpar_arraste_item()
				return true
			_limpar_arraste_item()
			return false
	elif event is InputEventMouseMotion and _item_drag_pending and _item_drag_touch_index == -1:
		var mouse_motion: InputEventMouseMotion = event as InputEventMouseMotion
		if (mouse_motion.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			return false
		_atualizar_arraste_item(mouse_motion.position)
		return _item_drag_started
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if not _item_drag_pending:
				_iniciar_arraste_item(touch.position, touch.index)
			return false
		if _item_drag_pending and _item_drag_touch_index == touch.index:
			if _item_drag_started:
				_concluir_arraste_item(touch.position)
				_limpar_arraste_item()
				return true
			_limpar_arraste_item()
			return false
	elif event is InputEventScreenDrag and _item_drag_pending:
		var screen_drag: InputEventScreenDrag = event as InputEventScreenDrag
		if screen_drag.index != _item_drag_touch_index:
			return false
		_atualizar_arraste_item(screen_drag.position)
		return _item_drag_started
	return false


func _iniciar_arraste_item(posicao: Vector2, indice_touch: int) -> void:
	if not is_instance_valid(_south_inspect_modal) or not _south_inspect_modal.is_visible_in_tree() or not _south_inspect_modal.get_global_rect().has_point(posicao):
		var fonte: Dictionary = _obter_slot_south_em(posicao)
		if fonte.is_empty():
			return
		var kind: String = str(fonte.get("kind", ""))
		var item_id: String = str(fonte.get("item_id", ""))
		if item_id.is_empty() or kind.is_empty():
			return
		_item_drag_pending = true
		_item_drag_started = false
		_item_drag_touch_index = indice_touch
		_item_drag_start_position = posicao
		_item_drag_item_id = item_id
		_item_drag_source_kind = kind
		_item_drag_source_index = int(fonte.get("index", -1))
		_item_drag_source_equipment = str(fonte.get("equipment_slot", ""))
		_item_drag_tempo_fora_janela = 0.0
		_item_drag_ultima_posicao = posicao


func _atualizar_arraste_item(posicao: Vector2) -> void:
	if not _item_drag_started and posicao.distance_to(_item_drag_start_position) >= DISTANCIA_MINIMA_DRAG_ITEM:
		_item_drag_started = true
		_criar_preview_arraste_item(posicao)
	if not _item_drag_started:
		return
	if is_instance_valid(_item_drag_preview):
		_item_drag_preview.global_position = posicao - _item_drag_preview.size * 0.5
	_item_drag_ultima_posicao = posicao


func _criar_preview_arraste_item(posicao: Vector2) -> void:
	var inventario: Node = _obter_inventario_conectado()
	if not is_instance_valid(inventario) or not inventario.has_method("obter_dados_item"):
		push_warning("SouthCluster: não foi possível mostrar o item arrastado; inventário indisponível.")
		return
	var dados: Dictionary = inventario.call("obter_dados_item", _item_drag_item_id)
	var textura: Texture2D = dados.get("icon") as Texture2D
	if textura == null:
		push_warning("SouthCluster: ícone ausente para o item arrastado: " + _item_drag_item_id)
		return
	_item_drag_preview = TextureRect.new()
	_item_drag_preview.name = "ItemDragPreview"
	_item_drag_preview.texture = textura
	_item_drag_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_item_drag_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item_drag_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_item_drag_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_drag_preview.top_level = true
	_item_drag_preview.z_index = 100
	_item_drag_preview.size = Vector2(24.0, 24.0)
	add_child(_item_drag_preview)
	_item_drag_preview.global_position = posicao - _item_drag_preview.size * 0.5


func _processar_tempo_arraste_fora_janela(delta: float) -> void:
	if not _item_drag_started or not is_instance_valid(_south_inventory_panel) or not _south_inventory_panel.visible:
		_item_drag_tempo_fora_janela = 0.0
		return
	var fora_da_gaveta: bool = not _south_inventory_panel.get_global_rect().has_point(_item_drag_ultima_posicao)
	if fora_da_gaveta:
		_item_drag_tempo_fora_janela += delta
		if _item_drag_tempo_fora_janela >= 1.0:
			_item_drag_tempo_fora_janela = 0.0
			_definir_south_inventory_aberto(false)
	else:
		_item_drag_tempo_fora_janela = 0.0


func _resolver_soltura_item_mundo(posicao_tela: Vector2) -> Dictionary:
	if not is_instance_valid(_player_conectado):
		return {"ok": false, "position": Vector2.ZERO}
	var posicao_mundo: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * posicao_tela
	if _player_conectado.has_method("resolver_posicao_soltura"):
		var resultado: Variant = _player_conectado.call("resolver_posicao_soltura", posicao_mundo)
		if resultado is Dictionary:
			return resultado as Dictionary
	return {"ok": false, "position": Vector2.ZERO}


func _buscar_container_lootavel_em(posicao_mundo: Vector2) -> Node:
	for no: Node in get_tree().get_nodes_in_group("lootavel"):
		if not is_instance_valid(no) or no is not Node2D:
			continue
		var alvo: Node2D = no as Node2D
		if alvo.global_position.distance_to(posicao_mundo) <= 24.0:
			return alvo
	return null


func _remover_item_arrastado_do_inventario(inventario: Node) -> Dictionary:
	if not is_instance_valid(inventario):
		return {"ok": false, "reason": "Inventário indisponível."}
	match _item_drag_source_kind:
		"favorite", "backpack", "medium", "large":
			if _item_drag_source_kind == "favorite" and inventario.has_method("remover_item_sem_drop"):
				return {"ok": bool(inventario.call("remover_item_sem_drop", _item_drag_item_id)), "reason": "O item não pôde ser retirado da mochila."}
			if _item_drag_source_kind in ["medium", "large"] and inventario.has_method("remover_slot_sem_drop"):
				return inventario.call("remover_slot_sem_drop", _item_drag_source_kind, _item_drag_source_index)
			if inventario.has_method("remover_item_sem_drop"):
				return {"ok": bool(inventario.call("remover_item_sem_drop", _item_drag_item_id)), "reason": "O item não pôde ser retirado da mochila."}
		"equipment":
			if inventario.has_method("remover_equipamento_sem_drop"):
				return inventario.call("remover_equipamento_sem_drop", _item_drag_source_equipment)
	return {"ok": false, "reason": "Esse item não possui destino container válido."}


func _feedback_soltura_item_bloqueada() -> void:
	registrar_log("O caminho está bloqueado; o item não pode ser jogado ali.", "sistema")
	if is_instance_valid(_south_inspect_modal) and _south_inspect_modal.visible:
		var tween := create_tween()
		tween.tween_property(_south_inspect_modal, "position:x", _south_inspect_modal.position.x + 5.0, 0.04)
		tween.tween_property(_south_inspect_modal, "position:x", _south_inspect_modal.position.x - 5.0, 0.04)
		tween.tween_property(_south_inspect_modal, "position:x", _south_inspect_modal.position.x, 0.04)


func _concluir_arraste_item(posicao: Vector2) -> void:
	var destino: Dictionary = _obter_slot_south_em(posicao)
	var inventario: Node = _obter_inventario_conectado()
	if not is_instance_valid(inventario):
		push_warning("SouthCluster: inventário indisponível ao concluir o arrasto.")
		return

	if not destino.is_empty():
		_executar_movimento_item_arrastado(inventario, destino)
		return
	if ponto_sobre_hud(posicao):
		return
	var soltura: Dictionary = _resolver_soltura_item_mundo(posicao)
	if not bool(soltura.get("ok", false)):
		_feedback_soltura_item_bloqueada()
		return
	var posicao_mundo: Vector2 = soltura.get("position", Vector2.ZERO) as Vector2
	var conteiner_alvo: Node = _buscar_container_lootavel_em(posicao_mundo)
	if is_instance_valid(conteiner_alvo) and conteiner_alvo.has_method("adicionar_item_dropado"):
		var resultado_container: Dictionary = conteiner_alvo.call("adicionar_item_dropado", _item_drag_item_id, 1)
		if bool(resultado_container.get("ok", false)):
			_registrar_resultado_drag(_remover_item_arrastado_do_inventario(inventario))
			return
	if _item_drag_source_kind == "favorite":
		if inventario.has_method("descartar_item_em_posicao"):
			_registrar_resultado_drag(inventario.call("descartar_item_em_posicao", _item_drag_item_id, posicao_mundo))
		elif inventario.has_method("descartar_item"):
			_registrar_resultado_drag(inventario.call("descartar_item", _item_drag_item_id))
		else:
			push_warning("SouthCluster: inventário não oferece descarte de item.")
	elif _item_drag_source_kind == "equipment":
		if inventario.has_method("descartar_equipamento_em_posicao"):
			_registrar_resultado_drag(inventario.call("descartar_equipamento_em_posicao", _item_drag_source_equipment, posicao_mundo))
		elif inventario.has_method("descartar_equipamento"):
			_registrar_resultado_drag(inventario.call("descartar_equipamento", _item_drag_source_equipment))
		else:
			push_warning("SouthCluster: inventário não oferece descarte de equipamento.")
	elif _item_drag_source_kind in ["backpack", "medium", "large"]:
		if inventario.has_method("descartar_slot_em_posicao"):
			_registrar_resultado_drag(inventario.call("descartar_slot_em_posicao", _item_drag_source_kind, _item_drag_source_index, posicao_mundo))
		elif inventario.has_method("descartar_slot"):
			_registrar_resultado_drag(inventario.call("descartar_slot", _item_drag_source_kind, _item_drag_source_index))
		else:
			push_warning("SouthCluster: inventário não oferece descarte por slot.")


func _executar_movimento_item_arrastado(inventario: Node, destino: Dictionary) -> void:
	var destino_kind: String = str(destino.get("kind", ""))
	var destino_index: int = int(destino.get("index", -1))
	if destino_kind == "favorite":
		if inventario.has_method("definir_favorito"):
			var favorito_ok: bool = bool(inventario.call("definir_favorito", destino_index, _item_drag_item_id))
			_registrar_resultado_drag({"ok": favorito_ok, "reason": "Não foi possível definir esse favorito."})
		else:
			push_warning("SouthCluster: inventário não oferece configuração de favoritos.")
	elif _item_drag_source_kind in ["backpack", "medium", "large"] and destino_kind in ["backpack", "medium", "large"]:
		if inventario.has_method("mover_item_entre_slots"):
			_registrar_resultado_drag(inventario.call(
				"mover_item_entre_slots",
				_item_drag_source_kind,
				_item_drag_source_index,
				destino_kind,
				destino_index
			))
		else:
			push_warning("SouthCluster: inventário não oferece movimentação entre slots.")
	elif _item_drag_source_kind == "equipment" and destino_kind in ["backpack", "medium", "large"]:
		if inventario.has_method("mover_equipamento_para_slot"):
			_registrar_resultado_drag(inventario.call(
				"mover_equipamento_para_slot",
				_item_drag_source_equipment,
				destino_kind,
				destino_index
			))
		else:
			push_warning("SouthCluster: inventário não oferece movimentação de equipamento.")
	elif _item_drag_source_kind in ["backpack", "medium", "large"] and destino_kind == "equipment":
		if inventario.has_method("equipar_item_em_slot"):
			_registrar_resultado_drag(inventario.call("equipar_item_em_slot", _item_drag_item_id, str(destino.get("equipment_slot", ""))))
		else:
			push_warning("SouthCluster: inventário não oferece equipamento por slot.")
	else:
		registrar_log("Esse destino não aceita o movimento do item.", "sistema")


func _registrar_resultado_drag(resultado: Variant) -> void:
	if not resultado is Dictionary:
		push_warning("SouthCluster: backend retornou um resultado inválido para o arrasto.")
		return
	var detalhes: Dictionary = resultado as Dictionary
	if bool(detalhes.get("ok", false)):
		return
	var motivo: String = str(detalhes.get("reason", "A ação de arrasto não pôde ser concluída."))
	registrar_log(motivo, "sistema")


func _limpar_arraste_item() -> void:
	if is_instance_valid(_item_drag_preview):
		_item_drag_preview.queue_free()
	_item_drag_preview = null
	_item_drag_pending = false
	_item_drag_started = false
	_item_drag_touch_index = -1
	_item_drag_start_position = Vector2.ZERO
	_item_drag_item_id = ""
	_item_drag_source_kind = ""
	_item_drag_source_index = -1
	_item_drag_source_equipment = ""
	_item_drag_tempo_fora_janela = 0.0
	_item_drag_ultima_posicao = Vector2.ZERO


func _obter_slot_south_em(posicao: Vector2) -> Dictionary:
	var raiz: Node = get_node_or_null("SouthCluster")
	if not is_instance_valid(raiz):
		return {}
	var controle: Control = _buscar_slot_south(raiz, posicao)
	if not is_instance_valid(controle):
		return {}
	var kind: String = str(controle.get_meta("south_slot_kind", ""))
	var inventario: Node = _obter_inventario_conectado()
	var item_id: String = str(controle.get_meta("item_id", ""))
	if kind == "favorite":
		item_id = str(controle.get_meta("item_id", ""))
	elif kind == "equipment" and is_instance_valid(inventario) and inventario.has_method("obter_equipamento"):
		item_id = str(inventario.call("obter_equipamento", str(controle.get_meta("equipment_slot", ""))))
	return {
		"kind": kind,
		"index": int(controle.get_meta("south_slot_index", -1)),
		"equipment_slot": str(controle.get_meta("equipment_slot", "")),
		"item_id": item_id
	}


func _buscar_slot_south(no: Node, posicao: Vector2) -> Control:
	if no is Control:
		var controle: Control = no as Control
		if controle.has_meta("south_slot_kind") and controle.is_visible_in_tree() and controle.get_global_rect().has_point(posicao):
			return controle
	for indice: int in range(no.get_child_count() - 1, -1, -1):
		var encontrado: Control = _buscar_slot_south(no.get_child(indice), posicao)
		if is_instance_valid(encontrado):
			return encontrado
	return null


func _processar_cascata_janelas(event: InputEvent) -> bool:
	var posicao: Vector2 = Vector2.ZERO
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT or not mouse.pressed:
			return false
		posicao = mouse.position
	elif event is InputEventScreenTouch:
		var toque: InputEventScreenTouch = event as InputEventScreenTouch
		if not toque.pressed:
			return false
		posicao = toque.position
	else:
		return false

	var janela_alvo: String = _janela_hud_em(posicao)
	_sincronizar_pilha_janelas_hud()
	var janela_topo: String = _pilha_janelas_hud.back() if not _pilha_janelas_hud.is_empty() else ""
	if not janela_topo.is_empty() and not janela_alvo.is_empty() and janela_alvo != janela_topo:
		_fechar_janela_hud(janela_topo)
		return true
	if janela_alvo.is_empty() and not ponto_sobre_hud(posicao):
		_fechar_todas_janelas_hud()
	return false


func _janela_hud_em(posicao: Vector2) -> String:
	if _ponto_em_controle(posicao, _south_inspect_modal):
		return "inspect"
	if _janela_south_aberta() and _ponto_em_controle(posicao, _south_inventory_panel):
		return "south"
	for botao: Control in _controles_south_interativos():
		if _ponto_em_controle(posicao, botao):
			return "south"
	if _log_expandido and _ponto_em_controle(posicao, _fila_acoes_menu):
		return "log"
	for botao_fila: Control in _controles_fila_interativos():
		if _ponto_em_controle(posicao, botao_fila):
			return "log"
	if ponto_sobre_popup_character(posicao) or _ponto_em_controle(posicao, _character_bar):
		return "character"
	return ""


func _sincronizar_pilha_janelas_hud() -> void:
	_pilha_janelas_hud.clear()
	if _log_expandido:
		_pilha_janelas_hud.append("log")
	if _popup_character_aberto:
		_pilha_janelas_hud.append("character")
	if _south_inventory_open:
		_pilha_janelas_hud.append("south")
	if is_instance_valid(_south_inspect_modal) and _south_inspect_modal.is_visible_in_tree():
		_pilha_janelas_hud.append("inspect")


func _fechar_janela_hud(nome: String) -> void:
	match nome:
		"inspect":
			if is_instance_valid(_south_inspect_modal):
				_south_inspect_modal.visible = false
		"south":
			_definir_south_inventory_aberto(false)
		"character":
			_fechar_popup_character_imediato()
		"log":
			_definir_estado_log(EstadoLog.OCULTO, false)
	_sincronizar_pilha_janelas_hud()


func _fechar_todas_janelas_hud() -> void:
	if is_instance_valid(_south_inspect_modal):
		_south_inspect_modal.visible = false
	_definir_south_inventory_aberto(false, false)
	if _estado_log == EstadoLog.MOLDURA:
		_definir_estado_log(EstadoLog.OCULTO, false)
	_sincronizar_pilha_janelas_hud()


func _input(event: InputEvent) -> void:
	if _tipo_arraste_joystick == "mouse":
		if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_atualizar_arraste_joystick(_posicao_local_evento(event))
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_atualizar_arraste_joystick(_posicao_local_evento(event))
			_encerrar_arraste_joystick()
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventScreenTouch:
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventScreenDrag:
			get_viewport().set_input_as_handled()
			return
	elif _tipo_arraste_joystick == "touch":
		if event is InputEventScreenDrag and event.index == _id_touch_joystick:
			_atualizar_arraste_joystick(_posicao_local_evento(event))
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventScreenTouch and event.index == _id_touch_joystick and not event.pressed:
			_atualizar_arraste_joystick(_posicao_local_evento(event))
			_encerrar_arraste_joystick()
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouse:
			get_viewport().set_input_as_handled()
			return
	if _processar_cascata_janelas(event):
		get_viewport().set_input_as_handled()
		return
	if _processar_arraste_item(event):
		get_viewport().set_input_as_handled()
		return
	if _item_drag_pending and not _item_drag_started:
		_limpar_arraste_item()

	if _tipo_arraste_joystick.is_empty():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var posicao_local: Vector2 = _posicao_local_evento(event)
			var posicao_viewport: Vector2 = _posicao_viewport_evento(event)
			if (
				_ponto_dentro_cluster(posicao_local)
				and not _posicao_sobre_botao_cluster(posicao_local)
				and not _ponto_sobre_outra_interface(posicao_viewport)
			):
				_iniciar_arraste_joystick("mouse", -1, posicao_local, _posicao_viewport_evento(event))
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventScreenTouch and event.pressed:
			var posicao_local: Vector2 = _posicao_local_evento(event)
			var posicao_viewport: Vector2 = _posicao_viewport_evento(event)
			if (
				_ponto_dentro_cluster(posicao_local)
				and not _posicao_sobre_botao_cluster(posicao_local)
				and not _ponto_sobre_outra_interface(posicao_viewport)
			):
				_iniciar_arraste_joystick("touch", event.index, posicao_local, _posicao_viewport_evento(event))
				get_viewport().set_input_as_handled()
				return

	if event is InputEventMouseButton and event.is_pressed():
		var pos_mouse: Vector2 = event.position

		if event.button_index == MOUSE_BUTTON_WHEEL_UP and ponto_sobre_popup_character(pos_mouse):
			_rolar_popup_vertical(-multiplicador_scroll_roda)
			get_viewport().set_input_as_handled()
			return

		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and ponto_sobre_popup_character(pos_mouse):
			_rolar_popup_vertical(multiplicador_scroll_roda)
			get_viewport().set_input_as_handled()
			return

	elif event is InputEventScreenTouch:
		if event.pressed and ponto_sobre_popup_character(event.position):
			_arrastando_touch_popup = true
		elif not event.pressed:
			_arrastando_touch_popup = false

	elif event is InputEventScreenDrag and _arrastando_touch_popup:
		if ponto_sobre_popup_character(event.position):
			_rolar_popup_vertical(-event.relative.y * sensibilidade_touch_drag)
			get_viewport().set_input_as_handled()
			return


func _carregar_texturas_fallback_se_vazias() -> void:
	if textura_painel_mini == null and ResourceLoader.exists(PASTA_ASSETS + "panel_hud_mini.png"):
		textura_painel_mini = load(PASTA_ASSETS + "panel_hud_mini.png") as Texture2D
	if textura_painel_full == null and ResourceLoader.exists(PASTA_ASSETS + "panel_hud_full.png"):
		textura_painel_full = load(PASTA_ASSETS + "panel_hud_full.png") as Texture2D

	if icone_postura_perseguir == null and ResourceLoader.exists(PASTA_ASSETS + "icon_postura_perseguir.png"):
		icone_postura_perseguir = load(PASTA_ASSETS + "icon_postura_perseguir.png") as Texture2D
	if icone_postura_posicao == null and ResourceLoader.exists(PASTA_ASSETS + "icon_postura_manter_pospng.png"):
		icone_postura_posicao = load(PASTA_ASSETS + "icon_postura_manter_pospng.png") as Texture2D
	if icone_postura_distancia == null and ResourceLoader.exists(PASTA_ASSETS + "posture_distance.png"):
		icone_postura_distancia = load(PASTA_ASSETS + "posture_distance.png") as Texture2D

	if icone_alvo_inimigo == null and ResourceLoader.exists(PASTA_ASSETS + "attack_target.png"):
		icone_alvo_inimigo = load(PASTA_ASSETS + "attack_target.png") as Texture2D
	if icone_alvo_loot == null and ResourceLoader.exists(PASTA_ASSETS + "icon_alvo_cadaver_loot.png"):
		icone_alvo_loot = load(PASTA_ASSETS + "icon_alvo_cadaver_loot.png") as Texture2D


func _carregar_texturas_status() -> void:
	var mapa_arquivos: Dictionary = {
		"buff": "status_buff.png",
		"curse": "status_curse.png",
		"cursed": "status_curse.png",
		"debuff": "status_debuff.png",
		"fire": "status_fire.png",
		"burning": "status_fire.png",
		"haste": "status_haste.png",
		"hasted": "status_haste.png",
		"poison": "status_poison.png",
		"poisoned": "status_poison.png",
		"sleep": "status_sleep.png",
		"sleepy": "status_sleep.png"
	}
	_texturas_status.clear()
	for chave: String in mapa_arquivos.keys():
		var caminho: String = PASTA_ASSETS + str(mapa_arquivos[chave])
		if ResourceLoader.exists(caminho):
			_texturas_status[chave] = load(caminho) as Texture2D


func _conectar_botoes_ui() -> void:
	if is_instance_valid(_combat_cluster):
		var combat_callback: Callable = Callable(self, "_on_combat_cluster_action_requested")
		if _combat_cluster.has_signal("action_requested") and not _combat_cluster.is_connected("action_requested", combat_callback):
			_combat_cluster.connect("action_requested", combat_callback)
		var slot_callback: Callable = Callable(self, "_on_combat_slot_assignment_requested")
		if _combat_cluster.has_signal("slot_assignment_requested") and not _combat_cluster.is_connected("slot_assignment_requested", slot_callback):
			_combat_cluster.connect("slot_assignment_requested", slot_callback)
	if is_instance_valid(_character_menu):
		_character_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_controls_cluster):
		_controls_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_cluster_buttons_area):
		_cluster_buttons_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_btn_postura_cluster):
		_btn_postura_cluster.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_postura_cluster.pressed.is_connected(_on_btn_postura_cluster_pressionado):
			_btn_postura_cluster.pressed.connect(_on_btn_postura_cluster_pressionado)
	if is_instance_valid(_btn_follow):
		_btn_follow.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_follow.pressed.is_connected(_on_btn_follow_pressionado):
			_btn_follow.pressed.connect(_on_btn_follow_pressionado)
	if is_instance_valid(_btn_marcar_pin):
		_btn_marcar_pin.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_marcar_pin.pressed.is_connected(_on_btn_marcar_pin_pressionado):
			_btn_marcar_pin.pressed.connect(_on_btn_marcar_pin_pressionado)
	if is_instance_valid(_btn_descanso):
		_btn_descanso.mouse_filter = Control.MOUSE_FILTER_STOP
		_btn_descanso.disabled = _cooldown_descanso_cheio > 0.0
		if not _btn_descanso.pressed.is_connected(_on_btn_descanso_pressionado):
			_btn_descanso.pressed.connect(_on_btn_descanso_pressionado)
	if is_instance_valid(_btn_toggle_character):
		_btn_toggle_character.disabled = false
		_btn_toggle_character.mouse_filter = Control.MOUSE_FILTER_STOP
		_btn_toggle_character.toggle_mode = true
		_btn_toggle_character.set_pressed_no_signal(false)
		if not _btn_toggle_character.toggled.is_connected(_on_toggle_character_toggled):
			_btn_toggle_character.toggled.connect(_on_toggle_character_toggled)
	if is_instance_valid(_character_bar):
		_character_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	if is_instance_valid(_character_popup):
		_character_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	for par_aba: Array in [
		[_btn_aba_character, AbaCharacter.CHARACTER],
		[_btn_aba_questlog, AbaCharacter.QUESTLOG],
		[_btn_aba_social, AbaCharacter.SOCIAL]
	]:
		var btn_aba: BaseButton = par_aba[0] as BaseButton
		var tipo_aba: AbaCharacter = par_aba[1] as AbaCharacter
		if is_instance_valid(btn_aba):
			btn_aba.disabled = false
			btn_aba.mouse_filter = Control.MOUSE_FILTER_STOP
			if not btn_aba.pressed.is_connected(_on_aba_character_pressionada.bind(tipo_aba)):
				btn_aba.pressed.connect(_on_aba_character_pressionada.bind(tipo_aba))
	if is_instance_valid(_btn_main_menu):
		_btn_main_menu.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_main_menu.pressed.is_connected(_on_btn_main_menu_pressed):
			_btn_main_menu.pressed.connect(_on_btn_main_menu_pressed)
	if is_instance_valid(_btn_opcoes):
		_btn_opcoes.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_opcoes.pressed.is_connected(_on_btn_opcoes_pressed):
			_btn_opcoes.pressed.connect(_on_btn_opcoes_pressed)
	if is_instance_valid(_btn_expandir_battle):
		_btn_expandir_battle.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_expandir_battle.pressed.is_connected(_on_btn_expandir_battle_pressionado):
			_btn_expandir_battle.pressed.connect(_on_btn_expandir_battle_pressionado)
	if is_instance_valid(_btn_postura_battle):
		_btn_postura_battle.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_postura_battle.pressed.is_connected(_on_btn_postura_pressionado):
			_btn_postura_battle.pressed.connect(_on_btn_postura_pressionado)
	if is_instance_valid(_btn_lootear_battle):
		_btn_lootear_battle.mouse_filter = Control.MOUSE_FILTER_STOP
		if not _btn_lootear_battle.pressed.is_connected(_on_btn_lootear_pressionado):
			_btn_lootear_battle.pressed.connect(_on_btn_lootear_pressionado)

func _on_toggle_character_toggled(pressionado: bool) -> void:
	definir_popup_character_aberto(pressionado)


func _ponto_sobre_south_cluster_interativo(posicao: Vector2) -> bool:
	return ponto_sobre_hud(posicao)


func _on_south_inventory_toggled(pressed: bool) -> void:
	_definir_south_inventory_aberto(pressed)


func _definir_south_inventory_aberto(aberto: bool, animar: bool = true) -> void:
	if not is_instance_valid(_south_inventory_panel):
		return
	if aberto and _south_inventory_open and _south_inventory_panel.visible:
		if is_instance_valid(_south_inventory_toggle):
			_south_inventory_toggle.set_pressed_no_signal(true)
		return
	if not aberto and not _south_inventory_open and not _south_inventory_panel.visible:
		if is_instance_valid(_south_inventory_toggle):
			_south_inventory_toggle.set_pressed_no_signal(false)
		for aba_button: TextureButton in [_south_tab_inventory, _south_tab_skills, _south_tab_stats]:
			if is_instance_valid(aba_button):
				aba_button.set_pressed_no_signal(false)
		_sincronizar_pilha_janelas_hud()
		return
	if is_instance_valid(_south_inventory_tween) and _south_inventory_tween.is_valid():
		_south_inventory_tween.kill()
	_south_inventory_open = aberto
	if is_instance_valid(_south_inventory_toggle):
		_south_inventory_toggle.set_pressed_no_signal(aberto)
	if not aberto:
		for aba_button: TextureButton in [_south_tab_inventory, _south_tab_skills, _south_tab_stats]:
			if is_instance_valid(aba_button):
				aba_button.set_pressed_no_signal(false)

	if aberto:
		_fechar_popup_character_imediato()
		_recolher_log_imediato()
		_south_inventory_panel.visible = true
		_south_inventory_panel.position = _south_inventory_position + Vector2(0.0, 20.0)
		_south_inventory_tween = create_tween()
		_south_inventory_tween.tween_property(
			_south_inventory_panel,
			"position:y",
			_south_inventory_position.y,
			0.14
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		if is_instance_valid(_south_inspect_modal):
			_south_inspect_modal.visible = false
		if not animar:
			_south_inventory_panel.visible = false
			_south_inventory_panel.position = _south_inventory_position
			_sincronizar_pilha_janelas_hud()
			return
		_south_inventory_tween = create_tween()
		_south_inventory_tween.tween_property(
			_south_inventory_panel,
			"position:y",
			_south_inventory_position.y + 20.0,
			0.14
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_south_inventory_tween.tween_callback(func() -> void:
			if not _south_inventory_open and is_instance_valid(_south_inventory_panel):
				_south_inventory_panel.visible = false
				_south_inventory_panel.position = _south_inventory_position
		)
	_sincronizar_pilha_janelas_hud()


func _on_south_tab_pressed(tab_name: String) -> void:
	if _south_inventory_open and _south_current_tab == tab_name:
		_definir_south_inventory_aberto(false)
		return
	_definir_south_inventory_aberto(true)
	_selecionar_aba_south(tab_name)


func _selecionar_aba_south(tab_name: String) -> void:
	if tab_name not in ["inventory", "skills", "stats"]:
		push_warning("SouthCluster: aba desconhecida: " + tab_name)
		return
	_south_current_tab = tab_name
	if is_instance_valid(_south_inventory_columns):
		_south_inventory_columns.visible = tab_name == "inventory"
	if is_instance_valid(_south_bonus_tray):
		_south_bonus_tray.visible = tab_name == "inventory"
	if is_instance_valid(_south_skills_page):
		_south_skills_page.visible = tab_name == "skills"
	if is_instance_valid(_south_stats_page):
		_south_stats_page.visible = tab_name == "stats"
	for estado_aba: Array in [
		[_south_tab_inventory, tab_name == "inventory"],
		[_south_tab_skills, tab_name == "skills"],
		[_south_tab_stats, tab_name == "stats"]
	]:
		var button: TextureButton = estado_aba[0] as TextureButton
		if is_instance_valid(button):
			button.set_pressed_no_signal(bool(estado_aba[1]))
	south_tab_changed.emit(tab_name)


func _on_toggle_log_toggled(pressionado: bool) -> void:
	definir_log_expandido(pressionado)


func definir_log_expandido(aberto: bool) -> void:
	if not is_instance_valid(_fila_acoes_menu):
		return
	_definir_estado_log(EstadoLog.MOLDURA if aberto else EstadoLog.OCULTO)


func _definir_estado_log(novo_estado: EstadoLog, animar: bool = true) -> void:
	if not is_instance_valid(_fila_acoes_menu):
		return
	if is_instance_valid(_tween_log) and _tween_log.is_valid():
		_tween_log.kill()
	var estava_expandido: bool = _log_expandido
	_estado_log = novo_estado
	_log_expandido = novo_estado == EstadoLog.MOLDURA

	if _log_expandido:
		_definir_south_inventory_aberto(false, false)
		_fechar_popup_character_imediato()
		_fila_acoes_menu.clip_contents = false
		_moldura_historico.visible = true
		_texture_log.visible = true
		_barra_filtros_log.visible = true
		if animar and _fila_acoes_menu.size.y < _altura_fila_expandida:
			_tween_log = create_tween()
			_tween_log.tween_property(_fila_acoes_menu, "size:y", _altura_fila_expandida, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			_fila_acoes_menu.size.y = _altura_fila_expandida
	else:
		_moldura_historico.visible = false
		_texture_log.visible = false
		_barra_filtros_log.visible = false
		if animar and estava_expandido:
			_tween_log = create_tween()
			_tween_log.tween_property(_fila_acoes_menu, "size:y", _altura_fila_compacta, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			_fila_acoes_menu.size.y = _altura_fila_compacta

	if is_instance_valid(_btn_toggle_log):
		_btn_toggle_log.set_pressed_no_signal(false)
		_atualizar_visual_botao_log()
	if is_instance_valid(_overlay_log):
		_overlay_log.visible = _estado_log == EstadoLog.COMPULSORIO
	var ultima_entrada_id: int = _ids_entradas_log.back() if not _ids_entradas_log.is_empty() else -1
	_atualizar_log_filtrado(ultima_entrada_id)
	if is_instance_valid(_texture_log):
		_texture_log.mouse_filter = Control.MOUSE_FILTER_STOP if _log_expandido else Control.MOUSE_FILTER_IGNORE
	_sincronizar_pilha_janelas_hud()


func _atualizar_visual_botao_log() -> void:
	if not is_instance_valid(_btn_toggle_log):
		return
	var textura_estado: Texture2D = asset_btn_placeholder_normal
	var dica: String = "Log oculto"
	match _estado_log:
		EstadoLog.COMPULSORIO:
			textura_estado = asset_btn_placeholder_pressed2
			dica = "Log compulsório sem moldura"
		EstadoLog.MOLDURA:
			textura_estado = asset_btn_placeholder_pressed
			dica = "Log com moldura"
	if textura_estado == null:
		textura_estado = _textura_placeholder_fallback()
	_btn_toggle_log.texture_normal = textura_estado
	_btn_toggle_log.texture_pressed = textura_estado
	_btn_toggle_log.texture_hover = textura_estado
	_btn_toggle_log.tooltip_text = dica


func _recolher_log_imediato() -> void:
	_definir_estado_log(EstadoLog.OCULTO, false)


func _fechar_popup_character_imediato() -> void:
	var estava_aberto: bool = _popup_character_aberto
	var popup_visivel: bool = is_instance_valid(_character_popup) and _character_popup.visible
	if not estava_aberto and not popup_visivel and not is_instance_valid(_tween_popup):
		return
	_popup_character_aberto = false
	_arrastando_touch_popup = false
	if is_instance_valid(_tween_popup) and _tween_popup.is_valid():
		_tween_popup.kill()
	if is_instance_valid(_character_popup):
		_character_popup.visible = false
		_character_popup.position = _pos_popup_base
		_character_popup.modulate.a = 1.0
	if is_instance_valid(_btn_toggle_character):
		_btn_toggle_character.set_pressed_no_signal(false)
	if estava_aberto:
		character_popup_alterado.emit(false)
	_sincronizar_pilha_janelas_hud()


func _on_aba_character_pressionada(aba: AbaCharacter) -> void:
	if _popup_character_aberto and _aba_character_atual == aba:
		definir_popup_character_aberto(false)
		return
	if not _popup_character_aberto:
		definir_popup_character_aberto(true)
	_selecionar_aba_character(aba)


func _on_btn_expandir_battle_pressionado() -> void:
	alternar_modo_battle()


func _on_btn_postura_pressionado() -> void:
	_ciclar_postura_player()


func _on_btn_postura_cluster_pressionado() -> void:
	_ciclar_postura_player()


func _on_btn_follow_pressionado() -> void:
	registrar_log("Ainda não há ninguém para seguir", "sistema")


func _on_btn_marcar_pin_pressionado() -> void:
	registrar_log("Ande com suas próprias pernas", "sistema")


func _on_btn_descanso_pressionado() -> void:
	if _cooldown_descanso_cheio > 0.0:
		return
	if is_instance_valid(_player_conectado) and _player_conectado.has_method("is_in_combat") and bool(_player_conectado.call("is_in_combat")):
		_feedback_slot_indisponivel(_btn_descanso, "Não posso descansar agora!")
		return
	if _personagem_com_hp_mana_cheios():
		registrar_log("Estou pronto!", "sistema")
		_cooldown_descanso_cheio = COOLDOWN_DESCANSO_FULL
		if is_instance_valid(_btn_descanso):
			_btn_descanso.disabled = true
		if is_instance_valid(_player_conectado) and _player_conectado.has_method("ativar_descanso"):
			_player_conectado.call("ativar_descanso")
		return
	if is_instance_valid(_player_conectado) and _player_conectado.has_method("ativar_descanso"):
		var descanso_iniciado: bool = bool(_player_conectado.call("ativar_descanso"))
		if descanso_iniciado:
			registrar_log("Preciso mesmo descansar.", "sistema")
		elif _player_conectado.has_method("is_in_combat") and bool(_player_conectado.call("is_in_combat")):
			_feedback_slot_indisponivel(_btn_descanso, "Não posso descansar agora!")


func _personagem_com_hp_mana_cheios() -> bool:
	if not is_instance_valid(_player_conectado):
		return false
	for propriedade: String in ["vida_atual", "vida_maxima", "mana_atual", "mana_maxima"]:
		if not (propriedade in _player_conectado):
			return false
	return (
		int(_player_conectado.get("vida_atual")) >= int(_player_conectado.get("vida_maxima"))
		and int(_player_conectado.get("mana_atual")) >= int(_player_conectado.get("mana_maxima"))
	)


func _configurar_cluster_controles() -> void:
	_carregar_texturas_postura_cluster()
	_atualizar_visual_postura(0)
	if is_instance_valid(_controls_cluster):
		_controls_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_cluster_buttons_area):
		_cluster_buttons_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_virtual_joystick):
		_virtual_joystick.visible = false
		_virtual_joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_joystick_base):
		_joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_joystick_base.size = TAMANHO_BASE_JOYSTICK
	if is_instance_valid(_joystick_knob):
		_joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_joystick_knob.size = TAMANHO_KNOB_JOYSTICK
	if is_instance_valid(_controls_cluster) and is_instance_valid(_btn_descanso):
		_carregar_posicao_btn_descanso()


func _carregar_texturas_postura_cluster() -> void:
	var arquivos: Array[String] = [
		"btn_postura_seguir.png",
		"btn_postura_wait.png",
		"btn_postura_distancia.png"
	]
	for indice: int in arquivos.size():
		var caminho: String = PASTA_ASSETS_CONTROLES + arquivos[indice]
		if ResourceLoader.exists(caminho):
			_texturas_postura_cluster[indice] = load(caminho) as Texture2D
		else:
			push_warning("Textura de postura não encontrada: " + caminho)


func _posicao_viewport_evento(event: InputEvent) -> Vector2:
	if event is InputEventMouse:
		return (event as InputEventMouse).position
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).position
	if event is InputEventScreenDrag:
		return (event as InputEventScreenDrag).position
	return Vector2.ZERO


func _posicao_local_evento(event: InputEvent) -> Vector2:
	if not is_instance_valid(_cluster_buttons_area):
		return Vector2.ZERO
	var posicao_viewport: Vector2 = _posicao_viewport_evento(event)
	return _cluster_buttons_area.get_global_transform_with_canvas().affine_inverse() * posicao_viewport


func _ponto_dentro_cluster(posicao_local: Vector2) -> bool:
	return is_instance_valid(_cluster_buttons_area) and Rect2(Vector2.ZERO, _cluster_buttons_area.size).has_point(posicao_local)


func _posicao_sobre_botao_cluster(posicao_local: Vector2) -> bool:
	if not is_instance_valid(_cluster_buttons_area):
		return false
	var posicao_global: Vector2 = _cluster_buttons_area.get_global_transform_with_canvas() * posicao_local
	for botao: TextureButton in [_btn_postura_cluster, _btn_follow, _btn_marcar_pin, _btn_descanso]:
		if is_instance_valid(botao) and botao.is_visible_in_tree() and botao.get_global_rect().has_point(posicao_global):
			return true
	return false


func _ponto_sobre_outra_interface(posicao_viewport: Vector2) -> bool:
	if ponto_sobre_hud(posicao_viewport, false):
		return true
	for controle: Control in [_modulo_battle, _painel_battle]:
		if _ponto_em_controle(posicao_viewport, controle):
			return true
	return false


func _iniciar_arraste_joystick(tipo: String, id_touch: int, posicao: Vector2, posicao_viewport: Vector2) -> void:
	_tipo_arraste_joystick = tipo
	_id_touch_joystick = id_touch
	_posicao_inicio_joystick = posicao
	_posicao_inicio_viewport_joystick = posicao_viewport
	_joystick_arraste_ativo = false
	_panic_button_disparado = false


func _atualizar_arraste_joystick(posicao: Vector2) -> void:
	var deslocamento: Vector2 = posicao - _posicao_inicio_joystick
	if not _joystick_arraste_ativo:
		if deslocamento.length() < DISTANCIA_MINIMA_DRAG_JOYSTICK:
			return
		_joystick_arraste_ativo = true
		if is_instance_valid(_virtual_joystick):
			_virtual_joystick.visible = true
			_virtual_joystick.position = _posicao_inicio_joystick - TAMANHO_BASE_JOYSTICK * 0.5

	var deslocamento_limitado: Vector2 = deslocamento.limit_length(RAIO_MAXIMO_DRAG_JOYSTICK)
	var magnitude: float = clampf(deslocamento.length() / RAIO_MAXIMO_DRAG_JOYSTICK, 0.0, 1.0)
	var direcao: Vector2 = deslocamento.normalized() if magnitude > 0.0 else Vector2.ZERO
	if is_instance_valid(_joystick_knob):
		_joystick_knob.position = (TAMANHO_BASE_JOYSTICK - TAMANHO_KNOB_JOYSTICK) * 0.5 + deslocamento_limitado
	if is_instance_valid(_player_conectado) and _player_conectado.has_method("definir_controle_virtual"):
		_player_conectado.call("definir_controle_virtual", direcao, magnitude)
	if magnitude >= 0.5 and not _panic_button_disparado:
		_panic_button_disparado = true
		panic_button_solicitado.emit()
		if is_instance_valid(_player_conectado) and _player_conectado.has_method("acionar_panic_button"):
			_player_conectado.call("acionar_panic_button")
		elif is_instance_valid(_player_conectado) and _player_conectado.has_method("cancelar_fila_acoes"):
			_player_conectado.call("cancelar_fila_acoes")
		if is_instance_valid(_player_conectado):
			var relogio: Node = _player_conectado.get_node_or_null("RelogioAcoes")
			if is_instance_valid(relogio) and relogio.has_method("cancelar_acoes_itens"):
				relogio.call("cancelar_acoes_itens")
		_limpar_ampulhetas_south()


func _encerrar_arraste_joystick() -> void:
	if _joystick_arraste_ativo:
		if is_instance_valid(_player_conectado) and _player_conectado.has_method("limpar_controle_virtual"):
			_player_conectado.call("limpar_controle_virtual")
	elif is_instance_valid(_player_conectado) and _player_conectado.has_method("processar_clique_mapa_na_posicao"):
		var posicao_mundo: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * _posicao_inicio_viewport_joystick
		_player_conectado.call("processar_clique_mapa_na_posicao", posicao_mundo)
	if is_instance_valid(_virtual_joystick):
		_virtual_joystick.visible = false
	_tipo_arraste_joystick = ""
	_id_touch_joystick = -1
	_posicao_inicio_viewport_joystick = Vector2.ZERO
	_joystick_arraste_ativo = false
	_panic_button_disparado = false


func _carregar_posicao_btn_descanso() -> void:
	var config: ConfigFile = ConfigFile.new()
	var erro: Error = config.load(CAMINHO_CONFIG_CONTROLES)
	if erro == ERR_FILE_NOT_FOUND:
		return
	if erro != OK:
		push_warning("Não foi possível carregar a posição de BtnDescanso: " + error_string(erro))
		return
	var posicao: Vector2 = Vector2(
		float(config.get_value("controles", "descanso_x", _btn_descanso.position.x)),
		float(config.get_value("controles", "descanso_y", _btn_descanso.position.y))
	)
	definir_posicao_btn_descanso(posicao, false)


func obter_posicao_btn_descanso() -> Vector2:
	if not is_instance_valid(_btn_descanso) or not is_instance_valid(_controls_cluster):
		return Vector2.ZERO
	var posicao_global: Vector2 = _btn_descanso.get_global_transform_with_canvas().origin
	return _controls_cluster.get_global_transform_with_canvas().affine_inverse() * posicao_global


func definir_posicao_btn_descanso(posicao_local: Vector2, salvar: bool = true) -> Vector2:
	if not is_instance_valid(_btn_descanso) or not is_instance_valid(_controls_cluster):
		return Vector2.ZERO
	var area: Control = _btn_descanso.get_parent() as Control
	var tamanho_limite: Vector2 = _controls_cluster.size
	var posicao_limitada: Vector2 = Vector2(
		clampf(posicao_local.x, 0.0, maxf(0.0, tamanho_limite.x - _btn_descanso.size.x)),
		clampf(posicao_local.y, 0.0, maxf(0.0, tamanho_limite.y - _btn_descanso.size.y))
	)
	if is_instance_valid(area):
		var posicao_global: Vector2 = _controls_cluster.get_global_transform_with_canvas() * posicao_limitada
		_btn_descanso.position = area.get_global_transform_with_canvas().affine_inverse() * posicao_global
	if salvar:
		var config: ConfigFile = ConfigFile.new()
		var erro_carga: Error = config.load(CAMINHO_CONFIG_CONTROLES)
		if erro_carga != OK and erro_carga != ERR_FILE_NOT_FOUND:
			push_error("Não foi possível ler a configuração dos controles: " + error_string(erro_carga))
			return posicao_limitada
		config.set_value("controles", "descanso_x", posicao_limitada.x)
		config.set_value("controles", "descanso_y", posicao_limitada.y)
		var erro_salvamento: Error = config.save(CAMINHO_CONFIG_CONTROLES)
		if erro_salvamento != OK:
			push_error("Não foi possível salvar a posição de BtnDescanso: " + error_string(erro_salvamento))
			return posicao_limitada
	btn_descanso_posicao_alterada.emit(posicao_limitada)
	return posicao_limitada


func _on_btn_lootear_pressionado() -> void:
	_lootear_alvo_selecionado()


func _calcular_altura_adaptavel_popup() -> float:
	var altura_desejada: float = altura_popup_character if altura_popup_character > 10.0 else _tamanho_popup_base.y
	if altura_desejada <= 10.0:
		altura_desejada = 240.0

	if not is_instance_valid(_character_popup):
		return altura_desejada

	var viewport_h: float = get_viewport().get_visible_rect().size.y
	var topo_global_y: float = _character_popup.get_global_transform().origin.y
	var espaco_livre_y: float = maxf(96.0, viewport_h - topo_global_y - margem_inferior_tela)
	return minf(altura_desejada, espaco_livre_y)


func _ajustar_layout_interno_popup(largura_popup: float, altura_popup: float) -> void:
	var alt_abas: float = maxf(24.0, altura_barra_abas_popup)
	var alt_conteudo: float = maxf(48.0, altura_popup - alt_abas - 8.0)

	if is_instance_valid(_area_conteudo_popup):
		_area_conteudo_popup.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		_area_conteudo_popup.custom_minimum_size = Vector2(0.0, alt_conteudo)
		_area_conteudo_popup.size = Vector2(maxf(0.0, largura_popup - 12.0), alt_conteudo)

	if is_instance_valid(_caixa_abas_popup):
		_caixa_abas_popup.position = Vector2(0.0, maxf(0.0, altura_popup - alt_abas))
		_caixa_abas_popup.size = Vector2(largura_popup, alt_abas)
		_caixa_abas_popup.move_to_front()


func definir_popup_character_aberto(aberto: bool) -> void:
	if aberto:
		_definir_south_inventory_aberto(false, false)
		_recolher_log_imediato()
	_popup_character_aberto = aberto
	_arrastando_touch_popup = false
	character_popup_alterado.emit(_popup_character_aberto)

	if is_instance_valid(_btn_toggle_character) and _btn_toggle_character.toggle_mode:
		_btn_toggle_character.set_pressed_no_signal(_popup_character_aberto)

	if not is_instance_valid(_character_popup):
		_sincronizar_pilha_janelas_hud()
		return

	if is_instance_valid(_tween_popup):
		_tween_popup.kill()
		_tween_popup = null

	var largura_alvo: float = _tamanho_popup_base.x if _tamanho_popup_base.x > 10.0 else 200.0
	var altura_alvo: float = _calcular_altura_adaptavel_popup()

	if _popup_character_aberto:
		_character_popup.custom_minimum_size = Vector2(largura_alvo, altura_alvo)
		_character_popup.size = Vector2(largura_alvo, altura_alvo)
		_ajustar_layout_interno_popup(largura_alvo, altura_alvo)
		_character_popup.visible = true
		if is_instance_valid(_scroll_character):
			_scroll_character.scroll_vertical = 0
		_atualizar_dados_character_menu()

		if deslizar_para_baixo_popup:
			_character_popup.position = Vector2(_pos_popup_base.x, _pos_popup_base.y - distancia_deslize_px)
			_character_popup.modulate.a = 0.0
			_tween_popup = create_tween().set_parallel(true)
			_tween_popup.tween_property(_character_popup, "position:y", _pos_popup_base.y, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_tween_popup.tween_property(_character_popup, "modulate:a", 1.0, 0.14)
		else:
			_character_popup.position = _pos_popup_base
			_character_popup.modulate.a = 1.0
	else:
		if deslizar_para_baixo_popup and _character_popup.visible:
			_tween_popup = create_tween().set_parallel(true)
			_tween_popup.tween_property(_character_popup, "position:y", _pos_popup_base.y - distancia_deslize_px, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_tween_popup.tween_property(_character_popup, "modulate:a", 0.0, 0.12)
			_tween_popup.chain().tween_callback(func() -> void:
				if is_instance_valid(_character_popup):
					_character_popup.visible = false
					_character_popup.position = _pos_popup_base
					_character_popup.modulate.a = 1.0
			)
		else:
			_character_popup.visible = false
			_character_popup.position = _pos_popup_base
			_character_popup.modulate.a = 1.0

	if debug_clique_character:
		print("[HUD DEBUG] CharacterPopup visible -> ", _character_popup.visible)
	_sincronizar_pilha_janelas_hud()


func _selecionar_aba_character(aba: AbaCharacter) -> void:
	_aba_character_atual = aba
	var eh_char: bool = (_aba_character_atual == AbaCharacter.CHARACTER)
	var eh_quest: bool = (_aba_character_atual == AbaCharacter.QUESTLOG)
	var eh_social: bool = (_aba_character_atual == AbaCharacter.SOCIAL)

	if is_instance_valid(_character_menu_tab):
		_character_menu_tab.visible = eh_char
	if is_instance_valid(_questlog_menu):
		_questlog_menu.visible = eh_quest
	if is_instance_valid(_social_menu):
		_social_menu.visible = eh_social

	for par_estado: Array in [
		[_btn_aba_character, eh_char],
		[_btn_aba_questlog, eh_quest],
		[_btn_aba_social, eh_social]
	]:
		var btn: BaseButton = par_estado[0] as BaseButton
		var ativa: bool = bool(par_estado[1])
		if is_instance_valid(btn):
			if btn.toggle_mode:
				btn.set_pressed_no_signal(ativa)
			elif btn is Button:
				(btn as Button).button_pressed = ativa

	if is_instance_valid(_scroll_character):
		_scroll_character.scroll_vertical = 0

	aba_character_alterada.emit(int(_aba_character_atual))


func _definir_texto_flexivel(no: Node, texto_bbcode: String, texto_puro: String) -> void:
	if not is_instance_valid(no):
		return
	if no is RichTextLabel:
		var rtl: RichTextLabel = no as RichTextLabel
		if rtl.bbcode_enabled:
			rtl.text = texto_bbcode
		else:
			rtl.text = texto_puro
	elif no is Label:
		(no as Label).text = texto_puro


func _pulsar_brilho_no(no: Node, cor_destaque: Color = Color.WHITE) -> void:
	if not destacar_mudanca_numeros or not is_instance_valid(no) or not (no is CanvasItem):
		return
	var ci: CanvasItem = no as CanvasItem
	var chave_id: int = ci.get_instance_id()

	if _tweens_brilho.has(chave_id):
		var tw_antigo: Variant = _tweens_brilho[chave_id]
		if tw_antigo is Tween and (tw_antigo as Tween).is_valid():
			(tw_antigo as Tween).kill()

	var cor_inicial: Color = cor_destaque if cor_destaque != Color.WHITE else cor_brilho_padrao
	ci.modulate = cor_inicial
	var tw: Tween = create_tween()
	tw.tween_property(ci, "modulate", Color.WHITE, duracao_brilho_numero).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tweens_brilho[chave_id] = tw


func _animar_brilho_campo_char(campo: String) -> void:
	if not destacar_mudanca_numeros:
		return

	if _tweens_campos_char.has(campo):
		var tw_antigo: Variant = _tweens_campos_char[campo]
		if tw_antigo is Tween and (tw_antigo as Tween).is_valid():
			(tw_antigo as Tween).kill()

	_intensidade_campos_char[campo] = 1.0
	var tw: Tween = create_tween()
	tw.tween_method(
		func(v: float) -> void:
			_intensidade_campos_char[campo] = v
	,
		1.0,
		0.0,
		duracao_brilho_numero
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tweens_campos_char[campo] = tw


func _cor_hex_com_brilho(cor_base: Color, cor_pico: Color, intensidade: float) -> String:
	var t: float = clampf(intensidade, 0.0, 1.0)
	var r: float = clampf(lerpf(cor_base.r, cor_pico.r, t), 0.0, 1.0)
	var g: float = clampf(lerpf(cor_base.g, cor_pico.g, t), 0.0, 1.0)
	var b: float = clampf(lerpf(cor_base.b, cor_pico.b, t), 0.0, 1.0)
	return "#" + Color(r, g, b, 1.0).to_html(false)


func _ler_propriedade_numerica(no: Node, candidatos: Array[String], padrao: float) -> float:
	if not is_instance_valid(no):
		return padrao
	for prop: String in candidatos:
		if prop in no:
			return float(no.get(prop))
	return padrao


func _ler_propriedade_texto(no: Node, candidatos: Array[String], padrao: String) -> String:
	if not is_instance_valid(no):
		return padrao
	for prop: String in candidatos:
		if prop in no:
			var val: Variant = no.get(prop)
			if val != null and str(val) != "":
				return str(val)
	return padrao


func _atualizar_barra(barra: Range, atual: float, maximo: float) -> void:
	if not is_instance_valid(barra):
		return
	barra.min_value = 0.0
	var max_seguro: float = maxf(1.0, maximo)
	barra.max_value = max_seguro
	barra.value = clampf(atual, 0.0, max_seguro)


func _montar_textos_aba_character(
	nome_p: String,
	classe_p: String,
	nivel_p: int,
	hp_atual: int,
	hp_max: int,
	mana_atual: int,
	mana_max: int,
	xp_atual: int,
	xp_prox: int,
	ouro_total: int,
	conquistas_str: String,
	capacidade_str: String,
	mov_speed_str: String,
	hunger_str: String,
	str_val: int,
	agi_val: int,
	int_val: int
) -> void:
	var pct_restante: int = 100
	if xp_prox > 0:
		var progresso: float = clampf(float(xp_atual) / float(xp_prox), 0.0, 1.0)
		pct_restante = int(round((1.0 - progresso) * 100.0))

	var tem_historico: bool = _ultimos_valores_char.has("hp_atual")
	var hp_anterior: int = int(_ultimos_valores_char.get("hp_atual", hp_atual))
	var mana_anterior: int = int(_ultimos_valores_char.get("mana_atual", mana_atual))
	var xp_anterior: int = int(_ultimos_valores_char.get("xp_atual", xp_atual))
	var nivel_anterior: int = int(_ultimos_valores_char.get("nivel_p", nivel_p))
	var ouro_anterior: int = int(_ultimos_valores_char.get("ouro_total", ouro_total))

	var mudou_hp: bool = tem_historico and (hp_atual != hp_anterior)
	var mudou_mana: bool = tem_historico and (mana_atual != mana_anterior)
	var mudou_xp: bool = tem_historico and (xp_atual != xp_anterior)
	var mudou_nivel: bool = tem_historico and (nivel_p != nivel_anterior)
	var mudou_ouro: bool = tem_historico and (ouro_total != ouro_anterior)

	_ultimos_valores_char["hp_atual"] = hp_atual
	_ultimos_valores_char["mana_atual"] = mana_atual
	_ultimos_valores_char["xp_atual"] = xp_atual
	_ultimos_valores_char["nivel_p"] = nivel_p
	_ultimos_valores_char["ouro_total"] = ouro_total

	var popup_visivel: bool = is_instance_valid(_character_popup) and _character_popup.visible
	if popup_visivel:
		if mudou_hp:
			_animar_brilho_campo_char("hp")
		if mudou_mana:
			_animar_brilho_campo_char("mana")
		if mudou_xp:
			_animar_brilho_campo_char("xp")
		if mudou_nivel:
			_animar_brilho_campo_char("nivel")
		if mudou_ouro:
			_animar_brilho_campo_char("ouro")

	var cor_hp_base: Color = Color("#ff6b6b")
	var cor_hp_pico: Color = Color("#fff0f0")
	if hp_atual < hp_anterior:
		cor_hp_base = Color("#ff3b3b")
		cor_hp_pico = Color("#ffffff")
	elif hp_atual > hp_anterior:
		cor_hp_base = Color("#5cff8d")
		cor_hp_pico = Color("#eafff0")

	var cor_mana_base: Color = Color("#6bb8ff")
	var cor_mana_pico: Color = Color("#e6f4ff")

	var cor_xp_base: Color = Color("#b8c4d4")
	var cor_xp_pico: Color = Color("#fff699")

	var cor_nivel_base: Color = Color("#ffd84d")
	var cor_nivel_pico: Color = Color("#ffffff")

	var cor_ouro_base: Color = Color("#ffd24c")
	var cor_ouro_pico: Color = Color("#fff7b2")

	var cor_hp_bb: String = _cor_hex_com_brilho(cor_hp_base, cor_hp_pico, float(_intensidade_campos_char.get("hp", 0.0)))
	var cor_mana_bb: String = _cor_hex_com_brilho(cor_mana_base, cor_mana_pico, float(_intensidade_campos_char.get("mana", 0.0)))
	var cor_xp_bb: String = _cor_hex_com_brilho(cor_xp_base, cor_xp_pico, float(_intensidade_campos_char.get("xp", 0.0)))
	var cor_nivel_bb: String = _cor_hex_com_brilho(cor_nivel_base, cor_nivel_pico, float(_intensidade_campos_char.get("nivel", 0.0)))
	var cor_ouro_bb: String = _cor_hex_com_brilho(cor_ouro_base, cor_ouro_pico, float(_intensidade_campos_char.get("ouro", 0.0)))

	var hp_valores_bb: String = str(hp_atual) + "/" + str(hp_max)
	if float(_intensidade_campos_char.get("hp", 0.0)) > 0.05:
		hp_valores_bb = "[b]" + hp_valores_bb + "[/b]"

	var id_puro: String = (
		nome_p + " | " + classe_p + "\n"
		+ "Lvl " + str(nivel_p) + ". XP: " + str(xp_atual) + "/" + str(xp_prox) + " (" + str(pct_restante) + "% to lvl " + str(nivel_p + 1) + ")\n"
		+ "Health: " + str(hp_atual) + "/" + str(hp_max) + "\n"
		+ "Mana: " + str(mana_atual) + "/" + str(mana_max) + "\n"
		+ "Ouro: " + str(ouro_total) + "g\n"
		+ "Conquistas: " + conquistas_str + "\n"
		+ "Capacidade: " + capacidade_str + "\n"
		+ "Movement Speed: " + mov_speed_str + "\n"
		+ "Hunger: " + hunger_str
	)

	var id_bb: String = (
		"[color=#d8dde6][b]" + nome_p + "[/b][/color] | " + classe_p + "\n"
		+ "Lvl [color=" + cor_nivel_bb + "]" + str(nivel_p) + "[/color]. XP: " + str(xp_atual) + "/" + str(xp_prox) + " [color=" + cor_xp_bb + "](" + str(pct_restante) + "% to lvl " + str(nivel_p + 1) + ")[/color]\n"
		+ "Health: [color=" + cor_hp_bb + "]" + hp_valores_bb + "[/color]\n"
		+ "Mana: [color=" + cor_mana_bb + "]" + str(mana_atual) + "/" + str(mana_max) + "[/color]\n"
		+ "Ouro: [color=" + cor_ouro_bb + "]" + str(ouro_total) + "[/color]g\n"
		+ "Conquistas: " + conquistas_str + "\n"
		+ "Capacidade: " + capacidade_str + "\n"
		+ "Movement Speed: " + mov_speed_str + "\n"
		+ "Hunger: " + hunger_str
	)
	_definir_texto_flexivel(_lbl_char_identidade, id_bb, id_puro)

	var snap_atributos: String = "%d|%d|%d" % [str_val, agi_val, int_val]
	var mudou_atributos: bool = _ultimos_valores_char.get("atributos", "") != snap_atributos
	_ultimos_valores_char["atributos"] = snap_atributos

	var atr_puro: String = "FOR: " + str(str_val) + " | AGI: " + str(agi_val) + " | INT: " + str(int_val)
	var atr_bb: String = (
		"FOR [color=#ff4d4d][b]" + str(str_val) + "[/b][/color] | "
		+ "AGI [color=#4dff79][b]" + str(agi_val) + "[/b][/color] | "
		+ "INT [color=#4da6ff][b]" + str(int_val) + "[/b][/color]"
	)
	_definir_texto_flexivel(_lbl_char_atributos, atr_bb, atr_puro)
	if mudou_atributos and popup_visivel:
		_pulsar_brilho_no(_lbl_char_atributos, cor_brilho_padrao)

	var partes_cond_bb: Array[String] = []
	var partes_cond_puro: Array[String] = []
	for chave: String in _condicoes_restantes.keys():
		var entry: Dictionary = _condicoes_restantes[chave]
		var rotulo: String = _obter_rotulo_condicao(chave)
		var cor_hex: String = _obter_cor_condicao(chave)
		var segs: float = maxf(0.0, float(entry.get("restante", 0.0)))
		var seg_fmt: String = str(snappedf(segs, 0.1)) + "s"
		partes_cond_bb.append("[color=" + cor_hex + "][b]" + rotulo + "[/b] (" + seg_fmt + ")[/color]")
		partes_cond_puro.append(rotulo + " (" + seg_fmt + ")")

	var cond_bb: String = "CondiÃ§Ãµes: " + (", ".join(partes_cond_bb) if not partes_cond_bb.is_empty() else "[color=#9aa5b4]Nenhuma condiÃ§Ã£o ativa[/color]")
	var cond_puro: String = "CondiÃ§Ãµes: " + (", ".join(partes_cond_puro) if not partes_cond_puro.is_empty() else "Nenhuma condiÃ§Ã£o ativa")
	_definir_texto_flexivel(_lbl_char_condicoes, cond_bb, cond_puro)

	var taxas_puro: String = (
		"Healing rate: 1.0/s\n"
		+ "Life Leech (Vital Drain): 0% | Mana Leech (Arcane Siphon): 0%\n"
		+ "Critical chance: 5% | Critical damage: 150%\n"
		+ "Total Defence: 0 | Armor Defense: 0 | Damage reduction: 0%\n"
		+ "Evasion / Dodge: 0% | Elemental Res: 0%"
	)
	var taxas_bb: String = (
		"[color=#d8dde6]Healing rate:[/color] [color=#7ef29d]1.0/s[/color]\n"
		+ "[color=#ff8585]Life Leech (Vital Drain): 0%[/color] | [color=#75b8ff]Mana Leech (Arcane Siphon): 0%[/color]\n"
		+ "[color=#ffd84d]Critical chance: 5%[/color] | [color=#ff9e44]Critical damage: 150%[/color]\n"
		+ "Total Defence: 0 | Armor Defense: 0 | Damage reduction: 0%\n"
		+ "[color=#b8c4d4]Evasion / Dodge: 0% | Elemental Res: 0%[/color]"
	)
	_definir_texto_flexivel(_lbl_char_taxas, taxas_bb, taxas_puro)


func _atualizar_dados_character_menu() -> void:
	var scroll_salvo: int = _scroll_character.scroll_vertical if is_instance_valid(_scroll_character) else 0

	var player: Node = get_tree().get_first_node_in_group("player")
	var nome_p: String = "Cadett"
	var classe_p: String = "SpaceCadet"
	var nivel_p: int = 1
	var hp_atual: int = 100
	var hp_max: int = 100
	var mana_atual: int = 100
	var mana_max: int = 100
	var xp_atual: int = 0
	var xp_prox: int = 100
	var ouro_total: int = 0
	var conquistas_str: String = "0 (Iniciante)"
	var capacidade_str: String = "0.0 / 120.0 cap"
	var mov_speed_str: String = "120"
	var hunger_str: String = "Saciado (100%)"
	var str_val: int = 10
	var agi_val: int = 10
	var int_val: int = 10

	if is_instance_valid(player):
		nome_p = _ler_propriedade_texto(player, ["nome_personagem", "character_name"], str(player.name) if player.name != "" else "Cadett")
		classe_p = _ler_propriedade_texto(player, ["classe", "vocacao", "character_class"], "SpaceCadet")
		nivel_p = int(_ler_propriedade_numerica(player, ["nivel", "level", "lv"], 1.0))

		hp_atual = int(_ler_propriedade_numerica(player, ["vida_atual", "hp_atual", "hp", "health"], 100.0))
		hp_max = int(_ler_propriedade_numerica(player, ["vida_maxima", "hp_max", "max_hp", "max_health"], 100.0))

		mana_atual = int(_ler_propriedade_numerica(player, ["mana_atual", "mp_atual", "mp", "mana"], 100.0))
		mana_max = int(_ler_propriedade_numerica(player, ["mana_maxima", "mp_max", "max_mp", "max_mana"], 100.0))

		xp_atual = int(_ler_propriedade_numerica(player, ["xp_atual", "xp", "experiencia", "exp"], 0.0))
		xp_prox = int(_ler_propriedade_numerica(player, ["xp_proximo", "proximo_xp", "xp_max", "max_xp", "exp_next"], 100.0))

		ouro_total = int(_ler_propriedade_numerica(player, ["ouro", "gold", "moedas"], 0.0))

		var cap_max: float = _ler_propriedade_numerica(player, ["capacidade_maxima", "max_capacity", "cap_max"], 120.0)
		var cap_atual: float = _ler_propriedade_numerica(player, ["capacidade_atual", "peso_atual", "current_capacity"], 0.0)
		var cap_livre: float = maxf(0.0, cap_max - cap_atual)
		capacidade_str = str(snappedf(cap_livre, 0.1)) + " / " + str(snappedf(cap_max, 0.1)) + " cap"
		set_capacity_ratio(cap_atual / cap_max if cap_max > 0.0 else 0.0)

		var vel_mov: float = _ler_propriedade_numerica(player, ["velocidade_de_movimento", "velocidade_movimento", "velocidade_base", "move_speed", "speed"], 120.0)
		mov_speed_str = str(int(round(vel_mov)))

		var fome_val: float = _ler_propriedade_numerica(player, ["fome", "hunger"], 100.0)
		hunger_str = str(int(round(fome_val))) + "%"

		str_val = int(_ler_propriedade_numerica(player, ["forca", "str", "strength"], 10.0))
		agi_val = int(_ler_propriedade_numerica(player, ["agilidade", "agi", "dexterity"], 10.0))
		int_val = int(_ler_propriedade_numerica(player, ["inteligencia", "int", "intelligence"], 10.0))

	if is_instance_valid(_character_level_lbl):
		_character_level_lbl.text = "Lv." + str(nivel_p)

	_atualizar_barra(_health_bar, float(hp_atual), float(hp_max))
	_atualizar_barra(_mana_bar, float(mana_atual), float(mana_max))
	_atualizar_barra(_experience_bar, float(xp_atual), float(xp_prox))
	_atualizar_barra(_south_health_fill, float(hp_atual), float(hp_max))
	_atualizar_barra(_south_mana_fill, float(mana_atual), float(mana_max))

	_atualizar_bandeja_status()

	if not is_instance_valid(_character_popup) or not _character_popup.visible:
		return

	_montar_textos_aba_character(
		nome_p,
		classe_p,
		nivel_p,
		hp_atual,
		hp_max,
		mana_atual,
		mana_max,
		xp_atual,
		xp_prox,
		ouro_total,
		conquistas_str,
		capacidade_str,
		mov_speed_str,
		hunger_str,
		str_val,
		agi_val,
		int_val
	)

	_definir_texto_flexivel(
		_lbl_questlog_placeholder,
		"Ainda nÃ£o surgiram missÃµes pra vocÃª",
		"Ainda nÃ£o surgiram missÃµes pra vocÃª"
	)
	_definir_texto_flexivel(
		_lbl_social_placeholder,
		"Voce ainda nÃ£o tem amigos",
		"Voce ainda nÃ£o tem amigos"
	)

	if is_instance_valid(_scroll_character) and scroll_salvo > 0:
		call_deferred("_restaurar_scroll_vertical", scroll_salvo)


func _restaurar_scroll_vertical(valor: int) -> void:
	if is_instance_valid(_scroll_character):
		_scroll_character.scroll_vertical = valor


func _atualizar_bandeja_status() -> void:
	if not is_instance_valid(_status_tray):
		return

	var chaves_ativas: Array = _condicoes_restantes.keys()
	var limite: int = mini(chaves_ativas.size(), status_tray_max_icones)
	var entradas: Array[Dictionary] = []
	for i: int in range(limite):
		var chave: String = str(chaves_ativas[i])
		var entry: Dictionary = _condicoes_restantes[chave]
		var rotulo: String = _obter_rotulo_condicao(chave)
		var cor_hex: String = _obter_cor_condicao(chave)
		var segs: float = maxf(0.0, float(entry.get("restante", 0.0)))
		var dica: String = rotulo + " (" + str(snappedf(segs, 0.1)) + "s)"
		var tex_icone: Texture2D = _texturas_status.get(chave, null) as Texture2D
		entradas.append({
			"rotulo": rotulo,
			"cor": Color.from_string(cor_hex, Color.WHITE),
			"dica": dica,
			"icone": tex_icone
		})

	var filhos: Array[Node] = []
	for filho: Node in _status_tray.get_children():
		if is_instance_valid(filho) and not filho.is_queued_for_deletion():
			filhos.append(filho)
	var recriar: bool = filhos.size() != entradas.size()
	if not recriar:
		for i: int in range(entradas.size()):
			var deve_ser_icone: bool = entradas[i]["icone"] != null
			if deve_ser_icone != (filhos[i] is TextureRect):
				recriar = true
				break

	if recriar:
		for filho: Node in filhos:
			if is_instance_valid(filho):
				filho.queue_free()

		for entrada: Dictionary in entradas:
			var tex_icone: Texture2D = entrada["icone"] as Texture2D
			if tex_icone != null:
				var rect: TextureRect = TextureRect.new()
				rect.texture = tex_icone
				rect.custom_minimum_size = tamanho_icone_status_px
				rect.size = tamanho_icone_status_px
				rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				rect.modulate = entrada["cor"]
				rect.tooltip_text = entrada["dica"]
				rect.mouse_filter = Control.MOUSE_FILTER_PASS
				_status_tray.add_child(rect)
			else:
				var lbl_tag: Label = Label.new()
				lbl_tag.text = "[" + str(entrada["rotulo"]).left(3).to_upper() + "]"
				lbl_tag.tooltip_text = entrada["dica"]
				lbl_tag.add_theme_color_override("font_color", entrada["cor"])
				lbl_tag.mouse_filter = Control.MOUSE_FILTER_PASS
				_status_tray.add_child(lbl_tag)
		return

	for i: int in range(entradas.size()):
		var entrada: Dictionary = entradas[i]
		if filhos[i] is TextureRect:
			var rect: TextureRect = filhos[i] as TextureRect
			rect.texture = entrada["icone"] as Texture2D
			rect.modulate = entrada["cor"]
			rect.tooltip_text = entrada["dica"]
		else:
			var lbl_tag: Label = filhos[i] as Label
			lbl_tag.text = "[" + str(entrada["rotulo"]).left(3).to_upper() + "]"
			lbl_tag.tooltip_text = entrada["dica"]
			lbl_tag.add_theme_color_override("font_color", entrada["cor"])


func definir_condicoes_status(nova_lista: Array[String], duracao_padrao: float = 5.0) -> void:
	_condicoes_restantes.clear()
	for cond_nome: String in nova_lista:
		var chave: String = cond_nome.strip_edges().to_lower()
		if not chave.is_empty():
			_condicoes_restantes[chave] = {
				"chave": chave,
				"restante": maxf(0.5, duracao_padrao)
			}
	_atualizar_bandeja_status()
	_atualizar_dados_character_menu()


func _on_btn_main_menu_pressed() -> void:
	registrar_log("[color=#9ad0ff]Main Menu:[/color] esqueleto futuro acionado.")
	solicitar_menu_principal.emit()


func _on_btn_opcoes_pressed() -> void:
	registrar_log("[color=#9ad0ff]OpÃ§Ãµes:[/color] esqueleto futuro acionado.")
	solicitar_opcoes.emit()


func alternar_modo_battle() -> void:
	var proximo: ModoBattle = ModoBattle.FULL if _modo_battle == ModoBattle.MINI else ModoBattle.MINI
	_aplicar_modo_battle(proximo)


func _aplicar_modo_battle(novo_modo: ModoBattle) -> void:
	_modo_battle = novo_modo
	var eh_full: bool = (_modo_battle == ModoBattle.FULL)
	var tamanho_alvo: Vector2 = tamanho_battle_full if eh_full else _tamanho_battle_mini_editor

	if is_instance_valid(_modulo_battle) and tamanho_alvo != Vector2.ZERO:
		_modulo_battle.custom_minimum_size = tamanho_alvo
		_modulo_battle.size = tamanho_alvo

	if is_instance_valid(_painel_battle):
		if tamanho_alvo != Vector2.ZERO:
			_painel_battle.custom_minimum_size = tamanho_alvo
			_painel_battle.size = tamanho_alvo

		var style_atual: StyleBox = _painel_battle.get_theme_stylebox("panel")
		if style_atual is StyleBoxTexture:
			var tex_nova: Texture2D = textura_painel_full if eh_full else textura_painel_mini
			if tex_nova != null:
				var sb_copia: StyleBoxTexture = style_atual.duplicate() as StyleBoxTexture
				sb_copia.texture = tex_nova
				_painel_battle.add_theme_stylebox_override("panel", sb_copia)

	if is_instance_valid(_painel_detalhes_battle):
		_painel_detalhes_battle.visible = eh_full

	modo_battle_alterado.emit(eh_full)


func _ciclar_postura_player() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or not ("postura_atual" in player):
		return

	var atual: int = int(player.get("postura_atual"))
	var proxima: int = (atual + 1) % 3
	if player.has_method("definir_postura"):
		player.call("definir_postura", proxima)
	else:
		player.set("postura_atual", proxima)
	postura_combate_alterada.emit(proxima)
	_atualizar_visual_postura(proxima)


func _atualizar_visual_postura(valor_postura: int) -> void:
	if is_instance_valid(_btn_postura_battle):
		match valor_postura:
			0:
				_btn_postura_battle.text = "PERSEGUIR"
				if icone_postura_perseguir != null:
					_btn_postura_battle.icon = icone_postura_perseguir
			1:
				_btn_postura_battle.text = "POSIÃ‡ÃƒO"
				if icone_postura_posicao != null:
					_btn_postura_battle.icon = icone_postura_posicao
			2:
				_btn_postura_battle.text = "DISTÃ‚NCIA"
				if icone_postura_distancia != null:
					_btn_postura_battle.icon = icone_postura_distancia
	if is_instance_valid(_btn_postura_cluster) and _texturas_postura_cluster.has(valor_postura):
		var textura: Texture2D = _texturas_postura_cluster[valor_postura] as Texture2D
		_btn_postura_cluster.texture_normal = textura
		_btn_postura_cluster.texture_pressed = textura


func _lootear_alvo_selecionado() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or not player.has_method("enfileirar_acao"):
		return
	if is_instance_valid(_alvo_selecionado) and not _alvo_selecionado.is_queued_for_deletion() and _alvo_selecionado.is_inside_tree() and _alvo_selecionado.is_in_group("lootavel"):
		player.enfileirar_acao("lootear", _alvo_selecionado)


func _atualizar_cardapio_alvos() -> void:
	if not is_instance_valid(_lista_alvos_battle):
		return

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and ("postura_atual" in player):
		_atualizar_visual_postura(int(player.get("postura_atual")))

	var candidatos: Array[Node2D] = []
	for inimigo: Node in get_tree().get_nodes_in_group("inimigos"):
		if is_instance_valid(inimigo) and inimigo is Node2D and not inimigo.is_queued_for_deletion() and inimigo.is_inside_tree():
			if not is_instance_valid(player) or player.global_position.distance_to(inimigo.global_position) <= raio_lista_batalha:
				candidatos.append(inimigo)

	for corpo: Node in get_tree().get_nodes_in_group("lootavel"):
		if is_instance_valid(corpo) and corpo is Node2D and not corpo.is_queued_for_deletion() and corpo.is_inside_tree() and not candidatos.has(corpo):
			if not is_instance_valid(player) or player.global_position.distance_to(corpo.global_position) <= raio_lista_batalha:
				candidatos.append(corpo)

	var filhos: Array[Node] = _lista_alvos_battle.get_children()
	var indice_botao: int = 0
	for alvo: Node2D in candidatos:
		if not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or not alvo.is_inside_tree():
			continue
		var eh_lootavel: bool = alvo.is_in_group("lootavel")
		var nome_ent: String = str(alvo.get("nome_criatura")) if ("nome_criatura" in alvo) else str(alvo.name)
		var info_str: String = ""
		if eh_lootavel:
			info_str = " [LOOT]"
		elif ("vida_atual" in alvo) and ("vida_maxima" in alvo):
			info_str = " (" + str(alvo.get("vida_atual")) + "/" + str(alvo.get("vida_maxima")) + ")"

		var btn: Button
		if indice_botao < filhos.size() and is_instance_valid(filhos[indice_botao]) and filhos[indice_botao] is Button and not filhos[indice_botao].is_queued_for_deletion():
			btn = filhos[indice_botao] as Button
		else:
			btn = Button.new()
			btn.mouse_filter = Control.MOUSE_FILTER_STOP
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			btn.focus_mode = Control.FOCUS_NONE
			btn.pressed.connect(_on_battle_target_button_pressed.bind(btn))
			_lista_alvos_battle.add_child(btn)
		btn.text = nome_ent + info_str
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.visible = true
		btn.set_meta("alvo", alvo)

		var icone_alvo: Texture2D = icone_alvo_loot if eh_lootavel else icone_alvo_inimigo
		btn.icon = icone_alvo
		btn.expand_icon = icone_alvo != null

		indice_botao += 1

	for indice: int in range(indice_botao, _lista_alvos_battle.get_child_count()):
		var btn_oculto: Button = _lista_alvos_battle.get_child(indice) as Button
		if is_instance_valid(btn_oculto):
			btn_oculto.set_meta("alvo", null)
			btn_oculto.visible = false


func _on_battle_target_button_pressed(button: Button) -> void:
	if not is_instance_valid(button) or button.is_queued_for_deletion() or not button.is_inside_tree():
		return
	var alvo: Variant = button.get_meta("alvo", null)
	if not is_instance_valid(alvo) or not (alvo is Node2D) or alvo.is_queued_for_deletion() or not alvo.is_inside_tree():
		push_warning("Ação de alvo cancelada: referência de combate não está mais ativa.")
		return
	_selecionar_e_agir_no_alvo(alvo as Node2D)


func _selecionar_e_agir_no_alvo(alvo: Node2D) -> void:
	if not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or not alvo.is_inside_tree():
		return
	_alvo_selecionado = alvo
	_atualizar_detalhes_alvo()

	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or not player.has_method("enfileirar_acao"):
		return

	if alvo.is_in_group("lootavel"):
		player.enfileirar_acao("lootear", alvo)
	elif is_instance_valid(alvo) and alvo.is_in_group("inimigos"):
		player.enfileirar_acao("atacar", alvo)


func _atualizar_detalhes_alvo() -> void:
	if not is_instance_valid(_painel_detalhes_battle) or not _painel_detalhes_battle.visible:
		return

	if not is_instance_valid(_alvo_selecionado) or _alvo_selecionado.is_queued_for_deletion() or not _alvo_selecionado.is_inside_tree():
		_alvo_selecionado = null
		if is_instance_valid(_lbl_detalhe_nome):
			_lbl_detalhe_nome.text = "Alvo: nenhum"
		if is_instance_valid(_lbl_detalhe_status):
			_lbl_detalhe_status.text = "Estado: -"
		if is_instance_valid(_lbl_detalhe_loot):
			_lbl_detalhe_loot.text = "Loot: -"
		return

	var nome_ent: String = str(_alvo_selecionado.get("nome_criatura")) if ("nome_criatura" in _alvo_selecionado) else str(_alvo_selecionado.name)
	if is_instance_valid(_lbl_detalhe_nome):
		_lbl_detalhe_nome.text = "Alvo: " + nome_ent

	if _alvo_selecionado.is_in_group("lootavel"):
		if is_instance_valid(_lbl_detalhe_status):
			_lbl_detalhe_status.text = "Estado: Dead Creature (Loot)"
		if is_instance_valid(_lbl_detalhe_loot):
			var itens: Array[String] = _alvo_selecionado.obter_itens_loot() if _alvo_selecionado.has_method("obter_itens_loot") else []
			_lbl_detalhe_loot.text = "Loot: " + (", ".join(itens) if not itens.is_empty() else "Vazio")
	elif _alvo_selecionado.is_in_group("inimigos"):
		var hp_atual: Variant = _alvo_selecionado.get("vida_atual") if ("vida_atual" in _alvo_selecionado) else "?"
		var hp_max: Variant = _alvo_selecionado.get("vida_maxima") if ("vida_maxima" in _alvo_selecionado) else "?"
		if is_instance_valid(_lbl_detalhe_status):
			_lbl_detalhe_status.text = "Estado: Ativo | HP " + str(hp_atual) + "/" + str(hp_max)
		if is_instance_valid(_lbl_detalhe_loot):
			_lbl_detalhe_loot.text = "Loot: disponÃ­vel apÃ³s abate"
	else:
		if is_instance_valid(_lbl_detalhe_status):
			_lbl_detalhe_status.text = "Estado: Inativo"
		if is_instance_valid(_lbl_detalhe_loot):
			_lbl_detalhe_loot.text = "Loot: -"


func _conectar_sinais_mundo() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player):
		return
	_player_conectado = player
	_popular_menu_habilidades()
	if "vida_atual" in player and "vida_maxima" in player and is_instance_valid(_south_health_fill):
		_south_health_fill.value = 100.0 * float(player.get("vida_atual")) / maxf(1.0, float(player.get("vida_maxima")))
	if "mana_atual" in player and "mana_maxima" in player and is_instance_valid(_south_mana_fill):
		_south_mana_fill.value = 100.0 * float(player.get("mana_atual")) / maxf(1.0, float(player.get("mana_maxima")))
	var inventario: Node = player.get_node_or_null("InventarioJogador")
	if is_instance_valid(inventario):
		var inventory_callback: Callable = Callable(self, "_on_south_inventory_altered")
		if inventario.has_signal("inventario_alterado") and not inventario.is_connected("inventario_alterado", inventory_callback):
			inventario.connect("inventario_alterado", inventory_callback)
	_atualizar_south_inventory()
	var relogio: Node = player.get_node_or_null("RelogioAcoes")
	if is_instance_valid(relogio):
		var clock_callback: Callable = Callable(self, "_on_south_action_state_changed")
		if relogio.has_signal("action_state_changed") and not relogio.is_connected("action_state_changed", clock_callback):
			relogio.connect("action_state_changed", clock_callback)
		var combat_state_callback: Callable = Callable(self, "_on_combat_action_state_changed")
		if relogio.has_signal("action_state_changed") and not relogio.is_connected("action_state_changed", combat_state_callback):
			relogio.connect("action_state_changed", combat_state_callback)
		var callback: Callable = Callable(relogio, "enfileirar_acao_item")
		if callback.is_valid() and not south_item_action_requested.is_connected(callback):
			south_item_action_requested.connect(callback)
	if player.has_signal("acao_lootear_concluida"):
		if not player.acao_lootear_concluida.is_connected(_on_acao_lootear_concluida):
			player.acao_lootear_concluida.connect(_on_acao_lootear_concluida)
	if player.has_signal("status_alterado"):
		if not player.status_alterado.is_connected(_on_player_status_alterado):
			player.status_alterado.connect(_on_player_status_alterado)
	if player.has_signal("postura_alterada"):
		if not player.postura_alterada.is_connected(_on_player_postura_alterada):
			player.postura_alterada.connect(_on_player_postura_alterada)
	if player.has_signal("dano_causado"):
		if not player.dano_causado.is_connected(_on_player_dano_causado):
			player.dano_causado.connect(_on_player_dano_causado)
	if player.has_signal("dano_recebido"):
		if not player.dano_recebido.is_connected(_on_player_dano_recebido):
			player.dano_recebido.connect(_on_player_dano_recebido)
	if player.has_signal("cura_realizada"):
		if not player.cura_realizada.is_connected(_on_player_cura_realizada):
			player.cura_realizada.connect(_on_player_cura_realizada)


func _popular_menu_habilidades() -> void:
	if not is_instance_valid(_player_conectado):
		return
	if not _player_conectado.has_method("obter_habilidades_combate_disponiveis"):
		push_warning("Menu de Skills: o jogador não expõe o catálogo de habilidades.")
		return

	var catalogo: Variant = _player_conectado.call("obter_habilidades_combate_disponiveis")
	if not (catalogo is Array):
		push_warning("Menu de Skills: o catálogo retornado não é uma lista.")
		return
	_habilidades_combate_disponiveis.clear()
	for habilidade: Variant in catalogo:
		if habilidade is Dictionary:
			_habilidades_combate_disponiveis.append(habilidade)

	var opcoes_slots: Array = [
		[_skill_slot_option_1, &"slot_1", 1],
		[_skill_slot_option_2, &"slot_2", 2],
		[_skill_slot_option_3, &"slot_3", 3],
	]
	for dados_slot: Array in opcoes_slots:
		var option: OptionButton = dados_slot[0] as OptionButton
		var slot_id: StringName = dados_slot[1]
		var numero_slot: int = int(dados_slot[2])
		if not is_instance_valid(option):
			continue

		option.clear()
		option.add_item("Slot %d - Vazio" % numero_slot)
		option.set_item_metadata(0, &"")
		for habilidade: Dictionary in _habilidades_combate_disponiveis:
			var ability_id := StringName(habilidade.get("id", ""))
			var habilidade_nome: String = str(habilidade.get("nome", ability_id))
			option.add_item("Slot %d - %s" % [numero_slot, habilidade_nome])
			var indice: int = option.get_item_count() - 1
			option.set_item_metadata(indice, ability_id)
			var icone: Texture2D = habilidade.get("icone") as Texture2D
			if icone != null:
				option.set_item_icon(indice, icone)

		var habilidade_atribuida: StringName = &""
		if _player_conectado.has_method("obter_habilidade_slot"):
			habilidade_atribuida = StringName(_player_conectado.call("obter_habilidade_slot", slot_id))
		option.select(_indice_habilidade_option(option, habilidade_atribuida))
		if is_instance_valid(_combat_cluster):
			_combat_cluster.call("set_slot_ability", slot_id, _definicao_habilidade_por_id(habilidade_atribuida))


func _indice_habilidade_option(option: OptionButton, ability_id: StringName) -> int:
	for index: int in range(option.get_item_count()):
		if StringName(option.get_item_metadata(index)) == ability_id:
			return index
	return 0


func _definicao_habilidade_por_id(ability_id: StringName) -> Dictionary:
	if ability_id.is_empty():
		return {}
	for habilidade: Dictionary in _habilidades_combate_disponiveis:
		if StringName(habilidade.get("id", "")) == ability_id:
			return habilidade
	return {}


func _on_skill_slot_option_selected(index: int, slot_id: StringName) -> void:
	if not is_instance_valid(_player_conectado):
		return
	var option: OptionButton = _option_habilidade_para_slot(slot_id)
	if not is_instance_valid(option) or index < 0 or index >= option.get_item_count():
		return
	var ability_id := StringName(option.get_item_metadata(index))
	if not _player_conectado.has_method("atribuir_habilidade_slot"):
		push_warning("Menu de Skills: o jogador não permite atribuir habilidades aos atalhos.")
		return
	if not bool(_player_conectado.call("atribuir_habilidade_slot", slot_id, ability_id)):
		push_warning("Menu de Skills: não foi possível atribuir a habilidade selecionada.")
		return
	if is_instance_valid(_combat_cluster):
		_combat_cluster.call("set_slot_ability", slot_id, _definicao_habilidade_por_id(ability_id))


func _option_habilidade_para_slot(slot_id: StringName) -> OptionButton:
	match slot_id:
		&"slot_1":
			return _skill_slot_option_1
		&"slot_2":
			return _skill_slot_option_2
		&"slot_3":
			return _skill_slot_option_3
	return null


func _on_combat_slot_assignment_requested(slot_id: StringName) -> void:
	if not is_instance_valid(_option_habilidade_para_slot(slot_id)):
		push_warning("CombatCluster: slot desconhecido: %s" % slot_id)
		return
	_definir_south_inventory_aberto(true)
	_selecionar_aba_south("skills")
	_option_habilidade_para_slot(slot_id).grab_focus()


func _on_combat_cluster_action_requested(action_id: StringName) -> void:
	if not is_instance_valid(_player_conectado):
		push_warning("CombatCluster: jogador não conectado à HUD.")
		return

	match action_id:
		&"ataque_basico":
			if _player_conectado.has_method("solicitar_ataque_basico"):
				_player_conectado.call("solicitar_ataque_basico")
			else:
				push_warning("CombatCluster: o jogador não implementa solicitar_ataque_basico().")
		_:
			if _player_conectado.has_method("solicitar_habilidade_combate"):
				_player_conectado.call("solicitar_habilidade_combate", action_id)
			else:
				push_warning("CombatCluster: o jogador não implementa solicitar_habilidade_combate().")


func _on_combat_action_state_changed(action_id: String, action_type: String, state: String, progress: float, message: String) -> void:
	if action_type != "combat" or not is_instance_valid(_combat_cluster):
		return
	_combat_cluster.call("apply_action_state", action_id, state, progress, message)


func _on_acao_lootear_concluida(itens_coletados: Array[String], cadaver: Node2D) -> void:
	if itens_coletados.is_empty() or not is_instance_valid(cadaver):
		return
	_agrupar_evento_log("loot", _nome_para_log(cadaver), "Você", 0, itens_coletados)


func registrar_log(mensagem: String, categoria: String = "") -> void:
	if categoria.is_empty():
		categoria = "sistema"
		var mensagem_lower: String = mensagem.to_lower()
		if mensagem_lower.contains("loot") or mensagem_lower.contains("lootear"):
			categoria = "loot"
		elif mensagem_lower.contains("dano") or mensagem_lower.contains("ataque") or mensagem_lower.contains("combate"):
			categoria = "combate"
	_adicionar_linha_log(mensagem, categoria, "")


func _adicionar_linha_log(mensagem: String, categoria: String, id_atualizavel: String) -> int:
	var id_entrada: int = _proximo_id_entrada_log
	_proximo_id_entrada_log += 1
	_linhas_log.append(mensagem)
	_categorias_log.append(categoria)
	_ids_linhas_log.append(id_atualizavel)
	_ids_entradas_log.append(id_entrada)
	var limite_historico: int = mini(MAX_LINHAS_LOG_HISTORICO, maxi(1, max_linhas_log))
	while _linhas_log.size() > limite_historico:
		_linhas_log.pop_front()
		_categorias_log.pop_front()
		_ids_linhas_log.pop_front()
		_ids_entradas_log.pop_front()
	_atualizar_log_filtrado(id_entrada, true)
	return id_entrada


func _sincronizar_overlay_log(nova_entrada_id: int = -1, animar_nova: bool = false) -> void:
	if not is_instance_valid(_texture_log):
		return
	_configurar_overlay_log()
	if not is_instance_valid(_overlay_log) or _overlay_log_labels.is_empty():
		return
	_overlay_log.visible = _estado_log == EstadoLog.COMPULSORIO

	var indices_filtrados: Array[int] = []
	for indice: int in _linhas_log.size():
		if _filtro_log == "todos" or _categorias_log[indice] == _filtro_log:
			indices_filtrados.append(indice)
	while indices_filtrados.size() > _overlay_log_labels.size():
		indices_filtrados.pop_front()

	var novos_ativos: Array[RichTextLabel] = []
	var novos_ids: Array[int] = []
	for indice_linha: int in indices_filtrados:
		var id_entrada: int = _ids_entradas_log[indice_linha]
		var label: RichTextLabel = null
		var indice_existente: int = _overlay_log_ids_ativos.find(id_entrada)
		if indice_existente >= 0 and indice_existente < _overlay_log_ativos.size():
			label = _overlay_log_ativos[indice_existente]
		if not is_instance_valid(label) or novos_ativos.has(label):
			for candidata: RichTextLabel in _overlay_log_labels:
				if not novos_ativos.has(candidata):
					label = candidata
					break
		if not is_instance_valid(label):
			continue
		label.text = _linhas_log[indice_linha]
		label.visible = true
		novos_ativos.append(label)
		novos_ids.append(id_entrada)

	for label_antiga: RichTextLabel in _overlay_log_ativos:
		if not novos_ativos.has(label_antiga):
			_parar_animacao_overlay_log(label_antiga)
			label_antiga.visible = false
			label_antiga.modulate.a = 0.0
	_overlay_log_ativos = novos_ativos
	_overlay_log_ids_ativos = novos_ids

	var ultima_linha_y: float = maxf(0.0, _overlay_log.size.y - ALTURA_LINHA_OVERLAY_LOG)
	for indice: int in _overlay_log_ativos.size():
		var label_atual: RichTextLabel = _overlay_log_ativos[indice]
		var idade_linhas: int = _overlay_log_ativos.size() - indice - 1
		var posicao_alvo: Vector2 = Vector2(0.0, roundf(ultima_linha_y - float(idade_linhas) * ALTURA_LINHA_OVERLAY_LOG))
		var alfa_alvo: float = 1.0
		if _overlay_log_ativos.size() > 1:
			alfa_alvo = 1.0 - float(idade_linhas) / float(_overlay_log_ativos.size() - 1)
		if animar_nova and _estado_log == EstadoLog.COMPULSORIO:
			if _overlay_log_ids_ativos[indice] == nova_entrada_id:
				label_atual.position = posicao_alvo + Vector2(0.0, ALTURA_LINHA_OVERLAY_LOG)
				label_atual.modulate.a = 0.0
			_animar_linha_overlay_log(label_atual, posicao_alvo, alfa_alvo)
		else:
			_parar_animacao_overlay_log(label_atual)
			label_atual.position = posicao_alvo
			label_atual.modulate.a = alfa_alvo


func _configurar_overlay_log() -> void:
	if not is_instance_valid(_texture_log):
		return
	if not is_instance_valid(_overlay_log):
		_overlay_log = Control.new()
		_overlay_log.name = "LogMessageOverlay"
		_overlay_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay_log.clip_contents = true
		_overlay_log.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_overlay_log.z_index = 100
		add_child(_overlay_log)
	_overlay_log.visible = _estado_log == EstadoLog.COMPULSORIO
	_overlay_log.position = _texture_log.get_global_transform().origin
	_overlay_log.size = _texture_log.size

	var quantidade_linhas: int = mini(
		mini(MAX_LINHAS_LOG_HISTORICO, maxi(1, max_linhas_log)),
		maxi(1, floori(_overlay_log.size.y / ALTURA_LINHA_OVERLAY_LOG))
	)
	while _overlay_log_labels.size() < quantidade_linhas:
		var label: RichTextLabel = RichTextLabel.new()
		label.name = "LogOverlayLine" + str(_overlay_log_labels.size() + 1)
		label.bbcode_enabled = true
		label.install_effect(EfeitoPulsoDano.new())
		label.fit_content = false
		label.clip_contents = true
		label.scroll_active = false
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		label.size = Vector2(_overlay_log.size.x, ALTURA_LINHA_OVERLAY_LOG)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 3)
		label.add_theme_constant_override("line_separation", -4)
		if is_instance_valid(_texture_log) and _texture_log.theme != null:
			label.theme = _texture_log.theme
		label.visible = false
		_overlay_log.add_child(label)
		_overlay_log_labels.append(label)
	for label: RichTextLabel in _overlay_log_labels:
		label.size.x = _overlay_log.size.x


func _animar_linha_overlay_log(label: RichTextLabel, posicao_alvo: Vector2, alfa_alvo: float) -> void:
	var id_label: int = label.get_instance_id()
	_parar_animacao_overlay_log(label)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(label, "position", posicao_alvo, DURACAO_ANIMACAO_OVERLAY_LOG).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", alfa_alvo, DURACAO_ANIMACAO_OVERLAY_LOG).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_overlay_log_tweens[id_label] = tween


func _parar_animacao_overlay_log(label: RichTextLabel) -> void:
	var id_label: int = label.get_instance_id()
	if not _overlay_log_tweens.has(id_label):
		return
	var tween: Tween = _overlay_log_tweens[id_label] as Tween
	if is_instance_valid(tween) and tween.is_valid():
		tween.kill()
	_overlay_log_tweens.erase(id_label)


func registrar_log_atualizavel(id: String, mensagem: String, categoria: String, finalizar: bool = false) -> int:
	for indice: int in _ids_linhas_log.size():
		if _ids_linhas_log[indice] == id:
			_linhas_log[indice] = mensagem
			_categorias_log[indice] = categoria
			if finalizar:
				_ids_linhas_log[indice] = ""
			_atualizar_log_filtrado()
			return _ids_entradas_log[indice]
	return _adicionar_linha_log(mensagem, categoria, id if not finalizar else "")


func atualizar_fila(fila: Array) -> void:
	for indice: int in _slots_fila.size():
		var slot: TextureRect = _slots_fila[indice]
		var acao: Dictionary = fila[indice] if indice < fila.size() and fila[indice] is Dictionary else {}
		var tipo: String = str(acao.get("tipo", ""))
		if indice == 0:
			slot.texture = _icone_acao(tipo) if not tipo.is_empty() else (asset_queue_main_empty if asset_queue_main_empty != null else _textura_cor(Color(0.42, 0.46, 0.54, 1.0), 16))
			slot.custom_minimum_size = Vector2(tamanho_slot_ativo)
			slot.size = Vector2(16.0, 16.0)
		else:
			slot.texture = _icone_pip(tipo) if not tipo.is_empty() else (asset_queue_pip_empty if asset_queue_pip_empty != null else _textura_cor(Color(0.42, 0.46, 0.54, 1.0), 4))
			slot.custom_minimum_size = Vector2(tamanho_slot_fila)
			slot.size = Vector2(4.0, 6.0)
		slot.modulate = Color.WHITE


func _configurar_painel_fila_log() -> void:
	if not is_instance_valid(_fila_acoes_menu):
		return
	_fila_acoes_menu.z_index = 10
	if is_instance_valid(_character_menu) and is_instance_valid(_character_bar):
		var altura_barra: float = _character_bar.size.y
		if altura_barra <= 0.0:
			altura_barra = _character_bar.custom_minimum_size.y
		_fila_acoes_menu.position = _character_menu.position + Vector2(0.0, altura_barra + 4.0)
		if is_instance_valid(_character_popup):
			_character_popup.position = Vector2(0.0, altura_barra + 4.0 + _altura_fila_compacta + 4.0)
	_fila_acoes_menu.visible = true
	_fila_acoes_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fila_acoes_menu.clip_contents = false
	_fila_acoes_menu.size = Vector2(LARGURA_MAXIMA_FILA, _altura_fila_compacta)
	var moldura_fila: NinePatchRect = _fila_acoes_menu.get_node("MolduraFilaLog") as NinePatchRect
	moldura_fila.size = Vector2(LARGURA_MAXIMA_FILA, _altura_fila_compacta)
	moldura_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura_fila.texture = asset_panel_queue_frame if asset_panel_queue_frame != null else textura_painel_mini
	moldura_fila.patch_margin_left = margens_moldura_fila.x
	moldura_fila.patch_margin_top = margens_moldura_fila.y
	moldura_fila.patch_margin_right = margens_moldura_fila.z
	moldura_fila.patch_margin_bottom = margens_moldura_fila.w
	moldura_fila.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var textura_fila_topo: ColorRect = _fila_acoes_menu.get_node("FilaTopo") as ColorRect
	textura_fila_topo.position = Vector2(2.0, 2.0)
	textura_fila_topo.size = Vector2(LARGURA_MAXIMA_FILA - 4.0, _altura_fila_compacta - 4.0)
	textura_fila_topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var moldura_historico: NinePatchRect = _moldura_historico
	moldura_historico.position.y = _altura_fila_compacta
	moldura_historico.size = Vector2(LARGURA_MAXIMA_FILA, _altura_fila_expandida - _altura_fila_compacta)
	moldura_historico.texture = asset_panel_log_inset if asset_panel_log_inset != null else asset_panel_queue_frame
	moldura_historico.patch_margin_left = 6
	moldura_historico.patch_margin_top = 6
	moldura_historico.patch_margin_right = 6
	moldura_historico.patch_margin_bottom = 6
	moldura_historico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	moldura_historico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura_historico.visible = false
	_texture_log.bbcode_enabled = true
	_texture_log.install_effect(EfeitoPulsoDano.new())
	_texture_log.fit_content = false
	_texture_log.scroll_following = false
	_texture_log.scroll_active = true
	_texture_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texture_log.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_texture_log.visible = false
	_texture_log.position = Vector2(8.0, _altura_fila_compacta + 4.0)
	_texture_log.size = Vector2(LARGURA_MAXIMA_FILA - 16.0, 94.0)
	if is_instance_valid(_character_menu_tab) and _character_menu_tab.theme != null:
		_texture_log.theme = _character_menu_tab.theme
	_texture_log.add_theme_color_override("font_outline_color", Color.BLACK)
	_texture_log.add_theme_constant_override("outline_size", 3)
	_texture_log.add_theme_constant_override("line_separation", -4)
	var fila_visual: Control = _fila_acoes_menu.get_node("FilaVisual") as Control
	fila_visual.size = Vector2(LARGURA_MAXIMA_FILA, _altura_fila_compacta)
	_btn_placeholders.clear()
	for indice: int in 2:
		var nome_no: String = "Placeholder" + str(indice + 1)
		var placeholder: TextureButton = fila_visual.get_node(nome_no) as TextureButton
		placeholder.mouse_filter = Control.MOUSE_FILTER_STOP
		placeholder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		placeholder.toggle_mode = false
		if placeholder.texture_normal == null:
			placeholder.texture_normal = asset_btn_placeholder_normal if asset_btn_placeholder_normal != null else _textura_placeholder_fallback()
		if placeholder.texture_pressed == null:
			placeholder.texture_pressed = asset_btn_placeholder_pressed if asset_btn_placeholder_pressed != null else placeholder.texture_normal
		if placeholder.tooltip_text.is_empty():
			placeholder.tooltip_text = "Expandir / esconder Log" if indice == 1 else "Ação reservada"
		if indice == 1:
			_btn_toggle_log = placeholder
			if not placeholder.pressed.is_connected(_on_toggle_log_pressionado):
				placeholder.pressed.connect(_on_toggle_log_pressionado)
		else:
			if not placeholder.pressed.is_connected(_on_placeholder_pressionado.bind(indice)):
				placeholder.pressed.connect(_on_placeholder_pressionado.bind(indice))
		_btn_placeholders.append(placeholder)
	_atualizar_visual_botao_log()
	_slots_fila.clear()
	for indice: int in 9:
		var nome_slot: String = "SlotAtivo" if indice == 0 else "Slot" + str(indice)
		var slot: TextureRect = fila_visual.get_node(nome_slot) as TextureRect
		slot.custom_minimum_size = Vector2(tamanho_slot_ativo if indice == 0 else tamanho_slot_fila)
		slot.size = Vector2(16.0, 16.0) if indice == 0 else Vector2(4.0, 6.0)
		slot.position = Vector2(18.0, 1.0) if indice == 0 else Vector2(35.0 + float(indice - 1) * 6.0, 6.0)
		slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.texture = asset_queue_main_empty if indice == 0 else asset_queue_pip_empty
		_slots_fila.append(slot)
	_btn_cancelar_fila.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_cancelar_fila.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_btn_cancelar_fila.z_as_relative = false
	_btn_cancelar_fila.z_index = 100
	var icone_cancelar: Texture2D = asset_btn_cancel_normal if asset_btn_cancel_normal != null else _textura_cancelar_fallback()
	if _btn_cancelar_fila.texture_normal == null:
		_btn_cancelar_fila.texture_normal = icone_cancelar
	if _btn_cancelar_fila.texture_pressed == null:
		_btn_cancelar_fila.texture_pressed = asset_btn_cancel_pressed if asset_btn_cancel_pressed != null else icone_cancelar
	if _btn_cancelar_fila.texture_hover == null:
		_btn_cancelar_fila.texture_hover = asset_btn_cancel_hover if asset_btn_cancel_hover != null else icone_cancelar
	if _btn_cancelar_fila.texture_disabled == null:
		_btn_cancelar_fila.texture_disabled = asset_btn_cancel_disabled if asset_btn_cancel_disabled != null else icone_cancelar
	_btn_cancelar_fila.tooltip_text = "Cancelar aÃ§Ãµes"
	if not _btn_cancelar_fila.pressed.is_connected(_on_cancelar_fila_pressionado):
		_btn_cancelar_fila.pressed.connect(_on_cancelar_fila_pressionado)
	_filtros_botoes.clear()
	var categorias: Array[String] = ["todos", "combate", "loot", "sistema"]
	var nomes_filtros: Array[String] = ["FiltroTodos", "FiltroCombate", "FiltroLoot", "FiltroSistema"]
	var dicas: Array[String] = ["Tudo", "Combate / Dano", "Loot", "Sistema"]
	var cores: Array[Color] = [Color(0.8, 0.8, 0.8), Color(0.9, 0.25, 0.25), Color(0.95, 0.75, 0.2), Color(0.3, 0.65, 0.9)]
	var texturas_normais: Array[Texture2D] = [asset_filter_all_normal, asset_filter_combat_normal, asset_filter_loot_normal, asset_filter_system_normal]
	var texturas_pressionadas: Array[Texture2D] = [asset_filter_all_pressed, asset_filter_combat_pressed, asset_filter_loot_pressed, asset_filter_system_pressed]
	var barra_filtros: HBoxContainer = _barra_filtros_log
	barra_filtros.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra_filtros.visible = false
	barra_filtros.position = Vector2(12.0, _altura_fila_expandida - 28.0)
	barra_filtros.size = Vector2(LARGURA_MAXIMA_FILA - 24.0, 24.0)
	for indice: int in categorias.size():
		var botao: TextureButton = barra_filtros.get_node(nomes_filtros[indice]) as TextureButton
		botao.mouse_filter = Control.MOUSE_FILTER_STOP
		botao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		botao.toggle_mode = true
		botao.texture_normal = texturas_normais[indice] if texturas_normais[indice] != null else _textura_cor(cores[indice], 12)
		botao.texture_pressed = texturas_pressionadas[indice] if texturas_pressionadas[indice] != null else botao.texture_normal
		botao.tooltip_text = dicas[indice]
		var sufixos_rotulo: Array[String] = ["Todos", "Combate", "Loot", "Sistema"]
		var rotulo: Label = botao.get_node_or_null("Rotulo" + sufixos_rotulo[indice]) as Label
		if is_instance_valid(rotulo):
			rotulo.visible = texturas_normais[indice] == null
		if not botao.toggled.is_connected(_on_filtro_toggled.bind(categorias[indice])):
			botao.toggled.connect(_on_filtro_toggled.bind(categorias[indice]))
		_filtros_botoes.append(botao)
	for indice: int in _filtros_botoes.size():
		_filtros_botoes[indice].set_pressed_no_signal(indice == 0)


func _on_toggle_log_pressionado() -> void:
	match _estado_log:
		EstadoLog.OCULTO:
			_definir_estado_log(EstadoLog.COMPULSORIO)
		EstadoLog.COMPULSORIO:
			_definir_estado_log(EstadoLog.MOLDURA)
		_:
			_definir_estado_log(EstadoLog.OCULTO)

func _textura_placeholder_fallback() -> Texture2D:
	var chave: String = "placeholder_fallback_14x6"
	if _fallback_texturas.has(chave):
		return _fallback_texturas[chave] as Texture2D
	var imagem: Image = Image.create(14, 6, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0.37, 0.42, 0.52, 1.0))
	var textura: ImageTexture = ImageTexture.create_from_image(imagem)
	_fallback_texturas[chave] = textura
	return textura


func _textura_cor(cor: Color, lado: int) -> Texture2D:
	var chave: String = cor.to_html(false) + "_" + str(lado)
	if _fallback_texturas.has(chave):
		return _fallback_texturas[chave] as Texture2D
	var imagem: Image = Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	imagem.fill(cor)
	var textura: ImageTexture = ImageTexture.create_from_image(imagem)
	_fallback_texturas[chave] = textura
	return textura


func _textura_cancelar_fallback() -> Texture2D:
	var chave: String = "cancelar_fallback"
	if _fallback_texturas.has(chave):
		return _fallback_texturas[chave] as Texture2D
	var imagem: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0, 0, 0, 0))
	for y: int in 16:
		for x: int in 16:
			if Vector2(x - 7.5, y - 7.5).length_squared() <= 56.0:
				imagem.set_pixel(x, y, Color(0.88, 0.12, 0.16, 1.0))
	# Silhueta simples de mÃ£o com palma e dedos em pixel art.
	for retangulo: Rect2i in [Rect2i(6, 7, 5, 6), Rect2i(6, 4, 1, 4), Rect2i(8, 3, 1, 5), Rect2i(10, 4, 1, 4), Rect2i(4, 8, 3, 2)]:
		imagem.fill_rect(retangulo, Color(1.0, 0.88, 0.82, 1.0))
	var textura: ImageTexture = ImageTexture.create_from_image(imagem)
	_fallback_texturas[chave] = textura
	return textura


func _icone_acao(tipo: String) -> Texture2D:
	match tipo:
		"mover":
			return asset_queue_main_move if asset_queue_main_move != null else _textura_silhueta_acao("mover", Color(0.45, 0.85, 1.0))
		"atacar":
			return asset_queue_main_attack if asset_queue_main_attack != null else _textura_silhueta_acao("atacar", Color(1.0, 0.4, 0.35))
		"lootear":
			return asset_queue_main_loot if asset_queue_main_loot != null else _textura_silhueta_acao("lootear", Color(1.0, 0.85, 0.35))
		"curar":
			return asset_queue_main_empty if asset_queue_main_empty != null else _textura_cor(Color(0.24, 0.27, 0.32), 16)
	return asset_queue_main_empty if asset_queue_main_empty != null else _textura_cor(Color(0.24, 0.27, 0.32), 16)


func _icone_pip(tipo: String) -> Texture2D:
	match tipo:
		"mover":
			return asset_queue_pip_move if asset_queue_pip_move != null else _textura_cor(Color(0.35, 0.75, 1.0), 4)
		"atacar":
			return asset_queue_pip_attack if asset_queue_pip_attack != null else _textura_cor(Color(1.0, 0.3, 0.25), 4)
		"lootear":
			return asset_queue_pip_loot if asset_queue_pip_loot != null else _textura_cor(Color(1.0, 0.8, 0.2), 4)
		"curar":
			return asset_queue_pip_empty if asset_queue_pip_empty != null else _textura_cor(Color(0.3, 0.9, 0.5), 4)
	return asset_queue_pip_empty if asset_queue_pip_empty != null else _textura_cor(Color(0.3, 0.3, 0.35), 4)


func _textura_silhueta_acao(tipo: String, cor: Color) -> Texture2D:
	var chave: String = "silhueta_" + tipo
	if _fallback_texturas.has(chave):
		return _fallback_texturas[chave] as Texture2D
	var glifos: Dictionary = {
		"mover": ["00010000", "00111000", "01111100", "00010000", "00010000", "00010000", "00010000", "00000000"],
		"atacar": ["00000011", "00000110", "00001100", "00011000", "00110000", "01100000", "11000000", "10000000"],
		"lootear": ["01111110", "01000010", "11111111", "11011011", "11111111", "11111111", "01111110", "00000000"],
		"curar": ["00011000", "00011000", "01111110", "01111110", "00011000", "00011000", "00000000", "00000000"]
	}
	var imagem: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0, 0, 0, 0))
	var linhas: Array = glifos.get(tipo, [])
	for y: int in linhas.size():
		var linha: String = str(linhas[y])
		for x: int in linha.length():
			if linha.substr(x, 1) == "1":
				imagem.fill_rect(Rect2i(x * 2, y * 2, 2, 2), cor)
	var textura: ImageTexture = ImageTexture.create_from_image(imagem)
	_fallback_texturas[chave] = textura
	return textura


func _atualizar_log_filtrado(nova_entrada_id: int = -1, animar_overlay: bool = false) -> void:
	if not is_instance_valid(_texture_log):
		return
	var barra_scroll: VScrollBar = _texture_log.get_v_scroll_bar()
	var valor_scroll_anterior: float = barra_scroll.value
	var id_entrada_recente: int = _proximo_id_entrada_log
	var linhas: Array[String] = []
	for indice: int in _linhas_log.size():
		if _filtro_log == "todos" or _categorias_log[indice] == _filtro_log:
			linhas.append(_linhas_log[indice])
	_texture_log.text = "\n".join(linhas)
	if nova_entrada_id >= 0 and not linhas.is_empty():
		_texture_log.scroll_to_line(linhas.size() - 1)
	else:
		call_deferred("_restaurar_scroll_log", valor_scroll_anterior, id_entrada_recente)
	_sincronizar_overlay_log(nova_entrada_id, animar_overlay)


func _restaurar_scroll_log(valor: float, id_entrada_recente: int) -> void:
	if not is_instance_valid(_texture_log) or id_entrada_recente != _proximo_id_entrada_log:
		return
	var barra_scroll: VScrollBar = _texture_log.get_v_scroll_bar()
	barra_scroll.value = minf(valor, barra_scroll.max_value)


func _on_filtro_toggled(pressionado: bool, categoria: String) -> void:
	if not pressionado:
		var categoria_atual: Array[String] = ["todos", "combate", "loot", "sistema"]
		var indice_atual: int = categoria_atual.find(_filtro_log)
		if indice_atual >= 0 and indice_atual < _filtros_botoes.size():
			_filtros_botoes[indice_atual].set_pressed_no_signal(true)
		return
	_filtro_log = categoria
	var categorias: Array[String] = ["todos", "combate", "loot", "sistema"]
	for indice: int in _filtros_botoes.size():
		_filtros_botoes[indice].set_pressed_no_signal(categorias[indice] == categoria)
	_atualizar_log_filtrado()


func _on_cancelar_fila_pressionado() -> void:
	registrar_log("Parou todas as ações", "sistema")
	if is_instance_valid(_player_conectado) and _player_conectado.has_method("cancelar_fila_acoes"):
		_player_conectado.call("cancelar_fila_acoes")
	else:
		atualizar_fila([])


func _on_placeholder_pressionado(indice: int) -> void:
	registrar_log("AÃ§Ã£o reservada " + str(indice + 1) + " ainda nÃ£o configurada.")


func atualizar_indicador(indice_arma: int) -> void:
	if not is_instance_valid(_lbl_arma):
		return
	var nome_arma: String = "Arma #" + str(indice_arma)
	if indice_arma >= 0 and indice_arma < NOMES_ARMAS_INDICADOR.size():
		nome_arma = NOMES_ARMAS_INDICADOR[indice_arma]
	_lbl_arma.text = "Arma: " + nome_arma
