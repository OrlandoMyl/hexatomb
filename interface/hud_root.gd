extends CanvasLayer

signal solicitar_menu_principal
signal solicitar_opcoes
signal modo_battle_alterado(expandido: bool)
signal character_popup_alterado(aberto: bool)
signal aba_character_alterada(indice_aba: int)

enum ModoBattle { MINI, FULL }
enum AbaCharacter { CHARACTER, QUESTLOG, SOCIAL }

const PASTA_ASSETS := "res://interface/assets/"
const PASTA_ASSETS_FILA := "res://interface/assets/action_queue/"
const LARGURA_MAXIMA_FILA: float = 200.0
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

@export_group("Log")
@export var max_linhas_log: int = 8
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
@onready var _btn_lootear_battle: Button = get_node_or_null("%BtnLootearBattle")
@onready var _lista_alvos_battle: VBoxContainer = get_node_or_null("%ListaAlvosBattle")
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
var _eventos_log_pendentes: Dictionary = {}
var _filtro_log: String = "todos"
var _slots_fila: Array[TextureRect] = []
var _filtros_botoes: Array[TextureButton] = []
var _btn_placeholders: Array[TextureButton] = []
var _fallback_texturas: Dictionary = {}
var _log_expandido: bool = false
var _tween_log: Tween = null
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
var _condicoes_restantes: Dictionary = {}
var _texturas_status: Dictionary = {}
var _player_conectado: Node = null
var _arrastando_touch_popup: bool = false


func _ready() -> void:
	add_to_group("interface")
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
	_configurar_scroll_popup()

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
	_aplicar_modo_battle(_modo_battle)
	_selecionar_aba_character(AbaCharacter.CHARACTER)
	_atualizar_dados_character_menu()
	_atualizar_cardapio_alvos()

	if debug_clique_character:
		print("[HUD DEBUG] BtnToggleCharacter:", _btn_toggle_character, " | CharacterBar:", _character_bar, " | CharacterPopup:", _character_popup)

	registrar_log("HUD conectada ao backend.")


func _configurar_scroll_popup() -> void:
	if not is_instance_valid(_scroll_character):
		return
	_scroll_character.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll_character.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll_character.mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll_character.follow_focus = false


func _carregar_assets_fila() -> void:
	var arquivos: Dictionary = {
		"asset_panel_queue_frame": "panel_queue_frame.png",
		"asset_panel_log_inset": "panel_log_inset.png",
		"asset_btn_cancel_normal": "btn_cancel_normal.png",
		"asset_btn_cancel_pressed": "btn_cancel_pressed.png",
		"asset_btn_placeholder_normal": "btn_placeholder_normal.png",
		"asset_btn_placeholder_pressed": "btn_placeholder_pressed.png",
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
			if not ResourceLoader.exists(caminho) and caminho.contains("btn_placeholder"):
				caminho = caminho.replace("btn_placeholder", "btn_paceholder")
			if ResourceLoader.exists(caminho):
				set(propriedade, load(caminho) as Texture2D)


func ponto_sobre_popup_character(pos_tela: Vector2) -> bool:
	if not is_instance_valid(_character_popup) or not _character_popup.is_visible_in_tree():
		return false
	return _character_popup.get_global_rect().has_point(pos_tela)


func ponto_sobre_hud(pos_tela: Vector2) -> bool:
	if is_instance_valid(_fila_acoes_menu) and _fila_acoes_menu.is_visible_in_tree() and _fila_acoes_menu.get_global_rect().has_point(pos_tela):
		return true
	if is_instance_valid(_character_bar) and _character_bar.is_visible_in_tree():
		if _character_bar.get_global_rect().has_point(pos_tela):
			return true
	return ponto_sobre_popup_character(pos_tela)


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
	_atualizar_dados_character_menu()


func _nome_para_log(no: Node) -> String:
	if not is_instance_valid(no):
		return "Origem desconhecida"
	if "nome_criatura" in no:
		return str(no.get("nome_criatura"))
	return no.name


func _agrupar_evento_log(tipo: String, origem: String, alvo: String, valor: int = 0, itens: Array[String] = [], habilidade: String = "") -> void:
	var chave: String = tipo + "|" + origem + "|" + alvo + "|" + habilidade
	var entrada: Dictionary = _eventos_log_pendentes.get(chave, {
		"tipo": tipo,
		"origem": origem,
		"alvo": alvo,
		"habilidade": habilidade,
		"valores": [],
		"itens": [],
		"restante": janela_agrupamento_log
	})
	if valor > 0:
		(entrada["valores"] as Array).append(valor)
	for item: String in itens:
		(entrada["itens"] as Array).append(item)
	entrada["restante"] = janela_agrupamento_log
	_eventos_log_pendentes[chave] = entrada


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
			registrar_log("[color=#ff7777]" + origem + " te causou " + str(total) + " de dano[/color]", "combate")
		"dano_causado":
			var mensagem_dano: String = "Você causou " + str(total) + " de dano em " + alvo
			if not habilidade.is_empty():
				mensagem_dano += " com " + habilidade
			registrar_log("[color=#ffd06b]" + mensagem_dano + "[/color]", "combate")
		"cura":
			registrar_log("[color=#8fe8a0]Você recuperou " + str(total) + " HP[/color]", "sistema")
		"loot":
			var itens: Array = entrada["itens"] as Array
			var itens_texto: Array[String] = []
			for item: Variant in itens:
				itens_texto.append(str(item))
			if not itens_texto.is_empty():
				registrar_log("[color=#ffd84d]" + origem + " dropou " + _formatar_itens_loot_log(itens_texto) + "[/color]", "loot")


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
	_agrupar_evento_log("dano_causado", "Você", _nome_para_log(alvo), quantidade, [], habilidade)


func _on_player_dano_recebido(quantidade: int, atacante: Node2D) -> void:
	if quantidade <= 0:
		return
	_agrupar_evento_log("dano_recebido", _nome_para_log(atacante), "Você", quantidade)


func _on_player_cura_realizada(quantidade: int, origem: String) -> void:
	if quantidade <= 0:
		return
	_agrupar_evento_log("cura", origem, "Você", quantidade)


func _processar_duracao_condicoes(delta: float) -> void:
	if _condicoes_restantes.is_empty():
		return
	var expiradas: Array[String] = []
	for chave: String in _condicoes_restantes.keys():
		var entry: Dictionary = _condicoes_restantes[chave]
		var restante: float = float(entry.get("restante", 0.0)) - delta
		if restante <= 0.0:
			expiradas.append(chave)
		else:
			entry["restante"] = restante
			_condicoes_restantes[chave] = entry
			var segundo_exibido: int = int(ceil(restante))
			if int(ceil(float(entry.get("restante_anterior", restante)))) != segundo_exibido:
				registrar_log_atualizavel("condicao_" + chave, "[color=" + _obter_cor_condicao(chave) + "]" + _obter_rotulo_condicao(chave) + "... " + str(segundo_exibido) + "s[/color]", "sistema")
			entry["restante_anterior"] = restante
			_condicoes_restantes[chave] = entry
	for chave_exp: String in expiradas:
		var duracao_total: int = int(round(float(_condicoes_restantes[chave_exp].get("duracao", 0.0))))
		_condicoes_restantes.erase(chave_exp)
		registrar_log_atualizavel("condicao_" + chave_exp, "[color=#9aa5b4]" + _obter_rotulo_condicao(chave_exp) + " terminou apÃ³s " + str(duracao_total) + " segundos.[/color]", "sistema", true)
	_atualizar_bandeja_status()
	_atualizar_dados_character_menu()

func aplicar_condicao(condicao: String, duracao_seg: float = 5.0) -> void:
	var chave: String = condicao.strip_edges().to_lower()
	if chave.is_empty():
		return

	var duracao_valida: float = maxf(0.5, duracao_seg)
	var atual_restante: float = 0.0
	if _condicoes_restantes.has(chave):
		atual_restante = float(_condicoes_restantes[chave].get("restante", 0.0))

	_condicoes_restantes[chave] = {
		"chave": chave,
		"restante": maxf(atual_restante, duracao_valida),
		"restante_anterior": maxf(atual_restante, duracao_valida),
		"duracao": maxf(atual_restante, duracao_valida)
	}

	var cor_hex: String = _obter_cor_condicao(chave)
	var rotulo: String = _obter_rotulo_condicao(chave)
	registrar_log_atualizavel("condicao_" + chave, "[color=" + cor_hex + "]" + rotulo + "... " + str(int(ceil(maxf(atual_restante, duracao_valida)))) + "s[/color]", "sistema")
	_atualizar_bandeja_status()
	_atualizar_dados_character_menu()


func remover_condicao(condicao: String) -> void:
	var chave: String = condicao.strip_edges().to_lower()
	if _condicoes_restantes.has(chave):
		_condicoes_restantes.erase(chave)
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


func _input(event: InputEvent) -> void:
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


func _on_toggle_log_toggled(pressionado: bool) -> void:
	definir_log_expandido(pressionado)


func definir_log_expandido(aberto: bool) -> void:
	if not is_instance_valid(_fila_acoes_menu) or _log_expandido == aberto:
		return
	if is_instance_valid(_tween_log) and _tween_log.is_valid():
		_tween_log.kill()
	if aberto:
		_fechar_popup_character_imediato()
		_log_expandido = true
		_fila_acoes_menu.clip_contents = false
		_moldura_historico.visible = true
		_texture_log.visible = true
		_barra_filtros_log.visible = true
		_tween_log = create_tween()
		_tween_log.tween_property(_fila_acoes_menu, "size:y", _altura_fila_expandida, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_log_expandido = false
		if is_instance_valid(_btn_toggle_log):
			_btn_toggle_log.set_pressed_no_signal(false)
		_tween_log = create_tween()
		_tween_log.tween_property(_fila_acoes_menu, "size:y", _altura_fila_compacta, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween_log.tween_callback(func() -> void:
			if not _log_expandido:
				_moldura_historico.visible = false
				_texture_log.visible = false
				_barra_filtros_log.visible = false
		)


func _recolher_log_imediato() -> void:
	if is_instance_valid(_tween_log) and _tween_log.is_valid():
		_tween_log.kill()
	_log_expandido = false
	if is_instance_valid(_fila_acoes_menu):
		_fila_acoes_menu.size.y = _altura_fila_compacta
	if is_instance_valid(_moldura_historico):
		_moldura_historico.visible = false
	if is_instance_valid(_texture_log):
		_texture_log.visible = false
	if is_instance_valid(_barra_filtros_log):
		_barra_filtros_log.visible = false
	if is_instance_valid(_btn_toggle_log):
		_btn_toggle_log.set_pressed_no_signal(false)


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


func _on_aba_character_pressionada(aba: AbaCharacter) -> void:
	_selecionar_aba_character(aba)


func _on_btn_expandir_battle_pressionado() -> void:
	alternar_modo_battle()


func _on_btn_postura_pressionado() -> void:
	_ciclar_postura_player()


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
		_recolher_log_imediato()
	_popup_character_aberto = aberto
	_arrastando_touch_popup = false
	character_popup_alterado.emit(_popup_character_aberto)

	if is_instance_valid(_btn_toggle_character) and _btn_toggle_character.toggle_mode:
		_btn_toggle_character.set_pressed_no_signal(_popup_character_aberto)

	if not is_instance_valid(_character_popup):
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
		nome_p = _ler_propriedade_texto(player, ["nome_personagem", "character_name"], player.name if player.name != "" else "Cadett")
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
	for filho: Node in _status_tray.get_children():
		if is_instance_valid(filho):
			filho.queue_free()

	var chaves_ativas: Array = _condicoes_restantes.keys()
	var limite: int = mini(chaves_ativas.size(), status_tray_max_icones)
	for i: int in range(limite):
		var chave: String = str(chaves_ativas[i])
		var entry: Dictionary = _condicoes_restantes[chave]
		var rotulo: String = _obter_rotulo_condicao(chave)
		var cor_hex: String = _obter_cor_condicao(chave)
		var segs: float = maxf(0.0, float(entry.get("restante", 0.0)))
		var dica: String = rotulo + " (" + str(snappedf(segs, 0.1)) + "s)"
		var tex_icone: Texture2D = _texturas_status.get(chave, null) as Texture2D

		if tex_icone != null:
			var rect: TextureRect = TextureRect.new()
			rect.texture = tex_icone
			rect.custom_minimum_size = tamanho_icone_status_px
			rect.size = tamanho_icone_status_px
			rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rect.modulate = Color.from_string(cor_hex, Color.WHITE)
			rect.tooltip_text = dica
			rect.mouse_filter = Control.MOUSE_FILTER_PASS
			_status_tray.add_child(rect)
		else:
			var lbl_tag: Label = Label.new()
			lbl_tag.text = "[" + rotulo.left(3).to_upper() + "]"
			lbl_tag.tooltip_text = dica
			lbl_tag.add_theme_color_override("font_color", Color.from_string(cor_hex, Color.WHITE))
			lbl_tag.mouse_filter = Control.MOUSE_FILTER_PASS
			_status_tray.add_child(lbl_tag)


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
	player.set("postura_atual", proxima)
	_atualizar_visual_postura(proxima)


func _atualizar_visual_postura(valor_postura: int) -> void:
	if not is_instance_valid(_btn_postura_battle):
		return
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


func _lootear_alvo_selecionado() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if not is_instance_valid(player) or not player.has_method("enfileirar_acao"):
		return
	if is_instance_valid(_alvo_selecionado) and _alvo_selecionado.is_in_group("lootavel"):
		player.enfileirar_acao("lootear", _alvo_selecionado)


func _atualizar_cardapio_alvos() -> void:
	if not is_instance_valid(_lista_alvos_battle):
		return

	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(player) and ("postura_atual" in player):
		_atualizar_visual_postura(int(player.get("postura_atual")))

	for filho: Node in _lista_alvos_battle.get_children():
		if is_instance_valid(filho):
			filho.queue_free()

	var candidatos: Array[Node2D] = []
	for inimigo: Node in get_tree().get_nodes_in_group("inimigos"):
		if inimigo is Node2D and is_instance_valid(inimigo):
			if not is_instance_valid(player) or player.global_position.distance_to(inimigo.global_position) <= raio_lista_batalha:
				candidatos.append(inimigo)

	for corpo: Node in get_tree().get_nodes_in_group("lootavel"):
		if corpo is Node2D and is_instance_valid(corpo) and not candidatos.has(corpo):
			if not is_instance_valid(player) or player.global_position.distance_to(corpo.global_position) <= raio_lista_batalha:
				candidatos.append(corpo)

	for alvo: Node2D in candidatos:
		if not is_instance_valid(alvo):
			continue
		var eh_lootavel: bool = alvo.is_in_group("lootavel")
		var nome_ent: String = str(alvo.get("nome_criatura")) if ("nome_criatura" in alvo) else alvo.name
		var info_str: String = ""
		if eh_lootavel:
			info_str = " [LOOT]"
		elif ("vida_atual" in alvo) and ("vida_maxima" in alvo):
			info_str = " (" + str(alvo.get("vida_atual")) + "/" + str(alvo.get("vida_maxima")) + ")"

		var btn: Button = Button.new()
		btn.text = nome_ent + info_str
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

		var icone_alvo: Texture2D = icone_alvo_loot if eh_lootavel else icone_alvo_inimigo
		if icone_alvo != null:
			btn.icon = icone_alvo
			btn.expand_icon = true

		btn.pressed.connect(_selecionar_e_agir_no_alvo.bind(alvo))
		_lista_alvos_battle.add_child(btn)


func _selecionar_e_agir_no_alvo(alvo: Node2D) -> void:
	if not is_instance_valid(alvo):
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

	if not is_instance_valid(_alvo_selecionado):
		if is_instance_valid(_lbl_detalhe_nome):
			_lbl_detalhe_nome.text = "Alvo: nenhum"
		if is_instance_valid(_lbl_detalhe_status):
			_lbl_detalhe_status.text = "Estado: -"
		if is_instance_valid(_lbl_detalhe_loot):
			_lbl_detalhe_loot.text = "Loot: -"
		return

	var nome_ent: String = str(_alvo_selecionado.get("nome_criatura")) if ("nome_criatura" in _alvo_selecionado) else _alvo_selecionado.name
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
	if player.has_signal("acao_lootear_concluida"):
		if not player.acao_lootear_concluida.is_connected(_on_acao_lootear_concluida):
			player.acao_lootear_concluida.connect(_on_acao_lootear_concluida)
	if player.has_signal("status_alterado"):
		if not player.status_alterado.is_connected(_on_player_status_alterado):
			player.status_alterado.connect(_on_player_status_alterado)
	if player.has_signal("dano_causado"):
		if not player.dano_causado.is_connected(_on_player_dano_causado):
			player.dano_causado.connect(_on_player_dano_causado)
	if player.has_signal("dano_recebido"):
		if not player.dano_recebido.is_connected(_on_player_dano_recebido):
			player.dano_recebido.connect(_on_player_dano_recebido)
	if player.has_signal("cura_realizada"):
		if not player.cura_realizada.is_connected(_on_player_cura_realizada):
			player.cura_realizada.connect(_on_player_cura_realizada)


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
	_linhas_log.append(mensagem)
	_categorias_log.append(categoria)
	_ids_linhas_log.append("")
	while _linhas_log.size() > max_linhas_log:
		_linhas_log.pop_front()
		_categorias_log.pop_front()
		_ids_linhas_log.pop_front()
	_atualizar_log_filtrado()


func registrar_log_atualizavel(id: String, mensagem: String, categoria: String, finalizar: bool = false) -> void:
	for indice: int in _ids_linhas_log.size():
		if _ids_linhas_log[indice] == id:
			_linhas_log[indice] = mensagem
			_categorias_log[indice] = categoria
			if finalizar:
				_ids_linhas_log[indice] = ""
			_atualizar_log_filtrado()
			return
	registrar_log(mensagem, categoria)
	if not _ids_linhas_log.is_empty() and not finalizar:
		_ids_linhas_log[_ids_linhas_log.size() - 1] = id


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
	if is_instance_valid(_character_menu) and is_instance_valid(_character_bar):
		var altura_barra: float = _character_bar.size.y
		if altura_barra <= 0.0:
			altura_barra = _character_bar.custom_minimum_size.y
		_fila_acoes_menu.position = _character_menu.position + Vector2(0.0, altura_barra + 4.0)
		if is_instance_valid(_character_popup):
			_character_popup.position = Vector2(0.0, altura_barra + 4.0 + _altura_fila_compacta + 4.0)
	_fila_acoes_menu.visible = true
	_fila_acoes_menu.mouse_filter = Control.MOUSE_FILTER_STOP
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
	_texture_log.fit_content = false
	_texture_log.scroll_following = true
	_texture_log.mouse_filter = Control.MOUSE_FILTER_STOP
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
	definir_log_expandido(not _log_expandido)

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


func _atualizar_log_filtrado() -> void:
	if not is_instance_valid(_texture_log):
		return
	var linhas: Array[String] = []
	for indice: int in _linhas_log.size():
		if _filtro_log == "todos" or _categorias_log[indice] == _filtro_log:
			linhas.append(_linhas_log[indice])
	_texture_log.text = "\n".join(linhas)
	if not linhas.is_empty():
		_texture_log.scroll_to_line(linhas.size() - 1)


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
